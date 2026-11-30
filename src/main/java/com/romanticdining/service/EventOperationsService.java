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

    public void assignStaffToEvent(int bookingId, int staffId, String assignedRole, int actorStaffId)
            throws SQLException {
        if (staffId <= 0) {
            throw new BusinessException("Vui lòng chọn nhân sự cần phân công.");
        }
        String role = assignedRole != null ? assignedRole.trim().toUpperCase() : "";
        if (!VALID_ASSIGNED_ROLES.contains(role)) {
            throw new BusinessException("Vai trò phân công không hợp lệ.");
        }
        try {
            dao.assignStaff(bookingId, staffId, role, actorStaffId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage());
        }
    }

    public void removeAssignment(int assignmentId, int actorStaffId) throws SQLException {
        dao.removeAssignment(assignmentId, actorStaffId);
    }

    public void addChecklistItem(int bookingId, String itemName, int actorStaffId) throws SQLException {
        if (ValidationUtil.isBlank(itemName)) {
            throw new BusinessException("Tên hạng mục kiểm tra không được để trống.");
        }
        dao.addChecklistItem(bookingId, itemName.trim(), actorStaffId);
    }

    public void toggleChecklistItem(int checklistId, boolean completed, int actorStaffId) throws SQLException {
        dao.toggleChecklistItem(checklistId, completed, actorStaffId);
    }

    public void deleteChecklistItem(int checklistId, int actorStaffId) throws SQLException {
        dao.deleteChecklistItem(checklistId, actorStaffId);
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
