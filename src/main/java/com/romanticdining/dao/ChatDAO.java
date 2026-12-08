package com.romanticdining.dao;

import com.romanticdining.config.DBContext;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Hoi thoai chat khach - nhan vien ([chat_conversations], [chat_messages]).
 * mode BOT: tro ly tu dong tra loi; LIVE: khach bam "Gap nhan vien tu van", nhan vien tra loi o /staff/chat, /admin/chat.
 * sender_type: CUSTOMER | BOT | STAFF | SYSTEM. staff_unread: so tin khach gui o che do LIVE ma nhan vien chua doc.
 */
public class ChatDAO extends BaseDAO {

    public static final String MODE_BOT = "BOT";
    public static final String MODE_LIVE = "LIVE";
    private static final DateTimeFormatter HM = DateTimeFormatter.ofPattern("HH:mm");
    private static final DateTimeFormatter DM_HM = DateTimeFormatter.ofPattern("dd/MM HH:mm");

    /** Tong so tin nhan khach gui ma nhan vien chua doc (muc "Tin nhan" + chuong). Loi -> 0. */
    public static int countStaffUnreadQuietly() {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT ISNULL(SUM([staff_unread]), 0) FROM [chat_conversations] WITH (NOLOCK) WHERE [mode] = 'LIVE' AND [status] = 'OPEN'");
             ResultSet rs = ps.executeQuery()) {
            return rs.next() ? rs.getInt(1) : 0;
        } catch (Exception ex) {
            return 0;
        }
    }

    /** Hoi thoai dang mo cua khach (dang nhap: theo customer_id; khach vang lai: theo guest_token). */
    public Map<String, Object> findOpen(Integer customerId, String guestToken) throws SQLException {
        if (customerId == null && (guestToken == null || guestToken.isBlank())) return null;
        String sql = customerId != null
                ? "SELECT TOP 1 * FROM [chat_conversations] WHERE [customer_id] = ? AND [status] = 'OPEN' ORDER BY [conversation_id] DESC"
                : "SELECT TOP 1 * FROM [chat_conversations] WHERE [guest_token] = ? AND [customer_id] IS NULL AND [status] = 'OPEN' ORDER BY [conversation_id] DESC";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            if (customerId != null) ps.setInt(1, customerId);
            else ps.setString(1, guestToken);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapConv(rs) : null;
            }
        }
    }

    public Map<String, Object> findById(int conversationId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT c.*, u.[full_name] AS customer_name, u.[phone_number] AS customer_phone
                     FROM [chat_conversations] c LEFT JOIN [users] u ON u.[user_id] = c.[customer_id]
                     WHERE c.[conversation_id] = ?
                     """)) {
            ps.setInt(1, conversationId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                Map<String, Object> m = mapConv(rs);
                m.put("customerName", rs.getNString("customer_name"));
                m.put("customerPhone", rs.getString("customer_phone"));
                m.put("displayName", displayName(m));
                return m;
            }
        }
    }

    public int create(Integer customerId, String guestToken, String guestName) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     INSERT INTO [chat_conversations] ([customer_id], [guest_token], [guest_name], [mode], [status], [updated_at], [staff_unread])
                     OUTPUT INSERTED.[conversation_id]
                     VALUES (?, ?, ?, 'BOT', 'OPEN', SYSDATETIME(), 0)
                     """)) {
            setNullableInt(ps, 1, customerId);
            ps.setString(2, guestToken);
            setNullableNString(ps, 3, guestName);
            try (ResultSet rs = ps.executeQuery()) {
                rs.next();
                return rs.getInt(1);
            }
        }
    }

    /** Them tin nhan; tin khach o che do LIVE tang staff_unread. Tra ve message_id. */
    public long addMessage(int conversationId, String senderType, String senderName, String content) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            long id;
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [chat_messages] ([conversation_id], [sender_type], [sender_name], [content], [created_at])
                    OUTPUT INSERTED.[message_id]
                    VALUES (?, ?, ?, ?, SYSDATETIME())
                    """)) {
                ps.setInt(1, conversationId);
                ps.setString(2, senderType);
                setNullableNString(ps, 3, senderName);
                ps.setNString(4, content);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    id = rs.getLong(1);
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [chat_conversations]
                    SET [updated_at] = SYSDATETIME(),
                        [staff_unread] = [staff_unread] + CASE WHEN ? = 'CUSTOMER' AND [mode] = 'LIVE' THEN 1 ELSE 0 END
                    WHERE [conversation_id] = ?
                    """)) {
                ps.setString(1, senderType);
                ps.setInt(2, conversationId);
                ps.executeUpdate();
            }
            return id;
        });
    }

    public List<Map<String, Object>> findMessages(int conversationId, long afterId, int limit) throws SQLException {
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT TOP (?) * FROM (
                         SELECT TOP (?) [message_id], [sender_type], [sender_name], [content], [created_at]
                         FROM [chat_messages] WHERE [conversation_id] = ? AND [message_id] > ?
                         ORDER BY [message_id] DESC
                     ) x ORDER BY [message_id] ASC
                     """)) {
            ps.setInt(1, limit);
            ps.setInt(2, limit);
            ps.setInt(3, conversationId);
            ps.setLong(4, afterId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("id", rs.getLong("message_id"));
                    m.put("sender", rs.getString("sender_type"));
                    m.put("name", rs.getNString("sender_name"));
                    m.put("content", rs.getNString("content"));
                    Timestamp t = rs.getTimestamp("created_at");
                    m.put("time", t != null ? t.toLocalDateTime().format(HM) : "");
                    list.add(m);
                }
            }
        }
        return list;
    }

    public void setMode(int conversationId, String mode) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [chat_conversations] SET [mode] = ?, [updated_at] = SYSDATETIME() WHERE [conversation_id] = ?")) {
            ps.setString(1, mode);
            ps.setInt(2, conversationId);
            ps.executeUpdate();
        }
    }

    public void close(int conversationId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [chat_conversations] SET [status] = 'CLOSED', [staff_unread] = 0, [updated_at] = SYSDATETIME() WHERE [conversation_id] = ?")) {
            ps.setInt(1, conversationId);
            ps.executeUpdate();
        }
    }

    public void markStaffRead(int conversationId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [chat_conversations] SET [staff_unread] = 0 WHERE [conversation_id] = ? AND [staff_unread] > 0")) {
            ps.setInt(1, conversationId);
            ps.executeUpdate();
        }
    }

    public void bumpStaffUnread(int conversationId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [chat_conversations] SET [staff_unread] = [staff_unread] + 1 WHERE [conversation_id] = ?")) {
            ps.setInt(1, conversationId);
            ps.executeUpdate();
        }
    }

    /** Ten khach hien thi cho nhan vien; khach vang lai dat ten khi chat thi luu guest_name. */
    public void setGuestName(int conversationId, String name) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "UPDATE [chat_conversations] SET [guest_name] = ? WHERE [conversation_id] = ?")) {
            ps.setNString(1, name);
            ps.setInt(2, conversationId);
            ps.executeUpdate();
        }
    }

    /**
     * Danh sach hoi thoai cho nhan vien: dang can nguoi (LIVE, OPEN) truoc, moi cap nhat truoc;
     * kem hoi thoai BOT / da dong trong 3 ngay gan nhat de tham khao.
     */
    public List<Map<String, Object>> listForStaff(int limit) throws SQLException {
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT TOP (?) c.*, u.[full_name] AS customer_name, u.[phone_number] AS customer_phone,
                            (SELECT TOP 1 m.[content] FROM [chat_messages] m WHERE m.[conversation_id] = c.[conversation_id]
                             ORDER BY m.[message_id] DESC) AS last_content,
                            (SELECT TOP 1 m.[sender_type] FROM [chat_messages] m WHERE m.[conversation_id] = c.[conversation_id]
                             ORDER BY m.[message_id] DESC) AS last_sender
                     FROM [chat_conversations] c LEFT JOIN [users] u ON u.[user_id] = c.[customer_id]
                     WHERE (c.[mode] = 'LIVE' AND c.[status] = 'OPEN') OR c.[updated_at] >= DATEADD(DAY, -3, SYSDATETIME())
                     ORDER BY CASE WHEN c.[mode] = 'LIVE' AND c.[status] = 'OPEN' THEN 0 ELSE 1 END, c.[updated_at] DESC
                     """)) {
            ps.setInt(1, limit);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = mapConv(rs);
                    m.put("customerName", rs.getNString("customer_name"));
                    m.put("customerPhone", rs.getString("customer_phone"));
                    m.put("displayName", displayName(m));
                    String last = rs.getNString("last_content");
                    m.put("lastContent", last != null && last.length() > 80 ? last.substring(0, 80) + "…" : last);
                    m.put("lastSender", rs.getString("last_sender"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    private static String displayName(Map<String, Object> m) {
        Object n = m.get("customerName");
        if (n != null && !String.valueOf(n).isBlank()) return String.valueOf(n);
        Object g = m.get("guestName");
        if (g != null && !String.valueOf(g).isBlank()) return g + " (khách vãng lai)";
        return "Khách vãng lai #" + m.get("id");
    }

    private Map<String, Object> mapConv(ResultSet rs) throws SQLException {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", rs.getInt("conversation_id"));
        m.put("customerId", getNullableInt(rs, "customer_id"));
        m.put("guestName", rs.getNString("guest_name"));
        m.put("guestToken", rs.getString("guest_token"));
        m.put("mode", rs.getString("mode"));
        m.put("status", rs.getString("status"));
        m.put("staffUnread", rs.getInt("staff_unread"));
        Timestamp u = rs.getTimestamp("updated_at");
        m.put("updatedAtText", u == null ? "" : (u.toLocalDateTime().toLocalDate().equals(LocalDate.now())
                ? u.toLocalDateTime().format(HM) : u.toLocalDateTime().format(DM_HM)));
        m.put("updatedAtMs", u != null ? u.getTime() : 0L);
        return m;
    }
}
