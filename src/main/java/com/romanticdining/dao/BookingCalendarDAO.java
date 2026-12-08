package com.romanticdining.dao;

import com.romanticdining.config.DBContext;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Time;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Lich thang cua trang Quan ly dat ban: moi ngay tong so don + the don gon (ca Online / tai quay / Quan ly dat ho). */
public class BookingCalendarDAO extends BaseDAO {

    /** Tra ve danh sach tuan (Thu 2 -> Chu nhat), moi o ngay: date, day, inMonth, isToday, items, total, active, cancelled. */
    public List<List<Map<String, Object>>> buildMonth(YearMonth ym) throws SQLException {
        LocalDate first = ym.atDay(1);
        LocalDate start = first.minusDays(first.getDayOfWeek().getValue() - DayOfWeek.MONDAY.getValue());
        LocalDate last = ym.atEndOfMonth();
        LocalDate end = last.plusDays(DayOfWeek.SUNDAY.getValue() - last.getDayOfWeek().getValue());

        Map<LocalDate, List<Map<String, Object>>> byDay = new LinkedHashMap<>();
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booking_date], COALESCE(b.[start_time], ts.[start_time]) AS st,
                       b.[booker_name], b.[guest_count], b.[booking_status], b.[booking_channel], t.[table_number]
                FROM [bookings] b
                LEFT JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
                LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                WHERE b.[booking_date] BETWEEN ? AND ?
                ORDER BY b.[booking_date], COALESCE(b.[start_time], ts.[start_time]), b.[booking_code]
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setDate(1, java.sql.Date.valueOf(start));
            ps.setDate(2, java.sql.Date.valueOf(end));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    Time st = rs.getTime("st");
                    m.put("time", st != null ? st.toLocalTime().toString().substring(0, 5) : "");
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    String status = rs.getString("booking_status");
                    m.put("status", status);
                    m.put("cancelled", "CANCELLED".equalsIgnoreCase(status));
                    String ch = rs.getString("booking_channel");
                    m.put("channel", ch);
                    m.put("channelLabel", "WALK_IN".equalsIgnoreCase(ch) ? "Tại quầy" : ("ADMIN".equalsIgnoreCase(ch) ? "Đặt hộ" : "Online"));
                    m.put("tableNumber", rs.getString("table_number"));
                    LocalDate d = rs.getDate("booking_date").toLocalDate();
                    byDay.computeIfAbsent(d, k -> new ArrayList<>()).add(m);
                }
            }
        }

        LocalDate today = LocalDate.now();
        List<List<Map<String, Object>>> weeks = new ArrayList<>();
        List<Map<String, Object>> week = new ArrayList<>();
        for (LocalDate d = start; !d.isAfter(end); d = d.plusDays(1)) {
            List<Map<String, Object>> items = byDay.getOrDefault(d, List.of());
            int cancelled = (int) items.stream().filter(i -> Boolean.TRUE.equals(i.get("cancelled"))).count();
            int guests = items.stream().filter(i -> !Boolean.TRUE.equals(i.get("cancelled")))
                    .mapToInt(i -> (Integer) i.get("guestCount")).sum();
            Map<String, Object> cell = new LinkedHashMap<>();
            cell.put("date", d.toString());
            cell.put("day", d.getDayOfMonth());
            cell.put("inMonth", d.getMonthValue() == ym.getMonthValue() && d.getYear() == ym.getYear());
            cell.put("isToday", d.equals(today));
            cell.put("weekend", d.getDayOfWeek() == DayOfWeek.SATURDAY || d.getDayOfWeek() == DayOfWeek.SUNDAY);
            cell.put("items", items);
            cell.put("total", items.size());
            cell.put("active", items.size() - cancelled);
            cell.put("cancelled", cancelled);
            cell.put("guests", guests);
            week.add(cell);
            if (week.size() == 7) {
                weeks.add(week);
                week = new ArrayList<>();
            }
        }
        return weeks;
    }
}
