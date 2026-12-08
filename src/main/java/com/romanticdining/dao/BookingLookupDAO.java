package com.romanticdining.dao;

import com.romanticdining.config.DBContext;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Tra cuu don dat ban cong khai (khong can dang nhap) bang so dien thoai, hoac so dien thoai + ma don.
 * Chi tra ve thong tin da che (ten, SDT, email) + trang thai, gio, ban, tien do len mon / dich vu.
 */
public class BookingLookupDAO extends BaseDAO {

    private static final DateTimeFormatter DMY = DateTimeFormatter.ofPattern("dd/MM/yyyy");

    /** Chuan hoa SDT VN: bo khoang trang / dau cham / gach, +84 / 84 -> 0. Tra ve null neu khong hop le. */
    public static String normalizePhone(String raw) {
        if (raw == null) return null;
        String d = raw.replaceAll("[^0-9+]", "");
        if (d.startsWith("+84")) d = "0" + d.substring(3);
        else if (d.startsWith("84") && d.length() == 11) d = "0" + d.substring(2);
        return d.matches("0\\d{9}") ? d : null;
    }

    /**
     * @param phone  SDT da chuan hoa (0xxxxxxxxx)
     * @param code   ma don (null = tat ca don cua SDT tu 30 ngay truoc tro di, toi da 10 don)
     */
    public List<Map<String, Object>> lookup(String phone, String code) throws SQLException {
        String digits = phone.substring(1);
        StringBuilder sql = new StringBuilder("""
                SELECT TOP 30 b.[booking_id], b.[user_id] AS holder_user_id, b.[booking_code], b.[booking_date], b.[booking_status], b.[booker_name],
                       b.[booker_phone], b.[guest_count], b.[booking_channel], b.[checked_in_at],
                       COALESCE(b.[start_time], ts.[start_time]) AS st, b.[end_time],
                       u.[email] AS customer_email, t.[table_number], ra.[area_name], r.[restaurant_name],
                       ISNULL(bs.[total_amount], 0) AS total_amount, ISNULL(bs.[remaining_amount], 0) AS remaining_amount,
                       ISNULL(bs.[deposit_amount], 0) AS deposit_amount,
                       ISNULL((SELECT SUM(bp.[amount]) FROM [booking_payments] bp
                               WHERE bp.[booking_id] = b.[booking_id] AND bp.[payment_status] = 'PAID'), 0) AS total_paid,
                       (SELECT COUNT(*) FROM [booking_menu_item_details] d INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                        WHERE l.[booking_id] = b.[booking_id]) AS menu_total,
                       (SELECT COUNT(*) FROM [booking_menu_item_details] d INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                        WHERE l.[booking_id] = b.[booking_id] AND d.[prep_status] = 'COMPLETED') AS menu_done,
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id] AND ISNULL(c.[service_type], '') <> 'MENU') AS svc_total,
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id] AND ISNULL(c.[service_type], '') <> 'MENU' AND c.[is_completed] = 1) AS svc_done
                FROM [bookings] b
                LEFT JOIN [users] u ON u.[user_id] = b.[user_id]
                LEFT JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
                LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                LEFT JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                LEFT JOIN [restaurants] r ON r.[restaurant_id] = b.[restaurant_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                WHERE RIGHT(REPLACE(REPLACE(REPLACE(REPLACE(b.[booker_phone], ' ', ''), '.', ''), '-', ''), '+', ''), 9) = ?
                  AND LEN(REPLACE(REPLACE(REPLACE(REPLACE(b.[booker_phone], ' ', ''), '.', ''), '-', ''), '+', '')) BETWEEN 10 AND 11
                """);
        if (code != null) {
            sql.append(" AND b.[booking_code] = ? ");
        } else {
            sql.append(" AND b.[booking_date] >= ? ");
        }
        // Thu tu: dang ngoi tai quan -> don sap toi (gan nhat truoc) -> con lai theo ngay moi nhat, don moi dat truoc.
        // (Truoc day CASE ... END ASC tra NULL cho don cu nen don cu dung TRUOC don hom nay da xong / da huy, bi TOP cat mat don hom nay.)
        String upcoming = "(b.[booking_date] >= CAST(GETDATE() AS DATE) AND b.[booking_status] IN ('PENDING', 'CONFIRMED'))";
        sql.append(" ORDER BY CASE WHEN b.[booking_status] = 'ARRIVED' THEN 0 WHEN ").append(upcoming).append(" THEN 1 ELSE 2 END, ")
           .append(" CASE WHEN ").append(upcoming).append(" THEN b.[booking_date] END ASC, ")
           .append(" CASE WHEN ").append(upcoming).append(" THEN COALESCE(b.[start_time], ts.[start_time]) END ASC, ")
           .append(" b.[booking_date] DESC, b.[booking_id] DESC ");
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            ps.setString(1, digits);
            if (code != null) ps.setString(2, code);
            else ps.setDate(2, java.sql.Date.valueOf(LocalDate.now().minusDays(30)));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(map(rs));
            }
        }
        return list;
    }

    private Map<String, Object> map(ResultSet rs) throws SQLException {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("bookingCode", rs.getString("booking_code"));
        java.sql.Date d = rs.getDate("booking_date");
        m.put("dateText", d != null ? d.toLocalDate().format(DMY) : "");
        m.put("isToday", d != null && d.toLocalDate().equals(LocalDate.now()));
        Time st = rs.getTime("st");
        Time et = rs.getTime("end_time");
        m.put("timeText", (st != null ? st.toLocalTime().toString().substring(0, 5) : "")
                + (et != null ? " - " + et.toLocalTime().toString().substring(0, 5) : ""));
        String status = rs.getString("booking_status");
        m.put("status", status);
        m.put("statusLabel", switch (status == null ? "" : status.toUpperCase()) {
            case "PENDING" -> "Chờ xác nhận / chờ cọc";
            case "CONFIRMED" -> "Đã xác nhận";
            case "ARRIVED" -> "Đang phục vụ tại bàn";
            case "COMPLETED" -> "Đã hoàn tất";
            case "CANCELLED" -> "Đã hủy";
            default -> status;
        });
        m.put("bookerNameMasked", maskName(rs.getNString("booker_name")));
        m.put("phoneMasked", maskPhone(rs.getString("booker_phone")));
        String email = rs.getString("customer_email");
        m.put("emailMasked", email == null || email.endsWith("@guest.lamour.local") ? null : maskEmail(email));
        m.put("guestCount", rs.getInt("guest_count"));
        String ch = rs.getString("booking_channel");
        m.put("channelLabel", "WALK_IN".equalsIgnoreCase(ch) ? "Tại quầy" : ("ADMIN".equalsIgnoreCase(ch) ? "Nhà hàng đặt hộ" : "Đặt online"));
        // Don tai quay / dat ho con nam o ho so khach tam -> khach co the gan vao tai khoan (xem BookingLookupServlet action=claim)
        m.put("claimable", ("WALK_IN".equalsIgnoreCase(ch) || "ADMIN".equalsIgnoreCase(ch))
                && email != null && email.endsWith("@guest.lamour.local"));
        m.put("holderUserId", rs.getInt("holder_user_id"));
        m.put("bookerPhone", rs.getString("booker_phone"));
        m.put("tableNumber", rs.getString("table_number"));
        m.put("areaName", rs.getNString("area_name"));
        m.put("restaurantName", rs.getNString("restaurant_name"));
        m.put("totalAmount", nz(rs.getBigDecimal("total_amount")));
        m.put("totalPaid", nz(rs.getBigDecimal("total_paid")));
        m.put("remainingAmount", nz(rs.getBigDecimal("remaining_amount")));
        int menuTotal = rs.getInt("menu_total"), menuDone = rs.getInt("menu_done");
        int svcTotal = rs.getInt("svc_total"), svcDone = rs.getInt("svc_done");
        m.put("menuTotal", menuTotal);
        m.put("menuDone", menuDone);
        m.put("svcTotal", svcTotal);
        m.put("svcDone", svcDone);
        int all = menuTotal + svcTotal;
        m.put("progressPct", all == 0 ? 0 : (int) Math.round((menuDone + svcDone) * 100.0 / all));
        return m;
    }

    private static BigDecimal nz(BigDecimal v) { return v == null ? BigDecimal.ZERO : v; }

    /** "Nguyễn Văn Anh" -> "Nguyễn *** Anh"; "Anh" -> "A***". */
    public static String maskName(String name) {
        if (name == null || name.isBlank()) return "";
        String[] parts = name.trim().split("\\s+");
        if (parts.length == 1) return parts[0].substring(0, 1) + "***";
        return parts[0] + " *** " + parts[parts.length - 1];
    }

    /** "0901234567" -> "090***567". */
    public static String maskPhone(String phone) {
        if (phone == null) return "";
        String d = phone.replaceAll("\\D", "");
        if (d.length() < 7) return "***";
        return d.substring(0, 3) + "***" + d.substring(d.length() - 3);
    }

    /** "an.nguyen@gmail.com" -> "an***@gmail.com". */
    public static String maskEmail(String email) {
        if (email == null) return null;
        int at = email.indexOf('@');
        if (at <= 0) return "***";
        String local = email.substring(0, at);
        return local.substring(0, Math.min(2, local.length())) + "***" + email.substring(at);
    }
}
