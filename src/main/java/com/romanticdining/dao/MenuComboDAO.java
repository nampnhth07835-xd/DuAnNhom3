package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.ComboDetail;
import com.romanticdining.entity.CoupleCombo;
import com.romanticdining.entity.MenuItem;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

public class MenuComboDAO extends BaseDAO {

    public record ExcelImportResult(int menuInserted, int menuUpdated, int comboInserted, int comboUpdated) {}


    public List<MenuItem> findMenuItems(Integer restaurantId, String keyword, String category,
                                        Boolean vegetarianOnly, BigDecimal maxPrice, String sortBy,
                                        boolean activeOnly, Integer currentUserId) throws SQLException {
        return findMenuItems(restaurantId, keyword, category, vegetarianOnly, null, maxPrice, null, sortBy, activeOnly, currentUserId);
    }

    public List<MenuItem> findMenuItems(Integer restaurantId, String keyword, String category,
                                        Boolean vegetarianOnly, BigDecimal minPrice, BigDecimal maxPrice,
                                        String statusFilter, String sortBy,
                                        boolean activeOnly, Integer currentUserId) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT m.*, r.[restaurant_name]
                """);
        List<Object> params = new ArrayList<>();
        if (currentUserId != null) {
            sql.append("""
                    , CASE WHEN EXISTS (
                        SELECT 1 FROM [user_favorite_menu_items] f
                        WHERE f.[user_id] = ? AND f.[item_id] = m.[item_id]
                    ) THEN 1 ELSE 0 END AS is_favorited
                    """);
            params.add(currentUserId);
        } else {
            sql.append(", 0 AS is_favorited ");
        }

        sql.append(" FROM [menu_items] m INNER JOIN [restaurants] r ON m.[restaurant_id] = r.[restaurant_id] WHERE 1=1 ");
        if (activeOnly) {
            sql.append(" AND m.[status] = 'AVAILABLE' ");
        } else if (statusFilter != null && !statusFilter.isBlank()) {
            sql.append(" AND m.[status] = ? ");
            params.add(statusFilter.trim().toUpperCase());
        }
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND m.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (m.[item_name] LIKE ? OR m.[allergen_ingredients] LIKE ? OR r.[restaurant_name] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw);
        }
        if (category != null && !category.isBlank()) {
            sql.append(" AND m.[category] = ? ");
            params.add(category.trim());
        }
        if (Boolean.TRUE.equals(vegetarianOnly)) {
            sql.append(" AND m.[is_vegetarian] = 1 ");
        }
        if (minPrice != null) {
            sql.append(" AND m.[unit_price] >= ? ");
            params.add(minPrice);
        }
        if (maxPrice != null) {
            sql.append(" AND m.[unit_price] <= ? ");
            params.add(maxPrice);
        }

        if ("price_desc".equals(sortBy)) sql.append(" ORDER BY m.[unit_price] DESC, m.[item_id] ASC");
        else if ("price_asc".equals(sortBy)) sql.append(" ORDER BY m.[unit_price] ASC, m.[item_id] ASC");
        else sql.append(" ORDER BY m.[restaurant_id] ASC, m.[category] ASC, m.[unit_price] ASC");

        List<MenuItem> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindDynamic(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapMenuItem(rs));
            }
        }
        return list;
    }

    public MenuItem findMenuItemById(int itemId) throws SQLException {
        String sql = """
                SELECT m.*, r.[restaurant_name], 0 AS is_favorited
                FROM [menu_items] m
                INNER JOIN [restaurants] r ON m.[restaurant_id] = r.[restaurant_id]
                WHERE m.[item_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, itemId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapMenuItem(rs) : null;
            }
        }
    }

    public void saveMenuItem(MenuItem item, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (item.getItemId() > 0) {
                String sql = """
                        UPDATE [menu_items]
                        SET [restaurant_id] = ?, [item_name] = ?, [category] = ?, [unit_price] = ?,
                            [image_url] = ?, [is_vegetarian] = ?, [status] = ?, [allergen_ingredients] = ?
                        WHERE [item_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, item.getRestaurantId());
                    ps.setNString(2, item.getItemName());
                    ps.setNString(3, item.getCategory());
                    ps.setBigDecimal(4, item.getUnitPrice());
                    setNullableNString(ps, 5, item.getImageUrl());
                    ps.setBoolean(6, item.isVegetarian());
                    ps.setNString(7, item.getStatus());
                    setNullableNString(ps, 8, item.getAllergenIngredients());
                    ps.setInt(9, item.getItemId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "menu_items", item.getItemId(),
                        "Cập nhật món ăn #" + item.getItemId() + " (" + item.getItemName() + ")");
            } else {
                String sql = """
                        INSERT INTO [menu_items]
                            ([restaurant_id], [item_name], [category], [unit_price], [image_url],
                             [is_vegetarian], [status], [allergen_ingredients])
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setInt(1, item.getRestaurantId());
                    ps.setNString(2, item.getItemName());
                    ps.setNString(3, item.getCategory());
                    ps.setBigDecimal(4, item.getUnitPrice());
                    setNullableNString(ps, 5, item.getImageUrl());
                    ps.setBoolean(6, item.isVegetarian());
                    ps.setNString(7, item.getStatus());
                    setNullableNString(ps, 8, item.getAllergenIngredients());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "menu_items", newId,
                        "Thêm món ăn mới: " + item.getItemName());
            }
        });
    }

    public void updateMenuItemStatus(int itemId, String status, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("UPDATE [menu_items] SET [status] = ? WHERE [item_id] = ?")) {
                ps.setNString(1, status);
                ps.setInt(2, itemId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE_STATUS", "menu_items", itemId,
                    "Cập nhật trạng thái món #" + itemId + " -> " + status);
        });
    }

    public int restoreAllMenuItemsToAvailable(Integer restaurantId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String sql = (restaurantId != null && restaurantId > 0)
                    ? "UPDATE [menu_items] SET [status] = 'AVAILABLE' WHERE [status] = 'OUT_OF_STOCK' AND [restaurant_id] = ?"
                    : "UPDATE [menu_items] SET [status] = 'AVAILABLE' WHERE [status] = 'OUT_OF_STOCK'";
            int count;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                if (restaurantId != null && restaurantId > 0) ps.setInt(1, restaurantId);
                count = ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "BULK_RESTOCK", "menu_items", restaurantId,
                    "Khôi phục đầu ngày " + count + " món ăn từ OUT_OF_STOCK sang AVAILABLE.");
            return count;
        });
    }

    public boolean deleteMenuItem(int itemId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String check = """
                    SELECT TOP 1 1 FROM [combo_details] WHERE [item_id] = ?
                    UNION
                    SELECT TOP 1 1 FROM [booking_menu_item_details] WHERE [item_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(check)) {
                ps.setInt(1, itemId);
                ps.setInt(2, itemId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [user_favorite_menu_items] WHERE [item_id] = ?")) {
                ps.setInt(1, itemId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [menu_items] WHERE [item_id] = ?")) {
                ps.setInt(1, itemId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "menu_items", itemId, "Xóa món ăn #" + itemId);
            return true;
        });
    }

    public ExcelImportResult batchUpsertMenuItemsAndCombos(List<MenuItem> items, List<CoupleCombo> combos, int actorStaffId)
            throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            int menuInserted = 0;
            int menuUpdated = 0;
            int comboInserted = 0;
            int comboUpdated = 0;

            if (items != null) {
                for (MenuItem item : items) {
                    Integer existingId = null;
                    try (PreparedStatement ps = conn.prepareStatement(
                            "SELECT [item_id] FROM [menu_items] WHERE [restaurant_id] = ? AND [item_name] = ?")) {
                        ps.setInt(1, item.getRestaurantId());
                        ps.setNString(2, item.getItemName());
                        try (ResultSet rs = ps.executeQuery()) {
                            if (rs.next()) existingId = rs.getInt(1);
                        }
                    }
                    if (existingId != null) {
                        String upd = """
                                UPDATE [menu_items]
                                SET [category] = ?, [unit_price] = ?, [is_vegetarian] = ?, [allergen_ingredients] = ?, [status] = ?
                                WHERE [item_id] = ?
                                """;
                        try (PreparedStatement ps = conn.prepareStatement(upd)) {
                            ps.setNString(1, item.getCategory());
                            ps.setBigDecimal(2, item.getUnitPrice());
                            ps.setBoolean(3, item.isVegetarian());
                            setNullableNString(ps, 4, item.getAllergenIngredients());
                            ps.setNString(5, item.getStatus() != null ? item.getStatus() : "AVAILABLE");
                            ps.setInt(6, existingId);
                            ps.executeUpdate();
                        }
                        menuUpdated++;
                    } else {
                        String ins = """
                                INSERT INTO [menu_items]
                                    ([restaurant_id], [item_name], [category], [unit_price], [is_vegetarian], [allergen_ingredients], [status])
                                VALUES (?, ?, ?, ?, ?, ?, ?)
                                """;
                        try (PreparedStatement ps = conn.prepareStatement(ins)) {
                            ps.setInt(1, item.getRestaurantId());
                            ps.setNString(2, item.getItemName());
                            ps.setNString(3, item.getCategory());
                            ps.setBigDecimal(4, item.getUnitPrice());
                            ps.setBoolean(5, item.isVegetarian());
                            setNullableNString(ps, 6, item.getAllergenIngredients());
                            ps.setNString(7, item.getStatus() != null ? item.getStatus() : "AVAILABLE");
                            ps.executeUpdate();
                        }
                        menuInserted++;
                    }
                }
            }

            if (combos != null) {
                for (CoupleCombo c : combos) {
                    Integer existingId = null;
                    if (c.getComboId() > 0) {
                        try (PreparedStatement ps = conn.prepareStatement("SELECT [combo_id] FROM [couple_combos] WHERE [combo_id] = ?")) {
                            ps.setInt(1, c.getComboId());
                            try (ResultSet rs = ps.executeQuery()) {
                                if (rs.next()) existingId = rs.getInt(1);
                            }
                        }
                    }
                    if (existingId == null) {
                        try (PreparedStatement ps = conn.prepareStatement(
                                "SELECT [combo_id] FROM [couple_combos] WHERE [restaurant_id] = ? AND [combo_name] = ? AND [is_deleted] = 0")) {
                            ps.setInt(1, c.getRestaurantId());
                            ps.setNString(2, c.getComboName());
                            try (ResultSet rs = ps.executeQuery()) {
                                if (rs.next()) existingId = rs.getInt(1);
                            }
                        }
                    }

                    if (existingId != null) {
                        String upd = """
                                UPDATE [couple_combos]
                                SET [combo_type] = ?, [combo_price] = ?, [promotional_price] = ?,
                                    [occasion_tag] = ?, [description] = ?, [status] = ?
                                WHERE [combo_id] = ?
                                """;
                        try (PreparedStatement ps = conn.prepareStatement(upd)) {
                            ps.setNString(1, c.getComboType());
                            ps.setBigDecimal(2, c.getComboPrice());
                            setNullableBigDecimal(ps, 3, c.getPromotionalPrice());
                            setNullableNString(ps, 4, c.getOccasionTag());
                            setNullableNString(ps, 5, c.getDescription());
                            ps.setNString(6, c.getStatus() != null ? c.getStatus() : "ACTIVE");
                            ps.setInt(7, existingId);
                            ps.executeUpdate();
                        }
                        comboUpdated++;
                    } else {
                        String ins = """
                                INSERT INTO [couple_combos]
                                    ([restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price],
                                     [promotional_price], [occasion_tag], [description], [status])
                                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                                """;
                        try (PreparedStatement ps = conn.prepareStatement(ins)) {
                            ps.setInt(1, c.getRestaurantId());
                            ps.setNString(2, c.getComboName());
                            ps.setNString(3, c.getComboType());
                            ps.setInt(4, Math.max(1, c.getTotalItemsCount()));
                            ps.setBigDecimal(5, c.getComboPrice());
                            setNullableBigDecimal(ps, 6, c.getPromotionalPrice());
                            setNullableNString(ps, 7, c.getOccasionTag());
                            setNullableNString(ps, 8, c.getDescription());
                            ps.setNString(9, c.getStatus() != null ? c.getStatus() : "ACTIVE");
                            ps.executeUpdate();
                        }
                        comboInserted++;
                    }
                }
            }

            logStaffAudit(conn, actorStaffId, "IMPORT_EXCEL", "menu_items", null,
                    "Import Excel: +" + menuInserted + " món mới, cập nhật " + menuUpdated
                            + " món; +" + comboInserted + " combo mới, cập nhật " + comboUpdated + " combo.");
            return new ExcelImportResult(menuInserted, menuUpdated, comboInserted, comboUpdated);
        });
    }

    // ---------- Couple Combos & Combo Details ----------

    // lọc đa tiêu chí (dịp, loại ẩm thực, số món, khoảng giá, trạng thái KM), kiểm tra món tạm ngưng & nạp kèm combo_details
    public List<CoupleCombo> findCombos(Integer restaurantId, String keyword, String comboType,
                                        String occasionTag, BigDecimal maxPrice, String sortBy,
                                        boolean activeOnly, Integer currentUserId) throws SQLException {
        return findCombos(restaurantId, keyword, comboType, occasionTag, null, null, null, maxPrice, null, sortBy, activeOnly, currentUserId);
    }

    // lọc đa tiêu chí (dịp, loại ẩm thực, số món, khoảng giá, trạng thái KM), kiểm tra món tạm ngưng & nạp kèm combo_details
    public List<CoupleCombo> findCombos(Integer restaurantId, String keyword, String comboType,
                                        String occasionTag, String cuisineType, Integer minItemsCount,
                                        BigDecimal minPrice, BigDecimal maxPrice, String promoStatusFilter,
                                        String sortBy, boolean activeOnly, Integer currentUserId) throws SQLException {
        String effectivePriceExpr = """
                CASE
                    WHEN c.[promotional_price] IS NOT NULL AND c.[promotional_price] > 0
                         AND (c.[promo_start_date] IS NULL OR c.[promo_start_date] <= CAST(GETDATE() AS DATE))
                         AND (c.[promo_end_date] IS NULL OR c.[promo_end_date] >= CAST(GETDATE() AS DATE))
                    THEN c.[promotional_price]
                    ELSE c.[combo_price]
                END
                """;
        StringBuilder sql = new StringBuilder("""
                SELECT c.*, r.[restaurant_name], r.[cuisine_type], ts.[slot_name] AS applicable_slot_name,
                       CASE WHEN EXISTS (
                           SELECT 1 FROM [combo_details] cd
                           INNER JOIN [menu_items] mi ON cd.[item_id] = mi.[item_id]
                           WHERE cd.[combo_id] = c.[combo_id] AND mi.[status] = 'OUT_OF_STOCK'
                       ) THEN 1 ELSE 0 END AS has_out_of_stock
                """);
        List<Object> params = new ArrayList<>();
        if (currentUserId != null) {
            sql.append("""
                    , CASE WHEN EXISTS (
                        SELECT 1 FROM [user_favorite_menu_items] f
                        WHERE f.[user_id] = ? AND f.[combo_id] = c.[combo_id]
                    ) THEN 1 ELSE 0 END AS is_favorited
                    """);
            params.add(currentUserId);
        } else {
            sql.append(", 0 AS is_favorited ");
        }

        sql.append("""
                 FROM [couple_combos] c
                 INNER JOIN [restaurants] r ON c.[restaurant_id] = r.[restaurant_id]
                 LEFT JOIN [time_slots] ts ON c.[applicable_slot_id] = ts.[slot_id]
                 WHERE c.[is_deleted] = 0
                """);
        if (activeOnly) {
            sql.append(" AND c.[status] = 'ACTIVE' ");
        }
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND c.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (c.[combo_name] LIKE ? OR c.[description] LIKE ? OR c.[occasion_tag] LIKE ? OR r.[restaurant_name] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw); params.add(kw);
        }
        if (comboType != null && !comboType.isBlank()) {
            sql.append(" AND c.[combo_type] = ? ");
            params.add(comboType.trim().toUpperCase());
        }
        if (occasionTag != null && !occasionTag.isBlank()) {
            sql.append(" AND c.[occasion_tag] LIKE ? ");
            params.add("%" + occasionTag.trim() + "%");
        }
        if (cuisineType != null && !cuisineType.isBlank()) {
            sql.append(" AND r.[cuisine_type] LIKE ? ");
            params.add("%" + cuisineType.trim() + "%");
        }
        if (minItemsCount != null && minItemsCount > 0) {
            sql.append(" AND c.[total_items_count] >= ? ");
            params.add(minItemsCount);
        }
        if (minPrice != null) {
            sql.append(" AND (").append(effectivePriceExpr).append(") >= ? ");
            params.add(minPrice);
        }
        if (maxPrice != null) {
            sql.append(" AND (").append(effectivePriceExpr).append(") <= ? ");
            params.add(maxPrice);
        }
        if ("ACTIVE_PROMO".equalsIgnoreCase(promoStatusFilter)) {
            sql.append("""
                     AND c.[promotional_price] IS NOT NULL AND c.[promotional_price] > 0
                     AND (c.[promo_start_date] IS NULL OR c.[promo_start_date] <= CAST(GETDATE() AS DATE))
                     AND (c.[promo_end_date] IS NULL OR c.[promo_end_date] >= CAST(GETDATE() AS DATE))
                    """);
        } else if ("EXPIRED_PROMO".equalsIgnoreCase(promoStatusFilter)) {
            sql.append(" AND c.[promotional_price] IS NOT NULL AND c.[promo_end_date] < CAST(GETDATE() AS DATE) ");
        } else if ("HAS_PROMO".equalsIgnoreCase(promoStatusFilter)) {
            sql.append(" AND c.[promotional_price] IS NOT NULL ");
        } else if ("NO_PROMO".equalsIgnoreCase(promoStatusFilter)) {
            sql.append(" AND c.[promotional_price] IS NULL ");
        }

        if ("price_desc".equals(sortBy)) {
            sql.append(" ORDER BY (").append(effectivePriceExpr).append(") DESC, c.[combo_id] ASC");
        } else {
            sql.append(" ORDER BY (").append(effectivePriceExpr).append(") ASC, c.[combo_id] ASC");
        }

        List<CoupleCombo> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindDynamic(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapCombo(rs));
            }
            attachComboDetails(conn, list);
        }
        return list;
    }

    public CoupleCombo findComboById(int comboId) throws SQLException {
        String sql = """
                SELECT c.*, r.[restaurant_name], r.[cuisine_type], ts.[slot_name] AS applicable_slot_name,
                       CASE WHEN EXISTS (
                           SELECT 1 FROM [combo_details] cd
                           INNER JOIN [menu_items] mi ON cd.[item_id] = mi.[item_id]
                           WHERE cd.[combo_id] = c.[combo_id] AND mi.[status] = 'OUT_OF_STOCK'
                       ) THEN 1 ELSE 0 END AS has_out_of_stock,
                       0 AS is_favorited
                FROM [couple_combos] c
                INNER JOIN [restaurants] r ON c.[restaurant_id] = r.[restaurant_id]
                LEFT JOIN [time_slots] ts ON c.[applicable_slot_id] = ts.[slot_id]
                WHERE c.[combo_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, comboId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    CoupleCombo combo = mapCombo(rs);
                    attachComboDetails(conn, List.of(combo));
                    return combo;
                }
            }
        }
        return null;
    }

    public List<Map<String, Object>> findCombosAffectedByOutOfStock() throws SQLException {
        return findCombosAffectedByOutOfStock(null);
    }

    public List<Map<String, Object>> findCombosAffectedByOutOfStock(Integer restaurantId) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT c.[combo_id], c.[restaurant_id], c.[combo_name], r.[restaurant_name],
                       cd.[combo_detail_id], m.[item_id], m.[item_name], m.[category], m.[status]
                FROM [couple_combos] c
                INNER JOIN [restaurants] r ON c.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [combo_details] cd ON c.[combo_id] = cd.[combo_id]
                INNER JOIN [menu_items] m ON cd.[item_id] = m.[item_id]
                WHERE m.[status] = 'OUT_OF_STOCK' AND c.[status] = 'ACTIVE'
                """);
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND c.[restaurant_id] = ? ");
        }
        sql.append(" ORDER BY c.[combo_id] ASC, cd.[combo_detail_id] ASC");
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            if (restaurantId != null && restaurantId > 0) {
                ps.setInt(1, restaurantId);
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("comboId", rs.getInt("combo_id"));
                    row.put("restaurantId", rs.getInt("restaurant_id"));
                    row.put("comboName", rs.getNString("combo_name"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("comboDetailId", rs.getInt("combo_detail_id"));
                    row.put("itemId", rs.getInt("item_id"));
                    row.put("itemName", rs.getNString("item_name"));
                    row.put("category", rs.getNString("category"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    public int saveCombo(CoupleCombo combo, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            if (combo.getComboId() > 0) {
                String sql = """
                        UPDATE [couple_combos]
                        SET [restaurant_id] = ?, [combo_name] = ?, [combo_type] = ?, [total_items_count] = ?,
                            [combo_price] = ?, [description] = ?, [promotional_price] = ?, [occasion_tag] = ?,
                            [applicable_slot_id] = ?, [promo_start_date] = ?, [promo_end_date] = ?, [status] = ?,
                            [image_url] = ?
                        WHERE [combo_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, combo.getRestaurantId());
                    ps.setNString(2, combo.getComboName());
                    ps.setNString(3, combo.getComboType());
                    ps.setInt(4, combo.getTotalItemsCount());
                    ps.setBigDecimal(5, combo.getComboPrice());
                    setNullableNString(ps, 6, combo.getDescription());
                    setNullableBigDecimal(ps, 7, combo.getPromotionalPrice());
                    setNullableNString(ps, 8, combo.getOccasionTag());
                    setNullableInt(ps, 9, combo.getApplicableSlotId());
                    setNullableDate(ps, 10, combo.getPromoStartDate());
                    setNullableDate(ps, 11, combo.getPromoEndDate());
                    ps.setNString(12, combo.getStatus());
                    setNullableNString(ps, 13, combo.getImageUrl());
                    ps.setInt(14, combo.getComboId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "couple_combos", combo.getComboId(),
                        "Cập nhật combo #" + combo.getComboId() + " (" + combo.getComboName() + ")");
                return combo.getComboId();
            } else {
                String sql = """
                        INSERT INTO [couple_combos]
                            ([restaurant_id], [combo_name], [combo_type], [total_items_count], [combo_price],
                             [description], [promotional_price], [occasion_tag], [applicable_slot_id],
                             [promo_start_date], [promo_end_date], [status], [image_url])
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setInt(1, combo.getRestaurantId());
                    ps.setNString(2, combo.getComboName());
                    ps.setNString(3, combo.getComboType());
                    ps.setInt(4, combo.getTotalItemsCount());
                    ps.setBigDecimal(5, combo.getComboPrice());
                    setNullableNString(ps, 6, combo.getDescription());
                    setNullableBigDecimal(ps, 7, combo.getPromotionalPrice());
                    setNullableNString(ps, 8, combo.getOccasionTag());
                    setNullableInt(ps, 9, combo.getApplicableSlotId());
                    setNullableDate(ps, 10, combo.getPromoStartDate());
                    setNullableDate(ps, 11, combo.getPromoEndDate());
                    ps.setNString(12, combo.getStatus());
                    setNullableNString(ps, 13, combo.getImageUrl());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        if (!keys.next()) throw new SQLException("Failed creating couple_combos.");
                        newId = keys.getInt(1);
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "couple_combos", newId,
                        "Tạo Combo cặp đôi: " + combo.getComboName());
                return newId;
            }
        });
    }

    public boolean deleteCombo(int comboId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            boolean hasOrders;
            try (PreparedStatement ps = conn.prepareStatement("SELECT TOP 1 1 FROM [booking_menu_orders] WHERE [combo_id] = ?")) {
                ps.setInt(1, comboId);
                try (ResultSet rs = ps.executeQuery()) {
                    hasOrders = rs.next();
                }
            }
            if (hasOrders) {
                // Combo da co don: giu lai cho lich su don / thong ke, chi an khoi danh sach (phai ngung hoat dong truoc)
                int hidden;
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [couple_combos] SET [is_deleted] = 1 WHERE [combo_id] = ? AND [status] = 'INACTIVE'")) {
                    ps.setInt(1, comboId);
                    hidden = ps.executeUpdate();
                }
                if (hidden == 0) return false;
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [user_favorite_menu_items] WHERE [combo_id] = ?")) {
                    ps.setInt(1, comboId);
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "DELETE", "couple_combos", comboId, "Xóa mềm Combo #" + comboId + " (đã có đơn)");
                return true;
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [combo_details] WHERE [combo_id] = ?")) {
                ps.setInt(1, comboId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [user_favorite_menu_items] WHERE [combo_id] = ?")) {
                ps.setInt(1, comboId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [couple_combos] WHERE [combo_id] = ?")) {
                ps.setInt(1, comboId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "couple_combos", comboId, "Xóa Combo #" + comboId);
            return true;
        });
    }

    public void updateComboStatus(int comboId, String status, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("UPDATE [couple_combos] SET [status] = ? WHERE [combo_id] = ?")) {
                ps.setNString(1, status);
                ps.setInt(2, comboId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE_STATUS", "couple_combos", comboId,
                    "Cập nhật trạng thái Combo #" + comboId + " -> " + status);
        });
    }

    public void clearComboPromotion(int comboId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    UPDATE [couple_combos]
                    SET [promotional_price] = NULL, [occasion_tag] = NULL, [applicable_slot_id] = NULL,
                        [promo_start_date] = NULL, [promo_end_date] = NULL
                    WHERE [combo_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, comboId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CLEAR_PROMO", "couple_combos", comboId,
                    "Gỡ bỏ chương trình ưu đãi cho Combo #" + comboId);
        });
    }

    public int expireOverdueComboPromotions(Integer actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String sql = """
                    UPDATE [couple_combos]
                    SET [promotional_price] = NULL, [promo_start_date] = NULL, [promo_end_date] = NULL
                    WHERE [promotional_price] IS NOT NULL
                      AND [promo_end_date] IS NOT NULL
                      AND [promo_end_date] < CAST(GETDATE() AS DATE)
                    """;
            int count;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                count = ps.executeUpdate();
            }
            if (count > 0 && actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "EXPIRE_PROMOS", "couple_combos", null,
                        "Job kiểm tra Combo đã tự động kết thúc " + count + " ưu đãi quá hạn.");
            }
            return count;
        });
    }

    /** Tong so luong mon dang khai bao trong combo (SUM quantity cua combo_details). */
    public int sumComboDetailQuantity(int comboId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT ISNULL(SUM([quantity]), 0) FROM [combo_details] WHERE [combo_id] = ?")) {
            ps.setInt(1, comboId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    private boolean isMainCourseInTx(Connection conn, int itemId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [category] FROM [menu_items] WHERE [item_id] = ?")) {
            ps.setInt(1, itemId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && "MAIN_COURSE".equalsIgnoreCase(String.valueOf(rs.getNString(1)).trim());
            }
        }
    }

    public void addComboDetail(int comboId, int itemId, int quantity, boolean optionalSwap, int actorStaffId)
            throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            boolean allowSwap = optionalSwap && !isMainCourseInTx(conn, itemId);
            // Mon da co trong combo (cung kieu co dinh / doi duoc) -> cong so luong, khong tao dong trung
            int updated;
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [combo_details] SET [quantity] = [quantity] + ? WHERE [combo_id] = ? AND [item_id] = ? AND [is_optional_swap] = ?")) {
                ps.setInt(1, quantity);
                ps.setInt(2, comboId);
                ps.setInt(3, itemId);
                ps.setBoolean(4, allowSwap);
                updated = ps.executeUpdate();
            }
            if (updated == 0) {
                String sql = "INSERT INTO [combo_details] ([combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (?, ?, ?, ?)";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, comboId);
                    ps.setInt(2, itemId);
                    ps.setInt(3, quantity);
                    ps.setBoolean(4, allowSwap);
                    ps.executeUpdate();
                }
            }
            syncComboItemsCount(conn, comboId);
            logStaffAudit(conn, actorStaffId, "UPDATE", "combo_details", comboId,
                    "Thêm món #" + itemId + " (x" + quantity + ") vào Combo #" + comboId);
        });
    }

    /**
     * Thay toan bo chi tiet mon cua combo bang danh sach moi (tu form Sua combo: moi o = 1 mon {itemId, quantity, swap}),
     * roi dong bo total_items_count = tong so luong. combo_details khong bi bang nao tham chieu (FK) nen xoa / chen lai an toan.
     * Mon chinh (MAIN_COURSE) luon co dinh (is_optional_swap = 0).
     */
    public void replaceComboDetails(int comboId, List<int[]> rows, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [combo_details] WHERE [combo_id] = ?")) {
                ps.setInt(1, comboId);
                ps.executeUpdate();
            }
            // Gop cac o trung mon (cung kieu co dinh / doi duoc) thanh 1 dong cong so luong
            Map<String, int[]> merged = new LinkedHashMap<>();
            for (int[] r : rows) {
                int swap = r[2] == 1 && !isMainCourseInTx(conn, r[0]) ? 1 : 0;
                merged.merge(r[0] + ":" + swap, new int[]{r[0], r[1], swap}, (a, b) -> { a[1] += b[1]; return a; });
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [combo_details] ([combo_id], [item_id], [quantity], [is_optional_swap]) VALUES (?, ?, ?, ?)")) {
                for (int[] r : merged.values()) {
                    ps.setInt(1, comboId);
                    ps.setInt(2, r[0]);
                    ps.setInt(3, r[1]);
                    ps.setBoolean(4, r[2] == 1);
                    ps.addBatch();
                }
                if (!merged.isEmpty()) ps.executeBatch();
            }
            syncComboItemsCount(conn, comboId);
            logStaffAudit(conn, actorStaffId, "UPDATE", "combo_details", comboId,
                    "Cập nhật danh sách món của Combo #" + comboId + " (" + rows.size() + " dòng)");
        });
    }

    public void deleteComboDetail(int comboDetailId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer comboId = null;
            try (PreparedStatement ps = conn.prepareStatement("SELECT [combo_id] FROM [combo_details] WHERE [combo_detail_id] = ?")) {
                ps.setInt(1, comboDetailId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) comboId = rs.getInt(1);
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [combo_details] WHERE [combo_detail_id] = ?")) {
                ps.setInt(1, comboDetailId);
                ps.executeUpdate();
            }
            if (comboId != null) syncComboItemsCount(conn, comboId);
            logStaffAudit(conn, actorStaffId, "DELETE", "combo_details", comboDetailId,
                    "Xóa món chi tiết #" + comboDetailId + " khỏi Combo");
        });
    }

    public void toggleComboDetailSwap(int comboDetailId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement chk = conn.prepareStatement("""
                    SELECT cd.[is_optional_swap], m.[category]
                    FROM [combo_details] cd INNER JOIN [menu_items] m ON cd.[item_id] = m.[item_id]
                    WHERE cd.[combo_detail_id] = ?""")) {
                chk.setInt(1, comboDetailId);
                try (ResultSet rs = chk.executeQuery()) {
                    if (rs.next()) {
                        boolean cur = rs.getBoolean("is_optional_swap");
                        String cat = rs.getNString("category");
                        if (!cur && cat != null && "MAIN_COURSE".equalsIgnoreCase(cat.trim())) {
                            throw new IllegalArgumentException("Món chính trong combo là cố định, không cho phép đổi sang món khác.");
                        }
                    }
                }
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [combo_details] SET [is_optional_swap] = CASE WHEN [is_optional_swap] = 1 THEN 0 ELSE 1 END WHERE [combo_detail_id] = ?")) {
                ps.setInt(1, comboDetailId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "combo_details", comboDetailId,
                    "Đổi quyền tùy chọn đổi món cho combo_detail #" + comboDetailId);
        });
    }

    public void replaceComboDetailItem(int comboDetailId, int newItemId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [combo_details] SET [item_id] = ? WHERE [combo_detail_id] = ?")) {
                ps.setInt(1, newItemId);
                ps.setInt(2, comboDetailId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "REPLACE_COMBO_ITEM", "combo_details", comboDetailId,
                    "Thay thế món hết hàng tại combo_detail #" + comboDetailId + " bằng món #" + newItemId);
        });
    }

    private void syncComboItemsCount(Connection conn, int comboId) throws SQLException {
        String sql = """
                UPDATE [couple_combos]
                SET [total_items_count] = ISNULL((SELECT SUM([quantity]) FROM [combo_details] WHERE [combo_id] = ?), 0)
                WHERE [combo_id] = ?
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, comboId);
            ps.setInt(2, comboId);
            ps.executeUpdate();
        }
    }


    public boolean toggleFavoriteMenu(int userId, Integer comboId, Integer itemId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String checkSql = comboId != null
                    ? "SELECT [fav_menu_id] FROM [user_favorite_menu_items] WHERE [user_id] = ? AND [combo_id] = ?"
                    : "SELECT [fav_menu_id] FROM [user_favorite_menu_items] WHERE [user_id] = ? AND [item_id] = ?";
            Integer favId = null;
            try (PreparedStatement ps = conn.prepareStatement(checkSql)) {
                ps.setInt(1, userId);
                ps.setInt(2, comboId != null ? comboId : itemId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) favId = rs.getInt("fav_menu_id");
                }
            }
            if (favId != null) {
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [user_favorite_menu_items] WHERE [fav_menu_id] = ?")) {
                    ps.setInt(1, favId);
                    ps.executeUpdate();
                }
                return false;
            } else {
                String ins = "INSERT INTO [user_favorite_menu_items] ([user_id], [combo_id], [item_id]) VALUES (?, ?, ?)";
                try (PreparedStatement ps = conn.prepareStatement(ins)) {
                    ps.setInt(1, userId);
                    setNullableInt(ps, 2, comboId);
                    setNullableInt(ps, 3, itemId);
                    ps.executeUpdate();
                }
                return true;
            }
        });
    }

    public List<Map<String, Object>> findFavoriteMenuByUser(int userId) throws SQLException {
        String sql = """
                SELECT f.[fav_menu_id], f.[combo_id], f.[item_id], f.[created_at],
                       c.[combo_name], ISNULL(c.[promotional_price], c.[combo_price]) AS combo_effective_price,
                       m.[item_name], m.[unit_price] AS item_price, m.[category] AS item_category, m.[status] AS item_status
                FROM [user_favorite_menu_items] f
                LEFT JOIN [couple_combos] c ON f.[combo_id] = c.[combo_id]
                LEFT JOIN [menu_items] m ON f.[item_id] = m.[item_id]
                WHERE f.[user_id] = ?
                ORDER BY f.[created_at] DESC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("favMenuId", rs.getInt("fav_menu_id"));
                    row.put("comboId", getNullableInt(rs, "combo_id"));
                    row.put("itemId", getNullableInt(rs, "item_id"));
                    row.put("comboName", rs.getNString("combo_name"));
                    row.put("comboPrice", rs.getBigDecimal("combo_effective_price"));
                    row.put("itemName", rs.getNString("item_name"));
                    row.put("itemPrice", rs.getBigDecimal("item_price"));
                    row.put("itemCategory", rs.getNString("item_category"));
                    row.put("itemStatus", rs.getNString("item_status"));
                    row.put("createdAt", getLocalDateTime(rs, "created_at"));
                    list.add(row);
                }
            }
        }
        return list;
    }


    public List<Map<String, Object>> findPastMenuOrdersByUser(int userId) throws SQLException {
        return findPastMenuOrdersByUser(userId, null, null);
    }

    public List<Map<String, Object>> findPastMenuOrdersByUser(int userId, Integer restaurantId, String keyword)
            throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT b.[booking_id], b.[booking_code], b.[booking_date], b.[booking_status],
                       r.[restaurant_id], r.[restaurant_name],
                       o.[menu_order_id], o.[combo_id], c.[combo_name], c.[status] AS combo_status,
                       o.[total_menu_price], o.[serving_schedule_note],
                       dr.[food_allergies], dr.[is_vegetarian], dr.[excluded_ingredients], dr.[seasoning_request]
                FROM [bookings] b
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [booking_service_links] l ON b.[booking_id] = l.[booking_id]
                INNER JOIN [booking_menu_orders] o ON l.[menu_order_id] = o.[menu_order_id]
                LEFT JOIN [couple_combos] c ON o.[combo_id] = c.[combo_id]
                LEFT JOIN [booking_dietary_requirements] dr ON o.[menu_order_id] = dr.[menu_order_id]
                WHERE b.[user_id] = ?
                """);
        List<Object> params = new ArrayList<>();
        params.add(userId);
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND b.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (b.[booking_code] LIKE ? OR r.[restaurant_name] LIKE ? OR c.[combo_name] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw);
        }
        sql.append(" ORDER BY b.[booking_date] DESC, o.[menu_order_id] DESC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindDynamic(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    int menuOrderId = rs.getInt("menu_order_id");
                    row.put("bookingId", rs.getInt("booking_id"));
                    row.put("bookingCode", rs.getString("booking_code"));
                    row.put("bookingDate", getLocalDate(rs, "booking_date"));
                    row.put("bookingStatus", rs.getNString("booking_status"));
                    row.put("restaurantId", rs.getInt("restaurant_id"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("menuOrderId", menuOrderId);
                    row.put("comboId", getNullableInt(rs, "combo_id"));
                    row.put("comboName", rs.getNString("combo_name"));
                    row.put("comboStatus", rs.getNString("combo_status"));
                    row.put("totalMenuPrice", getBigDecimalOrZero(rs, "total_menu_price"));
                    row.put("servingScheduleNote", rs.getNString("serving_schedule_note"));
                    row.put("foodAllergies", rs.getNString("food_allergies"));
                    row.put("vegetarian", rs.getBoolean("is_vegetarian"));
                    row.put("excludedIngredients", rs.getNString("excluded_ingredients"));
                    row.put("seasoningRequest", rs.getNString("seasoning_request"));
                    row.put("items", findOrderItemDetails(conn, menuOrderId));
                    list.add(row);
                }
            }
        }
        return list;
    }

    public Map<String, Object> findMenuOrderSnapshotForReorder(int userId, int menuOrderId) throws SQLException {
        String sql = """
                SELECT b.[restaurant_id], o.[menu_order_id], o.[combo_id], o.[serving_schedule_note],
                       c.[combo_name], c.[status] AS combo_status,
                       dr.[food_allergies], dr.[is_vegetarian], dr.[excluded_ingredients], dr.[seasoning_request]
                FROM [booking_menu_orders] o
                INNER JOIN [booking_service_links] l ON o.[menu_order_id] = l.[menu_order_id]
                INNER JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                LEFT JOIN [couple_combos] c ON o.[combo_id] = c.[combo_id]
                LEFT JOIN [booking_dietary_requirements] dr ON o.[menu_order_id] = dr.[menu_order_id]
                WHERE o.[menu_order_id] = ? AND b.[user_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, menuOrderId);
            ps.setInt(2, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                Map<String, Object> snap = new LinkedHashMap<>();
                snap.put("restaurantId", rs.getInt("restaurant_id"));
                snap.put("menuOrderId", rs.getInt("menu_order_id"));
                snap.put("comboId", getNullableInt(rs, "combo_id"));
                snap.put("comboName", rs.getNString("combo_name"));
                snap.put("comboStatus", rs.getNString("combo_status"));
                snap.put("servingScheduleNote", rs.getNString("serving_schedule_note"));
                snap.put("foodAllergies", rs.getNString("food_allergies"));
                snap.put("vegetarian", rs.getBoolean("is_vegetarian"));
                snap.put("excludedIngredients", rs.getNString("excluded_ingredients"));
                snap.put("seasoningRequest", rs.getNString("seasoning_request"));
                snap.put("items", findOrderItemDetails(conn, menuOrderId));
                return snap;
            }
        }
    }

    private List<Map<String, Object>> findOrderItemDetails(Connection conn, int menuOrderId) throws SQLException {
        String sql = """
                SELECT d.[menu_item_detail_id], d.[item_id], d.[quantity], d.[unit_price],
                       d.[item_source], d.[serving_time_note], d.[prep_status],
                       m.[item_name], m.[category], m.[status] AS item_status, m.[allergen_ingredients],
                       ISNULL(d.[swap_surcharge], 0) AS swap_surcharge, d.[original_item_id],
                       om.[item_name] AS original_item_name, ISNULL(om.[unit_price], m.[unit_price]) AS base_price,
                       CASE WHEN EXISTS (SELECT 1 FROM [combo_details] cd WHERE cd.[combo_id] = mo.[combo_id]
                                         AND cd.[item_id] = ISNULL(d.[original_item_id], d.[item_id]) AND cd.[is_optional_swap] = 1)
                            THEN 1 ELSE 0 END AS swappable
                FROM [booking_menu_item_details] d
                INNER JOIN [menu_items] m ON d.[item_id] = m.[item_id]
                INNER JOIN [booking_menu_orders] mo ON mo.[menu_order_id] = d.[menu_order_id]
                LEFT JOIN [menu_items] om ON om.[item_id] = d.[original_item_id]
                WHERE d.[menu_order_id] = ?
                ORDER BY CASE d.[item_source] WHEN 'COMBO_DEFAULT' THEN 1 WHEN 'COMBO_SWAPPED' THEN 2 ELSE 3 END, d.[menu_item_detail_id] ASC
                """;
        List<Map<String, Object>> items = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("detailId", rs.getInt("menu_item_detail_id"));
                    m.put("itemId", rs.getInt("item_id"));
                    m.put("quantity", rs.getInt("quantity"));
                    m.put("unitPrice", getBigDecimalOrZero(rs, "unit_price"));
                    m.put("itemSource", rs.getString("item_source"));
                    m.put("servingTimeNote", rs.getNString("serving_time_note"));
                    m.put("prepStatus", rs.getString("prep_status"));
                    m.put("itemName", rs.getNString("item_name"));
                    m.put("category", rs.getNString("category"));
                    m.put("itemStatus", rs.getNString("item_status"));
                    m.put("allergenIngredients", rs.getNString("allergen_ingredients"));
                    m.put("swapSurcharge", getBigDecimalOrZero(rs, "swap_surcharge"));
                    m.put("originalItemId", getNullableInt(rs, "original_item_id"));
                    m.put("originalItemName", rs.getNString("original_item_name"));
                    m.put("basePrice", getBigDecimalOrZero(rs, "base_price"));
                    m.put("swappable", rs.getInt("swappable") == 1);
                    items.add(m);
                }
            }
        }
        return items;
    }

    // ---------- Direct Active Booking Menu Cart & Confirmation ----------

    public List<Map<String, Object>> findEditableCustomerBookingsWithMenu(int userId) throws SQLException {
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booking_date], b.[booking_status],
                       b.[restaurant_id], r.[restaurant_name], ts.[slot_name], t.[table_number],
                       l.[menu_order_id], o.[combo_id], c.[combo_name], o.[serving_schedule_note], o.[total_menu_price],
                       dr.[food_allergies], dr.[is_vegetarian], dr.[excluded_ingredients], dr.[seasoning_request],
                       ISNULL(bs.[menu_cost], 0) AS bill_menu_cost,
                       ISNULL(bs.[total_amount], 0) AS bill_total_amount,
                       ISNULL(bs.[remaining_amount], 0) AS bill_remaining_amount
                FROM [bookings] b
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                LEFT JOIN [booking_service_links] l ON b.[booking_id] = l.[booking_id]
                LEFT JOIN [booking_menu_orders] o ON l.[menu_order_id] = o.[menu_order_id]
                LEFT JOIN [couple_combos] c ON o.[combo_id] = c.[combo_id]
                LEFT JOIN [booking_dietary_requirements] dr ON o.[menu_order_id] = dr.[menu_order_id]
                LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                WHERE b.[user_id] = ? AND b.[booking_status] IN ('PENDING', 'CONFIRMED')
                ORDER BY b.[booking_date] ASC, b.[booking_id] DESC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    Integer menuOrderId = getNullableInt(rs, "menu_order_id");
                    row.put("bookingId", rs.getInt("booking_id"));
                    row.put("bookingCode", rs.getString("booking_code"));
                    row.put("bookingDate", getLocalDate(rs, "booking_date"));
                    row.put("bookingStatus", rs.getNString("booking_status"));
                    row.put("restaurantId", rs.getInt("restaurant_id"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("slotName", rs.getNString("slot_name"));
                    row.put("tableNumber", rs.getString("table_number"));
                    row.put("menuOrderId", menuOrderId);
                    row.put("comboId", getNullableInt(rs, "combo_id"));
                    row.put("comboName", rs.getNString("combo_name"));
                    row.put("servingScheduleNote", rs.getNString("serving_schedule_note"));
                    row.put("totalMenuPrice", getBigDecimalOrZero(rs, "total_menu_price"));
                    row.put("foodAllergies", rs.getNString("food_allergies"));
                    row.put("vegetarian", rs.getBoolean("is_vegetarian"));
                    row.put("excludedIngredients", rs.getNString("excluded_ingredients"));
                    row.put("seasoningRequest", rs.getNString("seasoning_request"));
                    row.put("billMenuCost", getBigDecimalOrZero(rs, "bill_menu_cost"));
                    row.put("billTotalAmount", getBigDecimalOrZero(rs, "bill_total_amount"));
                    row.put("billRemainingAmount", getBigDecimalOrZero(rs, "bill_remaining_amount"));
                    row.put("items", menuOrderId != null ? findOrderItemDetails(conn, menuOrderId) : List.of());
                    list.add(row);
                }
            }
        }
        return list;
    }

    public BigDecimal attachOrConfirmMenuOnBooking(int userId, int bookingId, BookingDraft draft) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            verifyEditableBookingOwner(conn, userId, bookingId);

            // Check existing menu_order_id
            Integer existingMenuOrderId = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [menu_order_id] FROM [booking_service_links] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) existingMenuOrderId = getNullableInt(rs, "menu_order_id");
                }
            }

            // Create fresh menu order from draft & point booking_service_links to it
            PersistedMenu persisted = insertMenuOrderForBooking(conn, draft);

            if (hasServiceLink(conn, bookingId)) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_service_links] SET [menu_order_id] = ? WHERE [booking_id] = ?")) {
                    ps.setInt(1, persisted.menuOrderId());
                    ps.setInt(2, bookingId);
                    ps.executeUpdate();
                }
            } else {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [booking_service_links] ([booking_id], [menu_order_id]) VALUES (?, ?)")) {
                    ps.setInt(1, bookingId);
                    ps.setInt(2, persisted.menuOrderId());
                    ps.executeUpdate();
                }
            }

            // Clean up unreferenced previous menu order if any
            if (existingMenuOrderId != null) {
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_dietary_requirements] WHERE [menu_order_id] = ?")) {
                    ps.setInt(1, existingMenuOrderId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_menu_item_details] WHERE [menu_order_id] = ?")) {
                    ps.setInt(1, existingMenuOrderId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_menu_orders] WHERE [menu_order_id] = ?")) {
                    ps.setInt(1, existingMenuOrderId);
                    ps.executeUpdate();
                }
            }

            syncBookingBillMenuCost(conn, bookingId, persisted.totalMenuPrice());
            insertProgressLog(conn, bookingId, "MENU_CONFIRMED",
                    "Khách hàng đã gắn & xác nhận thực đơn vào đơn đặt bàn (Chi phí thực đơn: " + persisted.totalMenuPrice() + "đ).");
            return persisted.totalMenuPrice();
        });
    }

    // ===================== DOI MON TRONG COMBO: CUNG LOAI + PHU THU CHENH LECH =====================

    /**
     * Mot lan doi mon hop le: mon thay the + gia cua no + phu thu / 1 phan.
     * Phu thu = max(0, gia mon moi - gia mon goc): doi sang mon dat hon thi khach tra them chenh lech,
     * doi sang mon re hon hoac bang gia thi khong phu thu va khong hoan chenh lech (combo da la gia uu dai).
     */
    public record SwapQuote(int itemId, String itemName, BigDecimal unitPrice, BigDecimal surchargePerUnit) { }

    /**
     * Tong tien phan thuc don ngoai gia combo cua 1 don thuc don: mon goi them (so luong x don gia)
     * + phu thu doi mon cua cac mon trong combo (so luong x phu thu / phan). Tham so: menu_order_id.
     */
    public static final String MENU_EXTRAS_COST_SQL = """
            SELECT ISNULL(SUM(CASE WHEN [item_source] = 'EXTRA_ITEM' THEN [quantity] * [unit_price]
                                   WHEN [item_source] = 'COMBO_EXTRA' THEN ISNULL([combo_line_amount], 0)
                                   ELSE [quantity] * ISNULL([swap_surcharge], 0) END), 0)
            FROM [booking_menu_item_details] WHERE [menu_order_id] = ?
            """;

    /** Kiem tra doi mon (mo ket noi rieng) - dung khi khach chon mon doi trong gio thuc don. */
    public SwapQuote quoteSwap(int comboId, int originalItemId, int replacementItemId) throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            return quoteSwap(conn, comboId, originalItemId, replacementItemId);
        }
    }

    /**
     * Kiem tra 1 lan doi mon trong combo. Hop le khi: mon goc thuoc combo va duoc danh dau "cho phep doi",
     * mon moi khac mon goc, dang ban (AVAILABLE) va CUNG LOAI MON (khai vi / mon chinh / trang mieng / do uong...).
     * @return null neu khong hop le
     */
    private SwapQuote quoteSwap(Connection conn, int comboId, int originalItemId, int replacementItemId) throws SQLException {
        if (originalItemId == replacementItemId) return null;
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT TOP 1 cd.[is_optional_swap], o.[category] AS o_cat, o.[unit_price] AS o_price, o.[restaurant_id] AS o_rest,
                       r.[category] AS r_cat, r.[unit_price] AS r_price, r.[status] AS r_status, r.[item_name] AS r_name, r.[restaurant_id] AS r_rest
                FROM [combo_details] cd
                INNER JOIN [menu_items] o ON o.[item_id] = cd.[item_id]
                CROSS JOIN [menu_items] r
                WHERE cd.[combo_id] = ? AND cd.[item_id] = ? AND r.[item_id] = ?
                ORDER BY cd.[is_optional_swap] DESC
                """)) {
            ps.setInt(1, comboId);
            ps.setInt(2, originalItemId);
            ps.setInt(3, replacementItemId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next() || !rs.getBoolean("is_optional_swap")) return null;
                if (!"AVAILABLE".equalsIgnoreCase(rs.getString("r_status"))) return null;
                if (rs.getInt("o_rest") != rs.getInt("r_rest")) return null;
                String oCat = rs.getString("o_cat"), rCat = rs.getString("r_cat");
                if (oCat == null || rCat == null || !oCat.trim().equalsIgnoreCase(rCat.trim())) return null;
                if ("MAIN_COURSE".equalsIgnoreCase(oCat.trim())) return null;
                BigDecimal oPrice = getBigDecimalOrZero(rs, "o_price"), rPrice = getBigDecimalOrZero(rs, "r_price");
                BigDecimal surcharge = rPrice.subtract(oPrice).max(BigDecimal.ZERO);
                return new SwapQuote(replacementItemId, rs.getNString("r_name"), rPrice, surcharge);
            }
        }
    }

    /** Ghi mon goc + phu thu doi mon cho 1 dong mon trong combo. */
    private void setSwapInfo(Connection conn, int detailId, Integer originalItemId, BigDecimal surchargePerUnit) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_menu_item_details] SET [original_item_id] = ?, [swap_surcharge] = ? WHERE [menu_item_detail_id] = ?")) {
            setNullableInt(ps, 1, originalItemId);
            ps.setBigDecimal(2, surchargePerUnit != null ? surchargePerUnit : BigDecimal.ZERO);
            ps.setInt(3, detailId);
            ps.executeUpdate();
        }
    }

    public BigDecimal swapItemInBookingMenu(int userId, int detailId, int replacementItemId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String checkSql = """
                    SELECT b.[booking_id], b.[booking_status], d.[menu_order_id], d.[prep_status], d.[item_source],
                           d.[item_id], d.[original_item_id], o.[combo_id]
                    FROM [booking_menu_item_details] d
                    INNER JOIN [booking_menu_orders] o ON o.[menu_order_id] = d.[menu_order_id]
                    INNER JOIN [booking_service_links] l ON d.[menu_order_id] = l.[menu_order_id]
                    INNER JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                    WHERE d.[menu_item_detail_id] = ? AND b.[user_id] = ?
                    """;
            int bookingId, menuOrderId, currentItemId, originalItemId;
            Integer comboId;
            String bookingStatus, prepStatus, source;
            try (PreparedStatement ps = conn.prepareStatement(checkSql)) {
                ps.setInt(1, detailId);
                ps.setInt(2, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy món ăn trong đơn đặt bàn của bạn.");
                    bookingId = rs.getInt("booking_id");
                    menuOrderId = rs.getInt("menu_order_id");
                    bookingStatus = rs.getNString("booking_status");
                    prepStatus = rs.getString("prep_status");
                    source = rs.getString("item_source");
                    currentItemId = rs.getInt("item_id");
                    Integer orig = getNullableInt(rs, "original_item_id");
                    originalItemId = orig != null ? orig : currentItemId;
                    comboId = getNullableInt(rs, "combo_id");
                }
            }
            if (!"PENDING".equalsIgnoreCase(bookingStatus) && !"CONFIRMED".equalsIgnoreCase(bookingStatus)) {
                throw new IllegalArgumentException("Chỉ có thể đổi món cho đơn đặt bàn đang PENDING hoặc CONFIRMED.");
            }
            if (!"PENDING".equalsIgnoreCase(prepStatus)) {
                throw new IllegalArgumentException("Món này bếp đã bắt đầu chế biến nên không thể đổi.");
            }
            if ("EXTRA_ITEM".equalsIgnoreCase(source) || comboId == null) {
                throw new IllegalArgumentException("Chỉ đổi được món nằm trong combo. Món gọi thêm thì hủy và gọi món khác.");
            }
            if (replacementItemId == currentItemId) {
                throw new IllegalArgumentException("Món này đang được chọn rồi.");
            }

            BigDecimal surcharge;
            String newSource;
            Integer newOriginal;
            BigDecimal unitPrice;
            String newName;
            if (replacementItemId == originalItemId) {
                // Doi lai dung mon goc cua combo -> bo doi mon, bo phu thu
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT [item_name], [unit_price] FROM [menu_items] WHERE [item_id] = ?")) {
                    ps.setInt(1, originalItemId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy món gốc của combo.");
                        newName = rs.getNString("item_name");
                        unitPrice = getBigDecimalOrZero(rs, "unit_price");
                    }
                }
                surcharge = BigDecimal.ZERO;
                newSource = "COMBO_DEFAULT";
                newOriginal = null;
            } else {
                SwapQuote q = quoteSwap(conn, comboId, originalItemId, replacementItemId);
                if (q == null) {
                    throw new IllegalArgumentException("Món này không đổi được: chỉ đổi sang món CÙNG LOẠI đang phục vụ, "
                            + "và combo phải cho phép đổi món này.");
                }
                surcharge = q.surchargePerUnit();
                newSource = "COMBO_SWAPPED";
                newOriginal = originalItemId;
                unitPrice = q.unitPrice();
                newName = q.itemName();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [item_id] = ?, [item_source] = ?, [unit_price] = ? WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, replacementItemId);
                ps.setString(2, newSource);
                ps.setBigDecimal(3, unitPrice);
                ps.setInt(4, detailId);
                ps.executeUpdate();
            }
            setSwapInfo(conn, detailId, newOriginal, surcharge);
            BigDecimal total = recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
            insertProgressLog(conn, bookingId, "MENU_SWAPPED",
                    "Khách hàng đổi món chi tiết #" + detailId + " sang " + newName
                            + (surcharge.signum() > 0 ? " (phụ thu " + surcharge.toBigInteger() + "đ/phần)" : "")
                            + ". Chi phí thực đơn: " + total.toBigInteger() + "đ.");
            return surcharge;
        });
    }

    public BigDecimal addExtraItemToBookingMenu(int userId, int bookingId, int itemId, int quantity) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            verifyEditableBookingOwner(conn, userId, bookingId);
            BigDecimal unitPrice;
            String itemName;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [item_name], [unit_price] FROM [menu_items] WHERE [item_id] = ? AND [status] = 'AVAILABLE'")) {
                ps.setInt(1, itemId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Món ăn không tồn tại hoặc đang hết hàng.");
                    itemName = rs.getNString("item_name");
                    unitPrice = getBigDecimalOrZero(rs, "unit_price");
                }
            }

            int menuOrderId = ensureBookingHasMenuOrder(conn, bookingId);
            upsertExtraItem(conn, menuOrderId, itemId, quantity, unitPrice, itemName);

            BigDecimal newMenuTotal = recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
            insertProgressLog(conn, bookingId, "MENU_EXTRA_ADDED",
                    "Khách hàng gọi thêm " + quantity + "x " + itemName + ". Tổng thực đơn mới: " + newMenuTotal + "đ.");
            return newMenuTotal;
        });
    }

    public BigDecimal removeItemFromBookingMenu(int userId, int detailId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String sql = """
                    SELECT b.[booking_id], b.[booking_status], d.[menu_order_id], d.[item_source], d.[prep_status]
                    FROM [booking_menu_item_details] d
                    INNER JOIN [booking_service_links] l ON d.[menu_order_id] = l.[menu_order_id]
                    INNER JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                    WHERE d.[menu_item_detail_id] = ? AND b.[user_id] = ?
                    """;
            int bookingId;
            int menuOrderId;
            String bookingStatus;
            String itemSource;
            String prepStatus;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, detailId);
                ps.setInt(2, userId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy món ăn cần xóa.");
                    bookingId = rs.getInt("booking_id");
                    menuOrderId = rs.getInt("menu_order_id");
                    bookingStatus = rs.getNString("booking_status");
                    itemSource = rs.getString("item_source");
                    prepStatus = rs.getString("prep_status");
                }
            }
            if (!"PENDING".equalsIgnoreCase(bookingStatus) && !"CONFIRMED".equalsIgnoreCase(bookingStatus)) {
                throw new IllegalArgumentException("Chỉ có thể xóa món trên đơn đang PENDING hoặc CONFIRMED.");
            }
            if (!"EXTRA_ITEM".equalsIgnoreCase(itemSource)) {
                throw new IllegalArgumentException("Không thể xóa món mặc định thuộc Combo (hãy dùng chức năng Đổi món nếu món cho phép đổi).");
            }
            if (!"PENDING".equalsIgnoreCase(prepStatus)) {
                throw new IllegalArgumentException("Bếp đã bắt đầu chế biến món này, không thể xóa.");
            }

            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_menu_item_details] WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, detailId);
                ps.executeUpdate();
            }

            return recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
        });
    }

    public void updateDietaryAndScheduleOnBooking(int userId, int bookingId, String servingScheduleNote,
                                                  String foodAllergies, boolean vegetarian,
                                                  String excludedIngredients, String seasoningRequest) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            verifyEditableBookingOwner(conn, userId, bookingId);
            int menuOrderId = ensureBookingHasMenuOrder(conn, bookingId);

            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_orders] SET [serving_schedule_note] = ? WHERE [menu_order_id] = ?")) {
                setNullableNString(ps, 1, servingScheduleNote);
                ps.setInt(2, menuOrderId);
                ps.executeUpdate();
            }

            Integer dietaryId = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [dietary_id] FROM [booking_dietary_requirements] WHERE [menu_order_id] = ?")) {
                ps.setInt(1, menuOrderId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) dietaryId = rs.getInt(1);
                }
            }
            if (dietaryId != null) {
                String upd = """
                        UPDATE [booking_dietary_requirements]
                        SET [food_allergies] = ?, [is_vegetarian] = ?, [excluded_ingredients] = ?, [seasoning_request] = ?
                        WHERE [dietary_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(upd)) {
                    setNullableNString(ps, 1, foodAllergies);
                    ps.setBoolean(2, vegetarian);
                    setNullableNString(ps, 3, excludedIngredients);
                    setNullableNString(ps, 4, seasoningRequest);
                    ps.setInt(5, dietaryId);
                    ps.executeUpdate();
                }
            } else {
                String ins = """
                        INSERT INTO [booking_dietary_requirements]
                            ([menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request])
                        VALUES (?, ?, ?, ?, ?)
                        """;
                try (PreparedStatement ps = conn.prepareStatement(ins)) {
                    ps.setInt(1, menuOrderId);
                    setNullableNString(ps, 2, foodAllergies);
                    ps.setBoolean(3, vegetarian);
                    setNullableNString(ps, 4, excludedIngredients);
                    setNullableNString(ps, 5, seasoningRequest);
                    ps.executeUpdate();
                }
            }

            insertProgressLog(conn, bookingId, "DIETARY_UPDATED",
                    "Khách hàng cập nhật yêu cầu phục vụ/dị ứng cho bếp.");
        });
    }

    public BigDecimal confirmBookingMenuAndSyncBill(int userId, int bookingId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            verifyEditableBookingOwner(conn, userId, bookingId);
            Integer menuOrderId = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [menu_order_id] FROM [booking_service_links] WHERE [booking_id] = ?")) {
                ps.setInt(1, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) menuOrderId = getNullableInt(rs, "menu_order_id");
                }
            }
            if (menuOrderId == null) {
                throw new IllegalArgumentException("Đơn đặt bàn này chưa có thực đơn để xác nhận.");
            }
            BigDecimal total = recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
            insertProgressLog(conn, bookingId, "MENU_CONFIRMED",
                    "Khách hàng xác nhận danh sách món ăn & đồng bộ hóa đơn (Chi phí thực đơn: " + total + "đ).");
            return total;
        });
    }

    // ===================== GOI MON TAI BAN (NHAN VIEN / QUAN LY) =====================

    /** Danh sach mon da goi cua don (de nhan vien xem & len mon). */
    public List<Map<String, Object>> findBookingMenuLines(int bookingId) throws SQLException {
        String sql = """
                SELECT d.[menu_item_detail_id], d.[quantity], d.[unit_price], d.[item_source], d.[prep_status], d.[option_note],
                       mi.[item_name], ISNULL(d.[swap_surcharge], 0) AS swap_surcharge, om.[item_name] AS original_item_name,
                       d.[extra_combo_batch], ISNULL(d.[combo_line_amount], 0) AS combo_line_amount, xc.[combo_name] AS extra_combo_name
                FROM [booking_service_links] l
                INNER JOIN [booking_menu_item_details] d ON d.[menu_order_id] = l.[menu_order_id]
                INNER JOIN [menu_items] mi ON d.[item_id] = mi.[item_id]
                LEFT JOIN [menu_items] om ON om.[item_id] = d.[original_item_id]
                LEFT JOIN [couple_combos] xc ON xc.[combo_id] = d.[extra_combo_id]
                WHERE l.[booking_id] = ?
                ORDER BY d.[menu_item_detail_id] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("detailId", rs.getInt("menu_item_detail_id"));
                    m.put("itemName", rs.getNString("item_name"));
                    m.put("quantity", rs.getInt("quantity"));
                    m.put("unitPrice", getBigDecimalOrZero(rs, "unit_price"));
                    // Mon trong combo da tinh trong gia combo -> chi tinh phu thu doi mon (neu doi sang mon dat hon);
                    // mon goi them tinh so luong x don gia (giong recalcMenu)
                    String source = rs.getString("item_source");
                    boolean inCombo = !"EXTRA_ITEM".equalsIgnoreCase(source);
                    m.put("inCombo", inCombo);
                    BigDecimal qtyBd = BigDecimal.valueOf(rs.getInt("quantity"));
                    BigDecimal swapSurcharge = getBigDecimalOrZero(rs, "swap_surcharge");
                    m.put("swapSurcharge", inCombo ? swapSurcharge : BigDecimal.ZERO);
                    m.put("swappedFrom", inCombo ? rs.getNString("original_item_name") : null);
                    boolean comboExtra = "COMBO_EXTRA".equalsIgnoreCase(source);
                    m.put("lineTotal", comboExtra ? getBigDecimalOrZero(rs, "combo_line_amount")
                            : inCombo ? swapSurcharge.multiply(qtyBd)
                            : getBigDecimalOrZero(rs, "unit_price").multiply(qtyBd));
                    m.put("comboExtra", comboExtra);
                    m.put("extraComboName", rs.getNString("extra_combo_name"));
                    m.put("extraComboBatch", getNullableInt(rs, "extra_combo_batch"));
                    m.put("itemSource", source);
                    m.put("prepStatus", rs.getString("prep_status"));
                    m.put("optionNote", rs.getNString("option_note"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /**
     * Goi them combo tai ban (nhieu combo, moi combo nhieu suat): moi suat ghi cac mon cua combo voi nguon COMBO_EXTRA,
     * dong dau lo mang ca gia lo (gia combo hien hanh x so suat) -> tong hoa don dung, khong chia le gia cho tung mon.
     * @return so loai combo da them
     */
    public int addCombosByStaff(int bookingId, int[] comboIds, int[] counts, int actorStaffId) throws SQLException {
        if (comboIds == null || counts == null) return 0;
        return DBContext.executeInTransaction(conn -> {
            verifyServingBooking(conn, bookingId);
            int menuOrderId = ensureBookingHasMenuOrder(conn, bookingId);
            int added = 0;
            for (int i = 0; i < comboIds.length && i < counts.length; i++) {
                int n = counts[i];
                if (comboIds[i] <= 0 || n <= 0) continue;
                if (n > 20) throw new IllegalArgumentException("Mỗi combo gọi tối đa 20 suất.");
                CoupleCombo cc = null;
                try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [couple_combos] WHERE [combo_id] = ? AND [status] = 'ACTIVE'")) {
                    ps.setInt(1, comboIds[i]);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            cc = new CoupleCombo();
                            cc.setComboName(rs.getNString("combo_name"));
                            cc.setComboPrice(getBigDecimalOrZero(rs, "combo_price"));
                            cc.setPromotionalPrice(rs.getBigDecimal("promotional_price"));
                            cc.setPromoStartDate(getLocalDate(rs, "promo_start_date"));
                            cc.setPromoEndDate(getLocalDate(rs, "promo_end_date"));
                        }
                    }
                }
                if (cc == null) throw new IllegalArgumentException("Combo không tồn tại hoặc đã ngừng bán.");
                List<int[]> parts = new ArrayList<>();
                List<BigDecimal> prices = new ArrayList<>();
                try (PreparedStatement ps = conn.prepareStatement("""
                        SELECT cd.[item_id], cd.[quantity], m.[unit_price] FROM [combo_details] cd
                        INNER JOIN [menu_items] m ON m.[item_id] = cd.[item_id]
                        WHERE cd.[combo_id] = ? ORDER BY cd.[combo_detail_id]
                        """)) {
                    ps.setInt(1, comboIds[i]);
                    try (ResultSet rs = ps.executeQuery()) {
                        while (rs.next()) {
                            parts.add(new int[]{rs.getInt("item_id"), Math.max(1, rs.getInt("quantity"))});
                            prices.add(getBigDecimalOrZero(rs, "unit_price"));
                        }
                    }
                }
                if (parts.isEmpty()) throw new IllegalArgumentException("Combo " + cc.getComboName() + " chưa có món nào.");
                BigDecimal amount = cc.getEffectivePrice().multiply(BigDecimal.valueOf(n));
                Integer batch = null;
                for (int k = 0; k < parts.size(); k++) {
                    try (PreparedStatement ps = conn.prepareStatement("""
                            INSERT INTO [booking_menu_item_details]
                                ([menu_order_id], [item_id], [quantity], [unit_price], [item_source], [prep_status],
                                 [extra_combo_id], [extra_combo_batch], [combo_line_amount])
                            OUTPUT INSERTED.[menu_item_detail_id]
                            VALUES (?, ?, ?, ?, 'COMBO_EXTRA', 'PENDING', ?, ?, ?)
                            """)) {
                        ps.setInt(1, menuOrderId);
                        ps.setInt(2, parts.get(k)[0]);
                        ps.setInt(3, parts.get(k)[1] * n);
                        ps.setBigDecimal(4, prices.get(k));
                        ps.setInt(5, comboIds[i]);
                        setNullableInt(ps, 6, batch);
                        ps.setBigDecimal(7, k == 0 ? amount : BigDecimal.ZERO);
                        try (ResultSet rs = ps.executeQuery()) {
                            rs.next();
                            if (batch == null) batch = rs.getInt(1);
                        }
                    }
                }
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_menu_item_details] SET [extra_combo_batch] = ? WHERE [menu_item_detail_id] = ?")) {
                    ps.setInt(1, batch);
                    ps.setInt(2, batch);
                    ps.executeUpdate();
                }
                insertProgressLog(conn, bookingId, "MENU_EXTRA_ADDED", "Nhân viên gọi thêm " + n + " suất combo " + cc.getComboName() + " tại bàn.");
                logStaffAudit(conn, actorStaffId, "ADD_MENU_ITEM", "bookings", bookingId,
                        "Gọi thêm " + n + " suất combo " + cc.getComboName() + " cho đơn #" + bookingId);
                added++;
            }
            if (added > 0) recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
            return added;
        });
    }

    /** Huy ca lo combo goi them (khi moi mon cua lo deu chua len). Tra ve ten combo. */
    public String removeExtraComboByStaff(int bookingId, int detailId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            verifyServingBooking(conn, bookingId);
            Integer batch = null, menuOrderId = null;
            String name = null;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT d.[extra_combo_batch], d.[menu_order_id], c.[combo_name] FROM [booking_menu_item_details] d
                    INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                    LEFT JOIN [couple_combos] c ON c.[combo_id] = d.[extra_combo_id]
                    WHERE d.[menu_item_detail_id] = ? AND l.[booking_id] = ? AND d.[item_source] = 'COMBO_EXTRA'
                    """)) {
                ps.setInt(1, detailId);
                ps.setInt(2, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) { batch = getNullableInt(rs, "extra_combo_batch"); menuOrderId = rs.getInt("menu_order_id"); name = rs.getNString("combo_name"); }
                }
            }
            if (batch == null) throw new IllegalArgumentException("Không tìm thấy combo gọi thêm của đơn này.");
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT COUNT(*) FROM [booking_menu_item_details] WHERE [extra_combo_batch] = ? AND ISNULL([prep_status], 'PENDING') = 'COMPLETED'")) {
                ps.setInt(1, batch);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) throw new IllegalArgumentException("Combo đã có món lên cho khách, không hủy được.");
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_menu_item_details] WHERE [extra_combo_batch] = ?")) {
                ps.setInt(1, batch);
                ps.executeUpdate();
            }
            recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
            insertProgressLog(conn, bookingId, "MENU_EXTRA_REMOVED", "Nhân viên hủy combo gọi thêm " + name + ".");
            logStaffAudit(conn, actorStaffId, "REMOVE_MENU_ITEM", "bookings", bookingId, "Hủy combo gọi thêm " + name + " của đơn #" + bookingId);
            return name;
        });
    }

    /** Nhan vien goi them mon cho ban dang phuc vu (don CONFIRMED / ARRIVED). */
    public BigDecimal addExtraItemByStaff(int bookingId, int itemId, int quantity, int actorStaffId) throws SQLException {
        return addExtraItemByStaff(bookingId, itemId, quantity, null, actorStaffId);
    }

    public BigDecimal addExtraItemByStaff(int bookingId, int itemId, int quantity, String optionNote, int actorStaffId) throws SQLException {
        if (quantity < 1 || quantity > 50) throw new IllegalArgumentException("Số lượng món không hợp lệ.");
        String cleanNote = normalizeOptionNote(optionNote);
        return DBContext.executeInTransaction(conn -> {
            verifyServingBooking(conn, bookingId);
            BigDecimal total = insertOrMergeExtraItemInTx(conn, bookingId, itemId, quantity, cleanNote, actorStaffId);
            return total;
        });
    }

    /** Goi nhieu mon cung luc kem tuy chon (option) trong 1 transaction. */
    public int addExtraItemsBatchByStaff(int bookingId, int[] itemIds, int[] quantities, String[] optionNotes,
                                         int actorStaffId) throws SQLException {
        if (itemIds == null || quantities == null) return 0;
        return DBContext.executeInTransaction(conn -> {
            verifyServingBooking(conn, bookingId);
            int added = 0;
            for (int i = 0; i < itemIds.length && i < quantities.length; i++) {
                int q = quantities[i];
                if (itemIds[i] <= 0 || q <= 0) continue;
                String note = optionNotes != null && i < optionNotes.length ? normalizeOptionNote(optionNotes[i]) : null;
                insertOrMergeExtraItemInTx(conn, bookingId, itemIds[i], q, note, actorStaffId);
                added++;
            }
            return added;
        });
    }

    private static String normalizeOptionNote(String raw) {
        if (raw == null) return null;
        String t = raw.trim();
        if (t.isEmpty()) return null;
        return t.length() > 200 ? t.substring(0, 200) : t;
    }

    private BigDecimal insertOrMergeExtraItemInTx(Connection conn, int bookingId, int itemId, int quantity,
                                                  String cleanNote, int actorStaffId) throws SQLException {
        if (quantity < 1 || quantity > MAX_LINE_QTY) throw new IllegalArgumentException("Số lượng món không hợp lệ.");
        BigDecimal unitPrice;
        String itemName;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [item_name], [unit_price] FROM [menu_items] WHERE [item_id] = ? AND [status] = 'AVAILABLE'")) {
            ps.setInt(1, itemId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Món ăn không tồn tại hoặc đang hết hàng.");
                itemName = rs.getNString("item_name");
                unitPrice = getBigDecimalOrZero(rs, "unit_price");
            }
        }
        int menuOrderId = ensureBookingHasMenuOrder(conn, bookingId);
        boolean merged = upsertExtraItem(conn, menuOrderId, itemId, quantity, unitPrice, itemName, cleanNote);
        BigDecimal total = recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
        String noteSuffix = cleanNote != null ? " [" + cleanNote + "]" : "";
        insertProgressLog(conn, bookingId, "MENU_EXTRA_ADDED",
                "Nhân viên gọi thêm " + quantity + "x " + itemName + noteSuffix + " tại bàn"
                        + (merged ? " (cộng dồn vào món chưa lên bếp)." : "."));
        logStaffAudit(conn, actorStaffId, "ADD_MENU_ITEM", "bookings", bookingId,
                "Gọi thêm " + quantity + "x " + itemName + noteSuffix + " cho đơn #" + bookingId + (merged ? " (cộng dồn)" : ""));
        return total;
    }

    /** So phan toi da cua 1 dong mon goi them. */
    public static final int MAX_LINE_QTY = 50;

    /**
     * Goi trung mon (chuan iPOS): neu trong cung phieu goi mon da co dong cung mon, la mon goi them,
     * CHUA len bep (PENDING), cung don gia va cung ghi chu tuy chon -> cong don so luong vao dong do.
     * @return true neu da cong don vao dong cu
     */
    private static boolean upsertExtraItem(Connection conn, int menuOrderId, int itemId, int quantity,
                                           BigDecimal unitPrice, String itemName) throws SQLException {
        return upsertExtraItem(conn, menuOrderId, itemId, quantity, unitPrice, itemName, null);
    }

    private static boolean upsertExtraItem(Connection conn, int menuOrderId, int itemId, int quantity,
                                           BigDecimal unitPrice, String itemName, String optionNote) throws SQLException {
        if (quantity < 1 || quantity > MAX_LINE_QTY) throw new IllegalArgumentException("Số lượng món không hợp lệ.");
        Integer detailId = null;
        int oldQty = 0;
        String noteKey = optionNote == null ? "" : optionNote;
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT TOP 1 [menu_item_detail_id], [quantity]
                FROM [booking_menu_item_details] WITH (UPDLOCK, HOLDLOCK)
                WHERE [menu_order_id] = ? AND [item_id] = ? AND [item_source] = 'EXTRA_ITEM'
                  AND [prep_status] = 'PENDING' AND [unit_price] = ?
                  AND ISNULL([option_note], N'') = ?
                ORDER BY [menu_item_detail_id] DESC
                """)) {
            ps.setInt(1, menuOrderId);
            ps.setInt(2, itemId);
            ps.setBigDecimal(3, unitPrice);
            ps.setNString(4, noteKey);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    detailId = rs.getInt("menu_item_detail_id");
                    oldQty = rs.getInt("quantity");
                }
            }
        }
        if (detailId != null) {
            if (oldQty + quantity > MAX_LINE_QTY) {
                throw new IllegalArgumentException("Món " + itemName + " đã gọi " + oldQty + " phần, chỉ được gọi thêm tối đa "
                        + Math.max(0, MAX_LINE_QTY - oldQty) + " phần (tối đa " + MAX_LINE_QTY + " phần mỗi món).");
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [quantity] = [quantity] + ? WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, quantity);
                ps.setInt(2, detailId);
                ps.executeUpdate();
            }
            return true;
        }
        try (PreparedStatement ps = conn.prepareStatement("""
                INSERT INTO [booking_menu_item_details]
                    ([menu_order_id], [item_id], [quantity], [unit_price], [item_source], [prep_status], [option_note])
                VALUES (?, ?, ?, ?, 'EXTRA_ITEM', 'PENDING', ?)
                """)) {
            ps.setInt(1, menuOrderId);
            ps.setInt(2, itemId);
            ps.setInt(3, quantity);
            ps.setBigDecimal(4, unitPrice);
            setNullableNString(ps, 5, optionNote);
            ps.executeUpdate();
        }
        return false;
    }

    /**
     * Nut [-] / [+] chuan iPOS: tang / giam so phan cua 1 mon goi them CHUA len bep (EXTRA_ITEM + PENDING).
     * Giam ve 0 -> xoa dong mon. Mon thuoc Combo hoac bep da lam -> tu choi.
     * @return so luong moi (0 = da xoa dong mon)
     */
    public int updateExtraItemQuantityByStaff(int bookingId, int detailId, int delta, int actorStaffId) throws SQLException {
        if (delta == 0 || Math.abs(delta) > MAX_LINE_QTY) throw new IllegalArgumentException("Số lượng thay đổi không hợp lệ.");
        return DBContext.executeInTransaction(conn -> {
            verifyServingBooking(conn, bookingId);
            Integer menuOrderId = null;
            String itemSource = null, prepStatus = null, itemName = null;
            int qty = 0;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT d.[menu_order_id], d.[item_source], d.[prep_status], d.[quantity], mi.[item_name]
                    FROM [booking_menu_item_details] d WITH (UPDLOCK)
                    INNER JOIN [booking_service_links] l ON d.[menu_order_id] = l.[menu_order_id]
                    INNER JOIN [menu_items] mi ON mi.[item_id] = d.[item_id]
                    WHERE d.[menu_item_detail_id] = ? AND l.[booking_id] = ?
                    """)) {
                ps.setInt(1, detailId);
                ps.setInt(2, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        menuOrderId = rs.getInt("menu_order_id");
                        itemSource = rs.getString("item_source");
                        prepStatus = rs.getString("prep_status");
                        qty = rs.getInt("quantity");
                        itemName = rs.getNString("item_name");
                    }
                }
            }
            if (menuOrderId == null) throw new IllegalArgumentException("Không tìm thấy món cần sửa số lượng.");
            if (!"EXTRA_ITEM".equalsIgnoreCase(itemSource)) {
                throw new IllegalArgumentException("Món " + itemName + " thuộc Combo, không đổi số lượng tại đây.");
            }
            if (!"PENDING".equalsIgnoreCase(prepStatus)) {
                throw new IllegalArgumentException("Bếp đã nhận món " + itemName + ", không thể sửa số lượng. Hãy gọi thêm món mới.");
            }
            int newQty = qty + delta;
            if (newQty > MAX_LINE_QTY) {
                throw new IllegalArgumentException("Mỗi món tối đa " + MAX_LINE_QTY + " phần.");
            }
            if (newQty <= 0) {
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_menu_item_details] WHERE [menu_item_detail_id] = ?")) {
                    ps.setInt(1, detailId);
                    ps.executeUpdate();
                }
                newQty = 0;
            } else {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [booking_menu_item_details] SET [quantity] = ? WHERE [menu_item_detail_id] = ?")) {
                    ps.setInt(1, newQty);
                    ps.setInt(2, detailId);
                    ps.executeUpdate();
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE_MENU_QTY", "bookings", bookingId,
                    "Đổi số lượng " + itemName + ": " + qty + " -> " + newQty + " (đơn #" + bookingId + ")");
            recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
            return newQty;
        });
    }

    /** Nhan vien xoa mon goi them khi bep chua che bien. */
    public BigDecimal removeExtraItemByStaff(int bookingId, int detailId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            verifyServingBooking(conn, bookingId);
            Integer menuOrderId = null;
            String itemSource = null;
            String prepStatus = null;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT d.[menu_order_id], d.[item_source], d.[prep_status]
                    FROM [booking_menu_item_details] d
                    INNER JOIN [booking_service_links] l ON d.[menu_order_id] = l.[menu_order_id]
                    WHERE d.[menu_item_detail_id] = ? AND l.[booking_id] = ?
                    """)) {
                ps.setInt(1, detailId);
                ps.setInt(2, bookingId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        menuOrderId = rs.getInt("menu_order_id");
                        itemSource = rs.getString("item_source");
                        prepStatus = rs.getString("prep_status");
                    }
                }
            }
            if (menuOrderId == null) throw new IllegalArgumentException("Không tìm thấy món cần xóa.");
            if (!"EXTRA_ITEM".equalsIgnoreCase(itemSource)) {
                throw new IllegalArgumentException("Không thể xóa món thuộc Combo.");
            }
            if (!"PENDING".equalsIgnoreCase(prepStatus)) {
                throw new IllegalArgumentException("Bếp đã chế biến món này, không thể xóa.");
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_menu_item_details] WHERE [menu_item_detail_id] = ?")) {
                ps.setInt(1, detailId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "REMOVE_MENU_ITEM", "bookings", bookingId, "Xóa món gọi thêm #" + detailId);
            return recalculateMenuOrderAndSyncBill(conn, bookingId, menuOrderId);
        });
    }

    private void verifyServingBooking(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [booking_status] FROM [bookings] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn.");
                String st = rs.getNString("booking_status");
                if (!"CONFIRMED".equalsIgnoreCase(st) && !"ARRIVED".equalsIgnoreCase(st)) {
                    throw new IllegalArgumentException("Chỉ gọi món cho bàn đã xác nhận hoặc đang phục vụ.");
                }
            }
        }
    }

    private void verifyEditableBookingOwner(Connection conn, int userId, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [booking_status] FROM [bookings] WHERE [booking_id] = ? AND [user_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.setInt(2, userId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn thuộc tài khoản của bạn.");
                String st = rs.getNString("booking_status");
                if (!"PENDING".equalsIgnoreCase(st) && !"CONFIRMED".equalsIgnoreCase(st)) {
                    throw new IllegalArgumentException("Chỉ có thể chỉnh sửa thực đơn khi đơn ở trạng thái PENDING hoặc CONFIRMED.");
                }
            }
        }
    }

    private boolean hasServiceLink(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT 1 FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) { return rs.next(); }
        }
    }

    private int ensureBookingHasMenuOrder(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [menu_order_id] FROM [booking_service_links] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    Integer id = getNullableInt(rs, "menu_order_id");
                    if (id != null) return id;
                }
            }
        }
        int newOrderId;
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [booking_menu_orders] ([combo_id], [serving_schedule_note], [total_menu_price]) VALUES (NULL, NULL, 0)",
                Statement.RETURN_GENERATED_KEYS)) {
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Failed creating empty booking_menu_orders.");
                newOrderId = keys.getInt(1);
            }
        }
        if (hasServiceLink(conn, bookingId)) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_service_links] SET [menu_order_id] = ? WHERE [booking_id] = ?")) {
                ps.setInt(1, newOrderId);
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }
        } else {
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [booking_service_links] ([booking_id], [menu_order_id]) VALUES (?, ?)")) {
                ps.setInt(1, bookingId);
                ps.setInt(2, newOrderId);
                ps.executeUpdate();
            }
        }
        return newOrderId;
    }

    private BigDecimal recalculateMenuOrderAndSyncBill(Connection conn, int bookingId, int menuOrderId) throws SQLException {
        BigDecimal comboCost = BigDecimal.ZERO;
        Integer comboId = null;
        try (PreparedStatement ps = conn.prepareStatement("SELECT [combo_id] FROM [booking_menu_orders] WHERE [menu_order_id] = ?")) {
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) comboId = getNullableInt(rs, "combo_id");
            }
        }
        if (comboId != null) {
            try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [couple_combos] WHERE [combo_id] = ?")) {
                ps.setInt(1, comboId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        CoupleCombo cc = new CoupleCombo();
                        cc.setComboPrice(getBigDecimalOrZero(rs, "combo_price"));
                        cc.setPromotionalPrice(rs.getBigDecimal("promotional_price"));
                        cc.setPromoStartDate(getLocalDate(rs, "promo_start_date"));
                        cc.setPromoEndDate(getLocalDate(rs, "promo_end_date"));
                        comboCost = cc.getEffectivePrice();
                    }
                }
            }
        }

        BigDecimal extrasCost = BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement(
                MENU_EXTRAS_COST_SQL)) { // mon goi them + phu thu doi mon
            ps.setInt(1, menuOrderId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) extrasCost = rs.getBigDecimal(1) != null ? rs.getBigDecimal(1) : BigDecimal.ZERO;
            }
        }

        BigDecimal totalMenu = comboCost.add(extrasCost);
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_menu_orders] SET [total_menu_price] = ? WHERE [menu_order_id] = ?")) {
            ps.setBigDecimal(1, totalMenu);
            ps.setInt(2, menuOrderId);
            ps.executeUpdate();
        }
        syncBookingBillMenuCost(conn, bookingId, totalMenu);
        return totalMenu;
    }

    private static String vndText(BigDecimal v) {
        return String.format("%,d", (v == null ? BigDecimal.ZERO : v).longValue()).replace(',', '.') + " đ";
    }

    private void syncBookingBillMenuCost(Connection conn, int bookingId, BigDecimal menuCost) throws SQLException {
        BigDecimal depositPercent = new BigDecimal("30.00");
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT ISNULL(rp.[deposit_requirement_percent], 30.00) AS deposit_pct
                FROM [bookings] b
                LEFT JOIN [restaurant_policies] rp ON b.[restaurant_id] = rp.[restaurant_id]
                WHERE b.[booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) depositPercent = getBigDecimalOrZero(rs, "deposit_pct");
            }
        }

        BigDecimal paidTotal = BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT ISNULL(SUM([amount]), 0) FROM [booking_payments] WHERE [booking_id] = ? AND [payment_status] = 'PAID'")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && rs.getBigDecimal(1) != null) paidTotal = rs.getBigDecimal(1);
            }
        }

        BigDecimal oldTotal = BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [total_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) oldTotal = getBigDecimalOrZero(rs, "total_amount");
            }
        }

        String updTotal = """
                UPDATE [booking_bill_summaries]
                SET [menu_cost] = ?,
                    [total_amount] = CASE WHEN ([table_surcharge] + [decor_cost] + [cake_cost] + [gift_cost] + ? + [photography_cost] - [discount_amount]) > 0
                                          THEN ([table_surcharge] + [decor_cost] + [cake_cost] + [gift_cost] + ? + [photography_cost] - [discount_amount])
                                          ELSE 0 END
                WHERE [booking_id] = ?
                """;
        try (PreparedStatement ps = conn.prepareStatement(updTotal)) {
            ps.setBigDecimal(1, menuCost);
            ps.setBigDecimal(2, menuCost);
            ps.setBigDecimal(3, menuCost);
            ps.setInt(4, bookingId);
            ps.executeUpdate();
        }
        // Ma giam gia da ap: tinh lai theo gia tri moi (duoi muc toi thieu -> khong con giam)
        new CouponDAO().resyncDiscountInTransaction(conn, bookingId);

        BigDecimal newTotal = BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [total_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) newTotal = getBigDecimalOrZero(rs, "total_amount");
            }
        }
        // Bot mon lam tong thap hon so tien khach da tra -> chan (truoc day tien thua bi "nuot", khong ai hoan)
        if (newTotal.compareTo(oldTotal) < 0 && paidTotal.compareTo(newTotal) > 0) {
            throw new IllegalArgumentException("Khách đã thanh toán " + vndText(paidTotal) + ", nhiều hơn tổng đơn sau khi bớt ("
                    + vndText(newTotal) + "). Không thể bớt món này; vui lòng liên hệ nhà hàng để được hỗ trợ hoàn tiền.");
        }
        BigDecimal currentDeposit = BigDecimal.ZERO;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [deposit_amount] FROM [booking_bill_summaries] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) currentDeposit = getBigDecimalOrZero(rs, "deposit_amount");
            }
        }
        // Don khong yeu cau coc (dat trong ngay / tai quay) thi giu tien coc = 0 khi goi them mon
        BigDecimal newDeposit = currentDeposit.signum() == 0
                ? BigDecimal.ZERO
                : newTotal.multiply(depositPercent).divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP);
        BigDecimal newRemaining = newTotal.subtract(paidTotal).max(BigDecimal.ZERO);

        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [booking_bill_summaries] SET [deposit_amount] = ?, [remaining_amount] = ? WHERE [booking_id] = ?")) {
            ps.setBigDecimal(1, newDeposit);
            ps.setBigDecimal(2, newRemaining);
            ps.setInt(3, bookingId);
            ps.executeUpdate();
        }
    }

    private void insertProgressLog(Connection conn, int bookingId, String step, String note) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, ?, ?)")) {
            ps.setInt(1, bookingId);
            ps.setNString(2, step);
            ps.setNString(3, note);
            ps.executeUpdate();
        }
    }

    // ---------- Kitchen Queue ----------

    public List<Map<String, Object>> findKitchenQueue(String prepStatusFilter) throws SQLException {
        return findKitchenQueue(null, prepStatusFilter, null);
    }

    public List<Map<String, Object>> findKitchenQueue(String prepStatusFilter, String keyword) throws SQLException {
        return findKitchenQueue(null, prepStatusFilter, keyword);
    }

    // Sắp xếp ưu tiên: PENDING (Chờ làm) -> PREPARING (Đang chế biến) -> SERVED (Đã lên món)
    public List<Map<String, Object>> findKitchenQueue(Integer restaurantId, String prepStatusFilter, String keyword) throws SQLException {
        // Tien do bep tu dong theo don: chua check-in = Cho lam, khach da ngoi = Dang lam, da bam len mon = Da xong
        String eff = EventOperationsDAO.menuProgressSql("d", "b");
        StringBuilder sql = new StringBuilder("""
                SELECT d.[menu_item_detail_id], d.[quantity], d.[unit_price], d.[item_source],
                       d.[serving_time_note], """ + eff + """
                 AS [eff_status],
                       m.[item_name], m.[allergen_ingredients],
                       b.[booking_id], b.[booking_status],
                       b.[booking_code], b.[booking_date], b.[booker_name], r.[restaurant_name],
                       o.[serving_schedule_note],
                       dr.[food_allergies], dr.[is_vegetarian], dr.[excluded_ingredients], dr.[seasoning_request],
                       MAX(d.[menu_item_detail_id]) OVER (PARTITION BY COALESCE(b.[booking_id], -o.[menu_order_id])) AS [latest_in_booking]
                FROM [booking_menu_item_details] d
                INNER JOIN [booking_menu_orders] o ON d.[menu_order_id] = o.[menu_order_id]
                INNER JOIN [menu_items] m ON d.[item_id] = m.[item_id]
                LEFT JOIN [booking_service_links] l ON o.[menu_order_id] = l.[menu_order_id]
                LEFT JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                LEFT JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                LEFT JOIN [booking_dietary_requirements] dr ON o.[menu_order_id] = dr.[menu_order_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND (b.[restaurant_id] = ? OR m.[restaurant_id] = ?) ");
            params.add(restaurantId);
            params.add(restaurantId);
        }
        if (prepStatusFilter != null && !prepStatusFilter.isBlank()) {
            sql.append(" AND (").append(eff).append(") = ? ");
            params.add(prepStatusFilter.trim().toUpperCase());
        } else {
            // Mac dinh an mon cua don da huy / khong den
            sql.append(" AND (").append(eff).append(") <> 'CANCELLED' ");
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (b.[booking_code] LIKE ? OR b.[booker_name] LIKE ? OR m.[item_name] LIKE ? OR r.[restaurant_name] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw); params.add(kw);
        }
        // Don moi nhat len dau: xep theo lan goi mon gan nhat cua moi don (dat moi hoac vua goi them mon
        // deu nhay len tren cung), cac mon cung don dung lien nhau, mon goi sau nam tren
        sql.append(" ORDER BY [latest_in_booking] DESC, d.[menu_item_detail_id] DESC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindDynamic(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("detailId", rs.getInt("menu_item_detail_id"));
                    row.put("quantity", rs.getInt("quantity"));
                    row.put("itemSource", rs.getString("item_source"));
                    String note = rs.getNString("serving_time_note");
                    if (note == null || note.isBlank()) note = rs.getNString("serving_schedule_note");
                    row.put("servingTimeNote", note);
                    row.put("prepStatus", rs.getString("eff_status"));
                    row.put("bookingId", rs.getObject("booking_id") != null ? rs.getInt("booking_id") : null);
                    row.put("bookingStatus", rs.getString("booking_status"));
                    row.put("itemName", rs.getNString("item_name"));
                    row.put("itemAllergens", rs.getNString("allergen_ingredients"));
                    row.put("bookingCode", rs.getString("booking_code"));
                    row.put("bookingDate", getLocalDate(rs, "booking_date"));
                    row.put("bookerName", rs.getNString("booker_name"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("foodAllergies", rs.getNString("food_allergies"));
                    row.put("vegetarian", rs.getBoolean("is_vegetarian"));
                    row.put("excludedIngredients", rs.getNString("excluded_ingredients"));
                    row.put("seasoningRequest", rs.getNString("seasoning_request"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    public void updateKitchenPrepStatus(int detailId, String prepStatus, int actorStaffId) throws SQLException {
        setMenuItemServed(null, detailId, "COMPLETED".equalsIgnoreCase(prepStatus), actorStaffId);
    }

    /**
     * Len mon (served = true) hoac hoan tac (false) cho 1 dong mon. Chi lam duoc khi khach da check-in (ARRIVED):
     * truoc do mon hien "Cho lam", khach ngoi vao ban thi "Dang lam", len mon xong thi "Da xong".
     * Sau khi doi, hang muc "Bep / thuc don" cua don tu dong khop (het mon chua len -> da xong).
     * @param expectedBookingId neu khac null: mon phai thuoc don nay (goi tu trang chi tiet don)
     * @return ten mon
     */
    public String setMenuItemServed(Integer expectedBookingId, int detailId, boolean served, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            Integer bookingId = null;
            String status = null, itemName = null, prep = null;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT b.[booking_id], b.[booking_status], m.[item_name], d.[prep_status]
                    FROM [booking_menu_item_details] d WITH (UPDLOCK)
                    INNER JOIN [menu_items] m ON m.[item_id] = d.[item_id]
                    LEFT JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                    LEFT JOIN [bookings] b ON b.[booking_id] = l.[booking_id]
                    WHERE d.[menu_item_detail_id] = ?
                    """)) {
                ps.setInt(1, detailId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy món #" + detailId + ".");
                    bookingId = rs.getObject(1) != null ? rs.getInt(1) : null;
                    status = rs.getString(2);
                    itemName = rs.getNString(3);
                    prep = rs.getString(4);
                }
            }
            if (bookingId == null) throw new IllegalArgumentException("Món này chưa gắn với đơn đặt bàn nào.");
            if (expectedBookingId != null && !expectedBookingId.equals(bookingId)) {
                throw new IllegalArgumentException("Món không thuộc đơn này.");
            }
            if (!"ARRIVED".equalsIgnoreCase(status)) {
                throw new IllegalArgumentException("COMPLETED".equalsIgnoreCase(status)
                        ? "Đơn đã hoàn tất, món đã tính là đã xong."
                        : "Khách chưa check-in nên món đang ở trạng thái Chờ làm. Chỉ lên món khi khách đã ngồi vào bàn.");
            }
            if (served == "COMPLETED".equalsIgnoreCase(prep)) {
                throw new IllegalArgumentException(served ? "Món \"" + itemName + "\" đã lên rồi." : "Món \"" + itemName + "\" chưa lên.");
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [booking_menu_item_details] SET [prep_status] = ? WHERE [menu_item_detail_id] = ?")) {
                ps.setString(1, served ? "COMPLETED" : "PENDING");
                ps.setInt(2, detailId);
                ps.executeUpdate();
            }
            EventOperationsDAO.syncMenuChecklist(conn, bookingId, actorStaffId);
            if (served) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'MENU_SERVED', ?)")) {
                    ps.setInt(1, bookingId);
                    ps.setNString(2, "Đã lên món: " + itemName);
                    ps.executeUpdate();
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "booking_menu_item_details", detailId,
                    (served ? "Lên món " : "Hoàn tác lên món ") + itemName + " (đơn #" + bookingId + ")");
            return itemName;
        });
    }

    /** Len tat ca cac mon chua len cua don (chi ap dung khi khach dang ngoi ARRIVED). */
    public int markAllMenuItemsServed(int bookingId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            int updated;
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE d SET d.[prep_status] = 'COMPLETED'
                    FROM [booking_menu_item_details] d
                    INNER JOIN [booking_menu_orders] o ON o.[menu_order_id] = d.[menu_order_id]
                    INNER JOIN [booking_service_links] l ON l.[menu_order_id] = o.[menu_order_id]
                    INNER JOIN [bookings] b ON b.[booking_id] = l.[booking_id]
                    WHERE b.[booking_id] = ? AND b.[booking_status] = 'ARRIVED'
                      AND ISNULL(d.[prep_status], 'PENDING') <> 'COMPLETED'
                    """)) {
                ps.setInt(1, bookingId);
                updated = ps.executeUpdate();
            }
            if (updated > 0) {
                EventOperationsDAO.syncMenuChecklist(conn, bookingId, actorStaffId);
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'MENU_SERVED', ?)")) {
                    ps.setInt(1, bookingId);
                    ps.setNString(2, "Đã lên tất cả " + updated + " món");
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "booking_menu_item_details", bookingId,
                        "Lên tất cả " + updated + " món (đơn #" + bookingId + ")");
            }
            return updated;
        });
    }


    public record PersistedMenu(int menuOrderId, BigDecimal totalMenuPrice) {}

    public PersistedMenu insertMenuOrderForBooking(Connection conn, BookingDraft draft) throws SQLException {
        BigDecimal totalMenuCost = BigDecimal.ZERO;
        CoupleCombo combo = null;

        if (draft.getComboId() != null) {
            String comboSql = "SELECT * FROM [couple_combos] WHERE [combo_id] = ? AND [status] = 'ACTIVE'";
            try (PreparedStatement ps = conn.prepareStatement(comboSql)) {
                ps.setInt(1, draft.getComboId());
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        throw new IllegalArgumentException("Combo đã chọn hiện đã ngừng phục vụ, vui lòng chọn combo khác.");
                    }
                    combo = new CoupleCombo();
                    combo.setComboId(rs.getInt("combo_id"));
                    combo.setComboPrice(getBigDecimalOrZero(rs, "combo_price"));
                    combo.setPromotionalPrice(rs.getBigDecimal("promotional_price"));
                    combo.setPromoStartDate(getLocalDate(rs, "promo_start_date"));
                    combo.setPromoEndDate(getLocalDate(rs, "promo_end_date"));
                    totalMenuCost = totalMenuCost.add(combo.getEffectivePrice());
                }
            }
        }

        Map<Integer, BigDecimal> extraItemPrices = new LinkedHashMap<>();
        if (draft.getExtraMenuItemQuantities() != null) {
            for (Map.Entry<Integer, Integer> entry : draft.getExtraMenuItemQuantities().entrySet()) {
                int qty = entry.getValue() != null ? entry.getValue() : 0;
                if (qty <= 0) continue;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT [unit_price] FROM [menu_items] WHERE [item_id] = ? AND [status] = 'AVAILABLE'")) {
                    ps.setInt(1, entry.getKey());
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            BigDecimal price = getBigDecimalOrZero(rs, "unit_price");
                            extraItemPrices.put(entry.getKey(), price);
                            totalMenuCost = totalMenuCost.add(price.multiply(BigDecimal.valueOf(qty)));
                        }
                    }
                }
            }
        }

        // Mon trong combo (kem mon khach doi): kiem tra lai tung lan doi o server (cung loai mon, combo cho phep doi,
        // mon moi dang ban) va cong phu thu chenh lech vao tong thuc don TRUOC khi ghi don thuc don.
        List<Object[]> comboLines = new ArrayList<>(); // {itemId, qty, unitPrice, source, surchargePerUnit, originalItemId}
        if (combo != null) {
            String cdSql = """
                    SELECT cd.[item_id], cd.[quantity], m.[unit_price], cd.[is_optional_swap]
                    FROM [combo_details] cd
                    INNER JOIN [menu_items] m ON cd.[item_id] = m.[item_id]
                    WHERE cd.[combo_id] = ?
                    """;
            List<Object[]> raw = new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement(cdSql)) {
                ps.setInt(1, combo.getComboId());
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        raw.add(new Object[]{rs.getInt("item_id"), rs.getInt("quantity"), getBigDecimalOrZero(rs, "unit_price"),
                                rs.getBoolean("is_optional_swap")});
                    }
                }
            }
            // So phan con duoc doi cua tung mon goc (khach chon doi 1 trong 2 phan...); khong chon = doi het
            Map<Integer, Integer> swapLeft = new LinkedHashMap<>(draft.getSwappedComboQty());
            for (Object[] r : raw) {
                int origItemId = (Integer) r[0];
                int qty = (Integer) r[1];
                BigDecimal unitPrice = (BigDecimal) r[2];
                boolean lineSwappable = (Boolean) r[3];
                Integer swappedId = !lineSwappable ? null : draft.getSwappedComboItems() != null ? draft.getSwappedComboItems().get(origItemId) : null;
                SwapQuote q = swappedId != null && swappedId > 0 && swappedId != origItemId
                        ? quoteSwap(conn, combo.getComboId(), origItemId, swappedId) : null;
                // q == null: khong doi, hoac doi khong hop le (khac loai, combo khong cho doi, het hang) -> giu mon goc
                if (q != null) {
                    int swapQty = qty;
                    Integer left = swapLeft.get(origItemId);
                    if (left != null) {
                        swapQty = Math.max(0, Math.min(left, qty));
                        swapLeft.put(origItemId, left - swapQty);
                    }
                    if (swapQty > 0) {
                        comboLines.add(new Object[]{q.itemId(), swapQty, q.unitPrice(), "COMBO_SWAPPED", q.surchargePerUnit(), origItemId});
                        totalMenuCost = totalMenuCost.add(q.surchargePerUnit().multiply(BigDecimal.valueOf(swapQty)));
                    }
                    if (qty - swapQty > 0) {
                        comboLines.add(new Object[]{origItemId, qty - swapQty, unitPrice, "COMBO_DEFAULT", BigDecimal.ZERO, null});
                    }
                } else {
                    comboLines.add(new Object[]{origItemId, qty, unitPrice, "COMBO_DEFAULT", BigDecimal.ZERO, null});
                }
            }
        }

        int menuOrderId;
        String insOrder = """
                INSERT INTO [booking_menu_orders] ([combo_id], [serving_schedule_note], [total_menu_price])
                VALUES (?, ?, ?)
                """;
        try (PreparedStatement ps = conn.prepareStatement(insOrder, Statement.RETURN_GENERATED_KEYS)) {
            setNullableInt(ps, 1, draft.getComboId());
            setNullableNString(ps, 2, draft.getServingScheduleNote());
            ps.setBigDecimal(3, totalMenuCost);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Failed creating booking_menu_orders.");
                menuOrderId = keys.getInt(1);
            }
        }

        String insDetail = """
                INSERT INTO [booking_menu_item_details]
                    ([menu_order_id], [item_id], [quantity], [unit_price], [item_source], [serving_time_note], [prep_status])
                VALUES (?, ?, ?, ?, ?, ?, 'PENDING')
                """;
        for (Object[] line : comboLines) {
            int detailId;
            try (PreparedStatement insPs = conn.prepareStatement(insDetail, Statement.RETURN_GENERATED_KEYS)) {
                insPs.setInt(1, menuOrderId);
                insPs.setInt(2, (Integer) line[0]);
                insPs.setInt(3, (Integer) line[1]);
                insPs.setBigDecimal(4, (BigDecimal) line[2]);
                insPs.setString(5, (String) line[3]);
                setNullableNString(insPs, 6, draft.getServingScheduleNote());
                insPs.executeUpdate();
                try (ResultSet keys = insPs.getGeneratedKeys()) {
                    detailId = keys.next() ? keys.getInt(1) : 0;
                }
            }
            if (line[5] != null && detailId > 0) {
                setSwapInfo(conn, detailId, (Integer) line[5], (BigDecimal) line[4]);
            }
        }

        if (draft.getExtraMenuItemQuantities() != null) {
            for (Map.Entry<Integer, BigDecimal> entry : extraItemPrices.entrySet()) {
                int itemId = entry.getKey();
                int qty = draft.getExtraMenuItemQuantities().getOrDefault(itemId, 0);
                if (qty <= 0) continue;
                try (PreparedStatement insPs = conn.prepareStatement(insDetail)) {
                    insPs.setInt(1, menuOrderId);
                    insPs.setInt(2, itemId);
                    insPs.setInt(3, qty);
                    insPs.setBigDecimal(4, entry.getValue());
                    insPs.setString(5, "EXTRA_ITEM");
                    setNullableNString(insPs, 6, draft.getServingScheduleNote());
                    insPs.executeUpdate();
                }
            }
        }

        boolean hasDietary = draft.isVegetarian()
                || (draft.getFoodAllergies() != null && !draft.getFoodAllergies().isBlank())
                || (draft.getExcludedIngredients() != null && !draft.getExcludedIngredients().isBlank())
                || (draft.getSeasoningRequest() != null && !draft.getSeasoningRequest().isBlank());
        if (hasDietary) {
            String dietSql = """
                    INSERT INTO [booking_dietary_requirements]
                        ([menu_order_id], [food_allergies], [is_vegetarian], [excluded_ingredients], [seasoning_request])
                    VALUES (?, ?, ?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(dietSql)) {
                ps.setInt(1, menuOrderId);
                setNullableNString(ps, 2, draft.getFoodAllergies());
                ps.setBoolean(3, draft.isVegetarian());
                setNullableNString(ps, 4, draft.getExcludedIngredients());
                setNullableNString(ps, 5, draft.getSeasoningRequest());
                ps.executeUpdate();
            }
        }

        return new PersistedMenu(menuOrderId, totalMenuCost);
    }

    private void attachComboDetails(Connection conn, List<CoupleCombo> combos) throws SQLException {
        if (combos == null || combos.isEmpty()) return;
        Map<Integer, CoupleCombo> byId = new LinkedHashMap<>();
        StringBuilder in = new StringBuilder();
        for (int i = 0; i < combos.size(); i++) {
            byId.put(combos.get(i).getComboId(), combos.get(i));
            if (i > 0) in.append(",");
            in.append("?");
        }
        String sql = """
                SELECT cd.*, m.[item_name], m.[category], m.[unit_price], m.[status] AS item_status, m.[allergen_ingredients], m.[image_url]
                FROM [combo_details] cd
                INNER JOIN [menu_items] m ON cd.[item_id] = m.[item_id]
                WHERE cd.[combo_id] IN (""" + in + ") ORDER BY cd.[combo_detail_id] ASC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            int idx = 1;
            for (Integer id : byId.keySet()) ps.setInt(idx++, id);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    ComboDetail d = new ComboDetail();
                    d.setComboDetailId(rs.getInt("combo_detail_id"));
                    d.setComboId(rs.getInt("combo_id"));
                    d.setItemId(rs.getInt("item_id"));
                    d.setQuantity(rs.getInt("quantity"));
                    d.setOptionalSwap(rs.getBoolean("is_optional_swap"));
                    d.setItemName(rs.getNString("item_name"));
                    d.setItemCategory(rs.getNString("category"));
                    d.setItemUnitPrice(getBigDecimalOrZero(rs, "unit_price"));
                    d.setItemStatus(rs.getNString("item_status"));
                    d.setAllergenIngredients(rs.getNString("allergen_ingredients"));
                    d.setItemImageUrl(rs.getNString("image_url"));
                    CoupleCombo owner = byId.get(d.getComboId());
                    if (owner != null) owner.getDetails().add(d);
                }
            }
        }
    }

    private void bindDynamic(PreparedStatement ps, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) {
            Object p = params.get(i);
            if (p instanceof Integer iv) ps.setInt(i + 1, iv);
            else if (p instanceof BigDecimal bd) ps.setBigDecimal(i + 1, bd);
            else ps.setNString(i + 1, String.valueOf(p));
        }
    }

    private static MenuItem mapMenuItem(ResultSet rs) throws SQLException {
        MenuItem m = new MenuItem();
        m.setItemId(rs.getInt("item_id"));
        m.setRestaurantId(rs.getInt("restaurant_id"));
        m.setItemName(rs.getNString("item_name"));
        m.setCategory(rs.getNString("category"));
        m.setUnitPrice(getBigDecimalOrZero(rs, "unit_price"));
        m.setImageUrl(rs.getNString("image_url"));
        m.setVegetarian(rs.getBoolean("is_vegetarian"));
        m.setStatus(rs.getNString("status"));
        m.setAllergenIngredients(rs.getNString("allergen_ingredients"));
        m.setRestaurantName(rs.getNString("restaurant_name"));
        m.setFavorited(rs.getInt("is_favorited") == 1);
        return m;
    }

    private static CoupleCombo mapCombo(ResultSet rs) throws SQLException {
        CoupleCombo c = new CoupleCombo();
        c.setComboId(rs.getInt("combo_id"));
        c.setRestaurantId(rs.getInt("restaurant_id"));
        c.setComboName(rs.getNString("combo_name"));
        c.setComboType(rs.getNString("combo_type"));
        c.setTotalItemsCount(rs.getInt("total_items_count"));
        c.setComboPrice(getBigDecimalOrZero(rs, "combo_price"));
        c.setDescription(rs.getNString("description"));
        c.setPromotionalPrice(rs.getBigDecimal("promotional_price"));
        c.setOccasionTag(rs.getNString("occasion_tag"));
        c.setApplicableSlotId(getNullableInt(rs, "applicable_slot_id"));
        c.setPromoStartDate(getLocalDate(rs, "promo_start_date"));
        c.setPromoEndDate(getLocalDate(rs, "promo_end_date"));
        c.setImageUrl(rs.getNString("image_url"));
        c.setStatus(rs.getNString("status"));
        c.setRestaurantName(rs.getNString("restaurant_name"));
        c.setCuisineType(rs.getNString("cuisine_type"));
        c.setApplicableSlotName(rs.getNString("applicable_slot_name"));
        c.setHasOutOfStockItem(rs.getInt("has_out_of_stock") == 1);
        c.setFavorited(rs.getInt("is_favorited") == 1);
        return c;
    }
}
