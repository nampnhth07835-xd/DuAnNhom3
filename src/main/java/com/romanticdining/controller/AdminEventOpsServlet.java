package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.EventOperationsService;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.Part;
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
        "/admin/events", "/admin/events/detail", "/staff/assignments"
})
@MultipartConfig(maxFileSize = 10 * 1024 * 1024, maxRequestSize = 25 * 1024 * 1024)
public class AdminEventOpsServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminEventOpsServlet.class);
    private final EventOperationsService service = new EventOperationsService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String path = req.getServletPath();
        req.setAttribute("isDashboardLayout", true);

        if ("/staff/assignments".equals(path)) {
            try {
                req.setAttribute("myAssignments", service.getMyAssignedEvents(currentUser.getUserId()));
            } catch (SQLException ex) {
                LOGGER.error("Error loading staff assignments", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách công việc được phân công.");
            }
            req.setAttribute("activeSidebar", "staff-tasks");
            req.setAttribute("pageTitle", "Việc được phân công | L'Amour Ops");
            req.setAttribute("pageHeading", "Công việc Chuẩn bị Sự kiện của tôi");
            req.setAttribute("pageSubtitle", "Theo dõi các buổi hẹn bạn phụ trách, tick checklist, tải ảnh nghiệm thu và ghi nhật ký tiến độ");
            req.getRequestDispatcher("/WEB-INF/views/admin/staff-assignments.jsp").forward(req, resp);
            return;
        }

        if ("/admin/events/detail".equals(path)) {
            Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("id"));
            if (bookingId == null) {
                bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));
            }
            if (bookingId == null) {
                resp.sendRedirect(req.getContextPath() + "/admin/events");
                return;
            }
            try {
                EventOperationsService.EventDetailBundle bundle = service.getEventDetail(bookingId);
                req.setAttribute("booking", bundle.booking());
                req.setAttribute("linkedServices", bundle.linkedServices());
                req.setAttribute("assignments", bundle.assignments());
                req.setAttribute("checklists", bundle.checklists());
                req.setAttribute("proofPhotos", bundle.proofPhotos());
                req.setAttribute("progressLogs", bundle.progressLogs());
                req.setAttribute("staffList", service.getAssignableStaff());

                req.setAttribute("activeSidebar", "events");
                req.setAttribute("pageTitle", "Vận hành " + bundle.booking().getBookingCode() + " | L'Amour Ops");
                req.setAttribute("pageHeading", "Chuẩn bị Sự kiện · " + bundle.booking().getBookingCode());
                req.setAttribute("pageSubtitle", bundle.booking().getRestaurantName()
                        + " · Bàn " + bundle.booking().getTableNumber() + " · " + bundle.booking().getBookingDate());
                req.getRequestDispatcher("/WEB-INF/views/admin/event-detail.jsp").forward(req, resp);
            } catch (BusinessException ex) {
                FlashMessageUtil.setError(req, ex.getMessage());
                resp.sendRedirect(req.getContextPath() + "/admin/events");
            } catch (SQLException ex) {
                LOGGER.error("Error loading event detail", ex);
                FlashMessageUtil.setError(req, "Lỗi tải hồ sơ chuẩn bị sự kiện.");
                resp.sendRedirect(req.getContextPath() + "/admin/events");
            }
            return;
        }

        LocalDate bookingDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));
        String status = ValidationUtil.trimOrNull(req.getParameter("status"));
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));

        try {
            req.setAttribute("eventBoard", service.getEventBoard(bookingDate, status, keyword));
        } catch (SQLException ex) {
            LOGGER.error("Error loading event operations board", ex);
            FlashMessageUtil.setError(req, "Không thể tải bảng điều phối chuẩn bị sự kiện.");
        }

        req.setAttribute("bookingDateFilter", req.getParameter("bookingDate"));
        req.setAttribute("statusFilter", status);
        req.setAttribute("keyword", keyword);
        req.setAttribute("activeSidebar", "events");
        req.setAttribute("pageTitle", "Chuẩn bị Sự kiện | L'Amour Ops");
        req.setAttribute("pageHeading", "Điều phối Vận hành & Chuẩn bị Sự kiện");
        req.setAttribute("pageSubtitle", "Phân công nhân sự, kiểm soát checklist, tải ảnh nghiệm thu bàn và cập nhật tiến độ trực tiếp");
        req.getRequestDispatcher("/WEB-INF/views/admin/events.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));

        try {
            if ("assignStaff".equals(action)) {
                int staffId = ValidationUtil.parseIntOrDefault(req.getParameter("staffId"), 0);
                String role = req.getParameter("assignedRole");
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                service.assignStaffToEvent(bookingId, staffId, role, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã phân công nhân sự phụ trách sự kiện.");

            } else if ("removeAssignment".equals(action)) {
                int assignmentId = ValidationUtil.parseIntOrDefault(req.getParameter("assignmentId"), 0);
                service.removeAssignment(assignmentId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã gỡ phân công nhân sự.");

            } else if ("addChecklist".equals(action)) {
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                service.addChecklistItem(bookingId, req.getParameter("itemName"), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã thêm hạng mục chuẩn bị mới.");

            } else if ("toggleChecklist".equals(action)) {
                int checklistId = ValidationUtil.parseIntOrDefault(req.getParameter("checklistId"), 0);
                boolean completed = "1".equals(req.getParameter("completed")) || "true".equalsIgnoreCase(req.getParameter("completed"));
                service.toggleChecklistItem(checklistId, completed, actor.getUserId());
                FlashMessageUtil.setSuccess(req, completed ? "Đã đánh dấu hoàn thành hạng mục." : "Đã mở lại hạng mục kiểm tra.");

            } else if ("deleteChecklist".equals(action)) {
                int checklistId = ValidationUtil.parseIntOrDefault(req.getParameter("checklistId"), 0);
                service.deleteChecklistItem(checklistId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa hạng mục checklist.");

            } else if ("uploadProof".equals(action)) {
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                String photoUrl = ValidationUtil.trimOrNull(req.getParameter("photoUrl"));
                try {
                    Part filePart = req.getPart("proofPhotoFile");
                    if (filePart != null && filePart.getSize() > 0) {
                        photoUrl = FileUploadUtil.saveImage(filePart, getServletContext(), "proof");
                    }
                } catch (ServletException ignored) {
                    // Non-multipart fallback when only URL is submitted
                }
                boolean sendToCustomer = "1".equals(req.getParameter("sentToCustomer"))
                        || "on".equalsIgnoreCase(req.getParameter("sentToCustomer"));
                service.recordProofPhoto(bookingId, photoUrl, sendToCustomer, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu ảnh nghiệm thu bàn thành công.");

            } else if ("toggleProofSent".equals(action)) {
                int proofId = ValidationUtil.parseIntOrDefault(req.getParameter("proofId"), 0);
                boolean sent = "1".equals(req.getParameter("sent"));
                service.toggleProofPhotoVisibility(proofId, sent, actor.getUserId());
                FlashMessageUtil.setSuccess(req, sent ? "Đã bật chia sẻ ảnh nghiệm thu với khách hàng." : "Đã ẩn ảnh khỏi trang khách hàng.");

            } else if ("addProgressLog".equals(action)) {
                if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
                service.logProgressUpdate(bookingId, req.getParameter("statusStep"), req.getParameter("note"), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật tiến độ trực tiếp vào timeline sự kiện.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Event operations write error", ex);
            FlashMessageUtil.setError(req, "Lỗi cập nhật dữ liệu vận hành sự kiện.");
        }

        if (bookingId != null) {
            resp.sendRedirect(req.getContextPath() + "/admin/events/detail?id=" + bookingId);
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/events");
        }
    }
}
