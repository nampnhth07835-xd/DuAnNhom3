package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.constant.BookingStatus;
import com.romanticdining.entity.CoupleCombo;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Van hanh ban tai nha hang:
 *  - So do trang thai ban theo ngay / gio (ban trong, da dat, khach dang ngoi, cho coc).
 *  - Gop ban: them ban trong vao don, hoac gop ca don khac (ban + mon + dich vu + thanh toan) vao don nay.
 *  - Tach ban: chuyen mot phan mon goi them sang ban khac thanh don / hoa don rieng.
 * Moi thao tac chay trong 1 transaction va tinh lai hoa don cua cac don lien quan.
 */
public class TableOpsDAO extends BaseDAO {

    private static final List<String> SERVING = List.of(BookingStatus.CONFIRMED, BookingStatus.ARRIVED);
    private final BookingDAO bookingDAO = new BookingDAO();

    // ------------------------------------------------------------------ So do trang thai ban

    /** Moi dong = 1 ban dang duoc 1 don (khac CANCELLED) su dung trong ngay (ban chinh + ban gop). */
    public List<Map<String, Object>> findDayOccupancy(int restaurantId, LocalDate date) throws SQLException {
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booker_name], b.[booker_phone], b.[guest_count],
                       b.[booking_status], b.[booking_channel], b.[payment_deadline],
                       COALESCE(b.[start_time], ts.[start_time]) AS st,
                       COALESCE(b.[end_time], ts.[end_time]) AS et,
                       ISNULL(bs.[total_amount], 0) AS total_amount,
                       ISNULL(bs.[remaining_amount], 0) AS remaining_amount,
                       COALESCE(b.[actual_checkin_at], b.[checked_in_at]) AS checked_in_at,
                       b.[checked_out_at],
                       pb.[booking_code] AS link_parent_code,
                       (SELECT COUNT(*) FROM [bookings] cb WHERE cb.[split_from_booking_id] = b.[booking_id] AND cb.[booking_status] <> 'CANCELLED') AS link_children,
                       x.[table_id] AS occ_table_id, x.[is_extra],
                       CASE WHEN HAS_DECOR THEN 1 ELSE 0 END AS has_decor
                FROM [bookings] b
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                LEFT JOIN [bookings] pb ON pb.[booking_id] = b.[split_from_booking_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                CROSS APPLY (
                    SELECT b.[table_id] AS table_id, 0 AS is_extra
                    UNION ALL
                    SELECT e.[table_id], 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = b.[booking_id]
                ) x
                WHERE b.[restaurant_id] = ? AND b.[booking_date] = ? AND b.[booking_status] <> 'CANCELLED'
                ORDER BY st ASC, b.[booking_id] ASC
                """.replace("HAS_DECOR", String.format(BookingDAO.HAS_DECOR_SQL, "b.[booking_id]"));
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            ps.setDate(2, Date.valueOf(date));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("bookerPhone", rs.getString("booker_phone"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    m.put("status", rs.getNString("booking_status"));
                    m.put("channel", rs.getString("booking_channel"));
                    m.put("awaitingDeposit", rs.getTimestamp("payment_deadline") != null
                            && BookingStatus.PENDING.equalsIgnoreCase(rs.getNString("booking_status")));
                    m.put("start", getLocalTime(rs, "st"));
                    m.put("end", getLocalTime(rs, "et"));
                    m.put("total", getBigDecimalOrZero(rs, "total_amount"));
                    m.put("remaining", getBigDecimalOrZero(rs, "remaining_amount"));
                    m.put("tableId", rs.getInt("occ_table_id"));
                    m.put("extra", rs.getInt("is_extra") == 1);
                    m.put("hasDecor", rs.getInt("has_decor") == 1);
                    java.sql.Timestamp ci = rs.getTimestamp("checked_in_at");
                    m.put("checkedInAt", ci != null ? ci.getTime() : null);
                    // Het gio con no tien: don van ARRIVED de thu tien nhung ban da giai phong
                    m.put("leftTable", rs.getTimestamp("checked_out_at") != null
                            && BookingStatus.ARRIVED.equalsIgnoreCase(rs.getNString("booking_status")));
                    String lp = rs.getString("link_parent_code");
                    int lc = rs.getInt("link_children");
                    m.put("linkLabel", lp != null ? "nối " + lp : (lc > 0 ? lc + " bàn nối" : null));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /** Cac ban gop them vao don (ngoai ban chinh). */
    public List<Map<String, Object>> findExtraTables(int bookingId) throws SQLException {
        String sql = """
                SELECT e.[table_id], e.[surcharge], e.[source_booking_id], t.[table_number], t.[capacity],
                       ra.[area_name], ra.[floor_number], ra.[floor_name], sb.[booking_code] AS source_code
                FROM [booking_extra_tables] e
                INNER JOIN [tables] t ON e.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                LEFT JOIN [bookings] sb ON e.[source_booking_id] = sb.[booking_id]
                WHERE e.[booking_id] = ?
                ORDER BY e.[id] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("tableId", rs.getInt("table_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("capacity", rs.getInt("capacity"));
                    m.put("areaName", rs.getNString("area_name"));
                    int floor = rs.getInt("floor_number");
                    String floorName = rs.getNString("floor_name");
                    m.put("floorName", floorName != null && !floorName.isBlank() ? floorName : "Tầng " + Math.max(1, floor));
                    m.put("surcharge", getBigDecimalOrZero(rs, "surcharge"));
                    m.put("sourceCode", rs.getString("source_code"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /** Don khac cung ngay co the gop vao don nay. */
    public List<Map<String, Object>> findMergeCandidates(int bookingId) throws SQLException {
        String sql = """
                SELECT o.[booking_id], o.[booking_code], o.[booker_name], o.[guest_count], o.[booking_status],
                       t.[table_number], ISNULL(bs.[total_amount], 0) AS total_amount,
                       ra.[floor_number], ra.[floor_name],
                       CASE WHEN ra.[floor_number] = (SELECT ra2.[floor_number] FROM [tables] t2
                                                      INNER JOIN [restaurant_areas] ra2 ON ra2.[area_id] = t2.[area_id]
                                                      WHERE t2.[table_id] = b.[table_id]) THEN 1 ELSE 0 END AS same_floor
                FROM [bookings] b
                INNER JOIN [bookings] o ON o.[restaurant_id] = b.[restaurant_id] AND o.[booking_date] = b.[booking_date]
                INNER JOIN [tables] t ON o.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = o.[booking_id]
                WHERE b.[booking_id] = ? AND o.[booking_id] <> b.[booking_id]
                  AND o.[slot_id] = b.[slot_id]
                  AND o.[booking_status] IN ('CONFIRMED', 'ARRIVED')
                ORDER BY same_floor DESC, t.[table_number] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    m.put("status", rs.getNString("booking_status"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("total", getBigDecimalOrZero(rs, "total_amount"));
                    m.put("sameFloor", rs.getInt("same_floor") == 1);
                    String fn = rs.getNString("floor_name");
                    m.put("floorName", fn != null && !fn.isBlank() ? fn : "Tầng " + Math.max(1, rs.getInt("floor_number")));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /** Ban con trong (chua co don nao dung) trong ca cua don -> de gop them hoac tach sang. */
    public List<Map<String, Object>> findFreeTablesForBooking(int bookingId) throws SQLException {
        // Trung gio = don khac con hieu luc tren ban chong lan khoang gio cua don nay (khong xet theo ca nua)
        String oStart = BookingDAO.B_START_MIN.replace("b.[", "o.[");   // tsb.[ -> tso.[
        String oEnd = BookingDAO.B_END_MIN.replace("b.[", "o.[");
        String bStart = BookingDAO.B_START_MIN.replace("tsb.[", "tsx.[");
        String bEnd = BookingDAO.B_END_MIN.replace("tsb.[", "tsx.[");
        String sql = """
                SELECT t.[table_id], t.[table_number], t.[capacity], t.[surcharge],
                       t.[area_id], ra.[area_name], ra.[floor_number], ra.[floor_name],
                       CASE WHEN ra.[floor_number] = (SELECT ra2.[floor_number] FROM [tables] t2
                                                      INNER JOIN [restaurant_areas] ra2 ON ra2.[area_id] = t2.[area_id]
                                                      WHERE t2.[table_id] = b.[table_id]) THEN 1 ELSE 0 END AS same_floor,
                       CASE WHEN t.[area_id] = (SELECT t2.[area_id] FROM [tables] t2
                                                WHERE t2.[table_id] = b.[table_id]) THEN 1 ELSE 0 END AS same_area
                FROM [bookings] b
                LEFT JOIN [time_slots] tsx ON tsx.[slot_id] = b.[slot_id]
                INNER JOIN [restaurant_areas] ra ON ra.[restaurant_id] = b.[restaurant_id]
                INNER JOIN [tables] t ON t.[area_id] = ra.[area_id]
                WHERE b.[booking_id] = ? AND t.[status] = 'AVAILABLE'
                  AND NOT EXISTS (
                      SELECT 1 FROM [table_availability_slots] tas
                      WHERE tas.[table_id] = t.[table_id] AND tas.[slot_id] = b.[slot_id]
                        AND tas.[booking_date] = b.[booking_date]
                        AND (tas.[status] = 'BLOCKED'
                             OR (tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE()))
                  )
                  AND NOT EXISTS (
                      SELECT 1 FROM [bookings] o
                      LEFT JOIN [time_slots] tso ON tso.[slot_id] = o.[slot_id]
                      WHERE o.[booking_date] BETWEEN DATEADD(DAY, -1, b.[booking_date]) AND DATEADD(DAY, 1, b.[booking_date])
                        AND o.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                        AND (o.[table_id] = t.[table_id]
                             OR EXISTS (SELECT 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = o.[booking_id] AND e.[table_id] = t.[table_id]))
                        AND (OSTART + DATEDIFF(DAY, b.[booking_date], o.[booking_date]) * 1440) < BEND
                        AND (OEND + DATEDIFF(DAY, b.[booking_date], o.[booking_date]) * 1440) > BSTART
                  )
                ORDER BY ra.[floor_number] ASC, t.[table_number] ASC
                """.replace("OSTART", oStart).replace("OEND", oEnd).replace("BSTART", bStart).replace("BEND", bEnd);
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("tableId", rs.getInt("table_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("capacity", rs.getInt("capacity"));
                    m.put("surcharge", getBigDecimalOrZero(rs, "surcharge"));
                    m.put("areaName", rs.getNString("area_name"));
                    int floor = rs.getInt("floor_number");
                    String floorName = rs.getNString("floor_name");
                    m.put("floorName", floorName != null && !floorName.isBlank() ? floorName : "Tầng " + Math.max(1, floor));
                    m.put("sameFloor", rs.getInt("same_floor") == 1);
                    m.put("sameArea", rs.getInt("same_area") == 1);
                    list.add(m);
                }
            }
        }
        return list;
    }

    /**
     * Ban co the check-in cho don (doi ban luc khach den): ban dang AVAILABLE, du cho cho so khach,
     * khong bi khoa / giu tam trong ca va KHONG trung gio voi don khac (tinh ca thoi gian don ban buffer_minutes).
     * Gom ca ban khach da dat (isCurrent = true) neu ban do van hop le.
     */
    public List<Map<String, Object>> findCheckinTablesForBooking(int bookingId) throws SQLException {
        int buf = BookingDAO.bufferMinutes();
        String oStart = BookingDAO.B_START_MIN.replace("b.[", "o.[");
        String oEnd = BookingDAO.B_END_MIN.replace("b.[", "o.[");
        String bStart = BookingDAO.B_START_MIN.replace("tsb.[", "tsx.[");
        String bEnd = BookingDAO.B_END_MIN.replace("tsb.[", "tsx.[");
        String sql = """
                SELECT t.[table_id], t.[table_number], t.[capacity], t.[surcharge],
                       ra.[area_name], ra.[floor_number], ra.[floor_name],
                       CASE WHEN t.[table_id] = b.[table_id] THEN 1 ELSE 0 END AS is_current
                FROM [bookings] b
                LEFT JOIN [time_slots] tsx ON tsx.[slot_id] = b.[slot_id]
                INNER JOIN [restaurant_areas] ra ON ra.[restaurant_id] = b.[restaurant_id]
                INNER JOIN [tables] t ON t.[area_id] = ra.[area_id]
                WHERE b.[booking_id] = ? AND t.[status] = 'AVAILABLE'
                  AND (t.[table_id] = b.[table_id] OR t.[capacity] >= b.[guest_count])
                  AND NOT EXISTS (
                      SELECT 1 FROM [table_availability_slots] tas
                      WHERE tas.[table_id] = t.[table_id] AND tas.[slot_id] = b.[slot_id]
                        AND tas.[booking_date] = b.[booking_date]
                        AND (tas.[status] = 'BLOCKED'
                             OR (t.[table_id] <> b.[table_id] AND tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE()))
                  )
                  AND NOT EXISTS (
                      SELECT 1 FROM [bookings] o
                      LEFT JOIN [time_slots] tso ON tso.[slot_id] = o.[slot_id]
                      WHERE o.[booking_date] BETWEEN DATEADD(DAY, -1, b.[booking_date]) AND DATEADD(DAY, 1, b.[booking_date])
                        AND o.[booking_id] <> b.[booking_id]
                        AND o.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                        AND (o.[table_id] = t.[table_id]
                             OR EXISTS (SELECT 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = o.[booking_id] AND e.[table_id] = t.[table_id]))
                        AND (OSTART + DATEDIFF(DAY, b.[booking_date], o.[booking_date]) * 1440) < BEND + BUF
                        AND (OEND + DATEDIFF(DAY, b.[booking_date], o.[booking_date]) * 1440) + BUF > BSTART
                  )
                ORDER BY is_current DESC, ra.[floor_number] ASC, t.[table_number] ASC
                """.replace("OSTART", oStart).replace("OEND", oEnd).replace("BSTART", bStart).replace("BEND", bEnd)
                .replace("BUF", String.valueOf(buf));
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("tableId", rs.getInt("table_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("capacity", rs.getInt("capacity"));
                    m.put("surcharge", getBigDecimalOrZero(rs, "surcharge"));
                    m.put("areaName", rs.getNString("area_name"));
                    int floor = rs.getInt("floor_number");
                    String floorName = rs.getNString("floor_name");
                    m.put("floorName", floorName != null && !floorName.isBlank() ? floorName : "Tầng " + Math.max(1, floor));
                    m.put("current", rs.getInt("is_current") == 1);
                    list.add(m);
                }
            }
        }
        // Trang tri lam tai ban da dat: chi giu ban do, danh dau de giao dien bao ly do
        if (new BookingDAO().hasTableDecor(bookingId)) {
            list.removeIf(m -> !Boolean.TRUE.equals(m.get("current")));
            list.forEach(m -> m.put("decorLocked", true));
        }
        return list;
    }

    // ------------------------------------------------------------------ Gop ban

    /** Gop them 1 ban trong vao don (nhom khach dong hon) - phu phi ban duoc cong vao hoa don. */
    public void addExtraTable(int bookingId, int tableId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            BookingRow b = lockBooking(conn, bookingId);
            requireServing(b, "gộp bàn");
            if (b.tableId == tableId || isExtraTable(conn, bookingId, tableId)) {
                throw new IllegalArgumentException("Bàn này đã thuộc đơn " + b.code + ".");
            }
            // Ghep ban = keo ban sat nhau -> chi ghep duoc ban CUNG TANG voi ban chinh
            if (floorOf(conn, tableId) != floorOf(conn, b.tableId)) {
                throw new IllegalArgumentException("Chỉ ghép được bàn cùng tầng với bàn chính (bàn " + tableNumber(conn, b.tableId)
                        + " · " + floorLabel(conn, b.tableId) + "). Hai nhóm khách khác tầng muốn ngồi chung thì dùng \"Gộp đơn\".");
            }
            BigDecimal surcharge = tableSurchargeInRestaurant(conn, tableId, b.restaurantId);
            bookingDAO.lockTableForBooking(conn, tableId, b.slotId, b.date, bookingId);
            insertExtraTable(conn, bookingId, tableId, surcharge, null);
            addToBill(conn, bookingId, "table_surcharge", surcharge);
            recalcBillTotals(conn, bookingId);
            String tableNo = tableNumber(conn, tableId);
            progressLog(conn, bookingId, "TABLE_MERGED", "Gộp thêm bàn " + tableNo + " vào đơn (phụ phí bàn " + vnd(surcharge) + ").");
            logStaffAudit(conn, actorStaffId, "MERGE_TABLE", "bookings", bookingId,
                    "Gộp thêm bàn " + tableNo + " vào đơn " + b.code);
        });
    }

    /** Tra lai 1 ban da gop (khach dung it ban hon) - tru phu phi ban khoi hoa don. */
    public void removeExtraTable(int bookingId, int tableId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            BookingRow b = lockBooking(conn, bookingId);
            requireServing(b, "trả bàn gộp");
            BigDecimal surcharge = deleteExtraTable(conn, bookingId, tableId);
            bookingDAO.releaseBookedSlot(conn, tableId, b.slotId, b.date);
            addToBill(conn, bookingId, "table_surcharge", surcharge.negate());
            recalcBillTotals(conn, bookingId);
            ensurePaidNotExceedTotal(conn, bookingId, "trả bàn gộp");
            String tableNo = tableNumber(conn, tableId);
            progressLog(conn, bookingId, "TABLE_UNMERGED", "Trả lại bàn gộp " + tableNo + ".");
            logStaffAudit(conn, actorStaffId, "UNMERGE_TABLE", "bookings", bookingId,
                    "Trả bàn gộp " + tableNo + " khỏi đơn " + b.code);
        });
    }

    /**
     * Gop ca don nguon vao don dich: ban cua don nguon thanh ban gop, mon an, chi phi dich vu,
     * giam gia va cac khoan da thanh toan chuyen sang hoa don don dich; don nguon dong lai (CANCELLED, merged_into).
     */
    public void mergeBookings(int targetId, int sourceId, int actorStaffId) throws SQLException {
        if (targetId == sourceId) throw new IllegalArgumentException("Không thể gộp một đơn vào chính nó.");
        DBContext.executeInTransactionVoid(conn -> mergeInTx(conn, targetId, sourceId, actorStaffId, false, false));
    }

    /**
     * Gop don nguon vao don dich trong transaction dang mo.
     * @param releaseSource tra lai ban cua don nguon (khach chuyen sang ngoi o don dich) ke ca khi cung tang
     * @param waiveSourceTable bo phu thu ban chinh cua don nguon khoi hoa don chung (ban da tra lai)
     */
    private void mergeInTx(Connection conn, int targetId, int sourceId, int actorStaffId,
                           boolean releaseSource, boolean waiveSourceTable) throws SQLException {
        {
            BookingRow tgt = lockBooking(conn, targetId);
            BookingRow src = lockBooking(conn, sourceId);
            requireServing(tgt, "gộp đơn");
            requireServing(src, "gộp đơn");
            if (tgt.restaurantId != src.restaurantId || !tgt.date.equals(src.date)) {
                throw new IllegalArgumentException("Chỉ gộp được các đơn cùng nhà hàng và cùng ngày.");
            }
            if (tgt.slotId != src.slotId) {
                throw new IllegalArgumentException("Chỉ gộp được các đơn cùng ca phục vụ (bàn được giữ theo ca).");
            }
            // Phu phi ban chinh cua don nguon = tong phu phi ban - phu phi cac ban gop cua no (ban gop chuyen rieng)
            BigDecimal srcExtraSurcharge = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT ISNULL(SUM([surcharge]), 0) FROM [booking_extra_tables] WHERE [booking_id] = ?")) {
                ps.setInt(1, sourceId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getBigDecimal(1) != null) srcExtraSurcharge = rs.getBigDecimal(1);
                }
            }

            boolean crossFloor = releaseSource || floorOf(conn, src.tableId) != floorOf(conn, tgt.tableId);
            List<Integer> srcExtraTableIds = new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement("SELECT [table_id] FROM [booking_extra_tables] WHERE [booking_id] = ?")) {
                ps.setInt(1, sourceId);
                try (ResultSet rs = ps.executeQuery()) { while (rs.next()) srcExtraTableIds.add(rs.getInt(1)); }
            }

            // 1. Mon an: chuyen toan bo dong mon cua don nguon sang thuc don cua don dich
            Integer srcMenu = menuOrderOf(conn, sourceId);
            if (srcMenu != null) {
                int tgtMenu = ensureMenuOrder(conn, targetId);
                Integer srcCombo = comboOf(conn, srcMenu);
                Integer tgtCombo = comboOf(conn, tgtMenu);
                if (srcCombo != null) {
                    if (tgtCombo == null) {
                        try (PreparedStatement ps = conn.prepareStatement(
                                "UPDATE [booking_menu_orders] SET [combo_id] = ? WHERE [menu_order_id] = ?")) {
                            ps.setInt(1, srcCombo);
                            ps.setInt(2, tgtMenu);
                            ps.executeUpdate();
                        }
                    } else {
                        convertComboLinesToPricedExtras(conn, srcMenu, comboPrice(conn, srcCombo));
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_menu_item_details] SET [menu_order_id] = ? WHERE [menu_order_id] = ?")) {
                    ps.setInt(1, tgtMenu);
                    ps.setInt(2, srcMenu);
                    ps.executeUpdate();
                }
                recalcMenu(conn, srcMenu, sourceId);
                recalcMenu(conn, tgtMenu, targetId);
            }

            // 2. Chi phi dich vu khac (ban, trang tri, banh, qua, bat ngo) + giam gia cong vao don dich
            BigDecimal[] srcBill = readBill(conn, sourceId);
            BigDecimal waived = BigDecimal.ZERO;
            if (waiveSourceTable) {
                waived = tableSurchargeInRestaurant(conn, src.tableId, src.restaurantId).min(srcBill[0]).max(BigDecimal.ZERO);
            }
            addToBill(conn, targetId, "table_surcharge", srcBill[0].subtract(waived));
            addToBill(conn, targetId, "decor_cost", srcBill[1]);
            addToBill(conn, targetId, "cake_cost", srcBill[2]);
            addToBill(conn, targetId, "gift_cost", srcBill[3]);
            addToBill(conn, targetId, "photography_cost", srcBill[5]);
            addToBill(conn, targetId, "discount_amount", srcBill[6]);

            // 3. Thanh toan + checklist dich vu + ban gop cua don nguon chuyen sang don dich
            for (String table : new String[]{"booking_payments", "event_prep_checklists", "booking_extra_tables"}) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [" + table + "] SET [booking_id] = ? WHERE [booking_id] = ?")) {
                    ps.setInt(1, targetId);
                    ps.setInt(2, sourceId);
                    ps.executeUpdate();
                }
            }
            // 3b. Lien ket dich vu (trang tri, banh, hoa & qua, bat ngo) cua don nguon chuyen sang don dich - truoc day bi bo lai
            //     o don nguon (da huy) nen chi tiet don dich khong thay, bep / nhan vien de bo sot
            List<String> keptOnSource = moveServiceLinksForMerge(conn, sourceId, targetId);
            BigDecimal srcMainSurcharge = srcBill[0].subtract(srcExtraSurcharge);
            if (crossFloor) {
                // Khac tang: khach don nguon CHUYEN sang ngoi cung don dich -> tra lai ban (chinh + ban gop) cua don nguon.
                // Phu phi cac ban do van tinh trong hoa don chung (khach da dat / da ngoi), chi khong con giu ban nua.
                releaseBookedSlotQuiet(conn, src.tableId, src.slotId, src.date);
                for (Integer et : srcExtraTableIds) {
                    try (PreparedStatement ps = conn.prepareStatement(
                            "DELETE FROM [booking_extra_tables] WHERE [booking_id] = ? AND [table_id] = ?")) {
                        ps.setInt(1, targetId);
                        ps.setInt(2, et);
                        ps.executeUpdate();
                    }
                    releaseBookedSlotQuiet(conn, et, src.slotId, src.date);
                }
            } else {
                insertExtraTable(conn, targetId, src.tableId, srcMainSurcharge.signum() > 0 ? srcMainSurcharge : BigDecimal.ZERO, sourceId);
            }
            // Tien coc cua don nguon cong vao don dich (cac khoan thanh toan coc da chuyen o tren)
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE t SET t.[deposit_amount] = ISNULL(t.[deposit_amount], 0) + ISNULL(s.[deposit_amount], 0)
                    FROM [booking_bill_summaries] t INNER JOIN [booking_bill_summaries] s ON s.[booking_id] = ?
                    WHERE t.[booking_id] = ?
                    """)) {
                ps.setInt(1, sourceId);
                ps.setInt(2, targetId);
                ps.executeUpdate();
            }

            // 4. Dong don nguon, don dich nhan them khach
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [booking_bill_summaries]
                    SET [table_surcharge] = 0, [decor_cost] = 0, [cake_cost] = 0, [gift_cost] = 0, [menu_cost] = 0,
                        [photography_cost] = 0, [discount_amount] = 0, [total_amount] = 0, [deposit_amount] = 0, [remaining_amount] = 0
                    WHERE [booking_id] = ?
                    """)) {
                ps.setInt(1, sourceId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [bookings]
                    SET [booking_status] = 'CANCELLED', [merged_into_booking_id] = ?, [payment_deadline] = NULL,
                        [cancel_type] = 'MERGED', [cancelled_at] = SYSDATETIME(),
                        [special_notes] = LEFT(CONCAT(ISNULL([special_notes], N''), N' [Đã gộp vào đơn ', ?, N']'), 1000)
                    WHERE [booking_id] = ?
                    """)) {
                ps.setInt(1, targetId);
                ps.setString(2, tgt.code);
                ps.setInt(3, sourceId);
                ps.executeUpdate();
            }
            boolean arrived = BookingStatus.ARRIVED.equalsIgnoreCase(tgt.status) || BookingStatus.ARRIVED.equalsIgnoreCase(src.status);
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [guest_count] = [guest_count] + ?, [booking_status] = ? WHERE [booking_id] = ?")) {
                ps.setInt(1, src.guestCount);
                ps.setNString(2, arrived ? BookingStatus.ARRIVED : tgt.status);
                ps.setInt(3, targetId);
                ps.executeUpdate();
            }
            recalcBillTotals(conn, targetId);

            String srcTable = tableNumber(conn, src.tableId);
            progressLog(conn, targetId, "BOOKING_MERGED", "Gộp đơn " + src.code + " (bàn " + srcTable + ", "
                    + src.guestCount + " khách) vào đơn này: món, dịch vụ và thanh toán đã chuyển sang hóa đơn chung."
                    + (crossFloor ? " Khách " + floorLabel(conn, src.tableId) + " chuyển sang ngồi cùng bàn "
                        + tableNumber(conn, tgt.tableId) + " (" + floorLabel(conn, tgt.tableId) + "), đã trả bàn " + srcTable + "." : ""));
            progressLog(conn, sourceId, "BOOKING_MERGED", "Đơn đã được gộp vào đơn " + tgt.code + ".");
            if (!keptOnSource.isEmpty()) {
                progressLog(conn, targetId, "BOOKING_MERGED", "Lưu ý: đơn " + src.code + " có thêm " + String.join(", ", keptOnSource)
                        + " (đơn này đã có loại dịch vụ đó) - vẫn tính tiền trong hóa đơn chung, xem chi tiết ở đơn " + src.code + ".");
            }
            if (waived.signum() > 0) {
                progressLog(conn, targetId, "BOOKING_MERGED", "Miễn phụ thu bàn " + srcTable + " (" + vnd(waived)
                        + ") vì khách đã chuyển về bàn này và trả lại bàn " + srcTable + ".");
            }
            logStaffAudit(conn, actorStaffId, "MERGE_BOOKING", "bookings", targetId,
                    "Gộp đơn " + src.code + " vào đơn " + tgt.code);
        }
    }

    // ------------------------------------------------------------------ Chuyen giua cac ban trong nhom

    /**
     * Chuyen khach va / hoac mon, banh, hoa &amp; qua tu don nay sang 1 don khac CUNG NHOM (don goc / ban tach /
     * khach den them). Chuyen het khach = gop ca don ve don kia va tra ban (tuy chon mien phu thu ban da tra).
     * Mon goi them chuyen theo so luong; mon combo chuyen ca combo. Hoa don 2 don tinh lai trong 1 transaction.
     * @return true neu don nguon da duoc gop het vao don dich (ban nguon da tra)
     */
    public boolean moveWithinGroup(int fromId, int toId, int guests, Map<Integer, Integer> moveQty, boolean moveCombo,
                                   boolean moveCake, boolean moveGift, boolean waiveTable, int actorStaffId) throws SQLException {
        if (fromId == toId) throw new IllegalArgumentException("Hãy chọn một bàn khác trong nhóm.");
        boolean sameGroup = false;
        for (Map<String, Object> m : findLinkedBookings(fromId)) {
            if (Integer.valueOf(toId).equals(m.get("bookingId"))) { sameGroup = true; break; }
        }
        if (!sameGroup) throw new IllegalArgumentException("Chỉ chuyển được giữa các bàn trong cùng một nhóm (đơn gốc, bàn tách, khách đến thêm).");
        int maxChairs = com.romanticdining.service.BookingService.maxExtraChairs();
        return DBContext.executeInTransaction(conn -> {
            BookingRow from = lockBooking(conn, fromId);
            BookingRow to = lockBooking(conn, toId);
            requireServing(from, "chuyển khách / món");
            requireServing(to, "chuyển khách / món");
            if (guests < 0 || guests > from.guestCount) {
                throw new IllegalArgumentException("Số khách chuyển phải từ 0 đến " + from.guestCount + ".");
            }
            String fromTable = tableNumber(conn, from.tableId);
            String toTable = tableNumber(conn, to.tableId);

            // Chuyen het khach -> gop ca don ve don kia, tra ban
            if (guests > 0 && guests == from.guestCount) {
                boolean isRoot;
                try (PreparedStatement ps = conn.prepareStatement("SELECT [split_from_booking_id] FROM [bookings] WHERE [booking_id] = ?")) {
                    ps.setInt(1, fromId);
                    try (ResultSet rs = ps.executeQuery()) { isRoot = rs.next() && getNullableInt(rs, "split_from_booking_id") == null; }
                }
                boolean hasChildren;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT 1 FROM [bookings] WHERE [split_from_booking_id] = ? AND [booking_status] <> 'CANCELLED' AND [booking_id] <> ?")) {
                    ps.setInt(1, fromId);
                    ps.setInt(2, toId);
                    try (ResultSet rs = ps.executeQuery()) { hasChildren = rs.next(); }
                }
                if (isRoot || hasChildren) {
                    throw new IllegalArgumentException("Bàn " + fromTable + " là đơn gốc của nhóm nên không chuyển hết khách đi được. "
                            + "Hãy mở bàn kia và chuyển khách từ bàn đó về bàn " + fromTable + ".");
                }
                checkSeats(conn, to, guests, maxChairs);
                mergeInTx(conn, toId, fromId, actorStaffId, true, waiveTable);
                progressLog(conn, toId, "GROUP_MOVE", "Chuyển hết " + guests + " khách từ bàn " + fromTable + " (đơn " + from.code
                        + ") về bàn " + toTable + ": món, dịch vụ và tiền đã trả gộp vào đơn này, đã trả bàn " + fromTable + ".");
                return true;
            }

            checkSeats(conn, to, guests, maxChairs);
            List<String> moved = new ArrayList<>();
            // 1. Mon goi them theo so luong + ca combo
            Integer srcMenu = menuOrderOf(conn, fromId);
            boolean anyQty = moveQty != null && moveQty.values().stream().anyMatch(q -> q != null && q > 0);
            if ((anyQty || moveCombo) && srcMenu == null) {
                throw new IllegalArgumentException("Bàn " + fromTable + " chưa có món nào để chuyển.");
            }
            if (anyQty || moveCombo) {
                int tgtMenu = ensureMenuOrder(conn, toId);
                int lines = 0;
                if (anyQty) {
                    for (Map.Entry<Integer, Integer> e : moveQty.entrySet()) {
                        int qty = e.getValue() != null ? e.getValue() : 0;
                        if (qty <= 0) continue;
                        lines += moveMenuLine(conn, e.getKey(), srcMenu, tgtMenu, qty);
                    }
                }
                if (moveCombo) {
                    Integer srcCombo = comboOf(conn, srcMenu);
                    List<Integer> comboLines = new ArrayList<>();
                    try (PreparedStatement ps = conn.prepareStatement(
                            "SELECT [menu_item_detail_id] FROM [booking_menu_item_details] WHERE [menu_order_id] = ? AND [item_source] <> 'EXTRA_ITEM'")) {
                        ps.setInt(1, srcMenu);
                        try (ResultSet rs = ps.executeQuery()) { while (rs.next()) comboLines.add(rs.getInt(1)); }
                    }
                    if (srcCombo == null || comboLines.isEmpty()) {
                        throw new IllegalArgumentException("Bàn " + fromTable + " không có combo để chuyển.");
                    }
                    if (comboOf(conn, tgtMenu) == null) {
                        try (PreparedStatement ps = conn.prepareStatement(
                                "UPDATE [booking_menu_orders] SET [combo_id] = ? WHERE [menu_order_id] = ?")) {
                            ps.setInt(1, srcCombo);
                            ps.setInt(2, tgtMenu);
                            ps.executeUpdate();
                        }
                    } else {
                        // Ban kia da co combo -> combo chuyen sang thanh mon le, gia combo tinh vao dong dau
                        convertComboLinesToPricedExtras(conn, srcMenu, comboPrice(conn, srcCombo));
                    }
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE [booking_menu_item_details] SET [menu_order_id] = ? WHERE [menu_item_detail_id] = ?")) {
                        for (Integer id : comboLines) {
                            ps.setInt(1, tgtMenu);
                            ps.setInt(2, id);
                            ps.executeUpdate();
                        }
                    }
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE [booking_menu_orders] SET [combo_id] = NULL WHERE [menu_order_id] = ?")) {
                        ps.setInt(1, srcMenu);
                        ps.executeUpdate();
                    }
                    lines += comboLines.size();
                    moved.add("combo");
                }
                recalcMenu(conn, srcMenu, fromId);
                recalcMenu(conn, tgtMenu, toId);
                if (lines > 0) moved.add(0, lines + " dòng món");
            }
            // 2. Banh / hoa & qua
            if (moveCake || moveGift) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "IF NOT EXISTS (SELECT 1 FROM [booking_service_links] WHERE [booking_id] = ?) "
                                + "INSERT INTO [booking_service_links] ([booking_id]) VALUES (?)")) {
                    ps.setInt(1, toId);
                    ps.setInt(2, toId);
                    ps.executeUpdate();
                }
            }
            if (moveCake) {
                if (linkedServiceOf(conn, toId, "cake_order_id") != null) {
                    throw new IllegalArgumentException("Bàn " + toTable + " đã có bánh, không chuyển thêm bánh sang được.");
                }
                BigDecimal c = moveLinkedService(conn, fromId, toId, "cake_order_id", "cake_cost", EventOperationsDAO.SVC_CAKE);
                if (c == null) throw new IllegalArgumentException("Bàn " + fromTable + " không có bánh để chuyển.");
                moved.add("bánh (" + vnd(c) + ")");
            }
            if (moveGift) {
                if (linkedServiceOf(conn, toId, "gift_order_id") != null) {
                    throw new IllegalArgumentException("Bàn " + toTable + " đã có hoa & quà, không chuyển thêm sang được.");
                }
                BigDecimal g = moveLinkedService(conn, fromId, toId, "gift_order_id", "gift_cost", EventOperationsDAO.SVC_GIFT);
                if (g == null) throw new IllegalArgumentException("Bàn " + fromTable + " không có hoa & quà để chuyển.");
                moved.add("hoa & quà (" + vnd(g) + ")");
            }
            // 3. Khach
            if (guests > 0) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [bookings] SET [guest_count] = [guest_count] + ? WHERE [booking_id] = ?")) {
                    ps.setInt(1, -guests);
                    ps.setInt(2, fromId);
                    ps.executeUpdate();
                    ps.setInt(1, guests);
                    ps.setInt(2, toId);
                    ps.executeUpdate();
                }
                moved.add(0, guests + " khách");
            }
            if (moved.isEmpty()) {
                throw new IllegalArgumentException("Chưa chọn gì để chuyển: nhập số khách, số lượng món, hoặc tích combo / bánh / hoa & quà.");
            }
            com.romanticdining.dao.CouponDAO cdao = new com.romanticdining.dao.CouponDAO();
            cdao.resyncDiscountInTransaction(conn, fromId);
            cdao.resyncDiscountInTransaction(conn, toId);
            recalcBillTotals(conn, fromId);
            recalcBillTotals(conn, toId);
            ensurePaidNotExceedTotal(conn, fromId, "chuyển món / dịch vụ");
            if (moved.stream().anyMatch(s -> s.contains("món") || s.equals("combo"))) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed]) VALUES (?, ?, 0)")) {
                    ps.setInt(1, toId);
                    ps.setNString(2, "Phục vụ các món chuyển từ bàn " + fromTable + " sang bàn " + toTable);
                    ps.executeUpdate();
                }
            }
            String what = String.join(", ", moved);
            progressLog(conn, fromId, "GROUP_MOVE", "Chuyển " + what + " từ bàn " + fromTable + " sang bàn " + toTable + " (đơn " + to.code + ").");
            progressLog(conn, toId, "GROUP_MOVE", "Nhận " + what + " từ bàn " + fromTable + " (đơn " + from.code + ").");
            logStaffAudit(conn, actorStaffId, "GROUP_MOVE", "bookings", fromId,
                    "Chuyển " + what + ": " + from.code + " -> " + to.code);
            return false;
        });
    }

    /** Ban dich phai du cho (ban chinh + ban gop + ghe ke them) cho so khach sau khi chuyen. */
    private void checkSeats(Connection conn, BookingRow to, int guests, int maxChairs) throws SQLException {
        if (guests <= 0) return;
        int seats = seatCapacity(conn, to.id());
        int after = to.guestCount() + guests;
        if (after > seats + maxChairs) {
            throw new IllegalArgumentException("Bàn " + tableNumber(conn, to.tableId()) + " có " + seats + " chỗ"
                    + (maxChairs > 0 ? " (+ tối đa " + maxChairs + " ghế kê thêm)" : "") + ", không đủ cho " + after
                    + " khách. Hãy ghép thêm bàn cho đơn " + to.code() + " trước, hoặc chuyển ít khách hơn.");
        }
    }

    private Integer linkedServiceOf(Connection conn, int bookingId, String col) throws SQLException {
        if (!"cake_order_id".equals(col) && !"gift_order_id".equals(col)) throw new IllegalArgumentException("Cot khong hop le: " + col);
        try (PreparedStatement ps = conn.prepareStatement("SELECT [" + col + "] FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? getNullableInt(rs, col) : null; }
        }
    }

    // ------------------------------------------------------------------ Tach ban

    /** Chi cho tach ban khi don co NHIEU HON so khach nay (tham so split_min_guests, mac dinh 4, toi thieu 1). */
    public static int splitMinGuests() {
        return Math.max(1, SystemParameterDAO.getInt("split_min_guests", 4));
    }

    /**
     * Tach ban: tao don moi o ban dich voi so khach va cac mon goi them duoc chon (so luong tung mon).
     * Ban dich co the la ban dang gop trong don (tra lai ban gop) hoac 1 ban trong khac.
     * Co the chuyen kem banh / hoa & qua sang ban moi. Don moi danh dau link_type = SPLIT, noi ve don goc.
     * Hoa don don goc giam tuong ung; don moi co hoa don rieng (khong coc), thanh toan rieng.
     */
    public int splitBooking(int sourceId, int targetTableId, int guestCount, Map<Integer, Integer> moveQty,
                            int actorStaffId) throws SQLException {
        return splitBooking(sourceId, targetTableId, guestCount, moveQty, null, false, false, actorStaffId);
    }

    public int splitBooking(int sourceId, int targetTableId, int guestCount, Map<Integer, Integer> moveQty,
                            String representativeName, boolean moveCake, boolean moveGift,
                            int actorStaffId) throws SQLException {
        int minGuests = splitMinGuests();
        return DBContext.executeInTransaction(conn -> {
            BookingRow src = lockBooking(conn, sourceId);
            requireServing(src, "tách bàn");
            if (src.guestCount <= minGuests) {
                throw new IllegalArgumentException("Đơn " + src.code + " chỉ có " + src.guestCount + " khách: chỉ được tách bàn khi đơn có từ "
                        + (minGuests + 1) + " khách trở lên.");
            }
            if (targetTableId == src.tableId) {
                throw new IllegalArgumentException("Hãy chọn bàn khác với bàn chính của đơn.");
            }
            if (guestCount < 1 || guestCount >= src.guestCount) {
                throw new IllegalArgumentException("Số khách tách sang phải từ 1 đến " + (src.guestCount - 1) + " (đơn hiện có " + src.guestCount + " khách).");
            }
            String rep = representativeName == null ? null : representativeName.trim();
            if (rep != null && rep.isEmpty()) rep = null;
            if (rep != null && rep.length() > 100) rep = rep.substring(0, 100);

            // 1. Ban dich
            BigDecimal targetSurcharge;
            if (isExtraTable(conn, sourceId, targetTableId)) {
                targetSurcharge = deleteExtraTable(conn, sourceId, targetTableId);
                addToBill(conn, sourceId, "table_surcharge", targetSurcharge.negate());
            } else {
                targetSurcharge = tableSurchargeInRestaurant(conn, targetTableId, src.restaurantId);
                bookingDAO.lockTableForBooking(conn, targetTableId, src.slotId, src.date, sourceId);
            }

            // 2. Don moi
            String code = bookingDAO.generateBookingCode(src.date);
            int newId;
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [bookings]
                        ([booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count],
                         [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status])
                    SELECT ?, [user_id], [restaurant_id], ?, [slot_id], [booking_date], ?, [duration_hours],
                           ISNULL(?, [booker_name]), [booker_phone], NULL, ?, [booking_status]
                    FROM [bookings] WHERE [booking_id] = ?
                    """, Statement.RETURN_GENERATED_KEYS)) {
                ps.setString(1, code);
                ps.setInt(2, targetTableId);
                ps.setInt(3, guestCount);
                setNullableNString(ps, 4, rep);
                ps.setNString(5, "Tách từ đơn " + src.code + (rep != null ? " · đại diện: " + rep : ""));
                ps.setInt(6, sourceId);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Khong tao duoc don tach.");
                    newId = keys.getInt(1);
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE n SET n.[start_time] = s.[start_time], n.[end_time] = s.[end_time],
                                 n.[booking_channel] = ISNULL(s.[booking_channel], 'WALK_IN'), n.[split_from_booking_id] = s.[booking_id],
                                 -- Khach tach ban van ngoi tu luc don goc vao ban -> giu gio vao ban de tinh phi ngoi qua gio
                                 n.[checked_in_at] = s.[checked_in_at],
                                 n.[actual_checkin_at] = s.[actual_checkin_at]
                    FROM [bookings] n INNER JOIN [bookings] s ON s.[booking_id] = ?
                    WHERE n.[booking_id] = ?
                    """)) {
                ps.setInt(1, sourceId);
                ps.setInt(2, newId);
                ps.executeUpdate();
            }
            setLinkType(conn, newId, "SPLIT");
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [bookings] SET [guest_count] = [guest_count] - ? WHERE [booking_id] = ?")) {
                ps.setInt(1, guestCount);
                ps.setInt(2, sourceId);
                ps.executeUpdate();
            }

            // 3. Chuyen mon goi them
            int movedLines = 0;
            BigDecimal newMenuTotal = BigDecimal.ZERO;
            Integer srcMenu = menuOrderOf(conn, sourceId);
            Integer newMenu = null;
            if (moveQty != null && !moveQty.isEmpty()) {
                if (srcMenu == null) throw new IllegalArgumentException("Đơn gốc chưa có món nào để tách.");
                newMenu = createEmptyMenuOrder(conn, "Món tách từ đơn " + src.code);
                for (Map.Entry<Integer, Integer> e : moveQty.entrySet()) {
                    int qty = e.getValue() != null ? e.getValue() : 0;
                    if (qty <= 0) continue;
                    movedLines += moveMenuLine(conn, e.getKey(), srcMenu, newMenu, qty);
                }
                recalcMenu(conn, srcMenu, sourceId);
                newMenuTotal = recalcMenu(conn, newMenu, null);
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [booking_service_links] ([booking_id], [menu_order_id]) VALUES (?, ?)")) {
                ps.setInt(1, newId);
                setNullableInt(ps, 2, newMenu);
                ps.executeUpdate();
            }

            // 4. Hoa don rieng cua don moi (khong coc - thanh toan tai quay)
            BigDecimal total = targetSurcharge.add(newMenuTotal);
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [booking_bill_summaries]
                        ([booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost],
                         [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount])
                    VALUES (?, ?, 0, 0, 0, ?, 0, 0, ?, 0, ?)
                    """)) {
                ps.setInt(1, newId);
                ps.setBigDecimal(2, targetSurcharge);
                ps.setBigDecimal(3, newMenuTotal);
                ps.setBigDecimal(4, total);
                ps.setBigDecimal(5, total);
                ps.executeUpdate();
            }
            // 5. Chuyen kem banh / hoa & qua (neu chon)
            List<String> movedServices = new ArrayList<>();
            if (moveCake) {
                BigDecimal c = moveLinkedService(conn, sourceId, newId, "cake_order_id", "cake_cost", EventOperationsDAO.SVC_CAKE);
                if (c == null) throw new IllegalArgumentException("Đơn gốc không có bánh để chuyển sang bàn tách.");
                movedServices.add("bánh (" + vnd(c) + ")");
            }
            if (moveGift) {
                BigDecimal g = moveLinkedService(conn, sourceId, newId, "gift_order_id", "gift_cost", EventOperationsDAO.SVC_GIFT);
                if (g == null) throw new IllegalArgumentException("Đơn gốc không có hoa & quà để chuyển sang bàn tách.");
                movedServices.add("hoa & quà (" + vnd(g) + ")");
            }
            if (!movedServices.isEmpty()) {
                recalcBillTotals(conn, newId);
                total = readTotal(conn, newId);
            }
            recalcBillTotals(conn, sourceId);
            ensurePaidNotExceedTotal(conn, sourceId, "tách bàn");

            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed]) VALUES (?, ?, 0)")) {
                ps.setInt(1, newId);
                ps.setNString(2, "Xác nhận vị trí bàn tách & phục vụ khách");
                ps.executeUpdate();
                if (movedLines > 0) {
                    ps.setInt(1, newId);
                    ps.setNString(2, "Bếp phục vụ các món đã tách sang bàn này");
                    ps.executeUpdate();
                }
            }

            String tableNo = tableNumber(conn, targetTableId);
            progressLog(conn, newId, "BOOKING_SPLIT", "Tách từ đơn " + src.code + " sang bàn " + tableNo + " (" + guestCount
                    + " khách, " + movedLines + " dòng món"
                    + (movedServices.isEmpty() ? "" : ", kèm " + String.join(", ", movedServices))
                    + "). Hóa đơn riêng: " + vnd(total) + ".");
            progressLog(conn, sourceId, "BOOKING_SPLIT", "Tách " + guestCount + " khách sang bàn " + tableNo + " thành đơn " + code
                    + " (" + movedLines + " dòng món" + (movedServices.isEmpty() ? "" : ", " + String.join(", ", movedServices)) + ").");
            logStaffAudit(conn, actorStaffId, "SPLIT_BOOKING", "bookings", sourceId,
                    "Tách đơn " + src.code + " -> " + code + " (bàn " + tableNo + ")");
            return newId;
        });
    }

    // ------------------------------------------------------------------ Ban lien ket (tach ban / khach den them)

    /**
     * Tat ca don cung "cum" voi don nay: don goc + cac don tach / don khach den them (noi qua split_from_booking_id).
     * Tra ve danh sach rong neu don khong lien ket voi don nao.
     */
    public List<Map<String, Object>> findLinkedBookings(int bookingId) throws SQLException {
        String sql = """
                WITH up AS (
                    SELECT [booking_id], [split_from_booking_id], 0 AS lvl FROM [bookings] WHERE [booking_id] = ?
                    UNION ALL
                    SELECT b.[booking_id], b.[split_from_booking_id], up.lvl + 1
                    FROM [bookings] b INNER JOIN up ON b.[booking_id] = up.[split_from_booking_id]
                    WHERE up.lvl < 10
                ), rt AS (
                    SELECT TOP 1 [booking_id] FROM up ORDER BY lvl DESC
                ), down AS (
                    SELECT [booking_id], 0 AS depth FROM rt
                    UNION ALL
                    SELECT b.[booking_id], down.depth + 1
                    FROM [bookings] b INNER JOIN down ON b.[split_from_booking_id] = down.[booking_id]
                    WHERE down.depth < 10
                )
                SELECT b.[booking_id], b.[booking_code], b.[booking_status], b.[guest_count], b.[booker_name],
                       b.[link_type], b.[split_from_booking_id], d.depth, t.[table_number], ra.[floor_name],
                       ISNULL(bs.[total_amount], 0) AS total_amount, ISNULL(bs.[remaining_amount], 0) AS remaining_amount,
                       ISNULL(bs.[table_surcharge], 0) AS table_surcharge, ISNULL(bs.[menu_cost], 0) AS menu_cost,
                       ISNULL(bs.[cake_cost], 0) AS cake_cost, ISNULL(bs.[gift_cost], 0) AS gift_cost,
                       pb.[booking_code] AS parent_code,
                       l.[cake_order_id], l.[gift_order_id], cc.[cake_name], gc.[gift_name]
                FROM down d
                INNER JOIN [bookings] b ON b.[booking_id] = d.[booking_id]
                LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                LEFT JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                LEFT JOIN [bookings] pb ON pb.[booking_id] = b.[split_from_booking_id]
                LEFT JOIN [booking_service_links] l ON l.[booking_id] = b.[booking_id]
                LEFT JOIN [booking_cake_orders] co ON co.[cake_order_id] = l.[cake_order_id]
                LEFT JOIN [cake_catalog] cc ON cc.[cake_id] = co.[cake_id]
                LEFT JOIN [booking_gift_orders] gfo ON gfo.[gift_order_id] = l.[gift_order_id]
                LEFT JOIN [gift_catalog] gc ON gc.[gift_id] = gfo.[gift_id]
                ORDER BY d.depth, b.[booking_id]
                OPTION (MAXRECURSION 20)
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Map<String, Object> m = new LinkedHashMap<>();
                        int id = rs.getInt("booking_id");
                        m.put("bookingId", id);
                        m.put("bookingCode", rs.getString("booking_code"));
                        m.put("status", rs.getString("booking_status"));
                        m.put("guestCount", rs.getInt("guest_count"));
                        m.put("bookerName", rs.getNString("booker_name"));
                        String lt = rs.getString("link_type");
                        Integer parent = getNullableInt(rs, "split_from_booking_id");
                        if (lt == null && parent != null) lt = "SPLIT";
                        m.put("linkType", lt);
                        m.put("linkLabel", parent == null ? "Đơn gốc" : ("COMPANION".equalsIgnoreCase(lt) ? "Khách đến thêm" : "Bàn tách"));
                        m.put("parentId", parent);
                        m.put("parentCode", rs.getString("parent_code"));
                        m.put("depth", rs.getInt("depth"));
                        m.put("current", id == bookingId);
                        m.put("tableNumber", rs.getString("table_number"));
                        m.put("floorName", rs.getNString("floor_name"));
                        m.put("total", getBigDecimalOrZero(rs, "total_amount"));
                        m.put("remaining", getBigDecimalOrZero(rs, "remaining_amount"));
                        m.put("tableSurcharge", getBigDecimalOrZero(rs, "table_surcharge"));
                        m.put("menuCost", getBigDecimalOrZero(rs, "menu_cost"));
                        m.put("cakeCost", getBigDecimalOrZero(rs, "cake_cost"));
                        m.put("giftCost", getBigDecimalOrZero(rs, "gift_cost"));
                        Integer cakeOrder = getNullableInt(rs, "cake_order_id");
                        Integer giftOrder = getNullableInt(rs, "gift_order_id");
                        m.put("cakeName", cakeOrder == null ? null
                                : (rs.getNString("cake_name") != null ? rs.getNString("cake_name") : "Bánh thiết kế riêng"));
                        m.put("giftName", giftOrder == null ? null
                                : (rs.getNString("gift_name") != null ? rs.getNString("gift_name") : "Hoa & quà"));
                        list.add(m);
                    }
                }
            }
            if (list.size() <= 1) return new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT mi.[item_name], d.[quantity], d.[item_source], d.[prep_status]
                    FROM [booking_service_links] l
                    INNER JOIN [booking_menu_item_details] d ON d.[menu_order_id] = l.[menu_order_id]
                    INNER JOIN [menu_items] mi ON d.[item_id] = mi.[item_id]
                    WHERE l.[booking_id] = ?
                    ORDER BY d.[menu_item_detail_id]
                    """)) {
                for (Map<String, Object> m : list) {
                    ps.setInt(1, (Integer) m.get("bookingId"));
                    List<String> items = new ArrayList<>();
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            String done = "COMPLETED".equalsIgnoreCase(rs.getString("prep_status")) ? " ✓" : "";
                            items.add(rs.getNString("item_name") + " ×" + rs.getInt("quantity")
                                    + ("EXTRA_ITEM".equalsIgnoreCase(rs.getString("item_source")) ? "" : " (combo)") + done);
                        }
                    }
                    m.put("menuSummary", items.isEmpty() ? null : String.join(", ", items));
                }
            }
        }
        return list;
    }

    /** Ma don goc / so don lien ket - dung cho nhan moc noi tren so do / danh sach. */
    public Map<Integer, String> findLinkCodes(java.util.Collection<Integer> bookingIds) throws SQLException {
        Map<Integer, String> out = new LinkedHashMap<>();
        if (bookingIds == null || bookingIds.isEmpty()) return out;
        StringBuilder in = new StringBuilder();
        for (Integer id : bookingIds) { if (id != null) { if (in.length() > 0) in.append(','); in.append(id.intValue()); } }
        if (in.length() == 0) return out;
        String sql = "SELECT b.[booking_id], p.[booking_code] AS parent_code, "
                + "(SELECT COUNT(*) FROM [bookings] c WHERE c.[split_from_booking_id] = b.[booking_id] AND c.[booking_status] <> 'CANCELLED') AS child_count "
                + "FROM [bookings] b LEFT JOIN [bookings] p ON p.[booking_id] = b.[split_from_booking_id] "
                + "WHERE b.[booking_id] IN (" + in + ")";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                String parent = rs.getString("parent_code");
                int children = rs.getInt("child_count");
                if (parent != null) out.put(rs.getInt("booking_id"), "nối " + parent);
                else if (children > 0) out.put(rs.getInt("booking_id"), "có " + children + " bàn nối");
            }
        }
        return out;
    }

    /**
     * Khach den them (ban be / nguoi quen cua khach da dat):
     *  - JOIN      : ngoi chung ban - tang so khach; suc chua = ban chinh + ban gop + ghe ke them toi da.
     *  - NEW_TABLE : mo 1 ban moi lien ket voi don goc (link_type = COMPANION), hoa don rieng, cung trang thai.
     * @return id don moi (NEW_TABLE) hoac id don goc (JOIN)
     */
    public int addCompanionGuests(int bookingId, String mode, int extraGuests, Integer targetTableId,
                                  List<Integer> mergeTableIds, String representativeName, int actorStaffId) throws SQLException {
        int maxChairs = com.romanticdining.service.BookingService.maxExtraChairs();
        return DBContext.executeInTransaction(conn -> {
            BookingRow src = lockBooking(conn, bookingId);
            requireServing(src, "nhận khách đến thêm");
            if (extraGuests < 1 || extraGuests > 30) {
                throw new IllegalArgumentException("Số khách đến thêm phải từ 1 đến 30.");
            }
            String rep = representativeName == null ? null : representativeName.trim();
            if (rep != null && rep.isEmpty()) rep = null;
            if (rep != null && rep.length() > 100) rep = rep.substring(0, 100);

            if ("JOIN".equalsIgnoreCase(mode) || "MERGE_TABLE".equalsIgnoreCase(mode)) {
                boolean mergeTable = "MERGE_TABLE".equalsIgnoreCase(mode)
                        || (targetTableId != null && targetTableId > 0);
                int seats = seatCapacity(conn, bookingId);
                int newCount = src.guestCount + extraGuests;
                List<Integer> ids = new ArrayList<>();
                if (mergeTableIds != null) mergeTableIds.stream().filter(x -> x != null && x > 0 && !ids.contains(x)).forEach(ids::add);
                if (ids.isEmpty() && mergeTable && targetTableId != null && targetTableId > 0) ids.add(targetTableId);
                if (!ids.isEmpty()) {
                    int mainArea = areaOf(conn, src.tableId);
                    int addCap = 0;
                    for (int tid : ids) {
                        if (src.tableId == tid || isExtraTable(conn, bookingId, tid)) {
                            throw new IllegalArgumentException("Bàn " + tableNumber(conn, tid) + " đã thuộc đơn " + src.code + ".");
                        }
                        if (floorOf(conn, tid) != floorOf(conn, src.tableId) || areaOf(conn, tid) != mainArea) {
                            throw new IllegalArgumentException("Chỉ ghép được bàn trống cùng tầng, cùng khu vực với bàn chính (Bàn "
                                    + tableNumber(conn, src.tableId) + " · " + floorLabel(conn, src.tableId) + ").");
                        }
                        addCap += tableCapacity(conn, tid);
                    }
                    int combinedSeats = seats + addCap;
                    if (newCount > combinedSeats) {
                        throw new IllegalArgumentException("Sau khi gộp " + ids.size() + " bàn (tổng " + combinedSeats
                                + " chỗ) vẫn chưa đủ cho " + newCount + " khách. Hãy tích thêm bàn trống cùng khu vực.");
                    }
                    BigDecimal extraSurcharge = BigDecimal.ZERO;
                    List<String> nos = new ArrayList<>();
                    for (int tid : ids) {
                        BigDecimal sc = tableSurchargeInRestaurant(conn, tid, src.restaurantId);
                        bookingDAO.lockTableForBooking(conn, tid, src.slotId, src.date, bookingId);
                        insertExtraTable(conn, bookingId, tid, sc, null);
                        extraSurcharge = extraSurcharge.add(sc);
                        nos.add(tableNumber(conn, tid));
                    }
                    addToBill(conn, bookingId, "table_surcharge", extraSurcharge);
                    recalcBillTotals(conn, bookingId);
                    String mergedNo = String.join(", ", nos);
                    try (PreparedStatement ps = conn.prepareStatement(
                            "UPDATE [bookings] SET [guest_count] = ?, [special_notes] = CONCAT(ISNULL([special_notes], N''), "
                                    + "CASE WHEN ISNULL([special_notes], N'') = N'' THEN N'' ELSE N' | ' END, ?) WHERE [booking_id] = ?")) {
                        ps.setInt(1, newCount);
                        ps.setNString(2, "Khách đến thêm " + extraGuests + " người" + (rep != null ? " (" + rep + ")" : "")
                                + ", gộp thêm Bàn " + mergedNo + ".");
                        ps.setInt(3, bookingId);
                        ps.executeUpdate();
                    }
                    progressLog(conn, bookingId, "COMPANION_MERGE", "Khách đến thêm " + extraGuests + " người"
                            + (rep != null ? " (" + rep + ")" : "") + ": gộp thêm Bàn " + mergedNo
                            + " (+" + addCap + " chỗ, phụ phí " + vnd(extraSurcharge) + "), tổng " + newCount + " khách.");
                    logStaffAudit(conn, actorStaffId, "COMPANION_MERGE", "bookings", bookingId,
                            "Đơn " + src.code + " thêm " + extraGuests + " khách và gộp thêm Bàn " + mergedNo);
                    return bookingId;
                }
                if ("MERGE_TABLE".equalsIgnoreCase(mode)) {
                    throw new IllegalArgumentException("Hãy tích ít nhất một bàn trống cùng tầng, cùng khu vực để gộp vào đơn.");
                }
                if (newCount > seats) {
                    throw new IllegalArgumentException("Bàn hiện có " + seats + " chỗ, không đủ cho " + newCount
                            + " khách. Hãy chọn \"Gộp thêm bàn trống cùng tầng\" hoặc \"Mở bàn mới liên kết\".");
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [bookings] SET [guest_count] = ?, [special_notes] = CONCAT(ISNULL([special_notes], N''), "
                                + "CASE WHEN ISNULL([special_notes], N'') = N'' THEN N'' ELSE N' | ' END, ?) WHERE [booking_id] = ?")) {
                    ps.setInt(1, newCount);
                    ps.setNString(2, "Khách đến thêm " + extraGuests + " người" + (rep != null ? " (" + rep + ")" : "")
                            + ", ngồi chung bàn.");
                    ps.setInt(3, bookingId);
                    ps.executeUpdate();
                }
                progressLog(conn, bookingId, "COMPANION_JOIN", "Khách đến thêm " + extraGuests + " người"
                        + (rep != null ? " (" + rep + ")" : "") + " ngồi chung bàn: " + src.guestCount + " → " + newCount + " khách.");
                logStaffAudit(conn, actorStaffId, "COMPANION_JOIN", "bookings", bookingId,
                        "Đơn " + src.code + " thêm " + extraGuests + " khách ngồi chung");
                return bookingId;
            }
            if (!"NEW_TABLE".equalsIgnoreCase(mode)) throw new IllegalArgumentException("Hãy chọn cách xếp chỗ cho khách đến thêm.");
            if (targetTableId == null || targetTableId <= 0) throw new IllegalArgumentException("Hãy chọn bàn trống cho khách đến thêm.");
            if (targetTableId == src.tableId) throw new IllegalArgumentException("Hãy chọn bàn khác với bàn chính của đơn.");

            BigDecimal surcharge;
            if (isExtraTable(conn, bookingId, targetTableId)) {
                surcharge = deleteExtraTable(conn, bookingId, targetTableId);
                addToBill(conn, bookingId, "table_surcharge", surcharge.negate());
                recalcBillTotals(conn, bookingId);
                ensurePaidNotExceedTotal(conn, bookingId, "chuyển bàn gộp cho khách đến thêm");
            } else {
                surcharge = tableSurchargeInRestaurant(conn, targetTableId, src.restaurantId);
                bookingDAO.lockTableForBooking(conn, targetTableId, src.slotId, src.date, bookingId);
            }
            int cap = tableCapacity(conn, targetTableId);
            if (extraGuests > cap + maxChairs) {
                throw new IllegalArgumentException("Bàn đã chọn chỉ có " + cap + " chỗ" + (maxChairs > 0 ? " (+ tối đa " + maxChairs + " ghế kê thêm)" : "")
                        + ", không đủ cho " + extraGuests + " khách đến thêm.");
            }
            int chairs = Math.max(0, extraGuests - cap);

            String code = bookingDAO.generateBookingCode(src.date);
            int newId;
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [bookings]
                        ([booking_code], [user_id], [restaurant_id], [table_id], [slot_id], [booking_date], [guest_count],
                         [duration_hours], [booker_name], [booker_phone], [partner_name], [special_notes], [booking_status])
                    SELECT ?, [user_id], [restaurant_id], ?, [slot_id], [booking_date], ?, [duration_hours],
                           ISNULL(?, [booker_name]), [booker_phone], NULL, ?, [booking_status]
                    FROM [bookings] WHERE [booking_id] = ?
                    """, Statement.RETURN_GENERATED_KEYS)) {
                ps.setString(1, code);
                ps.setInt(2, targetTableId);
                ps.setInt(3, extraGuests);
                setNullableNString(ps, 4, rep);
                ps.setNString(5, "Khách đến thêm của đơn " + src.code + (rep != null ? " · đại diện: " + rep : "")
                        + (chairs > 0 ? " · kê thêm " + chairs + " ghế (miễn phí)" : ""));
                ps.setInt(6, bookingId);
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Khong tao duoc don khach den them.");
                    newId = keys.getInt(1);
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE n SET n.[start_time] = s.[start_time], n.[end_time] = s.[end_time],
                                 n.[booking_channel] = ISNULL(s.[booking_channel], 'WALK_IN'), n.[split_from_booking_id] = s.[booking_id],
                                 n.[checked_in_at] = CASE WHEN s.[booking_status] = 'ARRIVED' THEN SYSDATETIME() ELSE NULL END,
                                 n.[actual_checkin_at] = CASE WHEN s.[booking_status] = 'ARRIVED' THEN SYSDATETIME() ELSE NULL END
                    FROM [bookings] n INNER JOIN [bookings] s ON s.[booking_id] = ?
                    WHERE n.[booking_id] = ?
                    """)) {
                ps.setInt(1, bookingId);
                ps.setInt(2, newId);
                ps.executeUpdate();
            }
            setLinkType(conn, newId, "COMPANION");
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [booking_service_links] ([booking_id], [menu_order_id]) VALUES (?, NULL)")) {
                ps.setInt(1, newId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [booking_bill_summaries]
                        ([booking_id], [table_surcharge], [decor_cost], [cake_cost], [gift_cost], [menu_cost],
                         [photography_cost], [discount_amount], [total_amount], [deposit_amount], [remaining_amount])
                    VALUES (?, ?, 0, 0, 0, 0, 0, 0, ?, 0, ?)
                    """)) {
                ps.setInt(1, newId);
                ps.setBigDecimal(2, surcharge);
                ps.setBigDecimal(3, surcharge);
                ps.setBigDecimal(4, surcharge);
                ps.executeUpdate();
            }
            String tableNo = tableNumber(conn, targetTableId);
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed]) VALUES (?, ?, 0)")) {
                ps.setInt(1, newId);
                ps.setNString(2, "Đón khách đến thêm & phục vụ tại bàn " + tableNo);
                ps.executeUpdate();
            }
            progressLog(conn, newId, "COMPANION_NEW_TABLE", "Khách đến thêm của đơn " + src.code + ": " + extraGuests
                    + " khách ngồi bàn " + tableNo + (chairs > 0 ? " (kê thêm " + chairs + " ghế)" : "") + ". Hóa đơn riêng: " + vnd(surcharge) + ".");
            progressLog(conn, bookingId, "COMPANION_NEW_TABLE", "Mở bàn " + tableNo + " cho " + extraGuests
                    + " khách đến thêm, đơn liên kết " + code + ".");
            logStaffAudit(conn, actorStaffId, "COMPANION_NEW_TABLE", "bookings", bookingId,
                    "Khách đến thêm của đơn " + src.code + " -> " + code + " (bàn " + tableNo + ")");
            return newId;
        });
    }

    /**
     * Doi ban cho khach DANG NGOI (ARRIVED) - keo tha tren so do hoac doi ban nhanh. 1 transaction:
     *  ban moi AVAILABLE, khong dang don, du cho (ke ca ban gop + ghe ke them), khong trung lich (co buffer_minutes);
     *  tra ban cu + chuyen ban cu sang "Dang don"; cap nhat table_id; tinh lai phu phi ban, tong tien, con lai; ghi nhat ky.
     * @return {soBanCu, soBanMoi}
     */
    public String[] moveServingTable(int bookingId, int targetTableId, int actorStaffId) throws SQLException {
        if (new BookingDAO().hasTableDecor(bookingId)) throw new IllegalArgumentException(BookingDAO.DECOR_LOCK_MSG);
        int maxChairs = com.romanticdining.service.BookingService.maxExtraChairs();
        return DBContext.executeInTransaction(conn -> {
            BookingRow b = lockBooking(conn, bookingId);
            if (!BookingStatus.ARRIVED.equalsIgnoreCase(b.status())) {
                throw new IllegalArgumentException("Chỉ đổi bàn đang phục vụ cho khách đã check-in (đơn " + b.code()
                        + " đang ở trạng thái " + b.status() + "). Đơn chưa check-in hãy dùng Check-in đổi bàn.");
            }
            if (b.slotId() <= 0) throw new IllegalArgumentException("Đơn " + b.code() + " chưa gắn ca phục vụ nên không thể đổi bàn.");
            if (targetTableId <= 0 || targetTableId == b.tableId()) throw new IllegalArgumentException("Hãy chọn một bàn khác với bàn khách đang ngồi.");
            if (isExtraTable(conn, bookingId, targetTableId)) {
                throw new IllegalArgumentException("Bàn này đang là bàn gộp của chính đơn " + b.code() + ".");
            }
            String oldNo = tableNumber(conn, b.tableId());
            String newNo = tableNumber(conn, targetTableId);
            // Rang buoc doi ban: chi duoc doi sang ban trong cung tang va cung khu vuc
            int oldFloor = -1, oldArea = -1, newFloor = -1, newArea = -1;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT t.[table_id], t.[area_id], ra.[floor_number]
                    FROM [tables] t INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                    WHERE t.[table_id] IN (?, ?)""")) {
                ps.setInt(1, b.tableId());
                ps.setInt(2, targetTableId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        int tid = rs.getInt("table_id");
                        if (tid == b.tableId()) { oldArea = rs.getInt("area_id"); oldFloor = rs.getInt("floor_number"); }
                        if (tid == targetTableId) { newArea = rs.getInt("area_id"); newFloor = rs.getInt("floor_number"); }
                    }
                }
            }
            if (oldFloor != newFloor || oldArea != newArea) {
                throw new IllegalArgumentException("Chỉ được đổi sang bàn trống cùng tầng và cùng khu vực với Bàn " + oldNo + ".");
            }
            BigDecimal newSurcharge = tableSurchargeInRestaurant(conn, targetTableId, b.restaurantId());
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT CASE WHEN [cleaning_until] > SYSDATETIME() THEN 1 ELSE 0 END FROM [tables] WHERE [table_id] = ?")) {
                ps.setInt(1, targetTableId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) == 1) {
                        throw new IllegalArgumentException("Bàn " + newNo + " đang dọn. Bấm \"Dọn xong\" trên sơ đồ trước khi xếp khách.");
                    }
                }
            }
            int oldCap = tableCapacity(conn, b.tableId());
            int extraCap = Math.max(0, seatCapacity(conn, bookingId) - oldCap);
            int newCap = tableCapacity(conn, targetTableId);
            if (extraCap > 0) {
                try (PreparedStatement ps = conn.prepareStatement("""
                        SELECT TOP 1 t.[table_number], ra.[floor_number]
                        FROM [booking_extra_tables] e
                        INNER JOIN [tables] t ON t.[table_id] = e.[table_id]
                        INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                        WHERE e.[booking_id] = ?""")) {
                    ps.setInt(1, bookingId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next() && rs.getInt("floor_number") != newFloor) {
                            throw new IllegalArgumentException("Đơn đang có bàn ghép " + rs.getString("table_number")
                                    + " ở tầng khác với bàn " + newNo + ". Hãy trả bàn ghép trước hoặc chọn bàn mới cùng tầng.");
                        }
                    }
                }
            }
            if (b.guestCount() > newCap + extraCap + maxChairs) {
                throw new IllegalArgumentException("Bàn " + newNo + " chỉ có " + newCap + " chỗ" + (extraCap > 0 ? " (+" + extraCap + " chỗ bàn gộp)" : "")
                        + (maxChairs > 0 ? " (+ tối đa " + maxChairs + " ghế kê thêm)" : "") + ", không đủ cho " + b.guestCount() + " khách.");
            }
            BigDecimal oldSurcharge = BigDecimal.ZERO;
            try (PreparedStatement ps = conn.prepareStatement("SELECT [surcharge] FROM [tables] WHERE [table_id] = ?")) {
                ps.setInt(1, b.tableId());
                try (ResultSet rs = ps.executeQuery()) { if (rs.next()) oldSurcharge = getBigDecimalOrZero(rs, "surcharge"); }
            }

            bookingDAO.releaseBookedSlot(conn, b.tableId(), b.slotId(), b.date());
            bookingDAO.lockTableForBooking(conn, targetTableId, b.slotId(), b.date(), bookingId);
            try (PreparedStatement ps = conn.prepareStatement("UPDATE [bookings] SET [table_id] = ? WHERE [booking_id] = ?")) {
                ps.setInt(1, targetTableId);
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }
            BookingDAO.markTableCleaning(conn, b.tableId());
            addToBill(conn, bookingId, "table_surcharge", newSurcharge.subtract(oldSurcharge));
            recalcBillTotals(conn, bookingId);

            String note = "Đổi bàn đang phục vụ: Bàn " + oldNo + " → Bàn " + newNo + " (phụ phí bàn " + vnd(oldSurcharge)
                    + " → " + vnd(newSurcharge) + "). Bàn " + oldNo + " chuyển sang đang dọn.";
            progressLog(conn, bookingId, "TABLE_MOVED", note);
            logStaffAudit(conn, actorStaffId, "MOVE_SERVING_TABLE", "bookings", bookingId, "Đơn " + b.code() + ": " + note);
            return new String[]{oldNo, newNo};
        });
    }

    private void setLinkType(Connection conn, int bookingId, String linkType) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("UPDATE [bookings] SET [link_type] = ? WHERE [booking_id] = ?")) {
            ps.setString(1, linkType);
            ps.setInt(2, bookingId);
            ps.executeUpdate();
        }
    }

    private int tableCapacity(Connection conn, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT ISNULL([capacity], 0) FROM [tables] WHERE [table_id] = ?")) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getInt(1) : 0; }
        }
    }

    /** So cho ngoi cua don (ban chinh + ban gop) - hien thi o form khach den them. */
    public int seatCapacity(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection()) { return seatCapacity(conn, bookingId); }
    }

    /** So cho ngoi = ban chinh + cac ban gop cua don. */
    private int seatCapacity(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT ISNULL(t.[capacity], 0)
                       + ISNULL((SELECT SUM(ISNULL(et.[capacity], 0)) FROM [booking_extra_tables] e
                                 INNER JOIN [tables] et ON et.[table_id] = e.[table_id]
                                 WHERE e.[booking_id] = b.[booking_id]), 0)
                FROM [bookings] b LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                WHERE b.[booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getInt(1) : 0; }
        }
    }

    private BigDecimal readTotal(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [total_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? getBigDecimalOrZero(rs, "total_amount") : BigDecimal.ZERO; }
        }
    }

    /**
     * Chuyen banh / hoa & qua cua don goc sang don tach: lien ket dich vu, chi phi tren hoa don va hang muc chuan bi.
     * @return chi phi da chuyen, hoac null neu don goc khong co dich vu do.
     */
    /**
     * Gop don: chuyen lien ket trang tri / banh / hoa & qua / bat ngo tu don nguon sang don dich (chi phi da cong o buoc 2).
     * Moi don chi giu 1 lien ket moi loai: don dich da co loai do thi giu lai o don nguon va tra ve ten de ghi chu.
     */
    private List<String> moveServiceLinksForMerge(Connection conn, int fromId, int toId) throws SQLException {
        String[][] cols = {
                {"decor_request_id", "trang trí"}, {"cake_order_id", "bánh"},
                {"gift_order_id", "hoa & quà"}, {"surprise_execution_id", "dịch vụ bất ngờ"}};
        List<String> kept = new ArrayList<>();
        Integer[] src = new Integer[cols.length];
        boolean srcRow = false;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [decor_request_id], [cake_order_id], [gift_order_id], [surprise_execution_id]"
                        + " FROM [booking_service_links] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
            ps.setInt(1, fromId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    srcRow = true;
                    for (int i = 0; i < cols.length; i++) src[i] = getNullableInt(rs, cols[i][0]);
                }
            }
        }
        if (!srcRow) return kept;
        Integer[] tgt = new Integer[cols.length];
        boolean tgtRow = false;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [decor_request_id], [cake_order_id], [gift_order_id], [surprise_execution_id]"
                        + " FROM [booking_service_links] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
            ps.setInt(1, toId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    tgtRow = true;
                    for (int i = 0; i < cols.length; i++) tgt[i] = getNullableInt(rs, cols[i][0]);
                }
            }
        }
        for (int i = 0; i < cols.length; i++) {
            if (src[i] == null) continue;
            if (tgtRow && tgt[i] != null) {
                kept.add(cols[i][1]);
                continue;
            }
            if (!tgtRow) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [booking_service_links] ([booking_id]) VALUES (?)")) {
                    ps.setInt(1, toId);
                    ps.executeUpdate();
                }
                tgtRow = true;
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_service_links] SET [" + cols[i][0] + "] = NULL WHERE [booking_id] = ?")) {
                ps.setInt(1, fromId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_service_links] SET [" + cols[i][0] + "] = ? WHERE [booking_id] = ?")) {
                ps.setInt(1, src[i]);
                ps.setInt(2, toId);
                ps.executeUpdate();
            }
        }
        return kept;
    }

    private BigDecimal moveLinkedService(Connection conn, int fromId, int toId, String linkCol, String billCol,
                                         String serviceType) throws SQLException {
        if (!"cake_order_id".equals(linkCol) && !"gift_order_id".equals(linkCol)) {
            throw new IllegalArgumentException("Cot dich vu khong hop le: " + linkCol);
        }
        Integer orderId = null;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [" + linkCol + "] FROM [booking_service_links] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
            ps.setInt(1, fromId);
            try (ResultSet rs = ps.executeQuery()) { if (rs.next()) orderId = getNullableInt(rs, linkCol); }
        }
        if (orderId == null) return null;
        BigDecimal cost = readBill(conn, fromId)[BILL_COLUMNS.indexOf(billCol)];
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_service_links] SET [" + linkCol + "] = NULL WHERE [booking_id] = ?")) {
            ps.setInt(1, fromId);
            ps.executeUpdate();
        }
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_service_links] SET [" + linkCol + "] = ? WHERE [booking_id] = ?")) {
            ps.setInt(1, orderId);
            ps.setInt(2, toId);
            ps.executeUpdate();
        }
        addToBill(conn, fromId, billCol, cost.negate());
        addToBill(conn, toId, billCol, cost);
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [event_prep_checklists] SET [booking_id] = ? WHERE [booking_id] = ? AND [service_type] = ?")) {
            ps.setInt(1, toId);
            ps.setInt(2, fromId);
            ps.setString(3, serviceType);
            ps.executeUpdate();
        }
        return cost;
    }

    // ------------------------------------------------------------------ Helpers

    private record BookingRow(int id, String code, String status, int restaurantId, int tableId, int slotId,
                              LocalDate date, int guestCount) {}

    private BookingRow lockBooking(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT [booking_id], [booking_code], [booking_status], [restaurant_id], [table_id],
                       ISNULL([slot_id], 0) AS slot_id, [booking_date], [guest_count]
                FROM [bookings] WITH (UPDLOCK, ROWLOCK) WHERE [booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn #" + bookingId + ".");
                return new BookingRow(rs.getInt("booking_id"), rs.getString("booking_code"), rs.getNString("booking_status"),
                        rs.getInt("restaurant_id"), rs.getInt("table_id"), rs.getInt("slot_id"),
                        getLocalDate(rs, "booking_date"), rs.getInt("guest_count"));
            }
        }
    }

    private static void requireServing(BookingRow b, String action) {
        if (!SERVING.contains(b.status() == null ? "" : b.status().toUpperCase())) {
            throw new IllegalArgumentException("Chỉ " + action + " cho đơn đã xác nhận hoặc khách đã check-in (đơn "
                    + b.code() + " đang ở trạng thái " + b.status() + ").");
        }
        if (b.slotId() <= 0) {
            throw new IllegalArgumentException("Đơn " + b.code() + " chưa gắn ca phục vụ nên không thể " + action + ".");
        }
    }

    private BigDecimal tableSurchargeInRestaurant(Connection conn, int tableId, int restaurantId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT t.[surcharge], t.[status] FROM [tables] t
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                WHERE t.[table_id] = ? AND ra.[restaurant_id] = ?
                """)) {
            ps.setInt(1, tableId);
            ps.setInt(2, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Bàn không thuộc nhà hàng của đơn.");
                if (!"AVAILABLE".equalsIgnoreCase(rs.getNString("status"))) {
                    throw new IllegalArgumentException("Bàn đang bảo trì, không thể sử dụng.");
                }
                return getBigDecimalOrZero(rs, "surcharge");
            }
        }
    }

    private boolean isExtraTable(Connection conn, int bookingId, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT 1 FROM [booking_extra_tables] WHERE [booking_id] = ? AND [table_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next(); }
        }
    }

    private void insertExtraTable(Connection conn, int bookingId, int tableId, BigDecimal surcharge, Integer sourceBookingId)
            throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [booking_extra_tables] ([booking_id], [table_id], [surcharge], [source_booking_id]) VALUES (?, ?, ?, ?)")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            ps.setBigDecimal(3, surcharge != null ? surcharge : BigDecimal.ZERO);
            setNullableInt(ps, 4, sourceBookingId);
            ps.executeUpdate();
        }
    }

    /** Xoa ban gop khoi don, tra ve phu phi da tinh cho ban do. */
    private BigDecimal deleteExtraTable(Connection conn, int bookingId, int tableId) throws SQLException {
        BigDecimal surcharge = null;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [surcharge] FROM [booking_extra_tables] WHERE [booking_id] = ? AND [table_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) surcharge = getBigDecimalOrZero(rs, "surcharge");
            }
        }
        if (surcharge == null) throw new IllegalArgumentException("Bàn này không phải bàn gộp của đơn.");
        try (PreparedStatement ps = conn.prepareStatement(
                "DELETE FROM [booking_extra_tables] WHERE [booking_id] = ? AND [table_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, tableId);
            ps.executeUpdate();
        }
        return surcharge;
    }

    private static final List<String> BILL_COLUMNS = List.of(
            "table_surcharge", "decor_cost", "cake_cost", "gift_cost", "menu_cost", "photography_cost", "discount_amount");

    private void addToBill(Connection conn, int bookingId, String column, BigDecimal delta) throws SQLException {
        if (!BILL_COLUMNS.contains(column)) throw new IllegalArgumentException("Cot hoa don khong hop le: " + column);
        if (delta == null || delta.signum() == 0) return;
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_bill_summaries] SET [" + column + "] = CASE WHEN [" + column + "] + ? > 0 THEN [" + column + "] + ? ELSE 0 END WHERE [booking_id] = ?")) {
            ps.setBigDecimal(1, delta);
            ps.setBigDecimal(2, delta);
            ps.setInt(3, bookingId);
            ps.executeUpdate();
        }
    }

    /** {table, decor, cake, gift, menu, photography, discount} */
    private BigDecimal[] readBill(Connection conn, int bookingId) throws SQLException {
        BigDecimal[] v = new BigDecimal[BILL_COLUMNS.size()];
        java.util.Arrays.fill(v, BigDecimal.ZERO);
        try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    for (int i = 0; i < BILL_COLUMNS.size(); i++) v[i] = getBigDecimalOrZero(rs, BILL_COLUMNS.get(i));
                }
            }
        }
        return v;
    }

    /** Tong = cac khoan - giam gia; con lai = tong - da thanh toan. */
    private void recalcBillTotals(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE bs
                SET bs.[total_amount] = x.total,
                    bs.[remaining_amount] = CASE WHEN x.total - x.paid > 0 THEN x.total - x.paid ELSE 0 END
                FROM [booking_bill_summaries] bs
                CROSS APPLY (
                    SELECT CASE WHEN bs.[table_surcharge] + bs.[decor_cost] + bs.[cake_cost] + bs.[gift_cost] + bs.[menu_cost]
                                     + bs.[photography_cost] - bs.[discount_amount] > 0
                                THEN bs.[table_surcharge] + bs.[decor_cost] + bs.[cake_cost] + bs.[gift_cost] + bs.[menu_cost]
                                     + bs.[photography_cost] - bs.[discount_amount]
                                ELSE 0 END AS total,
                           ISNULL((SELECT SUM(p.[amount]) FROM [booking_payments] p
                                   WHERE p.[booking_id] = bs.[booking_id] AND p.[payment_status] = 'PAID'), 0) AS paid
                ) x
                WHERE bs.[booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        }
    }

    private void ensurePaidNotExceedTotal(Connection conn, int bookingId, String action) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT bs.[total_amount],
                       ISNULL((SELECT SUM(p.[amount]) FROM [booking_payments] p
                               WHERE p.[booking_id] = bs.[booking_id] AND p.[payment_status] = 'PAID'), 0) AS paid
                FROM [booking_bill_summaries] bs WHERE bs.[booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && getBigDecimalOrZero(rs, "paid").compareTo(getBigDecimalOrZero(rs, "total_amount")) > 0) {
                    throw new IllegalArgumentException("Không thể " + action + ": khách đã thanh toán "
                            + vnd(getBigDecimalOrZero(rs, "paid")) + ", nhiều hơn hóa đơn còn lại "
                            + vnd(getBigDecimalOrZero(rs, "total_amount")) + ". Hãy " + action + " trước khi thanh toán.");
                }
            }
        }
    }

    private Integer menuOrderOf(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [menu_order_id] FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? getNullableInt(rs, "menu_order_id") : null;
            }
        }
    }

    private int createEmptyMenuOrder(Connection conn, String note) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [booking_menu_orders] ([combo_id], [serving_schedule_note], [total_menu_price]) VALUES (NULL, ?, 0)",
                Statement.RETURN_GENERATED_KEYS)) {
            setNullableNString(ps, 1, note);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Khong tao duoc thuc don.");
                return keys.getInt(1);
            }
        }
    }

    private int ensureMenuOrder(Connection conn, int bookingId) throws SQLException {
        Integer existing = menuOrderOf(conn, bookingId);
        if (existing != null) return existing;
        int id = createEmptyMenuOrder(conn, null);
        boolean hasLink;
        try (PreparedStatement ps = conn.prepareStatement("SELECT 1 FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) { hasLink = rs.next(); }
        }
        try (PreparedStatement ps = conn.prepareStatement(hasLink
                ? "UPDATE [booking_service_links] SET [menu_order_id] = ? WHERE [booking_id] = ?"
                : "INSERT INTO [booking_service_links] ([menu_order_id], [booking_id]) VALUES (?, ?)")) {
            ps.setInt(1, id);
            ps.setInt(2, bookingId);
            ps.executeUpdate();
        }
        return id;
    }

    private Integer comboOf(Connection conn, int menuOrderId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [combo_id] FROM [booking_menu_orders] WHERE [menu_order_id] = ?")) {
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? getNullableInt(rs, "combo_id") : null;
            }
        }
    }

    private BigDecimal comboPrice(Connection conn, Integer comboId) throws SQLException {
        if (comboId == null) return BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [couple_combos] WHERE [combo_id] = ?")) {
            ps.setInt(1, comboId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return BigDecimal.ZERO;
                CoupleCombo cc = new CoupleCombo();
                cc.setComboPrice(getBigDecimalOrZero(rs, "combo_price"));
                cc.setPromotionalPrice(rs.getBigDecimal("promotional_price"));
                cc.setPromoStartDate(getLocalDate(rs, "promo_start_date"));
                cc.setPromoEndDate(getLocalDate(rs, "promo_end_date"));
                return cc.getEffectivePrice();
            }
        }
    }

    /**
     * Khi ca 2 don deu co combo (gop don / chuyen combo): doi cac mon combo cua don nguon thanh mon le.
     * Gia combo CHIA cho tung mon theo gia goc cua mon (tong van dung bang gia combo), khong don het vao 1 mon
     * nhu truoc (1 mon mang ca gia combo, cac mon con lai 0 d - nhin nhu bi tinh sai).
     */
    private void convertComboLinesToPricedExtras(Connection conn, int menuOrderId, BigDecimal comboPrice) throws SQLException {
        List<int[]> lines = new ArrayList<>(); // {detailId, qty}
        List<BigDecimal> surcharges = new ArrayList<>(); // phu thu doi mon / phan -> cong vao don gia mon le
        List<BigDecimal> weights = new ArrayList<>(); // gia goc x so luong -> ty le chia gia combo
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT d.[menu_item_detail_id], d.[quantity], ISNULL(d.[swap_surcharge], 0) AS swap,
                       COALESCE(NULLIF(mo.[unit_price], 0), NULLIF(d.[unit_price], 0), 0) AS base_price
                FROM [booking_menu_item_details] d
                LEFT JOIN [menu_items] mo ON mo.[item_id] = COALESCE(d.[original_item_id], d.[item_id])
                WHERE d.[menu_order_id] = ? AND d.[item_source] <> 'EXTRA_ITEM' ORDER BY d.[menu_item_detail_id]""")) {
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int qty = Math.max(1, rs.getInt(2));
                    lines.add(new int[]{rs.getInt(1), qty});
                    surcharges.add(rs.getBigDecimal(3) != null ? rs.getBigDecimal(3) : BigDecimal.ZERO);
                    BigDecimal base = rs.getBigDecimal(4) != null ? rs.getBigDecimal(4) : BigDecimal.ZERO;
                    weights.add(base.multiply(BigDecimal.valueOf(qty)));
                }
            }
        }
        if (lines.isEmpty()) return;
        BigDecimal totalWeight = weights.stream().reduce(BigDecimal.ZERO, BigDecimal::add);
        if (totalWeight.signum() <= 0) { // khong co gia goc -> chia theo so phan
            weights.clear();
            for (int[] l : lines) weights.add(BigDecimal.valueOf(l[1]));
            totalWeight = weights.stream().reduce(BigDecimal.ZERO, BigDecimal::add);
        }
        BigDecimal price = comboPrice == null ? BigDecimal.ZERO : comboPrice;
        BigDecimal[] units = new BigDecimal[lines.size()];
        BigDecimal allocated = BigDecimal.ZERO;
        for (int i = 0; i < lines.size(); i++) {
            BigDecimal qty = BigDecimal.valueOf(lines.get(i)[1]);
            units[i] = price.multiply(weights.get(i)).divide(totalWeight.multiply(qty), 0, RoundingMode.HALF_UP)
                    .setScale(-3, RoundingMode.HALF_UP).setScale(0); // tron nghin cho de doc
            allocated = allocated.add(units[i].multiply(qty));
        }
        // Lam tron -> bu phan chenh vao mon co 1 phan (gia cao nhat) de tong dung bang gia combo
        BigDecimal diff = price.subtract(allocated);
        if (diff.signum() != 0) {
            int pick = -1;
            for (int i = 0; i < lines.size(); i++) {
                if (lines.get(i)[1] == 1 && (pick < 0 || units[i].compareTo(units[pick]) > 0)) pick = i;
            }
            if (pick < 0) pick = 0;
            BigDecimal adj = diff.divide(BigDecimal.valueOf(lines.get(pick)[1]), 0, RoundingMode.HALF_UP);
            units[pick] = units[pick].add(adj).max(BigDecimal.ZERO);
        }
        for (int i = 0; i < lines.size(); i++) {
            BigDecimal unit = units[i].add(surcharges.get(i));
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [item_source] = 'EXTRA_ITEM', [unit_price] = ?, [swap_surcharge] = 0 WHERE [menu_item_detail_id] = ?")) {
                ps.setBigDecimal(1, unit);
                ps.setInt(2, lines.get(i)[0]);
                ps.executeUpdate();
            }
        }
    }

    /** Chuyen qty phan cua 1 dong mon goi them tu thuc don nguon sang thuc don moi. */
    private int moveMenuLine(Connection conn, int detailId, int srcMenu, int newMenu, int qty) throws SQLException {
        int lineQty;
        String source;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [quantity], [item_source] FROM [booking_menu_item_details] WHERE [menu_item_detail_id] = ? AND [menu_order_id] = ?")) {
            ps.setInt(1, detailId);
            ps.setInt(2, srcMenu);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Món #" + detailId + " không thuộc đơn gốc.");
                lineQty = rs.getInt("quantity");
                source = rs.getString("item_source");
            }
        }
        if (!"EXTRA_ITEM".equalsIgnoreCase(source)) {
            throw new IllegalArgumentException("Món trong combo không tách riêng được (combo tính cho bàn gốc). Chỉ tách được món gọi thêm.");
        }
        if (qty > lineQty) throw new IllegalArgumentException("Số lượng tách vượt quá số lượng món đã gọi.");
        if (qty == lineQty) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [menu_order_id] = ? WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, newMenu);
                ps.setInt(2, detailId);
                ps.executeUpdate();
            }
        } else {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [quantity] = [quantity] - ? WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, qty);
                ps.setInt(2, detailId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [booking_menu_item_details]
                        ([menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [option_note], [prep_status])
                    SELECT ?, [item_id], ?, [unit_price], [item_source], [serving_time_note], [option_note], [prep_status]
                    FROM [booking_menu_item_details] WHERE [menu_item_detail_id] = ?
                    """)) {
                ps.setInt(1, newMenu);
                ps.setInt(2, qty);
                ps.setInt(3, detailId);
                ps.executeUpdate();
            }
        }
        return 1;
    }

    /** Tinh lai tong thuc don (gia combo + mon goi them); neu bookingId != null dong bo vao hoa don. */
    private BigDecimal recalcMenu(Connection conn, int menuOrderId, Integer bookingId) throws SQLException {
        BigDecimal total = comboPrice(conn, comboOf(conn, menuOrderId));
        try (PreparedStatement ps = conn.prepareStatement(
                MenuComboDAO.MENU_EXTRAS_COST_SQL)) { // mon goi them + phu thu doi mon
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && rs.getBigDecimal(1) != null) total = total.add(rs.getBigDecimal(1));
            }
        }
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_menu_orders] SET [total_menu_price] = ? WHERE [menu_order_id] = ?")) {
            ps.setBigDecimal(1, total);
            ps.setInt(2, menuOrderId);
            ps.executeUpdate();
        }
        if (bookingId != null) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_bill_summaries] SET [menu_cost] = ? WHERE [booking_id] = ?")) {
                ps.setBigDecimal(1, total);
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }
            recalcBillTotals(conn, bookingId);
        }
        return total;
    }

    /** So tang cua ban (restaurant_areas.floor_number). */
    private int areaOf(Connection conn, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [area_id] FROM [tables] WHERE [table_id] = ?")) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : -1;
            }
        }
    }

    private int floorOf(Connection conn, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT ra.[floor_number] FROM [tables] t INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                WHERE t.[table_id] = ?""")) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : -1;
            }
        }
    }

    /** Ten tang hien thi, vd "Tầng 2" hoac ten tang tu dat. */
    private String floorLabel(Connection conn, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT ra.[floor_number], ra.[floor_name] FROM [tables] t INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                WHERE t.[table_id] = ?""")) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return "";
                String n = rs.getNString(2);
                return n != null && !n.isBlank() ? n : "Tầng " + Math.max(1, rs.getInt(1));
            }
        }
    }

    private void releaseBookedSlotQuiet(Connection conn, int tableId, int slotId, LocalDate date) throws SQLException {
        bookingDAO.releaseBookedSlot(conn, tableId, slotId, date);
    }

    private String tableNumber(Connection conn, int tableId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [table_number] FROM [tables] WHERE [table_id] = ?")) {
            ps.setInt(1, tableId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString(1) : ("#" + tableId);
            }
        }
    }

    private void progressLog(Connection conn, int bookingId, String step, String note) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, ?, ?)")) {
            ps.setInt(1, bookingId);
            ps.setNString(2, step);
            ps.setNString(3, note);
            ps.executeUpdate();
        }
    }

    /** Tra lai cac ban gop khi don bi huy / tu huy (goi trong transaction huy don). */
    public static void releaseExtraTablesInTransaction(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE tas SET tas.[status] = 'AVAILABLE', tas.[hold_expires_at] = NULL
                FROM [table_availability_slots] tas
                INNER JOIN [bookings] b ON b.[booking_id] = ?
                INNER JOIN [booking_extra_tables] e ON e.[booking_id] = b.[booking_id] AND e.[table_id] = tas.[table_id]
                WHERE tas.[slot_id] = b.[slot_id] AND tas.[booking_date] = b.[booking_date]
                """)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        } catch (SQLException ex) {
            // bang booking_extra_tables chua tao -> khong co ban gop
            if (!String.valueOf(ex.getMessage()).contains("booking_extra_tables")) throw ex;
        }
    }

    private static String vnd(BigDecimal v) {
        return String.format("%,.0f đ", v != null ? v : BigDecimal.ZERO).replace(',', '.');
    }

}
