package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.EventPrepChecklist;
import com.romanticdining.entity.EventProgressLog;
import com.romanticdining.entity.EventSetupProofPhoto;
import com.romanticdining.entity.EventStaffAssignment;
import com.romanticdining.entity.User;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * DAO for Subsystem 9 (Event Execution & Staff Assignments):
 *   - [event_staff_assignments]
 *   - [event_prep_checklists]
 *   - [event_setup_proof_photos]
 *   - [event_progress_logs]
 */
public class EventOperationsDAO extends BaseDAO {

    /**
     * Lists active/upcoming bookings with live checklist progress & assignment counts for /admin/events.
     */
    public List<Map<String, Object>> findEventBoard(LocalDate bookingDate, String statusFilter, String keyword)
            throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT b.[booking_id], b.[booking_code], b.[booking_date], b.[booking_status],
                       b.[booker_name], b.[booker_phone], b.[partner_name], b.[guest_count],
                       r.[restaurant_name], ra.[area_name], t.[table_number],
                       ts.[slot_name], ts.[start_time], ts.[end_time],
                       (SELECT COUNT(*) FROM [event_staff_assignments] esa WHERE esa.[booking_id] = b.[booking_id]) AS staff_count,
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id]) AS checklist_total,
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id] AND c.[is_completed] = 1) AS checklist_done,
                       (SELECT COUNT(*) FROM [event_setup_proof_photos] p WHERE p.[booking_id] = b.[booking_id]) AS photo_count,
                       (SELECT TOP 1 l.[status_step] FROM [event_progress_logs] l WHERE l.[booking_id] = b.[booking_id] ORDER BY l.[logged_at] DESC, l.[log_id] DESC) AS latest_step
                FROM [bookings] b
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                INNER JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (bookingDate != null) {
            sql.append(" AND b.[booking_date] = ? ");
            params.add(Date.valueOf(bookingDate));
        }
        if (statusFilter != null && !statusFilter.isBlank()) {
            sql.append(" AND b.[booking_status] = ? ");
            params.add(statusFilter.trim());
        } else {
            sql.append(" AND b.[booking_status] <> 'CANCELLED' ");
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (b.[booking_code] LIKE ? OR b.[booker_name] LIKE ? OR r.[restaurant_name] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw);
        }
        sql.append(" ORDER BY b.[booking_date] ASC, ts.[start_time] ASC, b.[booking_id] DESC");

        List<Map<String, Object>> rows = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Date d) ps.setDate(i + 1, d);
                else ps.setNString(i + 1, String.valueOf(p));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    int total = rs.getInt("checklist_total");
                    int done = rs.getInt("checklist_done");
                    int pct = total > 0 ? (int) Math.round((done * 100.0) / total) : 0;
                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    m.put("bookingDate", getLocalDate(rs, "booking_date"));
                    m.put("bookingStatus", rs.getNString("booking_status"));
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("bookerPhone", rs.getString("booker_phone"));
                    m.put("partnerName", rs.getNString("partner_name"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    m.put("restaurantName", rs.getNString("restaurant_name"));
                    m.put("areaName", rs.getNString("area_name"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("slotName", rs.getNString("slot_name"));
                    m.put("slotStartTime", getLocalTime(rs, "start_time"));
                    m.put("staffCount", rs.getInt("staff_count"));
                    m.put("checklistTotal", total);
                    m.put("checklistDone", done);
                    m.put("checklistPercent", pct);
                    m.put("photoCount", rs.getInt("photo_count"));
                    m.put("latestStep", rs.getNString("latest_step"));
                    rows.add(m);
                }
            }
        }
        return rows;
    }

    public List<User> findActiveStaffUsers() throws SQLException {
        String sql = """
                SELECT DISTINCT u.[user_id], u.[full_name], u.[email], u.[phone_number], u.[status]
                FROM [users] u
                INNER JOIN [user_roles] ur ON u.[user_id] = ur.[user_id]
                INNER JOIN [roles] r ON ur.[role_id] = r.[role_id]
                WHERE u.[status] = 'ACTIVE' AND r.[role_code] <> 'CUSTOMER'
                ORDER BY u.[full_name]
                """;
        List<User> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                User u = new User();
                u.setUserId(rs.getInt("user_id"));
                u.setFullName(rs.getNString("full_name"));
                u.setEmail(rs.getNString("email"));
                u.setPhoneNumber(rs.getString("phone_number"));
                u.setStatus(rs.getNString("status"));
                list.add(u);
            }
        }
        return list;
    }

    // ---------- 1. Staff Assignments ----------

    public List<EventStaffAssignment> findAssignmentsByBooking(int bookingId) throws SQLException {
        String sql = """
                SELECT a.*, u.[full_name] AS staff_name, u.[email] AS staff_email
                FROM [event_staff_assignments] a
                INNER JOIN [users] u ON a.[staff_id] = u.[user_id]
                WHERE a.[booking_id] = ?
                ORDER BY a.[assigned_at] DESC
                """;
        List<EventStaffAssignment> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    EventStaffAssignment a = new EventStaffAssignment();
                    a.setAssignmentId(rs.getInt("assignment_id"));
                    a.setBookingId(rs.getInt("booking_id"));
                    a.setStaffId(rs.getInt("staff_id"));
                    a.setAssignedRole(rs.getNString("assigned_role"));
                    a.setAssignedAt(getLocalDateTime(rs, "assigned_at"));
                    a.setStaffName(rs.getNString("staff_name"));
                    a.setStaffEmail(rs.getNString("staff_email"));
                    list.add(a);
                }
            }
        }
        return list;
    }

    public List<EventStaffAssignment> findAssignmentsForStaff(int staffId) throws SQLException {
        String sql = """
                SELECT a.*, b.[booking_code], b.[booking_date], b.[booker_name], b.[booking_status],
                       r.[restaurant_name], t.[table_number], ts.[slot_name],
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id]) AS total_items,
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id] AND c.[is_completed] = 1) AS done_items
                FROM [event_staff_assignments] a
                INNER JOIN [bookings] b ON a.[booking_id] = b.[booking_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                INNER JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                WHERE a.[staff_id] = ?
                ORDER BY b.[booking_date] ASC, a.[assigned_at] DESC
                """;
        List<EventStaffAssignment> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, staffId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    EventStaffAssignment a = new EventStaffAssignment();
                    a.setAssignmentId(rs.getInt("assignment_id"));
                    a.setBookingId(rs.getInt("booking_id"));
                    a.setStaffId(rs.getInt("staff_id"));
                    a.setAssignedRole(rs.getNString("assigned_role"));
                    a.setAssignedAt(getLocalDateTime(rs, "assigned_at"));
                    a.setBookingCode(rs.getString("booking_code"));
                    a.setBookingDate(getLocalDate(rs, "booking_date"));
                    a.setBookerName(rs.getNString("booker_name"));
                    a.setBookingStatus(rs.getNString("booking_status"));
                    a.setRestaurantName(rs.getNString("restaurant_name"));
                    a.setTableNumber(rs.getString("table_number"));
                    a.setSlotName(rs.getNString("slot_name"));
                    a.setTotalChecklistItems(rs.getInt("total_items"));
                    a.setCompletedChecklistItems(rs.getInt("done_items"));
                    list.add(a);
                }
            }
        }
        return list;
    }

    public void assignStaff(int bookingId, int staffId, String assignedRole, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String checkSql = """
                    SELECT 1 FROM [event_staff_assignments]
                    WHERE [booking_id] = ? AND [staff_id] = ? AND [assigned_role] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(checkSql)) {
                ps.setInt(1, bookingId);
                ps.setInt(2, staffId);
                ps.setNString(3, assignedRole);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        throw new IllegalArgumentException("Nhân viên này đã được phân công vai trò tương tự cho sự kiện.");
                    }
                }
            }
            String insSql = """
                    INSERT INTO [event_staff_assignments] ([booking_id], [staff_id], [assigned_role])
                    VALUES (?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(insSql)) {
                ps.setInt(1, bookingId);
                ps.setInt(2, staffId);
                ps.setNString(3, assignedRole);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'STAFF_ASSIGNED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, "Phân công nhân sự #" + staffId + " đảm nhận vai trò " + assignedRole);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "ASSIGN_STAFF", "event_staff_assignments", bookingId,
                    "Phân công nhân viên #" + staffId + " (" + assignedRole + ") cho booking #" + bookingId);
        });
    }

    public void removeAssignment(int assignmentId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [event_staff_assignments] WHERE [assignment_id] = ?")) {
                ps.setInt(1, assignmentId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "event_staff_assignments", assignmentId,
                    "Gỡ phân công nhân sự #" + assignmentId);
        });
    }

    // ---------- 2. Preparation Checklists ----------

    public List<EventPrepChecklist> findChecklistsByBooking(int bookingId) throws SQLException {
        String sql = """
                SELECT c.*, u.[full_name] AS completed_by_name
                FROM [event_prep_checklists] c
                LEFT JOIN [users] u ON c.[completed_by_staff_id] = u.[user_id]
                WHERE c.[booking_id] = ?
                ORDER BY c.[checklist_id] ASC
                """;
        List<EventPrepChecklist> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    EventPrepChecklist item = new EventPrepChecklist();
                    item.setChecklistId(rs.getInt("checklist_id"));
                    item.setBookingId(rs.getInt("booking_id"));
                    item.setItemName(rs.getNString("item_name"));
                    item.setCompleted(rs.getBoolean("is_completed"));
                    item.setCompletedAt(getLocalDateTime(rs, "completed_at"));
                    item.setCompletedByStaffId(getNullableInt(rs, "completed_by_staff_id"));
                    item.setCompletedByStaffName(rs.getNString("completed_by_name"));
                    list.add(item);
                }
            }
        }
        return list;
    }

    public void addChecklistItem(int bookingId, String itemName, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed]) VALUES (?, ?, 0)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, itemName);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "event_prep_checklists", bookingId,
                    "Thêm hạng mục chuẩn bị '" + itemName + "' cho booking #" + bookingId);
        });
    }

    /** Chuyen yeu cau trang tri dang "Cho duyet" cua don sang "Da duyet" (dung trong transaction dang mo). */
    public static void approvePendingDecor(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE r SET r.[status] = 'APPROVED'
                FROM [booking_decor_requests] r
                INNER JOIN [booking_service_links] l ON l.[decor_request_id] = r.[decor_request_id]
                WHERE l.[booking_id] = ? AND r.[status] = 'PENDING'
                """)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        }
    }

    public void toggleChecklistItem(int checklistId, boolean completed, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer bookingId = null;
            String itemName = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [booking_id], [item_name] FROM [event_prep_checklists] WHERE [checklist_id] = ?")) {
                ps.setInt(1, checklistId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        bookingId = rs.getInt("booking_id");
                        itemName = rs.getNString("item_name");
                    }
                }
            }
            if (bookingId == null) return;

            String sql = """
                    UPDATE [event_prep_checklists]
                    SET [is_completed] = ?,
                        [completed_at] = CASE WHEN ? = 1 THEN GETDATE() ELSE NULL END,
                        [completed_by_staff_id] = CASE WHEN ? = 1 THEN ? ELSE NULL END
                    WHERE [checklist_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setBoolean(1, completed);
                ps.setBoolean(2, completed);
                ps.setBoolean(3, completed);
                ps.setInt(4, actorStaffId);
                ps.setInt(5, checklistId);
                ps.executeUpdate();
            }

            if (completed) {
                try (PreparedStatement ps = conn.prepareStatement(
                        "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'CHECKLIST_DONE', ?)")) {
                    ps.setInt(1, bookingId);
                    ps.setNString(2, "Hoàn thành hạng mục: " + itemName);
                    ps.executeUpdate();
                }
                // Trang tri da lam xong tai ban -> mau trang tri coi nhu da duyet
                if (itemName != null && itemName.toLowerCase().contains("trang trí")) {
                    approvePendingDecor(conn, bookingId);
                }
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "event_prep_checklists", checklistId,
                    (completed ? "Hoàn tất" : "Mở lại") + " checklist '" + itemName + "' (booking #" + bookingId + ")");
        });
    }

    public void deleteChecklistItem(int checklistId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [event_prep_checklists] WHERE [checklist_id] = ?")) {
                ps.setInt(1, checklistId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "event_prep_checklists", checklistId,
                    "Xóa hạng mục checklist #" + checklistId);
        });
    }

    // ---------- 3. Setup Proof Photos ----------

    public List<EventSetupProofPhoto> findProofPhotosByBooking(int bookingId) throws SQLException {
        String sql = "SELECT * FROM [event_setup_proof_photos] WHERE [booking_id] = ? ORDER BY [uploaded_at] DESC";
        List<EventSetupProofPhoto> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    EventSetupProofPhoto p = new EventSetupProofPhoto();
                    p.setProofId(rs.getInt("proof_id"));
                    p.setBookingId(rs.getInt("booking_id"));
                    p.setPhotoUrl(rs.getNString("photo_url"));
                    p.setUploadedAt(getLocalDateTime(rs, "uploaded_at"));
                    p.setSentToCustomer(rs.getBoolean("sent_to_customer"));
                    list.add(p);
                }
            }
        }
        return list;
    }

    public void addProofPhoto(int bookingId, String photoUrl, boolean sendToCustomer, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = """
                    INSERT INTO [event_setup_proof_photos] ([booking_id], [photo_url], [sent_to_customer])
                    VALUES (?, ?, ?)
                    """;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, bookingId);
                ps.setNString(2, photoUrl);
                ps.setBoolean(3, sendToCustomer);
                ps.executeUpdate();
            }
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, N'PROOF_UPLOADED', ?)")) {
                ps.setInt(1, bookingId);
                ps.setNString(2, sendToCustomer
                        ? "Đã tải ảnh nghiệm thu bàn và gửi cho khách hàng."
                        : "Đã tải ảnh nghiệm thu bàn (lưu nội bộ).");
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPLOAD_PROOF", "event_setup_proof_photos", bookingId,
                    "Tải ảnh nghiệm thu bàn cho booking #" + bookingId);
        });
    }

    public void toggleProofSentToCustomer(int proofId, boolean sent, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [event_setup_proof_photos] SET [sent_to_customer] = ? WHERE [proof_id] = ?")) {
                ps.setBoolean(1, sent);
                ps.setInt(2, proofId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "event_setup_proof_photos", proofId,
                    (sent ? "Gửi" : "Ẩn") + " ảnh nghiệm thu #" + proofId + " với khách hàng");
        });
    }

    // ---------- 4. Live Event Progress Logs ----------

    public List<EventProgressLog> findProgressLogsByBooking(int bookingId) throws SQLException {
        String sql = "SELECT * FROM [event_progress_logs] WHERE [booking_id] = ? ORDER BY [logged_at] DESC, [log_id] DESC";
        List<EventProgressLog> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    EventProgressLog l = new EventProgressLog();
                    l.setLogId(rs.getInt("log_id"));
                    l.setBookingId(rs.getInt("booking_id"));
                    l.setStatusStep(rs.getNString("status_step"));
                    l.setNote(rs.getNString("note"));
                    l.setLoggedAt(getLocalDateTime(rs, "logged_at"));
                    list.add(l);
                }
            }
        }
        return list;
    }

    public void addProgressLog(int bookingId, String statusStep, String note, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            String sql = "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?, ?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, bookingId);
                ps.setNString(2, statusStep);
                setNullableNString(ps, 3, note);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "CREATE", "event_progress_logs", bookingId,
                    "Cập nhật tiến độ sự kiện booking #" + bookingId + ": " + statusStep);
        });
    }
}
