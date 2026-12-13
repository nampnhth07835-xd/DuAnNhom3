package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * QR tai ban: moi luot khach ngoi (don ARRIVED) co 1 ma [bookings].[table_qr_token] rieng.
 * Khach quet ma -> /table-qr?token=... xem mon / dich vu, goi them mon (cho nhan vien duyet),
 * goi nhan vien, yeu cau thanh toan. Ma het hieu luc ngay khi don khong con ARRIVED.
 */
public class TableQrDAO extends BaseDAO {

    private static final Logger LOGGER = LoggerFactory.getLogger(TableQrDAO.class);

    public static final String TYPE_ORDER = "ORDER_ITEM";
    public static final String TYPE_CALL = "CALL_STAFF";
    public static final String TYPE_PAYMENT = "PAYMENT";

    public static final String ST_WAIT = "WAIT_CONFIRM";
    public static final String ST_ACCEPTED = "ACCEPTED";
    public static final String ST_REJECTED = "REJECTED";
    public static final String ST_DONE = "DONE";

    /**
     * Sinh ma QR cho moi don dang ARRIVED chua co ma (check-in, dat nhanh tai quay, khach den them, tach ban...).
     * Chay lai nhieu lan khong sao; loi chi ghi log.
     */
    public static int ensureTokensQuietly() {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [bookings]
                     SET [table_qr_token] = LOWER(REPLACE(CONVERT(VARCHAR(36), NEWID()), '-', '')
                                                  + LEFT(REPLACE(CONVERT(VARCHAR(36), NEWID()), '-', ''), 8))
                     WHERE [booking_status] = 'ARRIVED' AND [table_qr_token] IS NULL
                     """)) {
            return ps.executeUpdate();
        } catch (SQLException ex) {
            LOGGER.debug("ensure table QR tokens skipped: {}", ex.getMessage());
            return 0;
        }
    }

    /** Ma QR cua don (sinh ngay neu don dang ARRIVED ma chua co). null neu don khong ARRIVED. */
    public String findTokenForBooking(int bookingId) throws SQLException {
        ensureTokensQuietly();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT [table_qr_token] FROM [bookings] WHERE [booking_id] = ? AND [booking_status] = 'ARRIVED'")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString(1) : null;
            }
        }
    }

    /** Ma QR tai ban cua don DA HOAN TAT (khach quet lai sau bua an) -> ma don de mo trang danh gia; null neu khong co. */
    public String findCompletedBookingCodeByToken(String token) throws SQLException {
        if (token == null || !token.matches("[a-f0-9]{16,64}")) return null;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT TOP 1 [booking_code] FROM [bookings] WHERE [table_qr_token] = ? AND [booking_status] = 'COMPLETED'")) {
            ps.setString(1, token);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString(1) : null;
            }
        }
    }

    /** Don dang ARRIVED ung voi ma QR; null neu ma sai / don da xong / da huy. */
    public Map<String, Object> findArrivedBookingByToken(String token) throws SQLException {
        if (token == null || !token.matches("[a-f0-9]{16,64}")) return null;
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booker_name], b.[guest_count], b.[table_id], b.[booking_status],
                       b.[checked_in_at], t.[table_number], a.[area_name], a.[floor_name],
                       bs.[total_amount], bs.[remaining_amount], bs.[discount_amount], bs.[deposit_amount]
                FROM [bookings] b
                LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                LEFT JOIN [restaurant_areas] a ON a.[area_id] = t.[area_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                WHERE b.[table_qr_token] = ? AND b.[booking_status] = 'ARRIVED'
                """;
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, token);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("bookingId", rs.getInt("booking_id"));
                m.put("bookingCode", rs.getString("booking_code"));
                m.put("bookerName", rs.getNString("booker_name"));
                m.put("guestCount", rs.getInt("guest_count"));
                m.put("tableId", getNullableInt(rs, "table_id"));
                m.put("tableNumber", rs.getString("table_number"));
                m.put("areaName", rs.getNString("area_name"));
                m.put("floorName", rs.getNString("floor_name"));
                Timestamp ci = rs.getTimestamp("checked_in_at");
                m.put("checkedInAtMs", ci != null ? ci.getTime() : null);
                m.put("totalAmount", getBigDecimalOrZero(rs, "total_amount"));
                m.put("remainingAmount", getBigDecimalOrZero(rs, "remaining_amount"));
                m.put("discountAmount", getBigDecimalOrZero(rs, "discount_amount"));
                m.put("depositAmount", getBigDecimalOrZero(rs, "deposit_amount"));
                m.put("token", token);
                return m;
            }
        }
    }

    /** Hang muc dich vu (trang tri, banh, qua...) kem trang thai da len / chua. */
    public List<Map<String, Object>> findServiceProgress(int bookingId) throws SQLException {
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT [item_name], [is_completed], [service_type] FROM [event_prep_checklists]
                     WHERE [booking_id] = ? AND ISNULL([service_type], '') <> 'MENU' ORDER BY [checklist_id]
                     """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("itemName", rs.getNString("item_name"));
                    m.put("completed", rs.getBoolean("is_completed"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /** Khach gui yeu cau tu QR; tra ve request_id. */
    public int createRequest(int bookingId, Integer tableId, String type, Integer itemId, Integer quantity, String note)
            throws SQLException {
        String sql = """
                INSERT INTO [table_qr_requests] ([booking_id], [table_id], [request_type], [item_id], [quantity], [note], [status])
                OUTPUT INSERTED.[request_id]
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """;
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            setNullableInt(ps, 2, tableId);
            ps.setString(3, type);
            setNullableInt(ps, 4, itemId);
            setNullableInt(ps, 5, quantity);
            setNullableNString(ps, 6, note);
            ps.setString(7, ST_WAIT);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /** So yeu cau cung loai (va cung ghi chu neu co) da gui trong N giay gan day - chong bam lien tuc. */
    public int countRecent(int bookingId, String type, String note, int seconds) throws SQLException {
        String sql = "SELECT COUNT(*) FROM [table_qr_requests] WHERE [booking_id] = ? AND [request_type] = ?"
                + " AND [created_at] >= DATEADD(SECOND, -?, SYSDATETIME())" + (note != null ? " AND [note] = ?" : "");
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            ps.setString(2, type);
            ps.setInt(3, seconds);
            if (note != null) ps.setNString(4, note);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    public int countWaiting(int bookingId, String type) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT COUNT(*) FROM [table_qr_requests] WHERE [booking_id] = ? AND [request_type] = ? AND [status] = 'WAIT_CONFIRM'")) {
            ps.setInt(1, bookingId);
            ps.setString(2, type);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /** Yeu cau cua 1 don (moi nhat truoc). */
    public List<Map<String, Object>> findRequestsByBooking(int bookingId, int limit) throws SQLException {
        String sql = """
                SELECT TOP (?) r.[request_id], r.[booking_id], r.[request_type], r.[item_id], r.[quantity], r.[note], r.[status],
                       r.[created_at], r.[handled_at], mi.[item_name], mi.[unit_price], mi.[status] AS item_status,
                       u.[full_name] AS handled_by_name
                FROM [table_qr_requests] r
                LEFT JOIN [menu_items] mi ON mi.[item_id] = r.[item_id]
                LEFT JOIN [users] u ON u.[user_id] = r.[handled_by]
                WHERE r.[booking_id] = ?
                ORDER BY CASE WHEN r.[status] = 'WAIT_CONFIRM' THEN 0 ELSE 1 END, r.[request_id] DESC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, Math.max(1, limit));
            ps.setInt(2, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapRequest(rs));
            }
        }
        return list;
    }

    public Map<String, Object> findRequest(int requestId) throws SQLException {
        String sql = """
                SELECT r.[request_id], r.[booking_id], r.[request_type], r.[item_id], r.[quantity], r.[note], r.[status],
                       r.[created_at], r.[handled_at], mi.[item_name], mi.[unit_price], mi.[status] AS item_status,
                       u.[full_name] AS handled_by_name
                FROM [table_qr_requests] r
                LEFT JOIN [menu_items] mi ON mi.[item_id] = r.[item_id]
                LEFT JOIN [users] u ON u.[user_id] = r.[handled_by]
                WHERE r.[request_id] = ?
                """;
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, requestId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRequest(rs) : null;
            }
        }
    }

    /**
     * Chot trang thai 1 yeu cau dang cho (WAIT_CONFIRM -> ACCEPTED / REJECTED / DONE).
     * @return false neu yeu cau da duoc nguoi khac xu ly truoc
     */
    public boolean resolveRequest(int requestId, String newStatus, int actorId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [table_qr_requests] SET [status] = ?, [handled_by] = ?, [handled_at] = SYSDATETIME()
                     WHERE [request_id] = ? AND [status] = 'WAIT_CONFIRM'
                     """)) {
            ps.setString(1, newStatus);
            setNullableInt(ps, 2, actorId > 0 ? actorId : null);
            ps.setInt(3, requestId);
            return ps.executeUpdate() > 0;
        }
    }

    /** So yeu cau dang cho cua moi don dang ARRIVED (hien tren so do ban / ban dang phuc vu). */
    public Map<Integer, Integer> countWaitingByBooking() throws SQLException {
        Map<Integer, Integer> map = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT r.[booking_id], COUNT(*) FROM [table_qr_requests] r
                     JOIN [bookings] b ON b.[booking_id] = r.[booking_id] AND b.[booking_status] = 'ARRIVED'
                     WHERE r.[status] = 'WAIT_CONFIRM' GROUP BY r.[booking_id]
                     """);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) map.put(rs.getInt(1), rs.getInt(2));
        }
        return map;
    }

    private static Map<String, Object> mapRequest(ResultSet rs) throws SQLException {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("requestId", rs.getInt("request_id"));
        m.put("bookingId", rs.getInt("booking_id"));
        String type = rs.getString("request_type");
        m.put("type", type);
        m.put("itemId", getNullableInt(rs, "item_id"));
        m.put("quantity", getNullableInt(rs, "quantity"));
        m.put("note", rs.getNString("note"));
        String st = rs.getString("status");
        m.put("status", st);
        m.put("statusLabel", statusLabel(type, st));
        Timestamp c = rs.getTimestamp("created_at");
        m.put("createdAtMs", c != null ? c.getTime() : 0L);
        m.put("createdAtText", c != null ? c.toLocalDateTime().toLocalTime().withNano(0).toString().substring(0, 5) : "");
        m.put("itemName", rs.getNString("item_name"));
        BigDecimal price = rs.getBigDecimal("unit_price");
        m.put("unitPrice", price != null ? price : BigDecimal.ZERO);
        m.put("itemAvailable", "AVAILABLE".equalsIgnoreCase(rs.getString("item_status")));
        m.put("handledByName", rs.getNString("handled_by_name"));
        m.put("typeLabel", switch (type == null ? "" : type) {
            case TYPE_ORDER -> "Gọi thêm món";
            case TYPE_CALL -> "Gọi nhân viên";
            case TYPE_PAYMENT -> "Yêu cầu thanh toán";
            default -> type;
        });
        return m;
    }

    public static String statusLabel(String type, String status) {
        if (ST_WAIT.equals(status)) return TYPE_ORDER.equals(type) ? "Chờ nhân viên xác nhận" : "Đang chờ nhân viên";
        if (ST_ACCEPTED.equals(status)) return "Đã nhận món, bếp đang làm";
        if (ST_REJECTED.equals(status)) return "Xin lỗi, món đã hết";
        if (ST_DONE.equals(status)) return "Nhân viên đã hỗ trợ";
        return status;
    }
}
