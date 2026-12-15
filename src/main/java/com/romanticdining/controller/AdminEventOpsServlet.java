package com.romanticdining.controller;

import com.romanticdining.service.BusinessException;
import com.romanticdining.service.EventOperationsService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Event Operations & Staff Task Workbench Controller:
 *   - GET  /admin/events               (Event setup board with checklist progress)
 *   - GET  /admin/events/detail?id=... (Assignments, checklists, proof photos, live progress logs)
 *   - GET  /staff/assignments          (Logged-in staff member's assigned events)
 *   - POST /admin/events, /staff/assignments (All event execution actions + multipart proof upload)
 */
@WebServlet(name = "AdminEventOpsServlet", urlPatterns = {
        "/admin/events", "/admin/events/detail", "/staff/assignments", "/staff/events/detail"
})
@MultipartConfig(maxFileSize = 10 * 1024 * 1024, maxRequestSize = 25 * 1024 * 1024)
public class AdminEventOpsServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminEventOpsServlet.class);
    private final EventOperationsService service = new EventOperationsService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        int currentUserId = getCurrentUserId(req);
        String path = req.getServletPath();

        if ("/staff/assignments".equals(path)) {
            try {
                req.setAttribute("myAssignments", service.getMyAssignedEvents(currentUserId));
            } catch (SQLException ex) {
                LOGGER.error("Error loading staff assignments", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách công việc được phân công.");
            }
            forwardAdminView(req, resp, "/WEB-INF/views/admin/staff-assignments.jsp", "staff-tasks",
                    "Việc được phân công | L'Amour Ops",
                    "Công việc chuẩn bị sự kiện của tôi",
                    "Theo dõi các buổi hẹn bạn phụ trách, tick checklist, tải ảnh nghiệm thu và ghi nhật ký tiến độ");
            return;
        }

        boolean staffPortal = path.startsWith("/staff");
        if ("/admin/events/detail".equals(path) || "/staff/events/detail".equals(path)) {
            Integer bookingId = getIntOrNull(req, "id");
            if (bookingId == null) bookingId = getIntOrNull(req, "bookingId");
            if (bookingId == null) {
                redirectTo(req, resp, staffPortal ? "/staff/assignments" : "/admin/events");
                return;
            }
            try {
                if (staffPortal && currentUserId > 0) {
                    new com.romanticdining.dao.StaffNotificationDAO().markReadForBooking(
                            bookingId, com.romanticdining.dao.StaffNotificationDAO.TYPE_STAFF_TASK, currentUserId);
                }
                EventOperationsService.EventDetailBundle bundle = service.getEventDetail(bookingId);
                String assignBlockReason = service.assignmentBlockReason(bundle.booking());
                req.setAttribute("booking", bundle.booking());
                req.setAttribute("linkedServices", bundle.linkedServices());
                req.setAttribute("assignments", bundle.assignments());
                req.setAttribute("checklists", bundle.checklists());
                req.setAttribute("proofPhotos", bundle.proofPhotos());
                req.setAttribute("progressLogs", bundle.progressLogs());
                req.setAttribute("staffList", service.getAssignableStaff());
                req.setAttribute("assignmentBlockReason", assignBlockReason);
                req.setAttribute("canAssignStaff", assignBlockReason == null);
                forwardAdminView(req, resp, "/WEB-INF/views/admin/event-detail.jsp", staffPortal ? "staff-tasks" : "events",
                        "Vận hành " + bundle.booking().getBookingCode() + " | L'Amour Ops",
                        "Chuẩn bị sự kiện · " + bundle.booking().getBookingCode(),
                        bundle.booking().getRestaurantName() + " · Bàn " + bundle.booking().getTableNumber() + " · " + bundle.booking().getBookingDate());
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Error loading event detail", ex,
                        "Lỗi tải hồ sơ chuẩn bị sự kiện.");
                redirectTo(req, resp, staffPortal ? "/staff/assignments" : "/admin/events");
            }
            return;
        }

        LocalDate bookingDate = getDate(req, "bookingDate");
        String status = getStr(req, "status");
        String keyword = getStr(req, "keyword");

        try {
            req.setAttribute("eventBoard", service.getEventBoard(bookingDate, status, keyword));
        } catch (SQLException ex) {
            LOGGER.error("Error loading event operations board", ex);
            FlashMessageUtil.setError(req, "Không thể tải bảng điều phối chuẩn bị sự kiện.");
        }

        req.setAttribute("bookingDateFilter", req.getParameter("bookingDate"));
        req.setAttribute("statusFilter", status);
        req.setAttribute("keyword", keyword);
        forwardAdminView(req, resp, "/WEB-INF/views/admin/events.jsp", "events",
                "Chuẩn bị sự kiện | L'Amour Ops",
                "Điều phối vận hành & chuẩn bị sự kiện",
                "Phân công nhân sự, kiểm soát checklist, tải ảnh nghiệm thu bàn và cập nhật tiến độ trực tiếp");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer bookingId = getIntOrNull(req, "bookingId");
        boolean staffPortal = req.getServletPath().startsWith("/staff");

        try {
            // Nhan vien chi duoc tick checklist, tai anh nghiem thu, ghi tien do; phan cong & xoa la quyen Quan ly
            if (staffPortal && ("assignStaff".equals(action) || "removeAssignment".equals(action)
                    || "deleteChecklist".equals(action))) {
                throw new BusinessException("Chỉ Quản lý mới được phân công nhân sự hoặc xóa hạng mục.");
            }
            // Don da phan cong: chi nhan vien duoc phan cong moi tick hang muc (giong trang Ban dang phuc vu)
            if (staffPortal && "toggleChecklist".equals(action)) {
                com.romanticdining.dao.EventOperationsDAO ops = new com.romanticdining.dao.EventOperationsDAO();
                int ckId = getInt(req, "checklistId", 0);
                if (bookingId == null || ops.findChecklistsByBooking(bookingId).stream().noneMatch(c -> c.getChecklistId() == ckId)) {
                    throw new BusinessException("Hạng mục không thuộc đơn này.");
                }
                var assigned = ops.findAssignmentsByBooking(bookingId);
                if (!assigned.isEmpty() && assigned.stream().noneMatch(a -> a.getStaffId() == actorId)) {
                    throw new BusinessException("Bàn này đã phân công cho nhân viên khác. Chỉ nhân viên được phân công mới được lên dịch vụ.");
                }
            }
            if ("assignStaff".equals(action)) {
                int staffId = getInt(req, "staffId", 0);
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                service.assignStaffToEvent(bookingId, staffId, req.getParameter("assignedRole"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã phân công nhân sự phụ trách sự kiện.");

            } else if ("removeAssignment".equals(action)) {
                service.removeAssignment(getInt(req, "assignmentId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã gỡ phân công nhân sự.");

            } else if ("addChecklist".equals(action)) {
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                service.addChecklistItem(bookingId, req.getParameter("itemName"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã thêm hạng mục chuẩn bị mới.");

            } else if ("toggleChecklist".equals(action)) {
                int checklistId = getInt(req, "checklistId", 0);
                boolean completed = isChecked(req, "completed");
                service.toggleChecklistItem(checklistId, completed, actorId);
                FlashMessageUtil.setSuccess(req, completed ? "Đã đánh dấu hoàn thành hạng mục." : "Đã mở lại hạng mục kiểm tra.");

            } else if ("deleteChecklist".equals(action)) {
                service.deleteChecklistItem(getInt(req, "checklistId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa hạng mục checklist.");

            } else if ("uploadProof".equals(action)) {
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                String photoUrl = uploadImage(req, "proofPhotoFile", "proof", "photoUrl");
                boolean sendToCustomer = isChecked(req, "sentToCustomer");
                service.recordProofPhoto(bookingId, photoUrl, sendToCustomer, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu ảnh nghiệm thu bàn thành công.");

            } else if ("toggleProofSent".equals(action)) {
                int proofId = getInt(req, "proofId", 0);
                boolean sent = isChecked(req, "sent");
                service.toggleProofPhotoVisibility(proofId, sent, actorId);
                FlashMessageUtil.setSuccess(req, sent ? "Đã bật chia sẻ ảnh nghiệm thu với khách hàng." : "Đã ẩn ảnh khỏi trang khách hàng.");

            } else if ("addProgressLog".equals(action)) {
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                service.logProgressUpdate(bookingId, req.getParameter("statusStep"), req.getParameter("note"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã cập nhật tiến độ trực tiếp vào timeline sự kiện.");
            }
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Event operations write error", ex,
                    "Lỗi cập nhật dữ liệu vận hành sự kiện.");
        }

        String base = staffPortal ? "/staff/events/detail" : "/admin/events/detail";
        if (bookingId != null) {
            redirectTo(req, resp, base + "?id=" + bookingId);
        } else {
            redirectTo(req, resp, staffPortal ? "/staff/assignments" : "/admin/events");
        }
    }
}
