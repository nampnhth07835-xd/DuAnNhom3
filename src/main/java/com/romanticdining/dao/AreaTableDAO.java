package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.FloorPlanWall;
import com.romanticdining.entity.RestaurantArea;
import com.romanticdining.entity.TablePhoto;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * DAO for [restaurant_areas], [tables], [table_photos], and 2D SVG [floor_plan_walls]
 * including live slot availability queries and atomic SVG floor plan layout persistence.
 */
public class AreaTableDAO extends BaseDAO {

    private static volatile boolean svgSchemaChecked = false;

    /**
     * Idempotently ensures the 2D SVG Floor Plan columns and [floor_plan_walls] table exist
     * on [RomanticDiningStore] without requiring a manual restart. Safe to call repeatedly.
     */
    public void ensureSvgSchemaReady() {
        if (svgSchemaChecked) return;
        synchronized (AreaTableDAO.class) {
            if (svgSchemaChecked) return;
            String[] ddlStatements = {
                "IF COL_LENGTH('dbo.restaurants', 'floor_shape_preset') IS NULL ALTER TABLE dbo.[restaurants] ADD [floor_shape_preset] VARCHAR(30) NOT NULL CONSTRAINT DF_rds_rest_preset DEFAULT 'RECTANGLE'",
                "IF COL_LENGTH('dbo.restaurants', 'floor_boundary_points') IS NULL ALTER TABLE dbo.[restaurants] ADD [floor_boundary_points] NVARCHAR(MAX) NULL",
                "IF OBJECT_ID('dbo.floor_plan_walls', 'U') IS NULL CREATE TABLE dbo.[floor_plan_walls] ([wall_id] INT IDENTITY(1,1) PRIMARY KEY, [restaurant_id] INT NOT NULL FOREIGN KEY REFERENCES dbo.[restaurants]([restaurant_id]) ON DELETE CASCADE, [wall_type] VARCHAR(30) NOT NULL DEFAULT 'SOLID_WALL', [label] NVARCHAR(100) NULL, [pos_x] INT NOT NULL DEFAULT 100, [pos_y] INT NOT NULL DEFAULT 100, [width] INT NOT NULL DEFAULT 160, [height] INT NOT NULL DEFAULT 12, [rotation] INT NOT NULL DEFAULT 0, [color] VARCHAR(20) NOT NULL DEFAULT '#7B1E3B')",
                "IF COL_LENGTH('dbo.restaurant_areas', 'pos_x') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [pos_x] INT NOT NULL CONSTRAINT DF_rds_area_x DEFAULT 60",
                "IF COL_LENGTH('dbo.restaurant_areas', 'pos_y') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [pos_y] INT NOT NULL CONSTRAINT DF_rds_area_y DEFAULT 60",
                "IF COL_LENGTH('dbo.restaurant_areas', 'width') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [width] INT NOT NULL CONSTRAINT DF_rds_area_w DEFAULT 420",
                "IF COL_LENGTH('dbo.restaurant_areas', 'height') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [height] INT NOT NULL CONSTRAINT DF_rds_area_h DEFAULT 260",
                "IF COL_LENGTH('dbo.restaurant_areas', 'color_theme') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [color_theme] VARCHAR(20) NOT NULL CONSTRAINT DF_rds_area_color DEFAULT '#FCE4EC'",
                "IF COL_LENGTH('dbo.tables', 'pos_x') IS NULL ALTER TABLE dbo.[tables] ADD [pos_x] INT NOT NULL CONSTRAINT DF_rds_tbl_x DEFAULT 140",
                "IF COL_LENGTH('dbo.tables', 'pos_y') IS NULL ALTER TABLE dbo.[tables] ADD [pos_y] INT NOT NULL CONSTRAINT DF_rds_tbl_y DEFAULT 140",
                "IF COL_LENGTH('dbo.tables', 'width') IS NULL ALTER TABLE dbo.[tables] ADD [width] INT NOT NULL CONSTRAINT DF_rds_tbl_w DEFAULT 72",
                "IF COL_LENGTH('dbo.tables', 'height') IS NULL ALTER TABLE dbo.[tables] ADD [height] INT NOT NULL CONSTRAINT DF_rds_tbl_h DEFAULT 72",
                "IF COL_LENGTH('dbo.tables', 'rotation') IS NULL ALTER TABLE dbo.[tables] ADD [rotation] INT NOT NULL CONSTRAINT DF_rds_tbl_rot DEFAULT 0",
                "IF COL_LENGTH('dbo.tables', 'shape_type') IS NULL ALTER TABLE dbo.[tables] ADD [shape_type] VARCHAR(20) NOT NULL CONSTRAINT DF_rds_tbl_shape DEFAULT 'ROUND'",
                "IF COL_LENGTH('dbo.tables', 'view_description') IS NULL ALTER TABLE dbo.[tables] ADD [view_description] NVARCHAR(255) NULL",
                "IF COL_LENGTH('dbo.restaurant_areas', 'floor_number') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [floor_number] INT NOT NULL CONSTRAINT DF_rds_area_floor DEFAULT 1",
                "IF COL_LENGTH('dbo.restaurant_areas', 'floor_name') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [floor_name] NVARCHAR(50) NULL",
                "IF COL_LENGTH('dbo.floor_plan_walls', 'floor_number') IS NULL ALTER TABLE dbo.[floor_plan_walls] ADD [floor_number] INT NOT NULL CONSTRAINT DF_rds_wall_floor DEFAULT 1",
                "IF COL_LENGTH('dbo.restaurant_areas', 'cover_image_url') IS NULL ALTER TABLE dbo.[restaurant_areas] ADD [cover_image_url] NVARCHAR(500) NULL",
                "IF COL_LENGTH('dbo.tables', 'cleaning_until') IS NULL ALTER TABLE dbo.[tables] ADD [cleaning_until] DATETIME2 NULL"
            };
            try (Connection conn = DBContext.getConnection();
                 Statement st = conn.createStatement()) {
                for (String ddl : ddlStatements) {
                    st.execute(ddl);
                }
                st.execute("UPDATE dbo.[restaurants] SET [floor_boundary_points] = N'[[30,30],[1160,30],[1160,660],[30,660]]' WHERE [floor_boundary_points] IS NULL");
                st.execute("""
                        IF NOT EXISTS (SELECT 1 FROM dbo.[floor_plan_walls])
                        BEGIN
                            INSERT INTO dbo.[floor_plan_walls] ([restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color])
                            SELECT [restaurant_id], 'DOOR', N'Lối vào chính', 540, 646, 120, 14, 0, '#C8A26A' FROM dbo.[restaurants];
                            INSERT INTO dbo.[floor_plan_walls] ([restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color])
                            SELECT [restaurant_id], 'WINDOW', N'Cửa kính View Thành phố', 320, 30, 560, 10, 0, '#0284C7' FROM dbo.[restaurants];
                        END
                        """);
                svgSchemaChecked = true;
            } catch (SQLException ignored) {
                // Continue gracefully with fallback defaults if user lacks ALTER permission
            }
        }
    }

