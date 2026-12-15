package com.romanticdining.dao;

import com.romanticdining.config.AppConfig;
import com.romanticdining.config.DBContext;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Hang cho ban (waitlist) tai quay: khach den khong co ban trong -> lay so W01, W02...; khach da dat truoc
 * nhung ban chua san sang -> so uu tien P01... (luon dung dau hang).
 * Trang thai: WAITING (dang cho, call_count = so lan da goi) -> SEATED (da vao ban) | SKIPPED (qua luot) | CANCELLED (bo ve).
 * So thu tu danh lai tu 01 moi ngay.
 */
public class WaitlistDAO extends BaseDAO {

    public static final String ST_WAITING = "WAITING";
    public static final String ST_SEATED = "SEATED";
    public static final String ST_SKIPPED = "SKIPPED";
    public static final String ST_CANCELLED = "CANCELLED";

    private static final DateTimeFormatter HM = DateTimeFormatter.ofPattern("HH:mm");

    private static final String SELECT_BASE = """
            SELECT w.[waitlist_id], w.[ticket_code], w.[customer_name], w.[phone_number], w.[guest_count],
                   w.[priority_booking_id], w.[is_priority], w.[status], w.[assigned_table_id], w.[call_count],
                   w.[note], w.[created_at], w.[updated_at], w.[seated_booking_id],
                   t.[table_number] AS assigned_table_number,
                   pb.[booking_code] AS priority_booking_code, pb.[table_id] AS priority_table_id,
                   pt.[table_number] AS priority_table_number, pb.[booking_status] AS priority_booking_status,
                   CASE WHEN pt.[table_id] IS NOT NULL AND pt.[status] = 'AVAILABLE'
                             AND NOT EXISTS (SELECT 1 FROM [bookings] ob WHERE ob.[table_id] = pt.[table_id]
                                             AND ob.[booking_id] <> pb.[booking_id] AND ob.[booking_status] = 'ARRIVED')
                        THEN 1 ELSE 0 END AS priority_table_free,
                   w.[order_token],
                   (SELECT ISNULL(SUM(pi.[quantity]), 0) FROM [waitlist_preorder_items] pi WHERE pi.[waitlist_id] = w.[waitlist_id]) AS preorder_qty,
                   sb.[booking_code] AS seated_booking_code,
                   w.[wanted_table_id], wt.[table_number] AS wanted_table_number, w.[wanted_notified_at]
            FROM [waitlist_entries] w
            LEFT JOIN [tables] wt ON wt.[table_id] = w.[wanted_table_id]
            LEFT JOIN [tables] t ON t.[table_id] = w.[assigned_table_id]
            LEFT JOIN [bookings] pb ON pb.[booking_id] = w.[priority_booking_id]
            LEFT JOIN [tables] pt ON pt.[table_id] = pb.[table_id]
            LEFT JOIN [bookings] sb ON sb.[booking_id] = w.[seated_booking_id]
            """;

