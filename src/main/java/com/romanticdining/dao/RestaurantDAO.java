package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantFilterCriteria;
import com.romanticdining.entity.RestaurantMedia;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.entity.RestaurantServiceFee;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * DAO for [restaurants], [restaurant_media], [restaurant_policies],
 * [restaurant_service_fees], [user_favorite_restaurants], and [user_search_histories].
 */
public class RestaurantDAO extends BaseDAO {

    public List<Restaurant> searchRestaurants(RestaurantFilterCriteria f, Integer currentUserId) throws SQLException {
        List<Object> params = new ArrayList<>();
        String topClause = (f != null && f.getLimit() != null && f.getLimit() > 0) ? "TOP (?) " : "";
        if (!topClause.isEmpty()) {
            params.add(f.getLimit());
        }
        StringBuilder sql = new StringBuilder("SELECT ").append(topClause).append("""
                r.*,
                       (SELECT TOP 1 rm.[media_url] FROM [restaurant_media] rm
                        WHERE rm.[restaurant_id] = r.[restaurant_id] AND rm.[media_type] = 'IMAGE'
                        ORDER BY rm.[is_featured] DESC, rm.[media_id] ASC) AS featured_image,
                       (SELECT COUNT(t.[table_id]) FROM [restaurant_areas] ra
                        INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                        WHERE ra.[restaurant_id] = r.[restaurant_id]) AS total_tables,
                       (SELECT COUNT(*) FROM [restaurant_areas] ra
                        WHERE ra.[restaurant_id] = r.[restaurant_id]
                          AND ra.[privacy_level] IN ('HIGH', 'EXCLUSIVE_PRIVATE')) AS private_area_count,
                       (SELECT COUNT(*) FROM [booking_reviews] br
                        INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                        WHERE b.[restaurant_id] = r.[restaurant_id]) AS review_count,
                       ISNULL((SELECT CAST(ROUND(AVG(CAST(br.[overall_rating] AS DECIMAL(4,2))), 2) AS DECIMAL(4,2))
                               FROM [booking_reviews] br
                               INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                               WHERE b.[restaurant_id] = r.[restaurant_id]), 0) AS computed_romantic_rating,
                       (SELECT COUNT(*) FROM [bookings] b WHERE b.[restaurant_id] = r.[restaurant_id]) AS booking_count
                """);

        if (currentUserId != null) {
            sql.append("""
                    , CASE WHEN EXISTS (
                        SELECT 1 FROM [user_favorite_restaurants] fav
                        WHERE fav.[restaurant_id] = r.[restaurant_id] AND fav.[user_id] = ?
                    ) THEN 1 ELSE 0 END AS is_favorited
                    """);
            params.add(currentUserId);
        } else {
            sql.append(", 0 AS is_favorited ");
        }

        sql.append(" FROM [restaurants] r WHERE r.[status] = 'ACTIVE' ");

        if (f != null) {
            if (f.getKeyword() != null && !f.getKeyword().isBlank()) {
                sql.append(" AND (r.[restaurant_name] LIKE ? OR r.[address] LIKE ? OR r.[district] LIKE ? OR r.[city] LIKE ? OR r.[cuisine_type] LIKE ?) ");
                String kw = "%" + f.getKeyword().trim() + "%";
                params.add(kw); params.add(kw); params.add(kw); params.add(kw); params.add(kw);
            }
            if (f.getDistrict() != null && !f.getDistrict().isBlank()) {
                sql.append(" AND r.[district] = ? ");
                params.add(f.getDistrict().trim());
            }
            if (f.getCuisineType() != null && !f.getCuisineType().isBlank()) {
                sql.append(" AND r.[cuisine_type] = ? ");
                params.add(f.getCuisineType().trim());
            }
            if (f.getMinPrice() != null) {
                sql.append(" AND r.[avg_price_per_couple] >= ? ");
                params.add(f.getMinPrice());
            }
            if (f.getMaxPrice() != null) {
                sql.append(" AND r.[avg_price_per_couple] <= ? ");
                params.add(f.getMaxPrice());
            }
            if (f.getPrivacyLevel() != null && !f.getPrivacyLevel().isBlank()) {
                sql.append("""
                         AND EXISTS (
                             SELECT 1 FROM [restaurant_areas] ra
                             WHERE ra.[restaurant_id] = r.[restaurant_id] AND ra.[privacy_level] = ?
                         )
                        """);
                params.add(f.getPrivacyLevel().trim());
            }
            if (f.isPrivateRoomOnly()) {
                sql.append("""
                         AND EXISTS (
                             SELECT 1 FROM [restaurant_areas] ra
                             WHERE ra.[restaurant_id] = r.[restaurant_id]
                               AND (ra.[privacy_level] = 'EXCLUSIVE_PRIVATE'
                                    OR ra.[area_name] LIKE N'%phòng riêng%'
                                    OR ra.[area_name] LIKE N'%private%'
                                    OR ra.[description] LIKE N'%phòng riêng%')
                         )
                        """);
            }
            if (f.isBalconyOnly()) {
                sql.append("""
                         AND EXISTS (
                             SELECT 1 FROM [restaurant_areas] ra
                             WHERE ra.[restaurant_id] = r.[restaurant_id]
                               AND (ra.[area_name] LIKE N'%ban công%'
                                    OR ra.[area_name] LIKE N'%balcony%'
                                    OR ra.[description] LIKE N'%ban công%')
                         )
                        """);
            }
            if (f.isWindowSideOnly()) {
                sql.append("""
                         AND EXISTS (
                             SELECT 1 FROM [restaurant_areas] ra
                             INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                             WHERE ra.[restaurant_id] = r.[restaurant_id] AND t.[is_window_side] = 1
                         )
                        """);
            }
            if (f.isCityViewOnly()) {
                sql.append("""
                         AND EXISTS (
                             SELECT 1 FROM [restaurant_areas] ra
                             INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                             WHERE ra.[restaurant_id] = r.[restaurant_id] AND t.[has_city_view] = 1
                         )
                        """);
            }
            if (f.isCurtainDividerOnly()) {
                sql.append("""
                         AND EXISTS (
                             SELECT 1 FROM [restaurant_areas] ra
                             INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                             WHERE ra.[restaurant_id] = r.[restaurant_id] AND t.[has_curtain_divider] = 1
                         )
                        """);
            }
            if (f.getMinTables() != null) {
                sql.append("""
                         AND (SELECT COUNT(t.[table_id]) FROM [restaurant_areas] ra
                              INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                              WHERE ra.[restaurant_id] = r.[restaurant_id]) >= ?
                        """);
                params.add(f.getMinTables());
            }
            if (f.getMaxTables() != null) {
                sql.append("""
                         AND (SELECT COUNT(t.[table_id]) FROM [restaurant_areas] ra
                              INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                              WHERE ra.[restaurant_id] = r.[restaurant_id]) <= ?
                        """);
                params.add(f.getMaxTables());
            }
        }

        String sortKey = (f != null && f.getSortBy() != null) ? f.getSortBy() : "rating_desc";
        switch (sortKey) {
            case "price_asc" -> sql.append(" ORDER BY r.[avg_price_per_couple] ASC, r.[romantic_rating] DESC");
            case "price_desc" -> sql.append(" ORDER BY r.[avg_price_per_couple] DESC, r.[romantic_rating] DESC");
            case "popular" -> sql.append(" ORDER BY booking_count DESC, r.[romantic_rating] DESC");
            default -> sql.append(" ORDER BY r.[romantic_rating] DESC, r.[restaurant_id] ASC");
        }

        List<Restaurant> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindDynamicParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRestaurantExtended(rs));
                }
            }
        }
        return list;
    }

    public List<Restaurant> findAllAdmin(String keyword) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT r.*,
                       (SELECT TOP 1 rm.[media_url] FROM [restaurant_media] rm
                        WHERE rm.[restaurant_id] = r.[restaurant_id] AND rm.[media_type] = 'IMAGE'
                        ORDER BY rm.[is_featured] DESC, rm.[media_id] ASC) AS featured_image,
                       (SELECT COUNT(t.[table_id]) FROM [restaurant_areas] ra
                        INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                        WHERE ra.[restaurant_id] = r.[restaurant_id]) AS total_tables,
                       (SELECT COUNT(*) FROM [restaurant_areas] ra
                        WHERE ra.[restaurant_id] = r.[restaurant_id]) AS private_area_count,
                       0 AS review_count, 0 AS is_favorited
                FROM [restaurants] r
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (r.[restaurant_name] LIKE ? OR r.[district] LIKE ? OR r.[cuisine_type] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw);
        }
        sql.append(" ORDER BY r.[restaurant_id] ASC");

        List<Restaurant> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindDynamicParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRestaurantExtended(rs));
                }
            }
        }
        return list;
    }

    public Restaurant findById(int restaurantId, Integer currentUserId) throws SQLException {
        String sql = """
                SELECT r.*,
                       (SELECT TOP 1 rm.[media_url] FROM [restaurant_media] rm
                        WHERE rm.[restaurant_id] = r.[restaurant_id] AND rm.[media_type] = 'IMAGE'
                        ORDER BY rm.[is_featured] DESC, rm.[media_id] ASC) AS featured_image,
                       (SELECT COUNT(t.[table_id]) FROM [restaurant_areas] ra
                        INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                        WHERE ra.[restaurant_id] = r.[restaurant_id]) AS total_tables,
                       (SELECT COUNT(*) FROM [restaurant_areas] ra
                        WHERE ra.[restaurant_id] = r.[restaurant_id]
                          AND ra.[privacy_level] IN ('HIGH', 'EXCLUSIVE_PRIVATE')) AS private_area_count,
                       (SELECT COUNT(*) FROM [booking_reviews] br
                        INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                        WHERE b.[restaurant_id] = r.[restaurant_id]) AS review_count,
                       ISNULL((SELECT CAST(ROUND(AVG(CAST(br.[overall_rating] AS DECIMAL(4,2))), 2) AS DECIMAL(4,2))
                               FROM [booking_reviews] br
                               INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                               WHERE b.[restaurant_id] = r.[restaurant_id]), 0) AS computed_romantic_rating,
                       CASE WHEN ? IS NOT NULL AND EXISTS (
                           SELECT 1 FROM [user_favorite_restaurants] fav
                           WHERE fav.[restaurant_id] = r.[restaurant_id] AND fav.[user_id] = ?
                       ) THEN 1 ELSE 0 END AS is_favorited
                FROM [restaurants] r
                WHERE r.[restaurant_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            setNullableInt(ps, 1, currentUserId);
            setNullableInt(ps, 2, currentUserId);
            ps.setInt(3, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRestaurantExtended(rs) : null;
            }
        }
    }

    public int createRestaurant(Restaurant r, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String sql = """
                    INSERT INTO [restaurants]
                        ([restaurant_name], [phone], [email], [address], [district], [city],
                         [latitude], [longitude], [cuisine_type], [avg_price_per_couple], [romantic_rating], [status])
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """;
            int newId;
            try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setNString(1, r.getRestaurantName());
                ps.setString(2, r.getPhone());
                setNullableNString(ps, 3, r.getEmail());
                ps.setNString(4, r.getAddress());
                ps.setNString(5, r.getDistrict());
                ps.setNString(6, r.getCity());
                setNullableBigDecimal(ps, 7, r.getLatitude());
                setNullableBigDecimal(ps, 8, r.getLongitude());
                ps.setNString(9, r.getCuisineType());
                ps.setBigDecimal(10, r.getAvgPricePerCouple());
                ps.setBigDecimal(11, r.getRomanticRating() != null ? r.getRomanticRating() : new BigDecimal("5.00"));
                ps.setNString(12, r.getStatus());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed creating restaurant.");
                    newId = keys.getInt(1);
                }
            }
            // Initialize default restaurant policy so booking flow always has deposit/refund rules
            String policySql = """
                    INSERT INTO [restaurant_policies]
                        ([restaurant_id], [cancellation_lead_hours], [refund_percentage], [deposit_requirement_percent], [max_hold_time_minutes], [policy_terms])
                    VALUES (?, 24, 100.00, 30.00, 15, N'Hủy trước 24 giờ được hoàn cọc 100%. Giữ bàn tạm thời tối đa 15 phút.')
                    """;
            try (PreparedStatement ps = conn.prepareStatement(policySql)) {
                ps.setInt(1, newId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "restaurants", newId,
                    "Thêm nhà hàng mới: " + r.getRestaurantName());
            return newId;
        });
    }

    public void updateRestaurant(Restaurant r, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    UPDATE [restaurants]
                    SET [restaurant_name] = ?, [phone] = ?, [email] = ?, [address] = ?,
                        [district] = ?, [city] = ?, [cuisine_type] = ?, [avg_price_per_couple] = ?,
                        [romantic_rating] = ?, [status] = ?
                    WHERE [restaurant_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, r.getRestaurantName());
                ps.setString(2, r.getPhone());
                setNullableNString(ps, 3, r.getEmail());
                ps.setNString(4, r.getAddress());
                ps.setNString(5, r.getDistrict());
                ps.setNString(6, r.getCity());
                ps.setNString(7, r.getCuisineType());
                ps.setBigDecimal(8, r.getAvgPricePerCouple());
                ps.setBigDecimal(9, r.getRomanticRating() != null ? r.getRomanticRating() : new BigDecimal("5.00"));
                ps.setNString(10, r.getStatus());
                ps.setInt(11, r.getRestaurantId());
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "restaurants", r.getRestaurantId(),
                    "Cập nhật nhà hàng #" + r.getRestaurantId() + " (" + r.getRestaurantName() + ")");
        });
    }

    // ---------- Media ----------

    public List<RestaurantMedia> findMediaByRestaurantId(int restaurantId) throws SQLException {
        String sql = """
                SELECT * FROM [restaurant_media]
                WHERE [restaurant_id] = ?
                ORDER BY [is_featured] DESC, [media_id] ASC
                """;
        List<RestaurantMedia> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    RestaurantMedia m = new RestaurantMedia();
                    m.setMediaId(rs.getInt("media_id"));
                    m.setRestaurantId(rs.getInt("restaurant_id"));
                    m.setMediaType(rs.getString("media_type"));
                    m.setMediaUrl(rs.getNString("media_url"));
                    m.setCaption(rs.getNString("caption"));
                    m.setFeatured(rs.getBoolean("is_featured"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    public void addMedia(RestaurantMedia m, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (m.isFeatured()) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "UPDATE [restaurant_media] SET [is_featured] = 0 WHERE [restaurant_id] = ?")) {
                    ps.setInt(1, m.getRestaurantId());
                    ps.executeUpdate();
                }
            }
            String sql = """
                    INSERT INTO [restaurant_media] ([restaurant_id], [media_type], [media_url], [caption], [is_featured])
                    VALUES (?, ?, ?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, m.getRestaurantId());
                ps.setString(2, m.getMediaType());
                ps.setNString(3, m.getMediaUrl());
                setNullableNString(ps, 4, m.getCaption());
                ps.setBoolean(5, m.isFeatured());
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "restaurant_media", m.getRestaurantId(),
                    "Thêm media không gian cho nhà hàng #" + m.getRestaurantId());
        });
    }

    public void deleteMedia(int mediaId, int restaurantId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "DELETE FROM [restaurant_media] WHERE [media_id] = ? AND [restaurant_id] = ?")) {
                ps.setInt(1, mediaId);
                ps.setInt(2, restaurantId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "restaurant_media", mediaId,
                    "Xóa media #" + mediaId + " của nhà hàng #" + restaurantId);
        });
    }

    // ---------- Policies & Service Fees ----------

    public RestaurantPolicy findPolicyByRestaurantId(int restaurantId) throws SQLException {
        String sql = "SELECT TOP 1 * FROM [restaurant_policies] WHERE [restaurant_id] = ? ORDER BY [policy_id] DESC";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    RestaurantPolicy p = new RestaurantPolicy();
                    p.setPolicyId(rs.getInt("policy_id"));
                    p.setRestaurantId(rs.getInt("restaurant_id"));
                    p.setCancellationLeadHours(rs.getInt("cancellation_lead_hours"));
                    p.setRefundPercentage(getBigDecimalOrZero(rs, "refund_percentage"));
                    p.setDepositRequirementPercent(getBigDecimalOrZero(rs, "deposit_requirement_percent"));
                    p.setMaxHoldTimeMinutes(rs.getInt("max_hold_time_minutes"));
                    p.setPolicyTerms(rs.getNString("policy_terms"));
                    return p;
                }
            }
        }
        return null;
    }

    public void savePolicy(RestaurantPolicy p, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer existingId = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 [policy_id] FROM [restaurant_policies] WHERE [restaurant_id] = ?")) {
                ps.setInt(1, p.getRestaurantId());
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) existingId = rs.getInt("policy_id");
                }
            }
            if (existingId != null) {
                String updateSql = """
                        UPDATE [restaurant_policies]
                        SET [cancellation_lead_hours] = ?, [refund_percentage] = ?,
                            [deposit_requirement_percent] = ?, [max_hold_time_minutes] = ?, [policy_terms] = ?
                        WHERE [policy_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(updateSql)) {
                    ps.setInt(1, p.getCancellationLeadHours());
                    ps.setBigDecimal(2, p.getRefundPercentage());
                    ps.setBigDecimal(3, p.getDepositRequirementPercent());
                    ps.setInt(4, p.getMaxHoldTimeMinutes());
                    setNullableNString(ps, 5, p.getPolicyTerms());
                    ps.setInt(6, existingId);
                    ps.executeUpdate();
                }
            } else {
                String insertSql = """
                        INSERT INTO [restaurant_policies]
                            ([restaurant_id], [cancellation_lead_hours], [refund_percentage],
                             [deposit_requirement_percent], [max_hold_time_minutes], [policy_terms])
                        VALUES (?, ?, ?, ?, ?, ?)
                        """;
                try (PreparedStatement ps = conn.prepareStatement(insertSql)) {
                    ps.setInt(1, p.getRestaurantId());
                    ps.setInt(2, p.getCancellationLeadHours());
                    ps.setBigDecimal(3, p.getRefundPercentage());
                    ps.setBigDecimal(4, p.getDepositRequirementPercent());
                    ps.setInt(5, p.getMaxHoldTimeMinutes());
                    setNullableNString(ps, 6, p.getPolicyTerms());
                    ps.executeUpdate();
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "restaurant_policies", p.getRestaurantId(),
                    "Cập nhật chính sách đặt cọc & hoàn tiền cho nhà hàng #" + p.getRestaurantId());
        });
    }

    public List<RestaurantServiceFee> findServiceFeesByRestaurantId(int restaurantId) throws SQLException {
        String sql = "SELECT * FROM [restaurant_service_fees] WHERE [restaurant_id] = ? ORDER BY [fee_id] ASC";
        List<RestaurantServiceFee> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    RestaurantServiceFee f = new RestaurantServiceFee();
                    f.setFeeId(rs.getInt("fee_id"));
                    f.setRestaurantId(rs.getInt("restaurant_id"));
                    f.setFeeName(rs.getNString("fee_name"));
                    f.setAmount(getBigDecimalOrZero(rs, "amount"));
                    f.setPercentage(rs.getBoolean("is_percentage"));
                    list.add(f);
                }
            }
        }
        return list;
    }

    public void addServiceFee(RestaurantServiceFee fee, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    INSERT INTO [restaurant_service_fees] ([restaurant_id], [fee_name], [amount], [is_percentage])
                    VALUES (?, ?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, fee.getRestaurantId());
                ps.setNString(2, fee.getFeeName());
                ps.setBigDecimal(3, fee.getAmount());
                ps.setBoolean(4, fee.isPercentage());
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "restaurant_service_fees", fee.getRestaurantId(),
                    "Thêm phụ phí dịch vụ '" + fee.getFeeName() + "' cho nhà hàng #" + fee.getRestaurantId());
        });
    }

    public void deleteServiceFee(int feeId, int restaurantId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "DELETE FROM [restaurant_service_fees] WHERE [fee_id] = ? AND [restaurant_id] = ?")) {
                ps.setInt(1, feeId);
                ps.setInt(2, restaurantId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "restaurant_service_fees", feeId,
                    "Xóa phụ phí #" + feeId + " của nhà hàng #" + restaurantId);
        });
    }

    // ---------- Favorites & Search History ----------

    public boolean toggleFavoriteRestaurant(int userId, int restaurantId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String checkSql = "SELECT [favorite_id] FROM [user_favorite_restaurants] WHERE [user_id] = ? AND [restaurant_id] = ?";
            Integer favId = null;
            try (PreparedStatement ps = conn.prepareStatement(checkSql)) {
                ps.setInt(1, userId);
                ps.setInt(2, restaurantId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) favId = rs.getInt("favorite_id");
                }
            }
            if (favId != null) {
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [user_favorite_restaurants] WHERE [favorite_id] = ?")) {
                    ps.setInt(1, favId);
                    ps.executeUpdate();
                }
                return false;
            } else {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [user_favorite_restaurants] ([user_id], [restaurant_id]) VALUES (?, ?)")) {
                    ps.setInt(1, userId);
                    ps.setInt(2, restaurantId);
                    ps.executeUpdate();
                }
                return true;
            }
        });
    }

    public List<Restaurant> findFavoriteRestaurantsByUser(int userId) throws SQLException {
        String sql = """
                SELECT r.*,
                       (SELECT TOP 1 rm.[media_url] FROM [restaurant_media] rm
                        WHERE rm.[restaurant_id] = r.[restaurant_id] AND rm.[media_type] = 'IMAGE'
                        ORDER BY rm.[is_featured] DESC, rm.[media_id] ASC) AS featured_image,
                       (SELECT COUNT(t.[table_id]) FROM [restaurant_areas] ra
                        INNER JOIN [tables] t ON ra.[area_id] = t.[area_id]
                        WHERE ra.[restaurant_id] = r.[restaurant_id]) AS total_tables,
                       (SELECT COUNT(*) FROM [restaurant_areas] ra
                        WHERE ra.[restaurant_id] = r.[restaurant_id]
                          AND ra.[privacy_level] IN ('HIGH', 'EXCLUSIVE_PRIVATE')) AS private_area_count,
                       (SELECT COUNT(*) FROM [booking_reviews] br
                        INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                        WHERE b.[restaurant_id] = r.[restaurant_id]) AS review_count,
                       ISNULL((SELECT CAST(ROUND(AVG(CAST(br.[overall_rating] AS DECIMAL(4,2))), 2) AS DECIMAL(4,2))
                               FROM [booking_reviews] br
                               INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                               WHERE b.[restaurant_id] = r.[restaurant_id]), 0) AS computed_romantic_rating,
                       1 AS is_favorited
                FROM [user_favorite_restaurants] fav
                INNER JOIN [restaurants] r ON fav.[restaurant_id] = r.[restaurant_id]
                WHERE fav.[user_id] = ?
                ORDER BY fav.[created_at] DESC
                """;
        List<Restaurant> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapRestaurantExtended(rs));
            }
        }
        return list;
    }

    public void logSearchHistory(Integer userId, String keyword, String filtersJson) {
        String sql = "INSERT INTO [user_search_histories] ([user_id], [search_keyword], [applied_filters_json]) VALUES (?, ?, ?)";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            setNullableInt(ps, 1, userId);
            setNullableNString(ps, 2, keyword);
            setNullableNString(ps, 3, filtersJson);
            ps.executeUpdate();
        } catch (SQLException ignored) {
            // Non-blocking analytics logging
        }
    }

    // ---------- Filter Dropdown Metadata & Cross-Module Detail Previews ----------

    public List<String> findDistinctCuisines() throws SQLException {
        return queryDistinctString("SELECT DISTINCT [cuisine_type] FROM [restaurants] WHERE [status] = 'ACTIVE' ORDER BY [cuisine_type] ASC");
    }

    public List<String> findDistinctDistricts() throws SQLException {
        return queryDistinctString("SELECT DISTINCT [district] FROM [restaurants] WHERE [status] = 'ACTIVE' ORDER BY [district] ASC");
    }

    public List<Map<String, Object>> findMenuPreview(int restaurantId) throws SQLException {
        String sql = """
                SELECT [item_id], [item_name], [category], [unit_price], [is_vegetarian], [allergen_ingredients], [image_url]
                FROM [menu_items]
                WHERE [restaurant_id] = ? AND [status] = 'AVAILABLE'
                ORDER BY [category] ASC, [unit_price] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("itemId", rs.getInt("item_id"));
                    row.put("itemName", rs.getNString("item_name"));
                    row.put("category", rs.getNString("category"));
                    row.put("unitPrice", getBigDecimalOrZero(rs, "unit_price"));
                    row.put("vegetarian", rs.getBoolean("is_vegetarian"));
                    row.put("allergenIngredients", rs.getNString("allergen_ingredients"));
                    row.put("imageUrl", rs.getNString("image_url"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    public List<Map<String, Object>> findComboPreview(int restaurantId) throws SQLException {
        String sql = """
                SELECT [combo_id], [combo_name], [combo_type], [total_items_count],
                       [combo_price], [promotional_price], [occasion_tag], [description]
                FROM [couple_combos]
                WHERE [restaurant_id] = ? AND [status] = 'ACTIVE'
                ORDER BY [combo_price] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("comboId", rs.getInt("combo_id"));
                    row.put("comboName", rs.getNString("combo_name"));
                    row.put("comboType", rs.getNString("combo_type"));
                    row.put("totalItemsCount", rs.getInt("total_items_count"));
                    row.put("comboPrice", getBigDecimalOrZero(rs, "combo_price"));
                    row.put("promotionalPrice", rs.getBigDecimal("promotional_price"));
                    row.put("occasionTag", rs.getNString("occasion_tag"));
                    row.put("description", rs.getNString("description"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    public List<Map<String, Object>> findReviewsPreview(int restaurantId) throws SQLException {
        String sql = """
                SELECT br.[review_id], u.[full_name], br.[overall_rating], br.[privacy_rating],
                       br.[food_rating], br.[decor_rating], br.[service_rating],
                       br.[comment], br.[created_at],
                       (SELECT TOP 1 rp.[photo_url] FROM [review_photos] rp WHERE rp.[review_id] = br.[review_id]) AS photo_url
                FROM [booking_reviews] br
                INNER JOIN [users] u ON br.[user_id] = u.[user_id]
                INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                WHERE b.[restaurant_id] = ?
                ORDER BY br.[created_at] DESC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("reviewId", rs.getInt("review_id"));
                    row.put("fullName", rs.getNString("full_name"));
                    row.put("overallRating", rs.getInt("overall_rating"));
                    row.put("privacyRating", rs.getInt("privacy_rating"));
                    row.put("foodRating", rs.getInt("food_rating"));
                    row.put("decorRating", rs.getInt("decor_rating"));
                    row.put("serviceRating", rs.getInt("service_rating"));
                    row.put("comment", rs.getNString("comment"));
                    row.put("createdAt", getLocalDateTime(rs, "created_at"));
                    row.put("photoUrl", rs.getNString("photo_url"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    private List<String> queryDistinctString(String sql) throws SQLException {
        List<String> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                String v = rs.getNString(1);
                if (v != null && !v.isBlank()) list.add(v);
            }
        }
        return list;
    }

    private void bindDynamicParams(PreparedStatement ps, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) {
            Object val = params.get(i);
            if (val instanceof Integer iv) {
                ps.setInt(i + 1, iv);
            } else if (val instanceof BigDecimal bd) {
                ps.setBigDecimal(i + 1, bd);
            } else {
                ps.setNString(i + 1, String.valueOf(val));
            }
        }
    }

    private static Restaurant mapRestaurantExtended(ResultSet rs) throws SQLException {
        Restaurant r = new Restaurant();
        r.setRestaurantId(rs.getInt("restaurant_id"));
        r.setRestaurantName(rs.getNString("restaurant_name"));
        r.setPhone(rs.getString("phone"));
        r.setEmail(rs.getNString("email"));
        r.setAddress(rs.getNString("address"));
        r.setDistrict(rs.getNString("district"));
        r.setCity(rs.getNString("city"));
        r.setLatitude(rs.getBigDecimal("latitude"));
        r.setLongitude(rs.getBigDecimal("longitude"));
        r.setCuisineType(rs.getNString("cuisine_type"));
        r.setAvgPricePerCouple(getBigDecimalOrZero(rs, "avg_price_per_couple"));
        try {
            r.setRomanticRating(getBigDecimalOrZero(rs, "computed_romantic_rating"));
        } catch (SQLException ignored) {
            r.setRomanticRating(getBigDecimalOrZero(rs, "romantic_rating"));
        }
        r.setStatus(rs.getNString("status"));
        r.setFeaturedImageUrl(rs.getNString("featured_image"));
        r.setTotalTables(rs.getInt("total_tables"));
        r.setPrivateAreaCount(rs.getInt("private_area_count"));
        r.setReviewCount(rs.getInt("review_count"));
        r.setFavorited(rs.getInt("is_favorited") == 1);
        try {
            String preset = rs.getString("floor_shape_preset");
            if (preset != null && !preset.isBlank()) r.setFloorShapePreset(preset);
        } catch (SQLException ignored) {}
        try {
            String poly = rs.getNString("floor_boundary_points");
            if (poly != null && !poly.isBlank()) r.setFloorBoundaryPoints(poly);
        } catch (SQLException ignored) {}
        return r;
    }
}
