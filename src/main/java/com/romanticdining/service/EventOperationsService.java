package com.romanticdining.service;

import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.EventOperationsDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.EventPrepChecklist;
import com.romanticdining.entity.EventProgressLog;
import com.romanticdining.entity.EventSetupProofPhoto;
import com.romanticdining.entity.EventStaffAssignment;
import com.romanticdining.entity.User;
import com.romanticdining.util.ValidationUtil;

import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Business service for Event Operations & Staff Task Workbench (Subsystem 9).
 */
public class EventOperationsService {

    private static final Set<String> VALID_ASSIGNED_ROLES = Set.of(
            "TABLE_SERVER", "DECORATOR", "CHEF", "PHOTOGRAPHER", "EVENT_LEAD"
    );

    private final EventOperationsDAO dao = new EventOperationsDAO();
    private final BookingDAO bookingDAO = new BookingDAO();

    public record EventDetailBundle(
            Booking booking,
            Map<String, Object> linkedServices,
            List<EventStaffAssignment> assignments,
            List<EventPrepChecklist> checklists,
            List<EventSetupProofPhoto> proofPhotos,
            List<EventProgressLog> progressLogs
    ) {}

    public List<Map<String, Object>> getEventBoard(LocalDate bookingDate, String statusFilter, String keyword)
            throws SQLException {
        return dao.findEventBoard(bookingDate, statusFilter, keyword);
    }

    public List<User> getAssignableStaff() throws SQLException {
        return dao.findActiveStaffUsers();
    }

    public List<EventStaffAssignment> getMyAssignedEvents(int staffId) throws SQLException {
        return dao.findAssignmentsForStaff(staffId);
    }

    public EventDetailBundle getEventDetail(int bookingId) throws SQLException {
        Booking booking = bookingDAO.findBookingById(bookingId);
        if (booking == null) {
            throw new BusinessException("Không tìm thấy đơn đặt bàn #" + bookingId + ".");
        }
        return new EventDetailBundle(
                booking,
                bookingDAO.findLinkedServicesSummary(bookingId),
                dao.findAssignmentsByBooking(bookingId),
                dao.findChecklistsByBooking(bookingId),
                dao.findProofPhotosByBooking(bookingId),
                dao.findProgressLogsByBooking(bookingId)
        );
    }

    public String assignmentBlockReason(Booking booking) {
        if (booking == null) return "Không tìm thấy đơn đặt bàn.";
        String st = booking.getBookingStatus() != null ? booking.getBookingStatus().trim().toUpperCase() : "";
        if ("CANCELLED".equals(st)) return "Đơn đã hủy, không thể phân công nhân sự.";
        if ("COMPLETED".equals(st)) return "Đơn đã hoàn tất, không thể phân công thêm nhân sự.";
        BigDecimal deposit = booking.getDepositAmount() != null ? booking.getDepositAmount() : BigDecimal.ZERO;
        BigDecimal paid = booking.getTotalPaid() != null ? booking.getTotalPaid() : BigDecimal.ZERO;
        if (deposit.signum() > 0 && paid.compareTo(deposit) < 0) {
            return "Chưa thể phân công nhân sự: đơn cần đặt cọc " + formatVnd(deposit)
                    + " (khách mới thanh toán " + formatVnd(paid) + ").";
        }
        if (!"CONFIRMED".equals(st) && !"ARRIVED".equals(st)) {
            return "Chỉ phân công nhân sự sau khi đơn đã đặt cọc / được xác nhận.";
        }
        return null;
    }

    private static String formatVnd(BigDecimal v) {
        return String.format("%,d", (v == null ? BigDecimal.ZERO : v).longValue()).replace(',', '.') + "đ";
    }

    public void assignStaffToEvent(int bookingId, int staffId, String assignedRole, int actorStaffId)
            throws SQLException {
        if (staffId <= 0) {
            throw new BusinessException("Vui lòng chọn nhân sự cần phân công.");
        }
        String role = assignedRole != null ? assignedRole.trim().toUpperCase() : "";
        if (!VALID_ASSIGNED_ROLES.contains(role)) {
            throw new BusinessException("Vai trò phân công không hợp lệ.");
        }
        Booking booking = bookingDAO.findBookingById(bookingId);
        String block = assignmentBlockReason(booking);
        if (block != null) {
            throw new BusinessException(block);
        }
        try {
            dao.assignStaff(bookingId, staffId, role, actorStaffId);
            String roleLabel = "EVENT_LEAD".equals(role) ? "Phụ trách chính" : "Nhân viên hỗ trợ";
            com.romanticdining.dao.StaffNotificationDAO.notifyStaffQuietly(
                    staffId,
                    bookingId,
                    booking.getTableNumber(),
                    com.romanticdining.dao.StaffNotificationDAO.TYPE_STAFF_TASK,
                    "Bạn được phân công · Đơn " + booking.getBookingCode(),
                    "Vai trò: " + roleLabel + " · Bàn " + booking.getTableNumber()
                            + (booking.getBookingDate() != null ? " · " + booking.getBookingDate() : ""),
                    "/events/detail?id=" + bookingId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    public void removeAssignment(int assignmentId, int actorStaffId) throws SQLException {
        try {
            dao.removeAssignment(assignmentId, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    public void addChecklistItem(int bookingId, String itemName, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(itemName)) {
            throw new BusinessException("Tên hạng mục kiểm tra không được để trống.");
        }
        try {
            dao.addChecklistItem(bookingId, itemName.trim(), actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    public void toggleChecklistItem(int checklistId, boolean completed, int actorStaffId) throws SQLException {
        try {
            dao.toggleChecklistItem(checklistId, completed, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    public void deleteChecklistItem(int checklistId, int actorStaffId) throws SQLException {
        try {
            dao.deleteChecklistItem(checklistId, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    public void recordProofPhoto(int bookingId, String photoUrl, boolean sendToCustomer, int actorStaffId)
            throws SQLException {
        if (ValidationUtil.isBlank(photoUrl)) {
            throw new BusinessException("Vui lòng tải lên tệp ảnh nghiệm thu bàn.");
        }
        dao.addProofPhoto(bookingId, photoUrl, sendToCustomer, actorStaffId);
    }

    public void toggleProofPhotoVisibility(int proofId, boolean sent, int actorStaffId) throws SQLException {
        dao.toggleProofSentToCustomer(proofId, sent, actorStaffId);
    }

    public void logProgressUpdate(int bookingId, String statusStep, String note, int actorStaffId)
            throws SQLException {
        if (ValidationUtil.isBlank(statusStep)) {
            throw new BusinessException("Vui lòng chọn hoặc nhập bước tiến độ sự kiện.");
        }
        dao.addProgressLog(bookingId, statusStep.trim().toUpperCase(), ValidationUtil.trimOrNull(note), actorStaffId);
    }
}
