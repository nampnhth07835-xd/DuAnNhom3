package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.CakeItem;
import com.romanticdining.entity.GiftItem;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * DAO for Phân hệ 5: [cake_catalog], [booking_cake_orders], [gift_catalog], [booking_gift_orders].
 */
public class CakeGiftDAO extends BaseDAO {

    // ---------- Cake Catalog ----------

    public List<CakeItem> findCakes(String category, String size, String flavor,
                                    BigDecimal minPrice, BigDecimal maxPrice, String sortBy) throws SQLException {
        StringBuilder sql = new StringBuilder("SELECT * FROM [cake_catalog] WHERE 1=1 ");
        List<Object> params = new ArrayList<>();
        if (category != null && !category.isBlank()) {
            sql.append(" AND [category] = ? ");
            params.add(category.trim());
        }
        if (size != null && !size.isBlank()) {
            sql.append(" AND [size] LIKE ? "); // mau co the co nhieu co "16cm, 18cm"
            params.add("%" + size.trim() + "%");
        }
        if (flavor != null && !flavor.isBlank()) {
            sql.append(" AND [flavor] LIKE ? ");
            params.add("%" + flavor.trim() + "%");
        }
        if (minPrice != null) {
            sql.append(" AND [base_price] >= ? ");
            params.add(minPrice);
        }
        if (maxPrice != null) {
            sql.append(" AND [base_price] <= ? ");
            params.add(maxPrice);
        }
        if ("price_desc".equals(sortBy)) sql.append(" ORDER BY [base_price] DESC");
        else sql.append(" ORDER BY [base_price] ASC, [cake_id] ASC");

        List<CakeItem> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapCake(rs));
            }
        }
        return list;
    }

    public CakeItem findCakeById(int cakeId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT * FROM [cake_catalog] WHERE [cake_id] = ?")) {
            ps.setInt(1, cakeId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapCake(rs) : null;
            }
        }
    }

    public void saveCake(CakeItem cake, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (cake.getCakeId() > 0) {
                String sql = """
                        UPDATE [cake_catalog]
                        SET [cake_name] = ?, [category] = ?, [flavor] = ?, [size] = ?, [base_price] = ?, [image_url] = ?
                        WHERE [cake_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setNString(1, cake.getCakeName());
                    ps.setNString(2, cake.getCategory());
                    ps.setNString(3, cake.getFlavor());
                    ps.setNString(4, cake.getSize());
                    ps.setBigDecimal(5, cake.getBasePrice());
                    setNullableNString(ps, 6, cake.getImageUrl());
                    ps.setInt(7, cake.getCakeId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "cake_catalog", cake.getCakeId(),
                        "Cập nhật bánh kem #" + cake.getCakeId() + " (" + cake.getCakeName() + ")");
            } else {
                String sql = """
                        INSERT INTO [cake_catalog] ([cake_name], [category], [flavor], [size], [base_price], [image_url])
                        VALUES (?, ?, ?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setNString(1, cake.getCakeName());
                    ps.setNString(2, cake.getCategory());
                    ps.setNString(3, cake.getFlavor());
                    ps.setNString(4, cake.getSize());
                    ps.setBigDecimal(5, cake.getBasePrice());
                    setNullableNString(ps, 6, cake.getImageUrl());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "cake_catalog", newId,
                        "Thêm bánh kem mới: " + cake.getCakeName());
            }
        });
    }

    public boolean deleteCake(int cakeId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_cake_orders] WHERE [cake_id] = ?")) {
                ps.setInt(1, cakeId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [cake_catalog] WHERE [cake_id] = ?")) {
                ps.setInt(1, cakeId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "cake_catalog", cakeId, "Xóa bánh kem #" + cakeId);
            return true;
        });
    }

    // ---------- Gift Catalog ----------

    public List<GiftItem> findGifts(String category, BigDecimal minPrice, BigDecimal maxPrice, String sortBy)
            throws SQLException {
        StringBuilder sql = new StringBuilder("SELECT * FROM [gift_catalog] WHERE 1=1 ");
        List<Object> params = new ArrayList<>();
        if (category != null && !category.isBlank()) {
            sql.append(" AND [category] = ? ");
            params.add(category.trim());
        }
        if (minPrice != null) {
            sql.append(" AND [price] >= ? ");
            params.add(minPrice);
        }
        if (maxPrice != null) {
            sql.append(" AND [price] <= ? ");
            params.add(maxPrice);
        }
        if ("price_desc".equals(sortBy)) sql.append(" ORDER BY [price] DESC");
        else sql.append(" ORDER BY [price] ASC, [gift_id] ASC");

        List<GiftItem> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapGift(rs));
            }
        }
        return list;
    }

    public GiftItem findGiftById(int giftId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT * FROM [gift_catalog] WHERE [gift_id] = ?")) {
            ps.setInt(1, giftId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapGift(rs) : null;
            }
        }
    }

    public void saveGift(GiftItem gift, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (gift.getGiftId() > 0) {
                String sql = """
                        UPDATE [gift_catalog]
                        SET [gift_name] = ?, [category] = ?, [description] = ?, [price] = ?, [image_url] = ?
                        WHERE [gift_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setNString(1, gift.getGiftName());
                    ps.setNString(2, gift.getCategory());
                    setNullableNString(ps, 3, gift.getDescription());
                    ps.setBigDecimal(4, gift.getPrice());
                    setNullableNString(ps, 5, gift.getImageUrl());
                    ps.setInt(6, gift.getGiftId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "gift_catalog", gift.getGiftId(),
                        "Cập nhật hoa/quà #" + gift.getGiftId() + " (" + gift.getGiftName() + ")");
            } else {
                String sql = """
                        INSERT INTO [gift_catalog] ([gift_name], [category], [description], [price], [image_url])
                        VALUES (?, ?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setNString(1, gift.getGiftName());
                    ps.setNString(2, gift.getCategory());
                    setNullableNString(ps, 3, gift.getDescription());
                    ps.setBigDecimal(4, gift.getPrice());
                    setNullableNString(ps, 5, gift.getImageUrl());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "gift_catalog", newId,
                        "Thêm hoa/quà tặng mới: " + gift.getGiftName());
            }
        });
    }

    public boolean deleteGift(int giftId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT TOP 1 1 FROM [booking_gift_orders] WHERE [gift_id] = ?")) {
                ps.setInt(1, giftId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [gift_catalog] WHERE [gift_id] = ?")) {
                ps.setInt(1, giftId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "gift_catalog", giftId, "Xóa hoa/quà #" + giftId);
            return true;
        });
    }

    // ---------- Scheduled Orders View & Serving Time Updates (Admin) ----------

    public List<Map<String, Object>> findScheduledCakeOrders() throws SQLException {
        String sql = """
                SELECT co.*, c.[cake_name], c.[flavor], c.[size],
                       b.[booking_code], b.[booking_date], b.[booker_name]
                FROM [booking_cake_orders] co
                INNER JOIN [cake_catalog] c ON co.[cake_id] = c.[cake_id]
                LEFT JOIN [booking_service_links] l ON co.[cake_order_id] = l.[cake_order_id]
                LEFT JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                ORDER BY co.[cake_order_id] DESC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("cakeOrderId", rs.getInt("cake_order_id"));
                row.put("cakeName", rs.getNString("cake_name"));
                row.put("flavor", rs.getNString("flavor"));
                row.put("size", com.romanticdining.service.CakeGiftOptions.effectiveSize(rs.getNString("custom_size"), rs.getNString("size")));
                row.put("customWrittenText", rs.getNString("custom_written_text"));
                row.put("candleType", rs.getNString("candle_type"));
                row.put("surpriseServingTime", getLocalTime(rs, "surprise_serving_time"));
                row.put("price", getBigDecimalOrZero(rs, "price"));
                row.put("bookingCode", rs.getString("booking_code"));
                row.put("bookingDate", getLocalDate(rs, "booking_date"));
                row.put("bookerName", rs.getNString("booker_name"));
                list.add(row);
            }
        }
        return list;
    }

    public List<Map<String, Object>> findScheduledGiftOrders() throws SQLException {
        String sql = """
                SELECT go.*, g.[gift_name], g.[category],
                       b.[booking_code], b.[booking_date], b.[booker_name]
                FROM [booking_gift_orders] go
                INNER JOIN [gift_catalog] g ON go.[gift_id] = g.[gift_id]
                LEFT JOIN [booking_service_links] l ON go.[gift_order_id] = l.[gift_order_id]
                LEFT JOIN [bookings] b ON l.[booking_id] = b.[booking_id]
                ORDER BY go.[gift_order_id] DESC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("giftOrderId", rs.getInt("gift_order_id"));
                row.put("giftName", rs.getNString("gift_name"));
                row.put("category", rs.getNString("category"));
                row.put("cardMessageContent", rs.getNString("card_message_content"));
                row.put("deliveryTimeSpot", getLocalTime(rs, "delivery_time_spot"));
                row.put("price", getBigDecimalOrZero(rs, "price"));
                row.put("bookingCode", rs.getString("booking_code"));
                row.put("bookingDate", getLocalDate(rs, "booking_date"));
                row.put("bookerName", rs.getNString("booker_name"));
                list.add(row);
            }
        }
        return list;
    }

    /** Gio mang banh / trao qua phai nam trong thoi gian khach ngoi tai ban cua don da gan. */
    private static void checkOrderWithinStay(Connection conn, String linkColumn, int orderId, LocalTime t, String label)
            throws SQLException {
        if (t == null) return;
        String sql = "SELECT TOP 1 b.[start_time], b.[end_time], b.[duration_hours] FROM [booking_service_links] l "
                + "INNER JOIN [bookings] b ON l.[booking_id] = b.[booking_id] WHERE l.[" + linkColumn + "] = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, orderId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return;
                LocalTime start = getLocalTime(rs, "start_time");
                LocalTime end = getLocalTime(rs, "end_time");
                if (end == null) end = com.romanticdining.util.StayWindow.end(start, rs.getBigDecimal("duration_hours"));
                com.romanticdining.util.StayWindow.require(t, start, end, label);
            }
        }
    }

    public void updateCakeOrderSchedule(int cakeOrderId, String customText, LocalTime servingTime, int actorStaffId)
            throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            checkOrderWithinStay(conn, "cake_order_id", cakeOrderId, servingTime, "Giờ mang bánh bất ngờ");
            String sql = """
                    UPDATE [booking_cake_orders]
                    SET [custom_written_text] = ?, [surprise_serving_time] = ?
                    WHERE [cake_order_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                setNullableNString(ps, 1, customText);
                setNullableTime(ps, 2, servingTime);
                ps.setInt(3, cakeOrderId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "booking_cake_orders", cakeOrderId,
                    "Cập nhật giờ phục vụ/chữ bánh cho đơn bánh #" + cakeOrderId);
        });
    }

    public void updateGiftOrderSchedule(int giftOrderId, String cardMessage, LocalTime deliveryTime, int actorStaffId)
            throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            checkOrderWithinStay(conn, "gift_order_id", giftOrderId, deliveryTime, "Giờ trao hoa / quà");
            String sql = """
                    UPDATE [booking_gift_orders]
                    SET [card_message_content] = ?, [delivery_time_spot] = ?
                    WHERE [gift_order_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                setNullableNString(ps, 1, cardMessage);
                setNullableTime(ps, 2, deliveryTime);
                ps.setInt(3, giftOrderId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "booking_gift_orders", giftOrderId,
                    "Cập nhật giờ trao quà/thiệp cho đơn quà #" + giftOrderId);
        });
    }

    // ---------- Master Booking Transaction Helpers (Phase 5) ----------

    public record PersistedOrder(int orderId, BigDecimal price) {}

    public PersistedOrder insertCakeForBooking(Connection conn, BookingDraft draft) throws SQLException {
        BigDecimal base;
        String catalogSize;
        try (PreparedStatement ps = conn.prepareStatement("SELECT [base_price], [size] FROM [cake_catalog] WHERE [cake_id] = ?")) {
            ps.setInt(1, draft.getCakeId());
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new SQLException("Selected cake does not exist.");
                base = getBigDecimalOrZero(rs, "base_price");
                catalogSize = rs.getNString("size");
            }
        }
        // Gia tinh lai o server: gia mau + chenh lech doi co + phu thu nen (khach khong tu dat gia)
        // Banh tu form "Dat Banh Thiet Ke Rieng" (da xac nhan thong so): tinh theo bang gia banh thiet ke rieng
        BigDecimal price = draft.isCakeDesignConfirmed()
                ? com.romanticdining.service.CakeGiftOptions.customCakePrice(
                        draft.getCakeSize() != null ? draft.getCakeSize()
                                : com.romanticdining.service.CakeGiftOptions.cakeSizeKey(catalogSize), draft.getCandleType())
                : com.romanticdining.service.CakeGiftOptions.catalogCakePriceLenient(
                        base, catalogSize, draft.getCakeSize(), draft.getCandleType());
        String sql = """
                INSERT INTO [booking_cake_orders]
                    ([cake_id], [custom_written_text], [reference_image_url], [candle_type], [surprise_serving_time], [price],
                     [custom_size], [custom_flavor], [cake_color], [special_request], [serving_time], [design_confirmed])
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setInt(1, draft.getCakeId());
            setNullableNString(ps, 2, draft.getCakeWrittenText());
            setNullableNString(ps, 3, draft.getCakeReferenceImageUrl());
            setNullableNString(ps, 4, draft.getCandleType());
            setNullableTime(ps, 5, draft.getCakeSurpriseServingTime());
            ps.setBigDecimal(6, price);
            setNullableNString(ps, 7, draft.getCakeSize());
            setNullableNString(ps, 8, draft.getCakeFlavor());
            setNullableNString(ps, 9, draft.getCakeColor());
            setNullableNString(ps, 10, draft.getCakeSpecialRequest());
            // Banh co san khong co gio phuc vu rieng -> dung gio mang ra
            setNullableTime(ps, 11, draft.getCakeServingTime() != null ? draft.getCakeServingTime() : draft.getCakeSurpriseServingTime());
            ps.setBoolean(12, draft.isCakeDesignConfirmed());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Failed creating booking_cake_orders.");
                return new PersistedOrder(keys.getInt(1), price);
            }
        }
    }

    public PersistedOrder insertGiftForBooking(Connection conn, BookingDraft draft) throws SQLException {
        BigDecimal base;
        String category;
        try (PreparedStatement ps = conn.prepareStatement("SELECT [price], [category] FROM [gift_catalog] WHERE [gift_id] = ?")) {
            ps.setInt(1, draft.getGiftId());
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new SQLException("Selected gift does not exist.");
                base = getBigDecimalOrZero(rs, "price");
                category = rs.getString("category");
            }
        }
        BigDecimal price = com.romanticdining.service.CakeGiftOptions.isResizable(category)
                ? com.romanticdining.service.CakeGiftOptions.giftPrice(base, category, draft.getGiftSize()) : base;
        String sql = """
                INSERT INTO [booking_gift_orders] ([gift_id], [card_message_content], [delivery_time_spot], [price],
                                                   [gift_size], [color_tone], [special_request])
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setInt(1, draft.getGiftId());
            setNullableNString(ps, 2, draft.getGiftCardMessage());
            setNullableTime(ps, 3, draft.getGiftDeliveryTimeSpot());
            ps.setBigDecimal(4, price);
            setNullableNString(ps, 5, com.romanticdining.service.CakeGiftOptions.isResizable(category) ? draft.getGiftSize() : null);
            setNullableNString(ps, 6, draft.getGiftColorTone());
            setNullableNString(ps, 7, draft.getGiftSpecialRequest());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                if (!keys.next()) throw new SQLException("Failed creating booking_gift_orders.");
                return new PersistedOrder(keys.getInt(1), price);
            }
        }
    }

    private void bindParams(PreparedStatement ps, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) {
            Object p = params.get(i);
            if (p instanceof BigDecimal bd) ps.setBigDecimal(i + 1, bd);
            else ps.setNString(i + 1, String.valueOf(p));
        }
    }

    private static CakeItem mapCake(ResultSet rs) throws SQLException {
        CakeItem c = new CakeItem();
        c.setCakeId(rs.getInt("cake_id"));
        c.setCakeName(rs.getNString("cake_name"));
        c.setCategory(rs.getNString("category"));
        c.setFlavor(rs.getNString("flavor"));
        c.setSize(rs.getNString("size"));
        c.setBasePrice(getBigDecimalOrZero(rs, "base_price"));
        c.setImageUrl(rs.getNString("image_url"));
        return c;
    }

    private static GiftItem mapGift(ResultSet rs) throws SQLException {
        GiftItem g = new GiftItem();
        g.setGiftId(rs.getInt("gift_id"));
        g.setGiftName(rs.getNString("gift_name"));
        g.setCategory(rs.getNString("category"));
        g.setDescription(rs.getNString("description"));
        g.setPrice(getBigDecimalOrZero(rs, "price"));
        g.setImageUrl(rs.getNString("image_url"));
        return g;
    }
}