    /** Cac phieu trong ngay: dang cho (uu tien truoc, den truoc) roi den phieu da xu ly (moi nhat truoc). */
    public List<Map<String, Object>> findToday() throws SQLException {
        String sql = SELECT_BASE + """
                WHERE CAST(w.[created_at] AS DATE) = CAST(GETDATE() AS DATE)
                ORDER BY CASE WHEN w.[status] = 'WAITING' THEN 0 ELSE 1 END,
                         CASE WHEN w.[status] = 'WAITING' THEN w.[is_priority] ELSE 0 END DESC,
                         CASE WHEN w.[status] = 'WAITING' THEN w.[created_at] END ASC,
                         ISNULL(w.[updated_at], w.[created_at]) DESC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            int pos = 0;
            while (rs.next()) {
                Map<String, Object> m = map(rs);
                if (ST_WAITING.equals(m.get("status"))) m.put("position", ++pos);
                list.add(m);
            }
        }
        return list;
    }

    public Map<String, Object> find(int id) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(SELECT_BASE + " WHERE w.[waitlist_id] = ?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? map(rs) : null;
            }
        }
    }

    /** Phieu dang cho (WAITING) hom nay cua SDT nay (chuan hoa 0/+84/khoang trang), null neu khong co. */
    public Map<String, Object> findWaitingByPhone(String phone) throws SQLException {
        String target = normalizePhone(phone);
        if (target.isEmpty()) return null;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(SELECT_BASE + """
                     WHERE w.[status] = 'WAITING'
                       AND CAST(w.[created_at] AS DATE) = CAST(GETDATE() AS DATE)
                     ORDER BY w.[created_at] ASC
                     """)) {
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    if (target.equals(normalizePhone(rs.getString("phone_number")))) {
                        return map(rs);
                    }
                }
            }
        }
        return null;
    }

    private static String normalizePhone(String phone) {
        if (phone == null) return "";
        String d = phone.replaceAll("\\D", "");
        if (d.startsWith("84") && d.length() == 11) d = "0" + d.substring(2);
        return d;
    }

    /** Khoa dong phieu dang WAITING trong transaction de chong 2 nhan vien bam xep ban dong thoi. */
    public boolean lockWaitingForSeat(Connection conn, int id) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT 1 FROM [waitlist_entries] WITH (UPDLOCK, HOLDLOCK) WHERE [waitlist_id] = ? AND [status] = 'WAITING'")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    /** Lay so moi. Tra ve {id, ticketCode}. So danh rieng cho hang thuong (W) va hang uu tien (P), lai tu 01 moi ngay. */
    public Map<String, Object> create(String name, String phone, int guests, String note, Integer priorityBookingId)
            throws SQLException {
        return create(name, phone, guests, note, priorityBookingId, null);
    }

    /** @param wantedTableId ban khach muon ngoi dung (dang ban), null = ban nao trong cung duoc. */
    public Map<String, Object> create(String name, String phone, int guests, String note, Integer priorityBookingId,
                                      Integer wantedTableId) throws SQLException {
        boolean priority = priorityBookingId != null;
        String phoneKey = normalizePhone(phone);
        return DBContext.executeInTransaction(conn -> {
            // Khoa toan bo phieu trong ngay: vua cap so lien tuc, vua chong 2 lan bam dong thoi cap trung phieu cho 1 SDT
            int seq = 1;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT [is_priority], [status], [phone_number], [ticket_code] FROM [waitlist_entries] WITH (UPDLOCK, HOLDLOCK)
                    WHERE CAST([created_at] AS DATE) = CAST(GETDATE() AS DATE)
                    """)) {
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        if (rs.getBoolean("is_priority") == priority) seq++;
                        if (!priority && !phoneKey.isEmpty() && ST_WAITING.equals(rs.getString("status"))
                                && phoneKey.equals(normalizePhone(rs.getString("phone_number")))) {
                            throw new IllegalArgumentException("SĐT " + phone.trim() + " đang giữ số " + rs.getString("ticket_code")
                                    + " chưa vào bàn. Mỗi số điện thoại chỉ lấy 1 số chờ.");
                        }
                    }
                }
            }
            String code = (priority ? "P" : "W") + (seq < 10 ? "0" + seq : String.valueOf(seq));
            int id;
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [waitlist_entries] ([ticket_code], [customer_name], [phone_number], [guest_count],
                        [priority_booking_id], [is_priority], [status], [note], [created_at], [updated_at], [order_token], [wanted_table_id])
                    OUTPUT INSERTED.[waitlist_id]
                    VALUES (?, ?, ?, ?, ?, ?, 'WAITING', ?, SYSDATETIME(), SYSDATETIME(), ?, ?)
                    """)) {
                ps.setString(1, code);
                ps.setNString(2, name);
                ps.setString(3, phone);
                ps.setInt(4, guests);
                setNullableInt(ps, 5, priorityBookingId);
                ps.setBoolean(6, priority);
                setNullableNString(ps, 7, note);
                ps.setString(8, newToken());
                setNullableInt(ps, 9, wantedTableId);
                try (ResultSet rs = ps.executeQuery()) {
                    rs.next();
                    id = rs.getInt(1);
                }
            }
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("id", id);
            m.put("ticketCode", code);
            return m;
        });
    }

    /** Goi khach (lan dau hoac goi lai): tang call_count, ghi ban se vao. */
    public boolean call(int id, Integer tableId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [waitlist_entries]
                     SET [call_count] = [call_count] + 1,
                         [assigned_table_id] = COALESCE(?, [assigned_table_id]),
                         [updated_at] = SYSDATETIME()
                     WHERE [waitlist_id] = ? AND [status] = 'WAITING'
                     """)) {
            setNullableInt(ps, 1, tableId);
            ps.setInt(2, id);
            return ps.executeUpdate() > 0;
        }
    }

    /** Doi trang thai (chi tu trang thai {@code fromStatus}). */
    public boolean changeStatus(int id, String fromStatus, String toStatus) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [waitlist_entries] SET [status] = ?, [updated_at] = SYSDATETIME()
                     WHERE [waitlist_id] = ? AND [status] = ?
                     """)) {
            ps.setString(1, toStatus);
            ps.setInt(2, id);
            ps.setString(3, fromStatus);
            return ps.executeUpdate() > 0;
        }
    }

    public boolean markSeated(int id, int tableId, int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     UPDATE [waitlist_entries]
                     SET [status] = 'SEATED', [assigned_table_id] = ?, [seated_booking_id] = ?, [updated_at] = SYSDATETIME()
                     WHERE [waitlist_id] = ? AND [status] = 'WAITING'
                     """)) {
            ps.setInt(1, tableId);
            ps.setInt(2, bookingId);
            ps.setInt(3, id);
            return ps.executeUpdate() > 0;
        }
    }

    /** Don da dat truoc dang co phieu uu tien chua xu ly? */
    /** Don dat truoc dang co so uu tien cho trong hang cho: bookingId -> so phieu (VD P03). Cho trang check-in. */
    public Map<Integer, String> findActivePriorityCodes() throws SQLException {
        Map<Integer, String> map = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT [priority_booking_id], [ticket_code] FROM [waitlist_entries] "
                             + "WHERE [priority_booking_id] IS NOT NULL AND [status] = 'WAITING'");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) map.put(rs.getInt(1), rs.getString(2));
        }
        return map;
    }

    public boolean hasActivePriority(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT TOP 1 1 FROM [waitlist_entries] WHERE [priority_booking_id] = ? AND [status] = 'WAITING'")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    /** Thong ke phieu trong ngay. */
    public Map<String, Object> statsToday() throws SQLException {
        Map<String, Object> m = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT COUNT(*) AS total,
                            SUM(CASE WHEN [status] = 'WAITING' THEN 1 ELSE 0 END) AS waiting,
                            SUM(CASE WHEN [status] = 'SEATED' THEN 1 ELSE 0 END) AS seated,
                            SUM(CASE WHEN [status] = 'SKIPPED' THEN 1 ELSE 0 END) AS skipped,
                            SUM(CASE WHEN [status] = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled,
                            SUM(CASE WHEN [is_priority] = 1 THEN 1 ELSE 0 END) AS priority,
                            AVG(CASE WHEN [status] = 'SEATED' AND [updated_at] IS NOT NULL
                                     THEN CAST(DATEDIFF(SECOND, [created_at], [updated_at]) AS FLOAT) / 60 END) AS avg_wait,
                            MAX(CASE WHEN [status] = 'SEATED' AND [updated_at] IS NOT NULL
                                     THEN DATEDIFF(MINUTE, [created_at], [updated_at]) END) AS max_wait,
                            SUM(ISNULL([guest_count], 0)) AS guests
                     FROM [waitlist_entries]
                     WHERE CAST([created_at] AS DATE) = CAST(GETDATE() AS DATE)
                     """);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                m.put("total", rs.getInt("total"));
                m.put("waiting", rs.getInt("waiting"));
                m.put("seated", rs.getInt("seated"));
                m.put("skipped", rs.getInt("skipped"));
                m.put("cancelled", rs.getInt("cancelled"));
                m.put("priority", rs.getInt("priority"));
                m.put("guests", rs.getInt("guests"));
                double avg = rs.getDouble("avg_wait");
                m.put("avgWait", rs.wasNull() ? null : (int) Math.round(avg));
                int max = rs.getInt("max_wait");
                m.put("maxWait", rs.wasNull() ? null : max);
            }
        }
        return m;
    }

    /**
     * Ban co the xep khach NGAY BAY GIO (nha hang chinh): ban dang hoat dong, khong co khach dang ngoi,
     * khong vuong don dat truoc trong khoang [bay gio, bay gio + thoi gian ngoi mac dinh] (tinh ca buffer don ban).
     * Ban dang don (cleaning_until > bay gio) van liet ke kem gio don xong de nhan vien can nhac.
     */
    public List<Map<String, Object>> findFreeTablesNow() throws SQLException {
        int buf = BookingDAO.bufferMinutes();
        LocalTime now = LocalTime.now();
        int nowMin = now.getHour() * 60 + now.getMinute();
        int stayMin = Math.max(30, SystemParameterDAO.getInt("default_stay_hours", 2) * 60);
        String sql = """
                SELECT t.[table_id], t.[table_number], t.[capacity], ra.[area_name], ra.[floor_number], ra.[floor_name],
                       t.[cleaning_until],
                       (SELECT MIN(BSTART) FROM [bookings] b LEFT JOIN [time_slots] tsb ON tsb.[slot_id] = b.[slot_id]
                        WHERE b.[booking_date] = CAST(GETDATE() AS DATE) AND b.[booking_status] IN ('PENDING', 'CONFIRMED')
                          AND (b.[table_id] = t.[table_id]
                               OR EXISTS (SELECT 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = b.[booking_id] AND e.[table_id] = t.[table_id]))
                          AND BSTART >= ?) AS next_booking_min
                FROM [tables] t
                INNER JOIN [restaurant_areas] ra ON ra.[area_id] = t.[area_id]
                WHERE ra.[restaurant_id] = ? AND t.[status] = 'AVAILABLE'
                  AND NOT EXISTS (
                      SELECT 1 FROM [table_availability_slots] tas
                      INNER JOIN [time_slots] ts ON ts.[slot_id] = tas.[slot_id]
                      WHERE tas.[table_id] = t.[table_id]
                        AND tas.[booking_date] = CAST(GETDATE() AS DATE)
                        AND (tas.[status] = 'BLOCKED'
                             OR (tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE()))
                        AND (CASE WHEN ts.[end_time] > ts.[start_time]
                                  THEN CASE WHEN CAST(GETDATE() AS TIME) >= ts.[start_time] AND CAST(GETDATE() AS TIME) < ts.[end_time] THEN 1 ELSE 0 END
                                  ELSE CASE WHEN CAST(GETDATE() AS TIME) >= ts.[start_time] OR CAST(GETDATE() AS TIME) < ts.[end_time] THEN 1 ELSE 0 END
                             END) = 1
                  )
                  AND NOT EXISTS (
                      SELECT 1 FROM [bookings] b LEFT JOIN [time_slots] tsb ON tsb.[slot_id] = b.[slot_id]
                      WHERE b.[booking_date] BETWEEN DATEADD(DAY, -1, CAST(GETDATE() AS DATE)) AND DATEADD(DAY, 1, CAST(GETDATE() AS DATE))
                        AND (b.[table_id] = t.[table_id]
                             OR EXISTS (SELECT 1 FROM [booking_extra_tables] e WHERE e.[booking_id] = b.[booking_id] AND e.[table_id] = t.[table_id]))
                        AND ((b.[booking_status] = 'ARRIVED' AND b.[checked_out_at] IS NULL)
                             OR (b.[booking_status] IN ('PENDING', 'CONFIRMED')
                                 AND (BSTART + DATEDIFF(DAY, CAST(GETDATE() AS DATE), b.[booking_date]) * 1440) < ?
                                 AND (BEND + DATEDIFF(DAY, CAST(GETDATE() AS DATE), b.[booking_date]) * 1440) + ? > ?))
                  )
                ORDER BY ra.[floor_number], t.[table_number]
                """.replace("BSTART", BookingDAO.B_START_MIN).replace("BEND", BookingDAO.B_END_MIN);
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, nowMin);
            ps.setInt(2, AppConfig.getPrimaryRestaurantId());
            ps.setInt(3, nowMin + stayMin + buf);
            ps.setInt(4, buf);
            ps.setInt(5, nowMin);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("tableId", rs.getInt("table_id"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("capacity", rs.getInt("capacity"));
                    m.put("areaName", rs.getNString("area_name"));
                    String fn = rs.getNString("floor_name");
                    m.put("floorName", fn != null && !fn.isBlank() ? fn : "Tầng " + Math.max(1, rs.getInt("floor_number")));
                    Timestamp cu = rs.getTimestamp("cleaning_until");
                    m.put("cleaningUntil", cu != null && cu.toLocalDateTime().isAfter(LocalDateTime.now())
                            ? cu.toLocalDateTime().format(HM) : null);
                    int next = rs.getInt("next_booking_min");
                    m.put("nextBooking", rs.wasNull() ? null : String.format("%02d:%02d", (next / 60) % 24, next % 60));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /**
     * Phieu dang cho dung 1 ban: ban do vua trong (khong co khach, da don xong) -> bao nhan vien 1 lan / phieu.
     * Chay dinh ky tu ScheduledJobsManager. Tra ve so phieu da bao.
     */
    public int notifyWantedTablesFree() throws SQLException {
        Map<Integer, String> free = new LinkedHashMap<>();
        for (Map<String, Object> t : findFreeTablesNow()) {
            if (t.get("cleaningUntil") == null) free.put((Integer) t.get("tableId"), (String) t.get("tableNumber"));
        }
        if (free.isEmpty()) return 0;
        List<Object[]> due = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT [waitlist_id], [ticket_code], [customer_name], [guest_count], [wanted_table_id]
                     FROM [waitlist_entries]
                     WHERE [status] = 'WAITING' AND [wanted_table_id] IS NOT NULL AND [wanted_notified_at] IS NULL
                       AND CAST([created_at] AS DATE) = CAST(GETDATE() AS DATE)
                     ORDER BY [is_priority] DESC, [created_at] ASC
                     """);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                if (free.containsKey(rs.getInt("wanted_table_id"))) {
                    due.add(new Object[]{rs.getInt("waitlist_id"), rs.getString("ticket_code"), rs.getNString("customer_name"),
                            rs.getInt("guest_count"), rs.getInt("wanted_table_id")});
                }
            }
        }
        int n = 0;
        java.util.Set<Integer> told = new java.util.HashSet<>();
        for (Object[] d : due) {
            int tableId = (Integer) d[4];
            if (!told.add(tableId)) continue; // 1 ban chi bao phieu den truoc / uu tien truoc
            try (Connection conn = DBContext.getConnection();
                 PreparedStatement ps = conn.prepareStatement(
                         "UPDATE [waitlist_entries] SET [wanted_notified_at] = SYSDATETIME() WHERE [waitlist_id] = ? AND [wanted_notified_at] IS NULL")) {
                ps.setInt(1, (Integer) d[0]);
                if (ps.executeUpdate() == 0) continue;
            }
            String tableNo = free.get(tableId);
            StaffNotificationDAO.notifyQuietly(null, tableNo, "WAITLIST_TABLE_FREE",
                    "Bàn " + tableNo + " đã trống · số " + d[1] + " đang chờ",
                    "Khách " + d[2] + " (" + d[3] + " người, số " + d[1] + ") đang chờ đúng Bàn " + tableNo
                            + ". Mời khách vào bàn ở trang Hàng chờ.", "/waitlist");
            n++;
        }
        return n;
    }

    /**
     * Don dat truoc hom nay chua vao ban (cho / da xac nhan), hen trong khoang 3 tieng truoc -> 1 tieng sau bay gio,
     * chua co phieu uu tien dang cho: ung vien cho so uu tien P.. khi ban cua khach chua san sang.
     */
    public List<Map<String, Object>> findPriorityCandidates() throws SQLException {
        LocalTime now = LocalTime.now();
        int nowMin = now.getHour() * 60 + now.getMinute();
        String sql = """
                SELECT b.[booking_id], b.[booking_code], b.[booker_name], b.[booker_phone], b.[guest_count],
                       b.[booking_status], t.[table_number], BSTART AS start_min
                FROM [bookings] b
                LEFT JOIN [time_slots] tsb ON tsb.[slot_id] = b.[slot_id]
                LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                WHERE b.[booking_date] = CAST(GETDATE() AS DATE) AND b.[restaurant_id] = ?
                  AND b.[booking_status] IN ('PENDING', 'CONFIRMED')
                  AND BSTART BETWEEN ? AND ?
                  AND NOT EXISTS (SELECT 1 FROM [waitlist_entries] w WHERE w.[priority_booking_id] = b.[booking_id] AND w.[status] = 'WAITING')
                ORDER BY BSTART, b.[booking_code]
                """.replace("BSTART", BookingDAO.B_START_MIN);
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, AppConfig.getPrimaryRestaurantId());
            ps.setInt(2, nowMin - 180);
            ps.setInt(3, nowMin + 60);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("bookerPhone", rs.getString("booker_phone"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    m.put("status", rs.getString("booking_status"));
                    m.put("tableNumber", rs.getString("table_number"));
                    int s = rs.getInt("start_min");
                    m.put("time", String.format("%02d:%02d", (s / 60) % 24, s % 60));
                    list.add(m);
                }
            }
        }
        return list;
    }

    // ---------- Dong bo phieu uu tien voi trang thai don ----------

    /**
     * Phieu uu tien chua xu ly ma don da duoc check-in / hoan tat o trang khac (Check-in, chi tiet don...) -> tu chuyen
     * sang "Da vao ban" (gan dung ban + don); don da huy -> "Bo ve". Tranh phieu nam mai o hang uu tien.
     * @return so phieu da cap nhat
     */
    public int syncPriorityTickets() throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            int n;
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE w SET w.[status] = 'SEATED', w.[assigned_table_id] = b.[table_id],
                                 w.[seated_booking_id] = b.[booking_id], w.[updated_at] = SYSDATETIME()
                    FROM [waitlist_entries] w
                    INNER JOIN [bookings] b ON b.[booking_id] = w.[priority_booking_id]
                    WHERE w.[status] IN ('WAITING', 'SKIPPED') AND b.[booking_status] IN ('ARRIVED', 'COMPLETED')
                    """)) {
                n = ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE w SET w.[status] = 'CANCELLED', w.[updated_at] = SYSDATETIME()
                    FROM [waitlist_entries] w
                    INNER JOIN [bookings] b ON b.[booking_id] = w.[priority_booking_id]
                    WHERE w.[status] IN ('WAITING', 'SKIPPED') AND b.[booking_status] = 'CANCELLED'
                    """)) {
                n += ps.executeUpdate();
            }
            return n;
        }
    }

    // ---------- Goi mon truoc trong luc cho (QR tren phieu cho) ----------

    public static String newToken() {
        return java.util.UUID.randomUUID().toString().replace("-", "");
    }

    /** Ma QR cua phieu (phieu cu chua co ma -> cap moi). */
    public String ensureOrderToken(int id) throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [waitlist_entries] SET [order_token] = ? WHERE [waitlist_id] = ? AND [order_token] IS NULL")) {
                ps.setString(1, newToken());
                ps.setInt(2, id);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [order_token] FROM [waitlist_entries] WHERE [waitlist_id] = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) {
                    return rs.next() ? rs.getString(1) : null;
                }
            }
        }
    }

    public Map<String, Object> findByToken(String token) throws SQLException {
        if (token == null || !token.matches("[0-9a-fA-F]{32}")) return null;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(SELECT_BASE + " WHERE w.[order_token] = ?")) {
            ps.setString(1, token);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? map(rs) : null;
            }
        }
    }

    /** Cac mon khach da goi truoc (kem ten, gia hien tai, con ban khong). */
    public List<Map<String, Object>> findPreorder(int waitlistId) throws SQLException {
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("""
                     SELECT p.[item_id], p.[quantity], m.[item_name], m.[unit_price], m.[status]
                     FROM [waitlist_preorder_items] p
                     INNER JOIN [menu_items] m ON m.[item_id] = p.[item_id]
                     WHERE p.[waitlist_id] = ?
                     ORDER BY p.[preorder_item_id]
                     """)) {
            ps.setInt(1, waitlistId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("itemId", rs.getInt("item_id"));
                    m.put("quantity", rs.getInt("quantity"));
                    m.put("itemName", rs.getNString("item_name"));
                    m.put("unitPrice", getBigDecimalOrZero(rs, "unit_price"));
                    m.put("available", "AVAILABLE".equalsIgnoreCase(rs.getString("status")));
                    list.add(m);
                }
            }
        }
        return list;
    }

    /**
     * Ghi lai toan bo danh sach goi mon truoc cua phieu (thay danh sach cu). Chi khi phieu con dang cho.
     * @return false neu phieu khong con o hang cho
     */
    public boolean replacePreorder(int waitlistId, Map<Integer, Integer> itemQty) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [status] FROM [waitlist_entries] WITH (UPDLOCK) WHERE [waitlist_id] = ?")) {
                ps.setInt(1, waitlistId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next() || !(ST_WAITING.equals(rs.getString(1)) || ST_SKIPPED.equals(rs.getString(1)))) return false;
                }
            }
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [waitlist_preorder_items] WHERE [waitlist_id] = ?")) {
                ps.setInt(1, waitlistId);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement("""
                    INSERT INTO [waitlist_preorder_items] ([waitlist_id], [item_id], [quantity])
                    SELECT ?, [item_id], ? FROM [menu_items] WHERE [item_id] = ? AND [status] = 'AVAILABLE'
                    """)) {
                for (Map.Entry<Integer, Integer> e : itemQty.entrySet()) {
                    int q = e.getValue() == null ? 0 : Math.min(20, e.getValue());
                    if (q <= 0) continue;
                    ps.setInt(1, waitlistId);
                    ps.setInt(2, q);
                    ps.setInt(3, e.getKey());
                    ps.addBatch();
                }
                ps.executeBatch();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [waitlist_entries] SET [updated_at] = SYSDATETIME() WHERE [waitlist_id] = ?")) {
                ps.setInt(1, waitlistId);
                ps.executeUpdate();
            }
            return true;
        });
    }

    public void clearPreorder(int waitlistId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("DELETE FROM [waitlist_preorder_items] WHERE [waitlist_id] = ?")) {
            ps.setInt(1, waitlistId);
            ps.executeUpdate();
        }
    }

    private Map<String, Object> map(ResultSet rs) throws SQLException {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("id", rs.getInt("waitlist_id"));
        m.put("ticketCode", rs.getString("ticket_code"));
        m.put("customerName", rs.getNString("customer_name"));
        m.put("phone", rs.getString("phone_number"));
        m.put("guestCount", rs.getInt("guest_count"));
        m.put("priorityBookingId", getNullableInt(rs, "priority_booking_id"));
        m.put("priorityBookingCode", rs.getString("priority_booking_code"));
        m.put("priorityTableId", getNullableInt(rs, "priority_table_id"));
        m.put("priority", rs.getBoolean("is_priority"));
        String st = rs.getString("status");
        m.put("status", st);
        m.put("statusLabel", switch (st == null ? "" : st) {
            case ST_WAITING -> "Đang chờ";
            case ST_SEATED -> "Đã vào bàn";
            case ST_SKIPPED -> "Quá lượt";
            case ST_CANCELLED -> "Bỏ về";
            default -> st;
        });
        m.put("assignedTableId", getNullableInt(rs, "assigned_table_id"));
        m.put("assignedTableNumber", rs.getString("assigned_table_number"));
        m.put("callCount", rs.getInt("call_count"));
        m.put("note", rs.getNString("note"));
        Timestamp c = rs.getTimestamp("created_at");
        Timestamp u = rs.getTimestamp("updated_at");
        m.put("createdAtText", c != null ? c.toLocalDateTime().format(HM) : "");
        m.put("createdAtMs", c != null ? c.getTime() : 0L);
        m.put("updatedAtText", u != null ? u.toLocalDateTime().format(HM) : "");
        long waitedMin = c == null ? 0 : java.time.Duration.between(c.toLocalDateTime(),
                ST_WAITING.equals(st) || u == null ? LocalDateTime.now() : u.toLocalDateTime()).toMinutes();
        m.put("waitedMin", Math.max(0, waitedMin));
        m.put("seatedBookingId", getNullableInt(rs, "seated_booking_id"));
        m.put("seatedBookingCode", rs.getString("seated_booking_code"));
        m.put("priorityTableNumber", rs.getString("priority_table_number"));
        m.put("priorityBookingStatus", rs.getString("priority_booking_status"));
        m.put("wantedTableId", getNullableInt(rs, "wanted_table_id"));
        m.put("wantedTableNumber", rs.getString("wanted_table_number"));
        m.put("wantedNotified", rs.getTimestamp("wanted_notified_at") != null);
        m.put("priorityTableFree", rs.getInt("priority_table_free") == 1);
        m.put("orderToken", rs.getString("order_token"));
        m.put("preorderQty", rs.getInt("preorder_qty"));
        return m;
    }
}
