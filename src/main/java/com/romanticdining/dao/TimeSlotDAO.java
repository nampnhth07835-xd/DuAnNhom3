package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.constant.BookingStatus;
import com.romanticdining.entity.TableAvailabilitySlot;
import com.romanticdining.entity.TimeSlot;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Time;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * DAO cho [time_slots], [table_availability_slots] và [slot_date_schedules].
 * - [VŨ - R210] Trịnh Nguyên Vũ sử dụng các hàm quản lý khung giờ phục vụ (findAll, findByRestaurantId, createTimeSlot, updateTimeSlot, deleteTimeSlot) tại /admin/menu.
 * - Các hàm lịch đóng/mở khung giờ theo ngày (slot_date_schedules) là phần mở rộng chung của thành viên trong nhóm.
 */
public class TimeSlotDAO extends BaseDAO {

    public List<TimeSlot> findAll() throws SQLException {
        String sql = """
                SELECT ts.*, r.[restaurant_name]
                FROM [time_slots] ts
                INNER JOIN [restaurants] r ON ts.[restaurant_id] = r.[restaurant_id]
                WHERE ISNULL(ts.[is_deleted], 0) = 0
                ORDER BY ts.[restaurant_id] ASC, ts.[start_time] ASC
                """;
        List<TimeSlot> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) list.add(mapSlot(rs));
        }
        return list;
    }

    public List<TimeSlot> findByRestaurantId(int restaurantId) throws SQLException {
        String sql = """
                SELECT ts.*, r.[restaurant_name]
                FROM [time_slots] ts
                INNER JOIN [restaurants] r ON ts.[restaurant_id] = r.[restaurant_id]
                WHERE ts.[restaurant_id] = ? AND ISNULL(ts.[is_deleted], 0) = 0
                ORDER BY ts.[start_time] ASC
                """;
        List<TimeSlot> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapSlot(rs));
            }
        }
        return list;
    }

    public TimeSlot findById(int slotId) throws SQLException {
        String sql = """
                SELECT ts.*, r.[restaurant_name]
                FROM [time_slots] ts
                INNER JOIN [restaurants] r ON ts.[restaurant_id] = r.[restaurant_id]
                WHERE ts.[slot_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, slotId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapSlot(rs) : null;
            }
        }
    }

    public int createTimeSlot(TimeSlot slot, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String sql = """
                    INSERT INTO [time_slots] ([restaurant_id], [slot_name], [start_time], [end_time], [slot_surcharge])
                    VALUES (?, ?, ?, ?, ?)
                    """;
            int newId;
            try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setInt(1, slot.getRestaurantId());
                ps.setNString(2, slot.getSlotName());
                ps.setTime(3, Time.valueOf(slot.getStartTime()));
                ps.setTime(4, Time.valueOf(slot.getEndTime()));
                ps.setBigDecimal(5, java.math.BigDecimal.ZERO); // khung gio khong thu phu phi
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed creating time slot.");
                    newId = keys.getInt(1);
                }
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "time_slots", newId,
                    "Tạo khung giờ '" + slot.getSlotName() + "' cho nhà hàng #" + slot.getRestaurantId());
            return newId;
        });
    }

    public void updateTimeSlot(TimeSlot slot, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    UPDATE [time_slots]
                    SET [slot_name] = ?, [start_time] = ?, [end_time] = ?, [slot_surcharge] = ?
                    WHERE [slot_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setNString(1, slot.getSlotName());
                ps.setTime(2, Time.valueOf(slot.getStartTime()));
                ps.setTime(3, Time.valueOf(slot.getEndTime()));
                ps.setBigDecimal(4, java.math.BigDecimal.ZERO); // khung gio khong thu phu phi
                ps.setInt(5, slot.getSlotId());
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "time_slots", slot.getSlotId(),
                    "Cập nhật khung giờ #" + slot.getSlotId() + " (" + slot.getSlotName() + ")");
        });
    }

    /**
     * Xoa khung gio.
     * @return so don SAP TOI (hom nay tro di, chua huy / chua hoan tat) dang dung khung gio -> > 0 thi KHONG xoa;
     *         0 = da xoa. Khung gio tung co don cu (da hoan tat / da huy / ngay da qua) duoc xoa mem (is_deleted = 1)
     *         de giu lich su don & hoa don; khung gio chua tung dung thi xoa han.
     */
    public int deleteTimeSlot(int slotId, int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT COUNT(*) FROM [bookings]
                    WHERE [slot_id] = ? AND [booking_date] >= CAST(GETDATE() AS DATE)
                      AND [booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                    """)) {
                ps.setInt(1, slotId);
                try (ResultSet rs = ps.executeQuery()) {
                    int upcoming = rs.next() ? rs.getInt(1) : 0;
                    if (upcoming > 0) return upcoming;
                }
            }
            boolean usedBefore;
            try (PreparedStatement ps = conn.prepareStatement("SELECT TOP 1 1 FROM [bookings] WHERE [slot_id] = ?")) {
                ps.setInt(1, slotId);
                try (ResultSet rs = ps.executeQuery()) {
                    usedBefore = rs.next();
                }
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "DELETE FROM [table_availability_slots] WHERE [slot_id] = ? AND [booking_date] >= CAST(GETDATE() AS DATE)")) {
                ps.setInt(1, slotId);
                ps.executeUpdate();
            }
            if (usedBefore) {
                try (PreparedStatement ps = conn.prepareStatement("UPDATE [time_slots] SET [is_deleted] = 1 WHERE [slot_id] = ?")) {
                    ps.setInt(1, slotId);
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "DELETE", "time_slots", slotId,
                        "Xóa khung giờ #" + slotId + " (ẩn, giữ lịch sử các đơn cũ)");
            } else {
                try (PreparedStatement ps = conn.prepareStatement(
                        "DELETE FROM [table_availability_slots] WHERE [slot_id] = ?")) {
                    ps.setInt(1, slotId);
                    ps.executeUpdate();
                }
                try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [time_slots] WHERE [slot_id] = ?")) {
                    ps.setInt(1, slotId);
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "DELETE", "time_slots", slotId, "Xóa khung giờ #" + slotId);
            }
            return 0;
        });
    }

    // ---------- Table Availability Matrix & Temporary Holds ----------

    public List<TableAvailabilitySlot> findAvailabilityMatrix(int restaurantId, LocalDate bookingDate, int slotId)
            throws SQLException {
        // "Da dat" tinh theo don con hieu luc (PENDING/CONFIRMED/ARRIVED) trung gio voi khung gio,
        // khong doc nhan BOOKED cu trong table_availability_slots (nhan nay khong duoc go khi don hoan tat/huy).
        String sql = """
                SELECT ISNULL(tas.[availability_id], 0) AS availability_id,
                       t.[table_id], ? AS slot_id, ? AS booking_date,
                       CASE
                           WHEN tas.[status] = 'BLOCKED' THEN 'BLOCKED'
                           WHEN """ + " " + BookingDAO.activeOverlapSql("t.[table_id]") + """
                                THEN 'BOOKED'
                           WHEN tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE() THEN 'HOLD_TEMPORARY'
                           ELSE 'AVAILABLE'
                       END AS status,
                       CASE
                           WHEN tas.[status] = 'HOLD_TEMPORARY' AND tas.[hold_expires_at] >= GETDATE() THEN tas.[hold_expires_at]
                           ELSE NULL
                       END AS hold_expires_at,
                       t.[table_number], ra.[area_name], ts.[slot_name], r.[restaurant_name]
                FROM [tables] t
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                INNER JOIN [restaurants] r ON ra.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [time_slots] ts ON ts.[slot_id] = ?
                LEFT JOIN [table_availability_slots] tas
                       ON tas.[table_id] = t.[table_id]
                      AND tas.[slot_id] = ts.[slot_id]
                      AND tas.[booking_date] = ?
                WHERE ra.[restaurant_id] = ?
                ORDER BY ra.[area_id] ASC, t.[table_number] ASC
                """;
        List<TableAvailabilitySlot> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            Date sqlDate = Date.valueOf(bookingDate);
            LocalTime[] w = BookingDAO.slotWindow(conn, slotId);
            int[] win = (w != null && w[0] != null) ? BookingDAO.windowMinutes(w[0], w[1]) : new int[]{0, 1440};
            int i = 1;
            ps.setInt(i++, slotId);
            ps.setDate(i++, sqlDate);
            ps.setDate(i++, sqlDate);   // activeOverlapSql: ngay
            ps.setInt(i++, win[1]);     // bat dau don < ket thuc khung
            ps.setInt(i++, win[0]);     // ket thuc don > bat dau khung
            ps.setInt(i++, slotId);
            ps.setDate(i++, sqlDate);
            ps.setInt(i, restaurantId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    TableAvailabilitySlot row = new TableAvailabilitySlot();
                    row.setAvailabilityId(rs.getInt("availability_id"));
                    row.setTableId(rs.getInt("table_id"));
                    row.setSlotId(rs.getInt("slot_id"));
                    row.setBookingDate(getLocalDate(rs, "booking_date"));
                    row.setStatus(rs.getString("status"));
                    row.setHoldExpiresAt(getLocalDateTime(rs, "hold_expires_at"));
                    row.setTableNumber(rs.getString("table_number"));
                    row.setAreaName(rs.getNString("area_name"));
                    row.setSlotName(rs.getNString("slot_name"));
                    row.setRestaurantName(rs.getNString("restaurant_name"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    /**
     * Atomically locks a table slot with HOLD_TEMPORARY for max_hold_time_minutes (from [restaurant_policies]).
     * Uses SQL Server UPDLOCK + HOLDLOCK to prevent double-booking race conditions.
     * Returns hold expiry timestamp if successful, or null if table is already booked/blocked/held.
     */
    public LocalDateTime holdTableTemporarily(int tableId, int slotId, LocalDate bookingDate) throws SQLException {
        return holdTableTemporarily(tableId, slotId, bookingDate, null);
    }

    public LocalDateTime holdTableTemporarily(int tableId, int slotId, LocalDate bookingDate, Integer heldByUserId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            // 1. Verify table is active & resolve hold duration from restaurant_policies
            String tableInfoSql = """
                    SELECT t.[status], ISNULL(rp.[max_hold_time_minutes], 15) AS hold_minutes
                    FROM [tables] t
                    INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                    LEFT JOIN [restaurant_policies] rp ON ra.[restaurant_id] = rp.[restaurant_id]
                    WHERE t.[table_id] = ?
                    """;
            int holdMinutes = 15;
            try (PreparedStatement ps = conn.prepareStatement(tableInfoSql)) {
                ps.setInt(1, tableId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next() || !"AVAILABLE".equalsIgnoreCase(rs.getNString("status"))) {
                        return null;
                    }
                    holdMinutes = Math.max(5, rs.getInt("hold_minutes"));
                }
            }

            // 1b. Khong cho giu ban neu dang co don hieu luc trong khung gio nay
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT TOP 1 1 FROM [bookings] b
                    WHERE b.[booking_date] = ? AND b.[slot_id] = ? AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                      AND (b.[table_id] = ? OR EXISTS (SELECT 1 FROM [booking_extra_tables] x WHERE x.[booking_id] = b.[booking_id] AND x.[table_id] = ?))
                    """)) {
                ps.setDate(1, Date.valueOf(bookingDate));
                ps.setInt(2, slotId);
                ps.setInt(3, tableId);
                ps.setInt(4, tableId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) return null;
                }
            }

            // 2. Lock existing availability slot row if present
            String lockSql = """
                    SELECT [availability_id], [status], [hold_expires_at], [held_by_user_id]
                    FROM [table_availability_slots] WITH (UPDLOCK, HOLDLOCK)
                    WHERE [table_id] = ? AND [slot_id] = ? AND [booking_date] = ?
                    """;
            Integer availId = null;
            String currentStatus = null;
            LocalDateTime currentExpires = null;
            Integer existingHolder = null;
            try (PreparedStatement ps = conn.prepareStatement(lockSql)) {
                ps.setInt(1, tableId);
                ps.setInt(2, slotId);
                ps.setDate(3, Date.valueOf(bookingDate));
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        availId = rs.getInt("availability_id");
                        currentStatus = rs.getNString("status");
                        currentExpires = getLocalDateTime(rs, "hold_expires_at");
                        int hVal = rs.getInt("held_by_user_id");
                        existingHolder = rs.wasNull() ? null : hVal;
                    }
                }
            }

            LocalDateTime now = LocalDateTime.now();
            boolean holdingOwn = heldByUserId != null && heldByUserId.equals(existingHolder);
            if (heldByUserId != null && !holdingOwn) {
                int maxHolds = BookingDAO.maxOpenBookingsPerAccount();
                try (PreparedStatement ps = conn.prepareStatement("""
                        SELECT COUNT(*) FROM [table_availability_slots]
                        WHERE [held_by_user_id] = ? AND [status] = 'HOLD_TEMPORARY' AND [hold_expires_at] > ?
                        """)) {
                    ps.setInt(1, heldByUserId);
                    ps.setTimestamp(2, java.sql.Timestamp.valueOf(now));
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next() && rs.getInt(1) >= maxHolds) {
                            throw new IllegalArgumentException("Mỗi tài khoản chỉ giữ chỗ tạm thời tối đa " + maxHolds + " bàn cùng lúc.");
                        }
                    }
                }
            }

            if (availId != null) {
                if (BookingStatus.SLOT_BOOKED.equalsIgnoreCase(currentStatus)
                        || BookingStatus.SLOT_BLOCKED.equalsIgnoreCase(currentStatus)) {
                    return null;
                }
                if (BookingStatus.SLOT_HOLD_TEMPORARY.equalsIgnoreCase(currentStatus)
                        && currentExpires != null && currentExpires.isAfter(now) && !holdingOwn) {
                    return null;
                }
                LocalDateTime newExpires = now.plusMinutes(holdMinutes);
                String updateSql = """
                        UPDATE [table_availability_slots]
                        SET [status] = 'HOLD_TEMPORARY', [hold_expires_at] = ?, [held_by_user_id] = ?
                        WHERE [availability_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(updateSql)) {
                    setNullableTimestamp(ps, 1, newExpires);
                    if (heldByUserId == null) ps.setNull(2, java.sql.Types.INTEGER); else ps.setInt(2, heldByUserId);
                    ps.setInt(3, availId);
                    ps.executeUpdate();
                }
                return newExpires;
            }

            LocalDateTime newExpires = now.plusMinutes(holdMinutes);
            String insertSql = """
                    INSERT INTO [table_availability_slots] ([table_id], [slot_id], [booking_date], [status], [hold_expires_at], [held_by_user_id])
                    VALUES (?, ?, ?, 'HOLD_TEMPORARY', ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(insertSql)) {
                ps.setInt(1, tableId);
                ps.setInt(2, slotId);
                ps.setDate(3, Date.valueOf(bookingDate));
                setNullableTimestamp(ps, 4, newExpires);
                if (heldByUserId == null) ps.setNull(5, java.sql.Types.INTEGER); else ps.setInt(5, heldByUserId);
                ps.executeUpdate();
            }
            return newExpires;
        });
    }

    /**
     * Admin upsert for [table_availability_slots] status with audit log.
     */
    public void upsertAvailabilityStatus(int tableId, int slotId, LocalDate bookingDate,
                                         String status, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer existingId = null;
            String checkSql = """
                    SELECT [availability_id] FROM [table_availability_slots]
                    WHERE [table_id] = ? AND [slot_id] = ? AND [booking_date] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(checkSql)) {
                ps.setInt(1, tableId);
                ps.setInt(2, slotId);
                ps.setDate(3, Date.valueOf(bookingDate));
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) existingId = rs.getInt("availability_id");
                }
            }

            LocalDateTime holdExpiry = BookingStatus.SLOT_HOLD_TEMPORARY.equals(status)
                    ? LocalDateTime.now().plusMinutes(15)
                    : null;

            if (existingId != null) {
                String upd = "UPDATE [table_availability_slots] SET [status] = ?, [hold_expires_at] = ? WHERE [availability_id] = ?";
                try (PreparedStatement ps = conn.prepareStatement(upd)) {
                    ps.setNString(1, status);
                    setNullableTimestamp(ps, 2, holdExpiry);
                    ps.setInt(3, existingId);
                    ps.executeUpdate();
                }
            } else {
                String ins = """
                        INSERT INTO [table_availability_slots] ([table_id], [slot_id], [booking_date], [status], [hold_expires_at])
                        VALUES (?, ?, ?, ?, ?)
                        """;
                try (PreparedStatement ps = conn.prepareStatement(ins)) {
                    ps.setInt(1, tableId);
                    ps.setInt(2, slotId);
                    ps.setDate(3, Date.valueOf(bookingDate));
                    ps.setNString(4, status);
                    setNullableTimestamp(ps, 5, holdExpiry);
                    ps.executeUpdate();
                }
            }

            logStaffAudit(conn, actorStaffId, "UPDATE", "table_availability_slots", tableId,
                    "Cập nhật trạng thái bàn #" + tableId + " (ca #" + slotId + ", ngày " + bookingDate + ") -> " + status);
        });
    }

    public int releaseExpiredHolds(int actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String sql = """
                    UPDATE [table_availability_slots]
                    SET [status] = 'AVAILABLE', [hold_expires_at] = NULL
                    WHERE [status] = 'HOLD_TEMPORARY' AND [hold_expires_at] < GETDATE()
                    """;
            int count;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                count = ps.executeUpdate();
            }
            if (count > 0) {
                logStaffAudit(conn, actorStaffId, "RELEASE_HOLD", "table_availability_slots", null,
                        "Giải phóng " + count + " lượt giữ bàn tạm thời đã quá hạn.");
            }
            return count;
        });
    }

    public Set<String> findDisabledSlotKeys(int restaurantId, LocalDate fromDate, LocalDate toDate) throws SQLException {
        Set<String> disabled = new HashSet<>();
        String sql = """
                SELECT [schedule_date], [slot_id]
                FROM [slot_date_schedules]
                WHERE [restaurant_id] = ? AND [is_open] = 0 AND [schedule_date] BETWEEN ? AND ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            ps.setDate(2, Date.valueOf(fromDate));
            ps.setDate(3, Date.valueOf(toDate));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    disabled.add(rs.getDate("schedule_date").toLocalDate() + "|" + rs.getInt("slot_id"));
                }
            }
        } catch (SQLException ex) {
            if (!ex.getMessage().contains("Invalid object name")) throw ex;
        }
        return disabled;
    }

    public List<TimeSlot> findOpenByRestaurantAndDate(int restaurantId, LocalDate bookingDate) throws SQLException {
        List<TimeSlot> all = findByRestaurantId(restaurantId);
        if (bookingDate == null || all.isEmpty()) return all;
        Set<String> disabled = findDisabledSlotKeys(restaurantId, bookingDate, bookingDate);
        if (disabled.isEmpty()) return all;
        List<TimeSlot> open = new ArrayList<>();
        for (TimeSlot s : all) {
            if (!disabled.contains(bookingDate + "|" + s.getSlotId())) {
                open.add(s);
            }
        }
        return open;
    }

    public boolean isSlotOpenOnDate(int restaurantId, int slotId, LocalDate bookingDate) throws SQLException {
        if (bookingDate == null) return true;
        String sql = """
                SELECT [is_open] FROM [slot_date_schedules]
                WHERE [restaurant_id] = ? AND [slot_id] = ? AND [schedule_date] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            ps.setInt(2, slotId);
            ps.setDate(3, Date.valueOf(bookingDate));
            try (ResultSet rs = ps.executeQuery()) {
                return !rs.next() || rs.getBoolean("is_open");
            }
        } catch (SQLException ex) {
            if (ex.getMessage().contains("Invalid object name")) return true;
            throw ex;
        }
    }

    public void saveDateScheduleRange(int restaurantId, LocalDate fromDate, LocalDate toDate,
                                      Set<String> enabledKeys, List<TimeSlot> slots, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String delSql = "DELETE FROM [slot_date_schedules] WHERE [restaurant_id] = ? AND [schedule_date] BETWEEN ? AND ?";
            try (PreparedStatement ps = conn.prepareStatement(delSql)) {
                ps.setInt(1, restaurantId);
                ps.setDate(2, Date.valueOf(fromDate));
                ps.setDate(3, Date.valueOf(toDate));
                ps.executeUpdate();
            }
            String insSql = "INSERT INTO [slot_date_schedules] ([restaurant_id], [slot_id], [schedule_date], [is_open]) VALUES (?, ?, ?, 0)";
            int closedCount = 0;
            try (PreparedStatement ps = conn.prepareStatement(insSql)) {
                for (LocalDate d = fromDate; !d.isAfter(toDate); d = d.plusDays(1)) {
                    for (TimeSlot s : slots) {
                        String key = d + "|" + s.getSlotId();
                        if (!enabledKeys.contains(key)) {
                            ps.setInt(1, restaurantId);
                            ps.setInt(2, s.getSlotId());
                            ps.setDate(3, Date.valueOf(d));
                            ps.addBatch();
                            closedCount++;
                        }
                    }
                }
                if (closedCount > 0) ps.executeBatch();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "slot_date_schedules", restaurantId,
                    "Cập nhật lịch phục vụ Sáng/Chiều/Tối từ " + fromDate + " đến " + toDate + " (tạm nghỉ " + closedCount + " ca).");
        });
    }

    private static TimeSlot mapSlot(ResultSet rs) throws SQLException {
        TimeSlot s = new TimeSlot();
        s.setSlotId(rs.getInt("slot_id"));
        s.setRestaurantId(rs.getInt("restaurant_id"));
        s.setSlotName(rs.getNString("slot_name"));
        s.setStartTime(getLocalTime(rs, "start_time"));
        s.setEndTime(getLocalTime(rs, "end_time"));
        s.setSlotSurcharge(getBigDecimalOrZero(rs, "slot_surcharge"));
        s.setRestaurantName(rs.getNString("restaurant_name"));
        return s;
    }
}
