package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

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
 * Thong bao tren chuong cua Admin / Nhan vien ([staff_notifications]):
 *  QR tai ban (goi mon, goi nhan vien, yeu cau thanh toan), don moi dat online, tin nhan chat...
 * Trang thai "da doc" dung chung cho ca nha hang (1 nhan vien xu ly la cac may khac het bao).
 */
public class StaffNotificationDAO extends BaseDAO {

    private static final Logger LOGGER = LoggerFactory.getLogger(StaffNotificationDAO.class);

    public static final String TYPE_QR_ORDER = "QR_ORDER";
    public static final String TYPE_QR_CALL = "QR_CALL";
    public static final String TYPE_QR_PAYMENT = "QR_PAYMENT";
    public static final String TYPE_NEW_BOOKING = "NEW_BOOKING";
    public static final String TYPE_ASSIGN_STAFF = "ASSIGN_STAFF";
    public static final String TYPE_STAFF_TASK = "STAFF_TASK";
    public static final String TYPE_CHAT = "CHAT";
    public static final String TYPE_WAITLIST = "WAITLIST";

    /** Tao thong bao chung toan quan; loi (VD bang chua nang cap) chi ghi log, khong lam hong nghiep vu chinh. */
    public static void notifyQuietly(Integer bookingId, String tableNumber, String type, String title, String message, String linkPath) {
        notifyStaffQuietly(null, bookingId, tableNumber, type, title, message, linkPath);
    }

    /** Tao thong bao rieng cho 1 nhan vien (targetStaffId != null) hoac chung toan quan (null). */
    public static void notifyStaffQuietly(Integer targetStaffId, Integer bookingId, String tableNumber,
                                          String type, String title, String message, String linkPath) {
        try {
            new StaffNotificationDAO().create(bookingId, targetStaffId, tableNumber, type, title, message, linkPath);
        } catch (Exception ex) {
            LOGGER.warn("Khong tao duoc thong bao {}: {}", type, ex.getMessage());
        }
    }

    public int create(Integer bookingId, String tableNumber, String type, String title, String message, String linkPath)
            throws SQLException {
        return create(bookingId, null, tableNumber, type, title, message, linkPath);
    }

    public int create(Integer bookingId, Integer targetStaffId, String tableNumber, String type,
                      String title, String message, String linkPath) throws SQLException {
        String sql = """
                INSERT INTO [staff_notifications] ([booking_id], [target_staff_id], [table_number], [title], [message], [type], [link_path])
                OUTPUT INSERTED.[notification_id]
                VALUES (?, ?, ?, ?, ?, ?, ?)
                """;
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            setNullableInt(ps, 1, bookingId);
            setNullableInt(ps, 2, targetStaffId);
            ps.setString(3, tableNumber);
            ps.setNString(4, cut(title, 200));
            setNullableNString(ps, 5, cut(message, 500));
            ps.setString(6, type);
            setNullableNString(ps, 7, linkPath);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    public int countUnread() throws SQLException {
        return countUnread(null);
    }

    public int countUnread(Integer staffUserId) throws SQLException {
        String sql = staffUserId != null
                ? "SELECT COUNT(*) FROM [staff_notifications] WITH (NOLOCK) WHERE [is_read] = 0 AND ([target_staff_id] IS NULL OR [target_staff_id] = ?)"
                : "SELECT COUNT(*) FROM [staff_notifications] WITH (NOLOCK) WHERE [is_read] = 0 AND [target_staff_id] IS NULL";
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            if (staffUserId != null) ps.setInt(1, staffUserId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /** Thong bao moi nhat (chua doc truoc), toi da limit dong. */
    public List<Map<String, Object>> findLatest(int limit) throws SQLException {
        return findLatest(limit, null);
    }

    public List<Map<String, Object>> findLatest(int limit, Integer staffUserId) throws SQLException {
        String scope = staffUserId != null
                ? "([target_staff_id] IS NULL OR [target_staff_id] = ?)"
                : "[target_staff_id] IS NULL";
        String sql = """
                SELECT TOP (?) [notification_id], [booking_id], [table_number], [title], [message], [type], [is_read],
                       [created_at], [link_path]
                FROM [staff_notifications] WITH (NOLOCK)
                WHERE %s AND ([is_read] = 0 OR [created_at] >= DATEADD(HOUR, -24, SYSDATETIME()))
                ORDER BY [is_read] ASC, [notification_id] DESC
                """.formatted(scope);
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, Math.max(1, Math.min(limit, 50)));
            if (staffUserId != null) ps.setInt(2, staffUserId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("id", rs.getInt("notification_id"));
                    m.put("bookingId", getNullableInt(rs, "booking_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("title", rs.getNString("title"));
                    m.put("message", rs.getNString("message"));
                    m.put("type", rs.getString("type"));
                    m.put("read", rs.getBoolean("is_read"));
                    Timestamp ts = rs.getTimestamp("created_at");
                    m.put("createdAtMs", ts != null ? ts.getTime() : 0L);
                    m.put("linkPath", rs.getNString("link_path"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    public void markRead(int notificationId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("UPDATE [staff_notifications] SET [is_read] = 1 WHERE [notification_id] = ?")) {
            ps.setInt(1, notificationId);
            ps.executeUpdate();
        }
    }

    public int markAllRead() throws SQLException {
        return markAllRead(null);
    }

    public int markAllRead(Integer staffUserId) throws SQLException {
        String sql = staffUserId != null
                ? "UPDATE [staff_notifications] SET [is_read] = 1 WHERE [is_read] = 0 AND ([target_staff_id] IS NULL OR [target_staff_id] = ?)"
                : "UPDATE [staff_notifications] SET [is_read] = 1 WHERE [is_read] = 0 AND [target_staff_id] IS NULL";
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            if (staffUserId != null) ps.setInt(1, staffUserId);
            return ps.executeUpdate();
        }
    }

    /** Nhan vien da xu ly yeu cau tren trang don -> danh dau da doc cac thong bao cung loai cua don. */
    public void markReadForBooking(int bookingId, String type) throws SQLException {
        markReadForBooking(bookingId, type, null);
    }

    public void markReadForBooking(int bookingId, String type, Integer targetStaffId) throws SQLException {
        StringBuilder sql = new StringBuilder(
                "UPDATE [staff_notifications] SET [is_read] = 1 WHERE [booking_id] = ? AND [is_read] = 0");
        if (type != null) sql.append(" AND [type] = ?");
        sql.append(targetStaffId != null ? " AND [target_staff_id] = ?" : " AND [target_staff_id] IS NULL");
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            int i = 1;
            ps.setInt(i++, bookingId);
            if (type != null) ps.setString(i++, type);
            if (targetStaffId != null) ps.setInt(i, targetStaffId);
            ps.executeUpdate();
        }
    }

    private static String cut(String s, int max) {
        if (s == null) return null;
        return s.length() <= max ? s : s.substring(0, max - 1) + "…";
    }
}
