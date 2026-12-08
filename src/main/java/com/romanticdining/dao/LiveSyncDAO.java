package com.romanticdining.dao;

import com.romanticdining.config.DBContext;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

/**
 * "Dau van tay" du lieu van hanh de cac trang Admin / Nhan vien / Khach tu cap nhat ngay khi co thay doi
 * (khong can tai lai trang thu cong). Moi bang: so dong + CHECKSUM_AGG(BINARY_CHECKSUM(*)) -> chuoi version.
 * Ket qua duoc cache ngan (1,5 giay) de nhieu tab cung hoi khong ton tai CSDL.
 */
public final class LiveSyncDAO {

    private static final String[] OPS_TABLES = {
            "bookings", "booking_payments", "booking_bill_summaries", "booking_refunds", "booking_extra_tables",
            "tables", "table_availability_slots", "booking_menu_orders", "booking_menu_item_details",
            "event_prep_checklists", "event_progress_logs", "booking_cake_orders", "booking_gift_orders",
            "booking_decor_requests", "booking_surprise_executions", "customer_complaints", "booking_reviews",
            "coupons", "restaurant_areas", "slot_date_schedules", "system_parameters",
            // QR tai ban (khach goi mon / goi nhan vien) & hang cho: trang van hanh tu cap nhat
            "table_qr_requests", "waitlist_entries"
    };
    private static final long CACHE_MS = 1500L;

    private static volatile String opsSql;
    private static volatile String opsVersion;
    private static volatile long opsAt;

    private LiveSyncDAO() {}

    /** Version toan bo du lieu van hanh (dung cho trang Admin / Nhan vien). */
    public static synchronized String opsVersion() throws SQLException {
        long now = System.currentTimeMillis();
        if (opsVersion != null && now - opsAt < CACHE_MS) return opsVersion;
        try (Connection conn = DBContext.getConnection()) {
            if (opsSql == null) opsSql = buildOpsSql(conn);
            try (Statement st = conn.createStatement(); ResultSet rs = st.executeQuery(opsSql)) {
                opsVersion = rs.next() ? digest(rs) : "0";
            }
        }
        opsAt = now;
        return opsVersion;
    }

    /** Version cac don cua mot khach (trang Don cua toi / chi tiet don / tai khoan). */
    public static String customerVersion(int userId) throws SQLException {
        String sql = """
                SELECT (SELECT COUNT_BIG(*) FROM [bookings] WITH (NOLOCK) WHERE [user_id] = ?),
                       (SELECT ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM(*)), 0) FROM [bookings] WITH (NOLOCK) WHERE [user_id] = ?),
                       (SELECT ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM(*)), 0) FROM [booking_payments] WITH (NOLOCK)
                            WHERE [booking_id] IN (SELECT [booking_id] FROM [bookings] WITH (NOLOCK) WHERE [user_id] = ?)),
                       (SELECT ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM(*)), 0) FROM [booking_bill_summaries] WITH (NOLOCK)
                            WHERE [booking_id] IN (SELECT [booking_id] FROM [bookings] WITH (NOLOCK) WHERE [user_id] = ?)),
                       (SELECT ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM(*)), 0) FROM [booking_refunds] WITH (NOLOCK)
                            WHERE [booking_id] IN (SELECT [booking_id] FROM [bookings] WITH (NOLOCK) WHERE [user_id] = ?)),
                       (SELECT ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM(*)), 0) FROM [event_prep_checklists] WITH (NOLOCK)
                            WHERE [booking_id] IN (SELECT [booking_id] FROM [bookings] WITH (NOLOCK) WHERE [user_id] = ?))
                """;
        try (Connection conn = DBContext.getConnection(); PreparedStatement ps = conn.prepareStatement(sql)) {
            for (int i = 1; i <= 6; i++) ps.setInt(i, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? digest(rs) : "0";
            }
        }
    }

    private static String buildOpsSql(Connection conn) throws SQLException {
        List<String> existing = new ArrayList<>();
        try (Statement st = conn.createStatement(); ResultSet rs = st.executeQuery("SELECT [name] FROM sys.tables")) {
            java.util.Set<String> names = new java.util.HashSet<>();
            while (rs.next()) names.add(rs.getString(1).toLowerCase());
            for (String t : OPS_TABLES) if (names.contains(t)) existing.add(t);
        }
        if (existing.isEmpty()) return "SELECT 0";
        StringBuilder sb = new StringBuilder("SELECT ");
        for (int i = 0; i < existing.size(); i++) {
            String t = existing.get(i);
            if (i > 0) sb.append(", ");
            sb.append("(SELECT COUNT_BIG(*) FROM [").append(t).append("] WITH (NOLOCK)), ")
              .append("(SELECT ISNULL(CHECKSUM_AGG(BINARY_CHECKSUM(*)), 0) FROM [").append(t).append("] WITH (NOLOCK))");
        }
        return sb.toString();
    }

    private static String digest(ResultSet rs) throws SQLException {
        int n = rs.getMetaData().getColumnCount();
        long h = 1125899906842597L;
        for (int i = 1; i <= n; i++) h = 31 * h + rs.getLong(i);
        return Long.toHexString(h);
    }
}
