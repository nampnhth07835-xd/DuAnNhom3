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
                       ISNULL(bs.[deposit_amount], 0) AS deposit_amount,
                       ISNULL((SELECT SUM(bp.[amount]) FROM [booking_payments] bp
                               WHERE bp.[booking_id] = b.[booking_id] AND bp.[payment_status] = 'PAID'), 0) AS total_paid,
                       (SELECT COUNT(*) FROM [event_staff_assignments] esa WHERE esa.[booking_id] = b.[booking_id]) AS staff_count,
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id]) AS checklist_total,
                       (SELECT COUNT(*) FROM [event_prep_checklists] c WHERE c.[booking_id] = b.[booking_id] AND c.[is_completed] = 1) AS checklist_done,
                       (SELECT COUNT(*) FROM [event_setup_proof_photos] p WHERE p.[booking_id] = b.[booking_id]) AS photo_count,
                       (SELECT TOP 1 l.[status_step] FROM [event_progress_logs] l WHERE l.[booking_id] = b.[booking_id] ORDER BY l.[logged_at] DESC, l.[log_id] DESC) AS latest_step
                FROM [bookings] b
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (bookingDate != null) {
            sql.append(" AND b.[booking_date] = ? ");
            params.add(Date.valueOf(bookingDate));
        }
        String stFilter = statusFilter != null ? statusFilter.trim().toUpperCase() : "";
        if ("ALL".equals(stFilter)) {
            sql.append(" AND b.[booking_status] <> 'CANCELLED' ");
        } else if (!stFilter.isEmpty()) {
            sql.append(" AND b.[booking_status] = ? ");
            params.add(stFilter);
        } else {
            // Mac dinh chi hien don da xac nhan / dang phuc vu va da du coc de dieu phoi phan cong nhan su
            sql.append("""
                     AND b.[booking_status] IN ('CONFIRMED', 'ARRIVED')
                     AND (ISNULL(bs.[deposit_amount], 0) <= 0
                          OR ISNULL((SELECT SUM(bp.[amount]) FROM [booking_payments] bp
                                     WHERE bp.[booking_id] = b.[booking_id] AND bp.[payment_status] = 'PAID'), 0) >= ISNULL(bs.[deposit_amount], 0))
                    """);
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (b.[booking_code] LIKE ? OR b.[booker_name] LIKE ? OR r.[restaurant_name] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw);
        }
        // Don moi nhat (ngay / gio hen gan nhat) len dau: truoc day xep tang dan nen don moi bi day xuong trang cuoi
        sql.append(" ORDER BY b.[booking_date] DESC, COALESCE(b.[start_time], ts.[start_time]) DESC, b.[booking_id] DESC");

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
                    java.math.BigDecimal depositAmount = getBigDecimalOrZero(rs, "deposit_amount");
                    java.math.BigDecimal totalPaid = getBigDecimalOrZero(rs, "total_paid");
                    String bStatus = rs.getNString("booking_status");
                    boolean awaitingDeposit = (depositAmount.signum() > 0 && totalPaid.compareTo(depositAmount) < 0)
                            || "PENDING".equalsIgnoreCase(bStatus);
                    boolean canAssignStaff = ("CONFIRMED".equalsIgnoreCase(bStatus) || "ARRIVED".equalsIgnoreCase(bStatus))
                            && (depositAmount.signum() <= 0 || totalPaid.compareTo(depositAmount) >= 0);

                    m.put("bookingId", rs.getInt("booking_id"));
                    m.put("bookingCode", rs.getString("booking_code"));
                    m.put("bookingDate", getLocalDate(rs, "booking_date"));
                    m.put("bookingStatus", bStatus);
                    m.put("bookerName", rs.getNString("booker_name"));
                    m.put("bookerPhone", rs.getString("booker_phone"));
                    m.put("partnerName", rs.getNString("partner_name"));
                    m.put("guestCount", rs.getInt("guest_count"));
                    m.put("restaurantName", rs.getNString("restaurant_name"));
                    m.put("areaName", rs.getNString("area_name"));
                    m.put("tableNumber", rs.getString("table_number"));
                    m.put("slotName", rs.getNString("slot_name"));
                    m.put("slotStartTime", getLocalTime(rs, "start_time"));
                    m.put("depositAmount", depositAmount);
                    m.put("totalPaid", totalPaid);
                    m.put("awaitingDeposit", awaitingDeposit);
                    m.put("canAssignStaff", canAssignStaff);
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
                    try { a.setCompletedAt(getLocalDateTime(rs, "completed_at")); } catch (SQLException ignoredCol) { /* CSDL chua nang cap */ }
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
                LEFT JOIN [time_slots] ts ON b.[slot_id] = ts.[slot_id]
                WHERE a.[staff_id] = ?
                  AND (b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                       OR b.[booking_date] >= CAST(GETDATE() AS DATE))
                ORDER BY CASE WHEN a.[completed_at] IS NULL AND b.[booking_status] IN ('CONFIRMED', 'ARRIVED') THEN 0
                              WHEN a.[completed_at] IS NULL AND b.[booking_status] = 'PENDING' THEN 1
                              ELSE 2 END ASC,
                         b.[booking_date] ASC, a.[assigned_at] DESC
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
                    try { a.setCompletedAt(getLocalDateTime(rs, "completed_at")); } catch (SQLException ignoredCol) { /* CSDL chua nang cap */ }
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
            Integer bookingId = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [booking_id] FROM [event_staff_assignments] WHERE [assignment_id] = ?")) {
                ps.setInt(1, assignmentId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) bookingId = rs.getInt(1);
                }
            }
            if (bookingId != null) requireEditableBooking(conn, bookingId);
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [event_staff_assignments] WHERE [assignment_id] = ?")) {
                ps.setInt(1, assignmentId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "event_staff_assignments", assignmentId,
                    "Gỡ phân công nhân sự #" + assignmentId);
        });
    }

    private static void requireEditableBooking(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT [booking_status] FROM [bookings] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) throw new IllegalArgumentException("Đơn đặt bàn không tồn tại.");
                String st = rs.getString(1);
                if ("COMPLETED".equalsIgnoreCase(st) || "CANCELLED".equalsIgnoreCase(st)) {
                    throw new IllegalArgumentException("Đơn đã hoàn tất hoặc hủy, không thể sửa phân công hoặc checklist.");
                }
            }
        }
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
            requireEditableBooking(conn, bookingId);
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

    // ===================== Dong bo "Da len" tai ban voi cac trang dich vu =====================
    public static final String SVC_DECOR = "DECOR";
    public static final String SVC_CAKE = "CAKE";
    public static final String SVC_GIFT = "GIFT";
    public static final String SVC_MENU = "MENU";
    public static final String SVC_SURPRISE = "SURPRISE";

    /**
     * Loai dich vu cua 1 hang muc chuan bi: DECOR, CAKE, GIFT, MENU, SURPRISE hoac null (viec chung nhu xep ban).
     * Hang muc moi luu san [service_type]; hang muc cu (truoc khi co cot) thi nhan theo ten do he thong tu sinh.
     */
    public static String serviceTypeOf(String storedType, String itemName) {
        if (storedType != null && !storedType.isBlank()) return storedType.trim().toUpperCase();
        if (itemName == null) return null;
        String n = itemName.trim();
        if (n.startsWith("Hoàn tất trang trí")) return SVC_DECOR;
        if (n.startsWith("Bếp xác nhận thực đơn")) return SVC_MENU;
        if (n.startsWith("Kiểm tra âm thanh")) return SVC_SURPRISE;
        if (n.startsWith("Chuẩn bị hoa tươi")) return SVC_GIFT;
        if (n.startsWith("Chuẩn bị bánh")) return SVC_CAKE;
        return null;
    }

    /** Loai dich vu cua cac hang muc chuan bi do he thong tu sinh khi dat ban / goi them (ten co dinh). */
    public static String serviceTypeOfGenerated(String itemName) {
        return serviceTypeOf(null, itemName);
    }

    /**
     * Hang muc dich vu da len / da chuan bi xong -> xac nhan luon dich vu do o moi trang quan ly dich vu:
     * <ul>
     *   <li>DECOR: yeu cau trang tri "Cho duyet" -> "Da duyet" (trang Duyet mau trang tri)</li>
     *   <li>CAKE: don banh -> "Da xac nhan" (trang Don banh thiet ke rieng)</li>
     *   <li>GIFT: don hoa &amp; qua -> "Da xac nhan" (trang Hoa &amp; qua tang)</li>
     *   <li>SURPRISE: kich ban bat ngo -> nha hang da duyet (trang Kich ban bat ngo)</li>
     *   <li>MENU: chi khi khach da check-in (served = true): moi mon chua xong -> COMPLETED (hang doi Bep)</li>
     * </ul>
     * Dung trong transaction dang mo.
     */
    public static void confirmLinkedService(Connection conn, int bookingId, String serviceType, boolean served) throws SQLException {
        if (serviceType == null) return;
        switch (serviceType) {
            case SVC_DECOR -> approvePendingDecor(conn, bookingId);
            case SVC_CAKE -> execForBooking(conn, """
                    UPDATE o SET o.[design_confirmed] = 1
                    FROM [booking_cake_orders] o
                    INNER JOIN [booking_service_links] l ON l.[cake_order_id] = o.[cake_order_id]
                    WHERE l.[booking_id] = ? AND o.[design_confirmed] = 0
                    """, bookingId);
            case SVC_GIFT -> execForBooking(conn, """
                    UPDATE o SET o.[is_confirmed] = 1, o.[confirmed_at] = GETDATE()
                    FROM [booking_gift_orders] o
                    INNER JOIN [booking_service_links] l ON l.[gift_order_id] = o.[gift_order_id]
                    WHERE l.[booking_id] = ? AND o.[is_confirmed] = 0
                    """, bookingId);
            case SVC_SURPRISE -> execForBooking(conn, """
                    UPDATE e SET e.[is_approved_by_restaurant] = 1
                    FROM [booking_surprise_executions] e
                    INNER JOIN [booking_service_links] l ON l.[surprise_execution_id] = e.[execution_id]
                    WHERE l.[booking_id] = ? AND e.[is_approved_by_restaurant] = 0
                    """, bookingId);
            case SVC_MENU -> {
                if (served) execForBooking(conn, """
                        UPDATE d SET d.[prep_status] = 'COMPLETED'
                        FROM [booking_menu_item_details] d
                        INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                        WHERE l.[booking_id] = ? AND d.[prep_status] <> 'COMPLETED'
                        """, bookingId);
            }
            default -> { /* hang muc chung: khong lien ket dich vu nao */ }
        }
    }

    /** "Len tat ca dich vu": xac nhan moi dich vu cua don (trang tri, banh, qua, kich ban bat ngo, mon an). */
    public static void confirmAllLinkedServices(Connection conn, int bookingId) throws SQLException {
        for (String t : new String[]{SVC_DECOR, SVC_CAKE, SVC_GIFT, SVC_SURPRISE, SVC_MENU}) {
            confirmLinkedService(conn, bookingId, t, true);
        }
    }

    /**
     * Hoan tac "Da len" (bam nham): chi go trang thai do chinh luong nay dat ra (qua tang "Da xac nhan").
     * Banh / trang tri / kich ban / mon an co the da duoc bep hay quan ly xac nhan tu truoc nen giu nguyen.
     */
    public static void unconfirmLinkedService(Connection conn, int bookingId, String serviceType) throws SQLException {
        if (SVC_DECOR.equals(serviceType)) {
            execForBooking(conn, """
                    UPDATE r SET r.[status] = 'PENDING'
                    FROM [booking_decor_requests] r
                    INNER JOIN [booking_service_links] l ON l.[decor_request_id] = r.[decor_request_id]
                    WHERE l.[booking_id] = ? AND r.[status] = 'APPROVED'
                    """, bookingId);
        } else if (SVC_SURPRISE.equals(serviceType)) {
            // Hoan tac "Da len" kich ban -> trang Kich ban bat ngo quay ve "Cho duyet" (dong bo 2 chieu)
            execForBooking(conn, """
                    UPDATE e SET e.[is_approved_by_restaurant] = 0
                    FROM [booking_surprise_executions] e
                    INNER JOIN [booking_service_links] l ON l.[surprise_execution_id] = e.[execution_id]
                    WHERE l.[booking_id] = ? AND e.[is_approved_by_restaurant] = 1
                    """, bookingId);
        } else if (SVC_CAKE.equals(serviceType)) {
            execForBooking(conn, """
                    UPDATE o SET o.[design_confirmed] = 0
                    FROM [booking_cake_orders] o
                    INNER JOIN [booking_service_links] l ON l.[cake_order_id] = o.[cake_order_id]
                    WHERE l.[booking_id] = ? AND o.[design_confirmed] = 1
                    """, bookingId);
        } else if (SVC_GIFT.equals(serviceType)) {
            execForBooking(conn, """
                    UPDATE o SET o.[is_confirmed] = 0, o.[confirmed_at] = NULL
                    FROM [booking_gift_orders] o
                    INNER JOIN [booking_service_links] l ON l.[gift_order_id] = o.[gift_order_id]
                    WHERE l.[booking_id] = ?
                    """, bookingId);
        }
        // Khong ha prep_status = 'COMPLETED' -> 'PENDING' cho SVC_MENU vi bep da nau/len mon cho ban,
        // bo tick nham checklist chuan bi khong duoc lam mat dau cac mon da phuc vu.
    }

    // ---------- Tien do dich vu tu dong: Cho lam -> Dang lam -> Da xong ----------
    public static final String PROGRESS_WAITING = "WAITING";
    public static final String PROGRESS_IN_PROGRESS = "IN_PROGRESS";
    public static final String PROGRESS_DONE = "DONE";
    public static final String PROGRESS_CANCELLED = "CANCELLED";

    /**
     * Bieu thuc SQL tinh tien do 1 dich vu (trang tri, banh, qua, kich ban) cua don {@code b}, khong can ai bam xac nhan:
     * <ul>
     *   <li>Da xong (DONE): nhan vien da bam "Da len" / "Len tat ca" cho hang muc cua dich vu do, hoac don da hoan tat.</li>
     *   <li>Dang lam (IN_PROGRESS): khach da check-in, dang ngoi tai ban.</li>
     *   <li>Cho lam (WAITING): khach chua check-in.</li>
     *   <li>CANCELLED: don da huy / khong den.</li>
     * </ul>
     * @param b alias bang [bookings] trong cau truy van (co the NULL khi don dich vu chua gan don dat ban)
     */
    public static String progressSql(String b, String serviceType) {
        String done = "EXISTS (SELECT 1 FROM [event_prep_checklists] pc WHERE pc.[booking_id] = " + b + ".[booking_id] AND pc.[service_type] = '"
                + serviceType + "') AND NOT EXISTS (SELECT 1 FROM [event_prep_checklists] pc WHERE pc.[booking_id] = " + b
                + ".[booking_id] AND pc.[service_type] = '" + serviceType + "' AND pc.[is_completed] = 0)";
        return "CASE WHEN " + b + ".[booking_id] IS NULL THEN NULL"
                + " WHEN " + b + ".[booking_status] NOT IN ('PENDING', 'CONFIRMED', 'ARRIVED', 'COMPLETED') THEN '" + PROGRESS_CANCELLED + "'"
                + " WHEN " + b + ".[booking_status] = 'COMPLETED' OR (" + done + ") THEN '" + PROGRESS_DONE + "'"
                + " WHEN " + b + ".[booking_status] = 'ARRIVED' THEN '" + PROGRESS_IN_PROGRESS + "'"
                + " ELSE '" + PROGRESS_WAITING + "' END";
    }

    /**
     * Tien do 1 mon trong hang doi bep (dung ma trang thai cu cua bep): PENDING = Cho lam (khach chua check-in),
     * PREPARING = Dang lam (khach da ngoi vao ban), COMPLETED = Da xong (nhan vien da bam len mon / don da hoan tat).
     */
    public static String menuProgressSql(String d, String b) {
        return "CASE WHEN " + d + ".[prep_status] = 'COMPLETED' OR " + b + ".[booking_status] = 'COMPLETED' THEN 'COMPLETED'"
                + " WHEN " + b + ".[booking_status] NOT IN ('PENDING', 'CONFIRMED', 'ARRIVED') THEN 'CANCELLED'"
                + " WHEN " + b + ".[booking_status] = 'ARRIVED' THEN 'PREPARING'"
                + " ELSE 'PENDING' END";
    }

    /**
     * Khach dang ngoi (ARRIVED): hang muc "Bep / thuc don" tu dong khop voi tung mon:
     * moi mon da len -> hang muc thuc don "Da xong"; con mon chua len (vua goi them / hoan tac) -> mo lai hang muc.
     * Truoc check-in khong dong bo (bep chi xac nhan thuc don truoc).
     */
    public static void syncMenuChecklist(Connection conn, int bookingId, Integer actorStaffId) throws SQLException {
        String status = null;
        int total = 0, notServed = 0;
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT b.[booking_status],
                       (SELECT COUNT(*) FROM [booking_menu_item_details] d INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                        WHERE l.[booking_id] = b.[booking_id]),
                       (SELECT COUNT(*) FROM [booking_menu_item_details] d INNER JOIN [booking_service_links] l ON l.[menu_order_id] = d.[menu_order_id]
                        WHERE l.[booking_id] = b.[booking_id] AND d.[prep_status] <> 'COMPLETED')
                FROM [bookings] b WHERE b.[booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    status = rs.getString(1);
                    total = rs.getInt(2);
                    notServed = rs.getInt(3);
                }
            }
        }
        if (!"ARRIVED".equalsIgnoreCase(status) || total == 0) return;
        if (notServed == 0) {
            try (PreparedStatement ps = conn.prepareStatement("""
                    UPDATE [event_prep_checklists]
                    SET [is_completed] = 1, [completed_at] = GETDATE(), [completed_by_staff_id] = ?
                    WHERE [booking_id] = ? AND [service_type] = 'MENU' AND [is_completed] = 0
                    """)) {
                if (actorStaffId != null) ps.setInt(1, actorStaffId); else ps.setNull(1, java.sql.Types.INTEGER);
                ps.setInt(2, bookingId);
                ps.executeUpdate();
            }
        } else {
            execForBooking(conn, """
                    UPDATE [event_prep_checklists]
                    SET [is_completed] = 0, [completed_at] = NULL, [completed_by_staff_id] = NULL
                    WHERE [booking_id] = ? AND [service_type] = 'MENU' AND [is_completed] = 1
                    """, bookingId);
        }
    }

    /**
     * Chieu nguoc lai: trang dich vu (vd Kich ban bat ngo) duyet / huy duyet -> danh dau / mo lai cac hang muc
     * chuan bi cung loai cua don trong Quan ly dat ban. Don da huy / da hoan tat thi giu nguyen.
     */
    public static void setServiceChecklist(Connection conn, int bookingId, String serviceType, boolean completed,
                                           Integer actorStaffId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE c SET c.[is_completed] = ?,
                             c.[completed_at] = CASE WHEN ? = 1 THEN GETDATE() ELSE NULL END,
                             c.[completed_by_staff_id] = CASE WHEN ? = 1 THEN ? ELSE NULL END
                FROM [event_prep_checklists] c
                INNER JOIN [bookings] b ON b.[booking_id] = c.[booking_id]
                WHERE c.[booking_id] = ? AND c.[service_type] = ? AND c.[is_completed] <> ?
                  AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                """)) {
            ps.setBoolean(1, completed);
            ps.setBoolean(2, completed);
            ps.setBoolean(3, completed);
            if (actorStaffId != null) ps.setInt(4, actorStaffId); else ps.setNull(4, java.sql.Types.INTEGER);
            ps.setInt(5, bookingId);
            ps.setString(6, serviceType);
            ps.setBoolean(7, completed);
            ps.executeUpdate();
        }
    }

    /** Ban tu dong bo hang muc thuc don (transaction rieng) - goi sau khi goi them / sua / huy mon tai ban. */
    public void syncMenuChecklist(int bookingId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> syncMenuChecklist(conn, bookingId, actorStaffId));
    }

    private static void execForBooking(Connection conn, String sql, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        }
    }

    public void toggleChecklistItem(int checklistId, boolean completed, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer bookingId = null;
            String itemName = null, serviceType = null, bookingStatus = null;
            try (PreparedStatement ps = conn.prepareStatement("""
                    SELECT c.[booking_id], c.[item_name], c.[service_type], b.[booking_status]
                    FROM [event_prep_checklists] c
                    INNER JOIN [bookings] b ON b.[booking_id] = c.[booking_id]
                    WHERE c.[checklist_id] = ?
                    """)) {
                ps.setInt(1, checklistId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        bookingId = rs.getInt("booking_id");
                        itemName = rs.getNString("item_name");
                        serviceType = serviceTypeOf(rs.getString("service_type"), itemName);
                        bookingStatus = rs.getString("booking_status");
                    }
                }
            }
            if (bookingId == null) return;
            if ("COMPLETED".equalsIgnoreCase(bookingStatus) || "CANCELLED".equalsIgnoreCase(bookingStatus)) {
                throw new IllegalArgumentException("Đơn đã hoàn tất hoặc hủy, không thể thay đổi checklist chuẩn bị.");
            }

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
                // Da len / da chuan bi xong -> xac nhan luon dich vu do o cac trang quan ly dich vu
                // (mon an chi chuyen "Da xong" khi khach da check-in, truoc do chi la chuan bi)
                confirmLinkedService(conn, bookingId, serviceType, "ARRIVED".equalsIgnoreCase(bookingStatus));
            } else {
                unconfirmLinkedService(conn, bookingId, serviceType);
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "event_prep_checklists", checklistId,
                    (completed ? "Hoàn tất" : "Mở lại") + " checklist '" + itemName + "' (booking #" + bookingId + ")");
        });
    }

    public void deleteChecklistItem(int checklistId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer bookingId = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [booking_id] FROM [event_prep_checklists] WHERE [checklist_id] = ?")) {
                ps.setInt(1, checklistId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) bookingId = rs.getInt(1);
                }
            }
            if (bookingId != null) requireEditableBooking(conn, bookingId);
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