    // ---------- Areas ----------

    public List<RestaurantArea> findAreasByRestaurant(int restaurantId) throws SQLException {
        ensureSvgSchemaReady();
        String sql = """
                SELECT ra.*, r.[restaurant_name],
                       (SELECT COUNT(t.[table_id]) FROM [tables] t WHERE t.[area_id] = ra.[area_id]) AS table_count,
                       CASE WHEN EXISTS (
                           SELECT 1 FROM [bookings] b
                           INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                           WHERE t.[area_id] = ra.[area_id]
                             AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                             AND b.[booking_date] >= CAST(GETDATE() AS DATE)
                       ) THEN 1 ELSE 0 END AS is_locked
                FROM [restaurant_areas] ra
                INNER JOIN [restaurants] r ON ra.[restaurant_id] = r.[restaurant_id]
                WHERE ra.[restaurant_id] = ?
                ORDER BY (ISNULL(ra.[width], 420) * ISNULL(ra.[height], 260)) DESC, ra.[area_id] ASC
                """;
        List<RestaurantArea> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                Set<String> cols = extractColumnNames(rs);
                int idx = 0;
                while (rs.next()) {
                    RestaurantArea a = mapArea(rs, cols);
                    // Auto-stagger unpositioned default areas so they don't stack directly on (60,60)
                    if (idx > 0 && a.getPosX() == 60 && a.getPosY() == 60) {
                        a.setPosX(60 + (idx % 2) * 520);
                        a.setPosY(60 + (idx / 2) * 300);
                    }
                    list.add(a);
                    idx++;
                }
            }
        }
        return list;
    }

    public int createArea(RestaurantArea area, int actorStaffId) throws SQLException {
        ensureSvgSchemaReady();
        return DBContext.executeInTransaction(conn -> {
            String sql = """
                    INSERT INTO [restaurant_areas]
                        ([restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme], [cover_image_url], [floor_number], [floor_name])
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """;
            int newId;
            try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setInt(1, area.getRestaurantId());
                ps.setNString(2, area.getAreaName());
                ps.setNString(3, area.getPrivacyLevel());
                setNullableNString(ps, 4, area.getDescription());
                ps.setInt(5, area.getPosX() > 0 ? area.getPosX() : 60);
                ps.setInt(6, area.getPosY() > 0 ? area.getPosY() : 60);
                ps.setInt(7, area.getWidth() > 0 ? area.getWidth() : 420);
                ps.setInt(8, area.getHeight() > 0 ? area.getHeight() : 260);
                ps.setString(9, area.getColorTheme() != null && !area.getColorTheme().isBlank() ? area.getColorTheme() : "#FCE4EC");
                setNullableNString(ps, 10, area.getCoverImageUrl());
                ps.setInt(11, Math.max(1, area.getFloorNumber()));
                setNullableNString(ps, 12, area.getFloorName() == null || area.getFloorName().isBlank() ? null : area.getFloorName().trim());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed creating restaurant area.");
                    newId = keys.getInt(1);
                }
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "restaurant_areas", newId,
                    "Thêm khu vực '" + area.getAreaName() + "' (nhà hàng #" + area.getRestaurantId() + ")");
            return newId;
        });
    }

    public void updateArea(RestaurantArea area, int actorStaffId) throws SQLException {
        ensureSvgSchemaReady();
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    UPDATE [restaurant_areas]
                    SET [area_name] = ?, [privacy_level] = ?, [description] = ?,
                        [pos_x] = ?, [pos_y] = ?, [width] = ?, [height] = ?, [color_theme] = ?, [cover_image_url] = ?, [floor_number] = ?, [floor_name] = ?
                    WHERE [area_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, area.getAreaName());
                ps.setNString(2, area.getPrivacyLevel());
                setNullableNString(ps, 3, area.getDescription());
                ps.setInt(4, area.getPosX() > 0 ? area.getPosX() : 60);
                ps.setInt(5, area.getPosY() > 0 ? area.getPosY() : 60);
                ps.setInt(6, area.getWidth() > 0 ? area.getWidth() : 420);
                ps.setInt(7, area.getHeight() > 0 ? area.getHeight() : 260);
                ps.setString(8, area.getColorTheme() != null && !area.getColorTheme().isBlank() ? area.getColorTheme() : "#FCE4EC");
                setNullableNString(ps, 9, area.getCoverImageUrl());
                ps.setInt(10, Math.max(1, area.getFloorNumber()));
                setNullableNString(ps, 11, area.getFloorName() == null || area.getFloorName().isBlank() ? null : area.getFloorName().trim());
                ps.setInt(12, area.getAreaId());
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "restaurant_areas", area.getAreaId(),
                    "Cập nhật khu vực #" + area.getAreaId() + " (" + area.getAreaName() + ")");
        });
    }

    public boolean deleteArea(int areaId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String checkBookings = """
                    SELECT TOP 1 1 FROM [bookings] b
                    INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                    WHERE t.[area_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(checkBookings)) {
                ps.setInt(1, areaId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [restaurant_areas] WHERE [area_id] = ?")) {
                ps.setInt(1, areaId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "restaurant_areas", areaId,
                    "Xóa khu vực #" + areaId);
            return true;
        });
    }

    // ---------- 2D SVG Walls & Atomic Floor Plan Persistence ----------

    public List<FloorPlanWall> findWallsByRestaurant(int restaurantId) throws SQLException {
        ensureSvgSchemaReady();
        List<FloorPlanWall> list = new ArrayList<>();
        String sql = "SELECT * FROM [floor_plan_walls] WHERE [restaurant_id] = ? ORDER BY [wall_id] ASC";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    FloorPlanWall w = new FloorPlanWall();
                    w.setWallId(rs.getInt("wall_id"));
                    w.setRestaurantId(rs.getInt("restaurant_id"));
                    w.setWallType(rs.getString("wall_type"));
                    w.setLabel(rs.getNString("label"));
                    w.setPosX(rs.getInt("pos_x"));
                    w.setPosY(rs.getInt("pos_y"));
                    w.setWidth(rs.getInt("width"));
                    w.setHeight(rs.getInt("height"));
                    w.setRotation(rs.getInt("rotation"));
                    w.setColor(rs.getString("color"));
                    try { w.setFloorNumber(rs.getInt("floor_number")); } catch (SQLException ignoredCol) { /* cot chua co */ }
                    list.add(w);
                }
            }
        } catch (SQLException ignored) {
            // Table may not exist yet if user lacks ALTER permissions
        }
        return list;
    }

    public String[] findRestaurantFloorShape(int restaurantId) throws SQLException {
        ensureSvgSchemaReady();
        String preset = "RECTANGLE";
        String boundary = "[[30,30],[1160,30],[1160,660],[30,660]]";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT [floor_shape_preset], [floor_boundary_points] FROM [restaurants] WHERE [restaurant_id] = ?")) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    String p = rs.getString("floor_shape_preset");
                    String b = rs.getNString("floor_boundary_points");
                    if (p != null && !p.isBlank()) preset = p;
                    if (b != null && !b.isBlank()) boundary = b;
                }
            }
        } catch (SQLException ignored) {}
        return new String[]{preset, boundary};
    }

    /**
     * Atomically saves the entire 2D SVG Floor Plan (boundary polygon, areas, walls/doors/windows, tables)
     * in a single SQL transaction, respecting booking lock guards and writing [staff_audit_logs].
     */
    public Map<String, Integer> saveSvgFloorPlan(int restaurantId,
                                                 String floorPreset,
                                                 String boundaryJson,
                                                 List<Map<String, Object>> areasData,
                                                 List<Map<String, Object>> wallsData,
                                                 List<Map<String, Object>> tablesData,
                                                 int actorStaffId) throws SQLException {
        ensureSvgSchemaReady();
        return DBContext.executeInTransaction(conn -> {
            // 1. Update restaurant floor shape polygon
            String safePreset = (floorPreset == null || floorPreset.isBlank()) ? "RECTANGLE" : floorPreset.trim();
            String safeBoundary = (boundaryJson == null || boundaryJson.isBlank())
                    ? "[[30,30],[1160,30],[1160,660],[30,660]]" : boundaryJson.trim();
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [restaurants] SET [floor_shape_preset] = ?, [floor_boundary_points] = ? WHERE [restaurant_id] = ?")) {
                ps.setString(1, safePreset);
                ps.setNString(2, safeBoundary);
                ps.setInt(3, restaurantId);
                ps.executeUpdate();
            }

            // 2. Reconcile areas (insert new, update existing, delete removed without bookings)
            Set<Integer> existingAreaIds = new HashSet<>();
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [area_id] FROM [restaurant_areas] WHERE [restaurant_id] = ?")) {
                ps.setInt(1, restaurantId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) existingAreaIds.add(rs.getInt(1));
                }
            }

            Set<Integer> keptAreaIds = new HashSet<>();
            List<int[]> areaRects = new ArrayList<>(); // {realAreaId, x, y, w, h, floor}
            int firstValidAreaId = 0;

            if (areasData != null) {
                for (Map<String, Object> a : areasData) {
                    int id = toInt(a.get("id"), 0);
                    String name = toStr(a.get("label"), "Khu vực mới");
                    String privacy = toStr(a.get("privacy"), "HIGH");
                    int x = clamp(toInt(a.get("x"), 60), 0, 1180);
                    int y = clamp(toInt(a.get("y"), 60), 0, 680);
                    int w = clamp(toInt(a.get("w"), 360), 60, 1180);
                    int h = clamp(toInt(a.get("h"), 220), 60, 680);
                    String color = toStr(a.get("color"), "#FCE4EC");
                    int floor = clamp(toInt(a.get("floor"), 1), 1, 20);
                    String floorLabel = toStr(a.get("floorName"), null);

                    int realId;
                    if (id > 0 && existingAreaIds.contains(id)) {
                        realId = id;
                        if (!isAreaLockedInTx(conn, id)) {
                            String upd = """
                                    UPDATE [restaurant_areas]
                                    SET [area_name] = ?, [privacy_level] = ?, [pos_x] = ?, [pos_y] = ?,
                                        [width] = ?, [height] = ?, [color_theme] = ?
                                    WHERE [area_id] = ? AND [restaurant_id] = ?
                                    """;
                            try (PreparedStatement ps = conn.prepareStatement(upd)) {
                                ps.setNString(1, name);
                                ps.setNString(2, privacy);
                                ps.setInt(3, x); ps.setInt(4, y);
                                ps.setInt(5, w); ps.setInt(6, h);
                                ps.setString(7, color);
                                ps.setInt(8, id);
                                ps.setInt(9, restaurantId);
                                ps.executeUpdate();
                            }
                        }
                    } else {
                        String ins = """
                                INSERT INTO [restaurant_areas]
                                    ([restaurant_id], [area_name], [privacy_level], [description], [pos_x], [pos_y], [width], [height], [color_theme])
                                VALUES (?, ?, ?, N'Tạo từ sơ đồ không gian 2D SVG', ?, ?, ?, ?, ?)
                                """;
                        try (PreparedStatement ps = conn.prepareStatement(ins, Statement.RETURN_GENERATED_KEYS)) {
                            ps.setInt(1, restaurantId);
                            ps.setNString(2, name);
                            ps.setNString(3, privacy);
                            ps.setInt(4, x); ps.setInt(5, y);
                            ps.setInt(6, w); ps.setInt(7, h);
                            ps.setString(8, color);
                            ps.executeUpdate();
                            try (ResultSet keys = ps.getGeneratedKeys()) {
                                realId = keys.next() ? keys.getInt(1) : 0;
                            }
                        }
                    }
                    if (realId > 0) {
                        keptAreaIds.add(realId);
                        try (PreparedStatement ps = conn.prepareStatement(
                                "UPDATE [restaurant_areas] SET [floor_number] = ?, [floor_name] = ? WHERE [area_id] = ?")) {
                            ps.setInt(1, floor);
                            setNullableNString(ps, 2, floorLabel);
                            ps.setInt(3, realId);
                            ps.executeUpdate();
                        }
                        areaRects.add(new int[]{realId, x, y, w, h, floor});
                        if (firstValidAreaId == 0) firstValidAreaId = realId;
                    }
                }
            }

            // Guarantee at least 1 default area exists for FK integrity when placing tables
            if (firstValidAreaId == 0) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT TOP 1 [area_id] FROM [restaurant_areas] WHERE [restaurant_id] = ? ORDER BY [area_id] ASC")) {
                    ps.setInt(1, restaurantId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) firstValidAreaId = rs.getInt(1);
                    }
                }
                if (firstValidAreaId == 0) {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "INSERT INTO [restaurant_areas] ([restaurant_id], [area_name], [privacy_level], [pos_x], [pos_y], [width], [height], [color_theme]) VALUES (?, N'Không gian chính', N'STANDARD', 50, 50, 1080, 580, '#FCE4EC')",
                            Statement.RETURN_GENERATED_KEYS)) {
                        ps.setInt(1, restaurantId);
                        ps.executeUpdate();
                        try (ResultSet keys = ps.getGeneratedKeys()) {
                            if (keys.next()) {
                                firstValidAreaId = keys.getInt(1);
                                keptAreaIds.add(firstValidAreaId);
                            }
                        }
                    }
                }
            }

            // 3. Replace architectural walls / doors / windows / stages
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [floor_plan_walls] WHERE [restaurant_id] = ?")) {
                ps.setInt(1, restaurantId);
                ps.executeUpdate();
            }
            int wallCount = 0;
            if (wallsData != null && !wallsData.isEmpty()) {
                String insWall = """
                        INSERT INTO [floor_plan_walls]
                            ([restaurant_id], [wall_type], [label], [pos_x], [pos_y], [width], [height], [rotation], [color], [floor_number])
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """;
                try (PreparedStatement ps = conn.prepareStatement(insWall)) {
                    for (Map<String, Object> w : wallsData) {
                        ps.setInt(1, restaurantId);
                        ps.setString(2, toStr(w.get("wallType"), "SOLID_WALL"));
                        setNullableNString(ps, 3, toStr(w.get("label"), "Tường"));
                        ps.setInt(4, clamp(toInt(w.get("x"), 100), 0, 1190));
                        ps.setInt(5, clamp(toInt(w.get("y"), 100), 0, 690));
                        ps.setInt(6, clamp(toInt(w.get("w"), 160), 8, 1180));
                        ps.setInt(7, clamp(toInt(w.get("h"), 12), 8, 680));
                        ps.setInt(8, toInt(w.get("r"), 0));
                        ps.setString(9, toStr(w.get("color"), "#7B1E3B"));
                        ps.setInt(10, clamp(toInt(w.get("floor"), 1), 1, 20));
                        ps.addBatch();
                        wallCount++;
                    }
                    ps.executeBatch();
                }
            }

            // 4. Reconcile tables (insert new, update existing, delete removed without bookings)
            Map<Integer, Integer> existingTableArea = new HashMap<>();
            String findTblSql = """
                    SELECT t.[table_id], t.[area_id]
                    FROM [tables] t
                    INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                    WHERE ra.[restaurant_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(findTblSql)) {
                ps.setInt(1, restaurantId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) existingTableArea.put(rs.getInt("table_id"), rs.getInt("area_id"));
                }
            }

            Set<Integer> keptTableIds = new HashSet<>();
            int tableCount = 0;
            if (tablesData != null) {
                for (Map<String, Object> t : tablesData) {
                    int id = toInt(t.get("id"), 0);
                    String tableNum = toStr(t.get("label"), "B" + (tableCount + 1)).toUpperCase();
                    int x = clamp(toInt(t.get("x"), 140), 0, 1160);
                    int y = clamp(toInt(t.get("y"), 140), 0, 660);
                    int w = clamp(toInt(t.get("w"), 72), 36, 260);
                    int h = clamp(toInt(t.get("h"), 72), 36, 260);
                    int rot = toInt(t.get("r"), 0);
                    String shape = toStr(t.get("shape"), "ROUND");
                    int cap = clamp(toInt(t.get("capacity"), 2), 1, 20);
                    BigDecimal surcharge = toBigDecimal(t.get("surcharge"), BigDecimal.ZERO);
                    String status = toStr(t.get("status"), "AVAILABLE");
                    String viewDesc = toStr(t.get("viewDesc"), null);

                    int tableFloor = clamp(toInt(t.get("floor"), 1), 1, 20);

                    // Detect containing area (cung tang) from center point (cx, cy)
                    int cx = x + w / 2;
                    int cy = y + h / 2;
                    int resolvedAreaId = 0;
                    int firstAreaOnFloor = 0;
                    for (int i = areaRects.size() - 1; i >= 0; i--) {
                        int[] ar = areaRects.get(i);
                        if (ar[5] != tableFloor) continue;
                        firstAreaOnFloor = ar[0];
                        if (cx >= ar[1] && cx <= ar[1] + ar[3] && cy >= ar[2] && cy <= ar[2] + ar[4]) {
                            resolvedAreaId = ar[0];
                            break;
                        }
                    }
                    if (resolvedAreaId == 0 && firstAreaOnFloor > 0) {
                        resolvedAreaId = firstAreaOnFloor;
                    }
                    if (resolvedAreaId == 0) {
                        Integer prevArea = existingTableArea.get(id);
                        resolvedAreaId = (prevArea != null && keptAreaIds.contains(prevArea)) ? prevArea : firstValidAreaId;
                    }

                    if (id > 0 && existingTableArea.containsKey(id)) {
                        keptTableIds.add(id);
                        if (!isTableLockedInTx(conn, id)) {
                            String upd = """
                                    UPDATE [tables]
                                    SET [area_id] = ?, [table_number] = ?, [capacity] = ?, [surcharge] = ?,
                                        [status] = ?, [pos_x] = ?, [pos_y] = ?, [width] = ?, [height] = ?,
                                        [rotation] = ?, [shape_type] = ?, [view_description] = ?
                                    WHERE [table_id] = ?
                                    """;
                            try (PreparedStatement ps = conn.prepareStatement(upd)) {
                                ps.setInt(1, resolvedAreaId);
                                ps.setString(2, tableNum);
                                ps.setInt(3, cap);
                                ps.setBigDecimal(4, surcharge);
                                ps.setNString(5, status);
                                ps.setInt(6, x); ps.setInt(7, y);
                                ps.setInt(8, w); ps.setInt(9, h);
                                ps.setInt(10, rot);
                                ps.setString(11, shape);
                                setNullableNString(ps, 12, viewDesc);
                                ps.setInt(13, id);
                                ps.executeUpdate();
                            }
                        }
                        tableCount++;
                    } else {
                        String ins = """
                                INSERT INTO [tables]
                                    ([area_id], [table_number], [capacity], [is_window_side], [has_city_view],
                                     [has_curtain_divider], [is_quiet_zone], [surcharge], [status],
                                     [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description])
                                VALUES (?, ?, ?, 0, 0, 0, 1, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                                """;
                        try (PreparedStatement ps = conn.prepareStatement(ins, Statement.RETURN_GENERATED_KEYS)) {
                            ps.setInt(1, resolvedAreaId);
                            ps.setString(2, tableNum);
                            ps.setInt(3, cap);
                            ps.setBigDecimal(4, surcharge);
                            ps.setNString(5, status);
                            ps.setInt(6, x); ps.setInt(7, y);
                            ps.setInt(8, w); ps.setInt(9, h);
                            ps.setInt(10, rot);
                            ps.setString(11, shape);
                            setNullableNString(ps, 12, viewDesc);
                            ps.executeUpdate();
                            try (ResultSet keys = ps.getGeneratedKeys()) {
                                if (keys.next()) keptTableIds.add(keys.getInt(1));
                            }
                        }
                        tableCount++;
                    }
                }
            }

            // Safely delete removed tables that have zero booking history
            for (Integer oldTableId : existingTableArea.keySet()) {
                if (!keptTableIds.contains(oldTableId) && !hasAnyBookingForTableInTx(conn, oldTableId)) {
                    try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [tables] WHERE [table_id] = ?")) {
                        ps.setInt(1, oldTableId);
                        ps.executeUpdate();
                    }
                }
            }

            // Safely delete removed areas that have no remaining tables
            for (Integer oldAreaId : existingAreaIds) {
                if (!keptAreaIds.contains(oldAreaId) && oldAreaId != firstValidAreaId) {
                    boolean hasRemainingTables;
                    try (PreparedStatement ps = conn.prepareStatement("SELECT TOP 1 1 FROM [tables] WHERE [area_id] = ?")) {
                        ps.setInt(1, oldAreaId);
                        try (ResultSet rs = ps.executeQuery()) { hasRemainingTables = rs.next(); }
                    }
                    if (!hasRemainingTables) {
                        try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [restaurant_areas] WHERE [area_id] = ?")) {
                            ps.setInt(1, oldAreaId);
                            ps.executeUpdate();
                        }
                    }
                }
            }

            logStaffAudit(conn, actorStaffId, "SAVE_SVG_FLOORPLAN", "restaurants", restaurantId,
                    "Lưu sơ đồ không gian 2D SVG nhà hàng #" + restaurantId
                            + " (" + keptAreaIds.size() + " khu vực, " + wallCount + " tường/cửa, " + tableCount + " bàn)");

            Map<String, Integer> stats = new LinkedHashMap<>();
            stats.put("areas", keptAreaIds.size());
            stats.put("walls", wallCount);
            stats.put("tables", tableCount);
            return stats;
        });
    }

    // ---------- Tables & Live Floor Map ----------

    public List<DiningTable> findTablesByRestaurantWithAvailability(int restaurantId,
                                                                    LocalDate bookingDate,
                                                                    Integer slotId,
                                                                    Integer areaIdFilter,
                                                                    Boolean windowSideOnly,
                                                                    Boolean cityViewOnly,
                                                                    Boolean curtainOnly,
                                                                    Boolean quietOnly) throws SQLException {
        return findTablesByRestaurantWithAvailability(restaurantId, bookingDate, slotId, areaIdFilter,
                windowSideOnly, cityViewOnly, curtainOnly, quietOnly, null, null);
    }

    /**
     * Ban + trang thai theo GIO THAT: ban "Da dat" khi co don con hieu luc (cho / da xac nhan / dang ngoi)
     * chong lan khoang [winStart, winEnd). Khong truyen khoang gio -> dung ca gio cua ca {@code slotId}.
     * Don da hoan tat / da huy khong giu ban nua (truoc day dau BOOKED cu cua ca van khoa ban ca ngay).
     */
    public List<DiningTable> findTablesByRestaurantWithAvailability(int restaurantId,
                                                                    LocalDate bookingDate,
                                                                    Integer slotId,
                                                                    Integer areaIdFilter,
                                                                    Boolean windowSideOnly,
                                                                    Boolean cityViewOnly,
                                                                    Boolean curtainOnly,
                                                                    Boolean quietOnly,
                                                                    LocalTime winStart,
                                                                    LocalTime winEnd) throws SQLException {
        ensureSvgSchemaReady();
        if (winStart == null && slotId != null) {
            try (Connection c = DBContext.getConnection()) {
                LocalTime[] w = BookingDAO.slotWindow(c, slotId);
                if (w != null) { winStart = w[0]; winEnd = w[1]; }
            }
        }
        int[] win = winStart != null ? BookingDAO.windowMinutes(winStart, winEnd) : null;
        LocalDate day = bookingDate != null ? bookingDate : LocalDate.now();
        StringBuilder sql = new StringBuilder("""
                SELECT t.*, ra.[restaurant_id], ra.[area_name], ra.[privacy_level],
                       ra.[floor_number] AS area_floor_number, ra.[floor_name] AS area_floor_name,
                       (SELECT TOP 1 tp.[photo_url] FROM [table_photos] tp
                        WHERE tp.[table_id] = t.[table_id] ORDER BY tp.[photo_id] ASC) AS primary_photo_url,
                       CASE
                           WHEN t.[status] <> 'AVAILABLE' THEN 'BLOCKED'
                           WHEN tas.[status] = 'BLOCKED' THEN 'BLOCKED'
                           WHEN_BOOKED
                           WHEN tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE() THEN 'HOLD_TEMPORARY'
                           ELSE 'AVAILABLE'
                       END AS current_slot_status,
                       CASE
                           WHEN tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE() THEN tas.[hold_expires_at]
                           ELSE NULL
                       END AS active_hold_expires_at,
                       CASE WHEN EXISTS (
                           SELECT 1 FROM [bookings] b
                           WHERE b.[table_id] = t.[table_id]
                             AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                             AND b.[booking_date] >= CAST(GETDATE() AS DATE)
                       ) THEN 1 ELSE 0 END AS is_locked
                FROM [tables] t
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                LEFT JOIN [table_availability_slots] tas
                       ON t.[table_id] = tas.[table_id]
                      AND tas.[booking_date] = ?
                      AND tas.[slot_id] = ?
                WHERE ra.[restaurant_id] = ?
                """);

        List<Object> params = new ArrayList<>();
        int marker = sql.indexOf("WHEN_BOOKED");
        if (win != null) {
            sql.replace(marker, marker + "WHEN_BOOKED".length(),
                    "WHEN " + BookingDAO.activeOverlapSql("t.[table_id]") + " THEN 'BOOKED'");
            params.add(Date.valueOf(day));
            params.add(win[1]);
            params.add(win[0]);
        } else {
            sql.replace(marker, marker + "WHEN_BOOKED".length(), "");
        }
        params.add(Date.valueOf(day));
        params.add(slotId != null ? slotId : -1);
        params.add(restaurantId);

        if (areaIdFilter != null && areaIdFilter > 0) {
            sql.append(" AND t.[area_id] = ? ");
            params.add(areaIdFilter);
        }
        if (Boolean.TRUE.equals(windowSideOnly)) {
            sql.append(" AND t.[is_window_side] = 1 ");
        }
        if (Boolean.TRUE.equals(cityViewOnly)) {
            sql.append(" AND t.[has_city_view] = 1 ");
        }
        if (Boolean.TRUE.equals(curtainOnly)) {
            sql.append(" AND t.[has_curtain_divider] = 1 ");
        }
        if (Boolean.TRUE.equals(quietOnly)) {
            sql.append(" AND t.[is_quiet_zone] = 1 ");
        }
        sql.append(" ORDER BY ra.[area_id] ASC, t.[table_number] ASC");

        List<DiningTable> tables = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Date d) ps.setDate(i + 1, d);
                else ps.setInt(i + 1, (Integer) p);
            }
            try (ResultSet rs = ps.executeQuery()) {
                Set<String> cols = extractColumnNames(rs);
                int idx = 0;
                while (rs.next()) {
                    DiningTable t = mapTable(rs, cols);
                    // Auto-stagger unpositioned tables cleanly inside the SVG canvas
                    if (idx > 0 && t.getPosX() == 140 && t.getPosY() == 140) {
                        t.setPosX(140 + (idx % 6) * 140);
                        t.setPosY(140 + (idx / 6) * 130);
                    }
                    tables.add(t);
                    idx++;
                }
            }
            attachPhotos(conn, tables);
        }
        return tables;
    }

    /** Nha hang (cua khu vuc areaId) da co ban mang so nay chua (bo qua chinh ban excludeTableId). */
    public boolean tableNumberTaken(int areaId, String tableNumber, int excludeTableId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT TOP 1 1 FROM [tables] t
                     INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                     WHERE ra.[restaurant_id] = (SELECT [restaurant_id] FROM [restaurant_areas] WHERE [area_id] = ?)
                       AND UPPER(LTRIM(RTRIM(t.[table_number]))) = ? AND t.[table_id] <> ?
                     """)) {
            ps.setInt(1, areaId);
            ps.setString(2, tableNumber);
            ps.setInt(3, excludeTableId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    /** {min, max} suc chua cac ban dang dung (AVAILABLE) cua nha hang; null neu chua co ban nao. */
    public int[] findCapacityRange(int restaurantId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT MIN(t.[capacity]) AS mn, MAX(t.[capacity]) AS mx
                     FROM [tables] t INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                     WHERE ra.[restaurant_id] = ? AND t.[status] = 'AVAILABLE' AND t.[capacity] > 0
                     """)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int mn = rs.getInt("mn");
                    if (!rs.wasNull()) return new int[]{mn, rs.getInt("mx")};
                }
            }
        }
        return null;
    }

    public DiningTable findTableById(int tableId) throws SQLException {
        ensureSvgSchemaReady();
        String sql = """
                SELECT t.*, ra.[restaurant_id], ra.[area_name], ra.[privacy_level],
                       ra.[floor_number] AS area_floor_number, ra.[floor_name] AS area_floor_name,
                       (SELECT TOP 1 tp.[photo_url] FROM [table_photos] tp
                        WHERE tp.[table_id] = t.[table_id] ORDER BY tp.[photo_id] ASC) AS primary_photo_url,
                       t.[status] AS current_slot_status,
                       NULL AS active_hold_expires_at,
                       0 AS is_locked
                FROM [tables] t
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                WHERE t.[table_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                Set<String> cols = extractColumnNames(rs);
                if (rs.next()) {
                    DiningTable t = mapTable(rs, cols);
                    attachPhotos(conn, List.of(t));
                    return t;
                }
            }
        }
        return null;
    }

    public int countAvailableTables(int restaurantId, LocalDate bookingDate, int slotId) throws SQLException {
        // Cung cach tinh voi so do ban (theo gio that cua cac don con hieu luc)
        return (int) findTablesByRestaurantWithAvailability(restaurantId, bookingDate, slotId, null, null, null, null, null)
                .stream().filter(t -> "AVAILABLE".equalsIgnoreCase(t.getCurrentSlotStatus())).count();
    }

    public int createTable(DiningTable table, String initialPhotoUrl, int actorStaffId) throws SQLException {
        ensureSvgSchemaReady();
        return DBContext.executeInTransaction(conn -> {
            String sql = """
                    INSERT INTO [tables]
                        ([area_id], [table_number], [capacity], [is_window_side], [has_city_view],
                         [has_curtain_divider], [is_quiet_zone], [surcharge], [status],
                         [pos_x], [pos_y], [width], [height], [rotation], [shape_type], [view_description])
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """;
            int newTableId;
            try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setInt(1, table.getAreaId());
                ps.setString(2, table.getTableNumber());
                ps.setInt(3, table.getCapacity());
                ps.setBoolean(4, table.isWindowSide());
                ps.setBoolean(5, table.isHasCityView());
                ps.setBoolean(6, table.isHasCurtainDivider());
                ps.setBoolean(7, table.isQuietZone());
                ps.setBigDecimal(8, table.getSurcharge());
                ps.setNString(9, table.getStatus());
                ps.setInt(10, table.getPosX() > 0 ? table.getPosX() : 140);
                ps.setInt(11, table.getPosY() > 0 ? table.getPosY() : 140);
                ps.setInt(12, table.getWidth() > 0 ? table.getWidth() : 72);
                ps.setInt(13, table.getHeight() > 0 ? table.getHeight() : 72);
                ps.setInt(14, table.getRotation());
                ps.setString(15, table.getShapeType() != null && !table.getShapeType().isBlank() ? table.getShapeType() : "ROUND");
                setNullableNString(ps, 16, table.getViewDescription());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed creating table.");
                    newTableId = keys.getInt(1);
                }
            }

            if (initialPhotoUrl != null && !initialPhotoUrl.isBlank()) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [table_photos] ([table_id], [photo_url]) VALUES (?, ?)")) {
                    ps.setInt(1, newTableId);
                    ps.setNString(2, initialPhotoUrl);
                    ps.executeUpdate();
                }
            }

            logStaffAudit(conn, actorStaffId, "CREATE", "tables", newTableId,
                    "Thêm bàn " + table.getTableNumber() + " vào khu vực #" + table.getAreaId());
            return newTableId;
        });
    }

    public void updateTable(DiningTable table, int actorStaffId) throws SQLException {
        ensureSvgSchemaReady();
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    UPDATE [tables]
                    SET [area_id] = ?, [table_number] = ?, [capacity] = ?, [is_window_side] = ?,
                        [has_city_view] = ?, [has_curtain_divider] = ?, [is_quiet_zone] = ?,
                        [surcharge] = ?, [status] = ?, [shape_type] = ?, [view_description] = ?
                    WHERE [table_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, table.getAreaId());
                ps.setString(2, table.getTableNumber());
                ps.setInt(3, table.getCapacity());
                ps.setBoolean(4, table.isWindowSide());
                ps.setBoolean(5, table.isHasCityView());
                ps.setBoolean(6, table.isHasCurtainDivider());
                ps.setBoolean(7, table.isQuietZone());
                ps.setBigDecimal(8, table.getSurcharge());
                ps.setNString(9, table.getStatus());
                ps.setString(10, table.getShapeType() != null && !table.getShapeType().isBlank() ? table.getShapeType() : "ROUND");
                setNullableNString(ps, 11, table.getViewDescription());
                ps.setInt(12, table.getTableId());
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "tables", table.getTableId(),
                    "Cập nhật thông tin bàn " + table.getTableNumber() + " (#" + table.getTableId() + ")");
        });
    }

    /** Nhan vien bam "Don ban xong som": bo trang thai Dang don cua ban. */
    public void clearTableCleaning(int tableId, int actorStaffId) throws SQLException {
        ensureSvgSchemaReady();
        DBContext.executeInTransactionVoid(conn -> {
            String number;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [table_number] FROM [tables] WITH (UPDLOCK) WHERE [table_id] = ?")) {
                ps.setInt(1, tableId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy bàn #" + tableId + ".");
                    number = rs.getString("table_number");
                }
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [tables] SET [cleaning_until] = NULL WHERE [table_id] = ?")) {
                ps.setInt(1, tableId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "FINISH_CLEANING", "tables", tableId,
                    "Xác nhận dọn xong bàn " + number);
        });
    }

    public boolean deleteTable(int tableId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            if (hasAnyBookingForTableInTx(conn, tableId)) return false;
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [tables] WHERE [table_id] = ?")) {
                ps.setInt(1, tableId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "tables", tableId, "Xóa bàn #" + tableId);
            return true;
        });
    }

    public void addTablePhoto(int tableId, String photoUrl, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [table_photos] ([table_id], [photo_url]) VALUES (?, ?)")) {
                ps.setInt(1, tableId);
                ps.setNString(2, photoUrl);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "table_photos", tableId,
                    "Thêm ảnh thực tế cho bàn #" + tableId);
        });
    }

    public void deleteTablePhoto(int photoId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [table_photos] WHERE [photo_id] = ?")) {
                ps.setInt(1, photoId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "table_photos", photoId, "Xóa ảnh bàn #" + photoId);
        });
    }

    /** Doi duong dan anh, giu nguyen photo_id (thu tu anh, anh chinh khong doi). */
    public boolean replaceTablePhoto(int photoId, String photoUrl, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            int n;
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [table_photos] SET [photo_url] = ? WHERE [photo_id] = ?")) {
                ps.setNString(1, photoUrl);
                ps.setInt(2, photoId);
                n = ps.executeUpdate();
            }
            if (n > 0) {
                logStaffAudit(conn, actorStaffId, "UPDATE", "table_photos", photoId, "Đổi ảnh bàn #" + photoId);
            }
            return n > 0;
        });
    }

    /** Anh chinh = anh co photo_id nho nhat cua ban: doi cho duong dan anh nay voi anh chinh hien tai. */
    public boolean makePrimaryTablePhoto(int photoId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            Integer tableId = null;
            String url = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [table_id], [photo_url] FROM [table_photos] WITH (UPDLOCK) WHERE [photo_id] = ?")) {
                ps.setInt(1, photoId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) { tableId = rs.getInt(1); url = rs.getNString(2); }
                }
            }
            if (tableId == null) return false;
            Integer firstId = null;
            String firstUrl = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 [photo_id], [photo_url] FROM [table_photos] WITH (UPDLOCK) WHERE [table_id] = ? ORDER BY [photo_id] ASC")) {
                ps.setInt(1, tableId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) { firstId = rs.getInt(1); firstUrl = rs.getNString(2); }
                }
            }
            if (firstId == null || firstId == photoId) return true;
            try (PreparedStatement ps = conn.prepareStatement("UPDATE [table_photos] SET [photo_url] = ? WHERE [photo_id] = ?")) {
                ps.setNString(1, url);
                ps.setInt(2, firstId);
                ps.executeUpdate();
                ps.setNString(1, firstUrl);
                ps.setInt(2, photoId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "table_photos", photoId,
                    "Đặt ảnh #" + photoId + " làm ảnh chính của bàn #" + tableId);
            return true;
        });
    }

    // ---------- Internal Helpers ----------

    private boolean isTableLockedInTx(Connection conn, int tableId) throws SQLException {
        String sql = """
                SELECT TOP 1 1 FROM [bookings]
                WHERE [table_id] = ?
                  AND [booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                  AND [booking_date] >= CAST(GETDATE() AS DATE)
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next(); }
        }
    }

    private boolean isAreaLockedInTx(Connection conn, int areaId) throws SQLException {
        String sql = """
                SELECT TOP 1 1 FROM [bookings] b
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                WHERE t.[area_id] = ?
                  AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                  AND b.[booking_date] >= CAST(GETDATE() AS DATE)
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, areaId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next(); }
        }
    }

    private boolean hasAnyBookingForTableInTx(Connection conn, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT TOP 1 1 FROM [bookings] WHERE [table_id] = ?")) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next(); }
        }
    }

    private void attachPhotos(Connection conn, List<DiningTable> tables) throws SQLException {
        if (tables == null || tables.isEmpty()) return;
        Map<Integer, DiningTable> byId = new LinkedHashMap<>();
        StringBuilder inClause = new StringBuilder();
        for (int i = 0; i < tables.size(); i++) {
            DiningTable t = tables.get(i);
            byId.put(t.getTableId(), t);
            if (i > 0) inClause.append(",");
            inClause.append("?");
        }
        String sql = "SELECT [photo_id], [table_id], [photo_url] FROM [table_photos] WHERE [table_id] IN ("
                + inClause + ") ORDER BY [photo_id] ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int idx = 1;
            for (Integer id : byId.keySet()) {
                ps.setInt(idx++, id);
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    TablePhoto photo = new TablePhoto();
                    photo.setPhotoId(rs.getInt("photo_id"));
                    photo.setTableId(rs.getInt("table_id"));
                    photo.setPhotoUrl(rs.getNString("photo_url"));
                    DiningTable owner = byId.get(photo.getTableId());
                    if (owner != null) owner.getPhotos().add(photo);
                }
            }
        }
    }

    private static Set<String> extractColumnNames(ResultSet rs) throws SQLException {
        ResultSetMetaData md = rs.getMetaData();
        Set<String> cols = new HashSet<>();
        for (int i = 1; i <= md.getColumnCount(); i++) {
            cols.add(md.getColumnLabel(i).toLowerCase());
        }
        return cols;
    }

    private static RestaurantArea mapArea(ResultSet rs, Set<String> cols) throws SQLException {
        RestaurantArea a = new RestaurantArea();
        a.setAreaId(rs.getInt("area_id"));
        a.setRestaurantId(rs.getInt("restaurant_id"));
        a.setAreaName(rs.getNString("area_name"));
        a.setPrivacyLevel(rs.getNString("privacy_level"));
        a.setDescription(rs.getNString("description"));
        a.setRestaurantName(rs.getNString("restaurant_name"));
        a.setTableCount(rs.getInt("table_count"));
        if (cols.contains("pos_x")) a.setPosX(rs.getInt("pos_x"));
        if (cols.contains("pos_y")) a.setPosY(rs.getInt("pos_y"));
        if (cols.contains("width")) a.setWidth(rs.getInt("width"));
        if (cols.contains("height")) a.setHeight(rs.getInt("height"));
        if (cols.contains("color_theme")) {
            String c = rs.getString("color_theme");
            if (c != null && !c.isBlank()) a.setColorTheme(c);
        }
        if (cols.contains("is_locked")) a.setLockedByBooking(rs.getInt("is_locked") == 1);
        if (cols.contains("floor_number")) a.setFloorNumber(rs.getInt("floor_number"));
        if (cols.contains("floor_name")) a.setFloorName(rs.getNString("floor_name"));
        if (cols.contains("cover_image_url")) a.setCoverImageUrl(rs.getNString("cover_image_url"));
        return a;
    }

    private static DiningTable mapTable(ResultSet rs, Set<String> cols) throws SQLException {
        DiningTable t = new DiningTable();
        t.setTableId(rs.getInt("table_id"));
        t.setAreaId(rs.getInt("area_id"));
        t.setTableNumber(rs.getString("table_number"));
        t.setCapacity(rs.getInt("capacity"));
        t.setWindowSide(rs.getBoolean("is_window_side"));
        t.setHasCityView(rs.getBoolean("has_city_view"));
        t.setHasCurtainDivider(rs.getBoolean("has_curtain_divider"));
        t.setQuietZone(rs.getBoolean("is_quiet_zone"));
        t.setSurcharge(getBigDecimalOrZero(rs, "surcharge"));
        t.setStatus(rs.getNString("status"));
        t.setRestaurantId(rs.getInt("restaurant_id"));
        t.setAreaName(rs.getNString("area_name"));
        t.setPrivacyLevel(rs.getNString("privacy_level"));
        t.setPrimaryPhotoUrl(rs.getNString("primary_photo_url"));
        t.setCurrentSlotStatus(rs.getString("current_slot_status"));
        t.setHoldExpiresAt(getLocalDateTime(rs, "active_hold_expires_at"));
        if (cols.contains("pos_x")) t.setPosX(rs.getInt("pos_x"));
        if (cols.contains("pos_y")) t.setPosY(rs.getInt("pos_y"));
        if (cols.contains("width")) t.setWidth(rs.getInt("width"));
        if (cols.contains("height")) t.setHeight(rs.getInt("height"));
        if (cols.contains("rotation")) t.setRotation(rs.getInt("rotation"));
        if (cols.contains("shape_type")) {
            String sh = rs.getString("shape_type");
            if (sh != null && !sh.isBlank()) t.setShapeType(sh);
        }
        if (cols.contains("view_description")) t.setViewDescription(rs.getNString("view_description"));
        if (cols.contains("is_locked")) t.setLockedByBooking(rs.getInt("is_locked") == 1);
        if (cols.contains("area_floor_number")) t.setFloorNumber(rs.getInt("area_floor_number"));
        if (cols.contains("area_floor_name")) t.setFloorName(rs.getNString("area_floor_name"));
        if (cols.contains("cleaning_until")) t.setCleaningUntil(getLocalDateTime(rs, "cleaning_until"));
        return t;
    }

    private static int toInt(Object v, int def) {
        if (v instanceof Number n) return n.intValue();
        if (v == null) return def;
        try { return (int) Math.round(Double.parseDouble(String.valueOf(v).trim())); } catch (Exception e) { return def; }
    }

    private static BigDecimal toBigDecimal(Object v, BigDecimal def) {
        if (v instanceof BigDecimal b) return b;
        if (v instanceof Number n) return BigDecimal.valueOf(n.doubleValue());
        if (v == null) return def;
        try { return new BigDecimal(String.valueOf(v).trim()); } catch (Exception e) { return def; }
    }

    private static String toStr(Object v, String def) {
        if (v == null) return def;
        String s = String.valueOf(v).trim();
        return s.isEmpty() ? def : s;
    }

    private static int clamp(int val, int min, int max) {
        return Math.max(min, Math.min(max, val));
    }
}
