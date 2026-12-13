package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.ReviewComplaintService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;

/**
 * Customer Complaint Submission & Compensation Tracking Controller (/complaints/create).
 */
@WebServlet(name = "CustomerComplaintServlet", urlPatterns = {"/complaints/create"})
public class CustomerComplaintServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(CustomerComplaintServlet.class);
    private final ReviewComplaintService service = new ReviewComplaintService();
    private final BookingService bookingService = new BookingService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = SessionKeys.getCustomerUser(req);
        Integer selectedBookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));

        try {
            // Khieu nai gui tu dung 1 don (nut "Khieu nai" o Don cua toi / chi tiet don): chi hien don do, khong co o chon don
            if (selectedBookingId != null) {
                for (var b : bookingService.findCustomerBookings(currentUser.getUserId(), null, null)) {
                    if (b.getBookingId() == selectedBookingId) {
                        req.setAttribute("selectedBooking", b);
                        break;
                    }
                }
            }
            req.setAttribute("myComplaints", service.getCustomerComplaints(currentUser.getUserId()));
        } catch (SQLException ex) {
            LOGGER.error("Error loading customer complaints page", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách khiếu nại.");
        }

        req.setAttribute("selectedBookingId", selectedBookingId);
        req.setAttribute("pageTitle", "Khiếu nại & hỗ trợ bồi hoàn | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/complaints/create.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User currentUser = SessionKeys.getCustomerUser(req);
        int bookingId = ValidationUtil.parseIntOrDefault(req.getParameter("bookingId"), 0);
        String complaintType = req.getParameter("complaintType");
        String content = req.getParameter("content");

        try {
            int complaintId = service.submitCustomerComplaint(currentUser.getUserId(), bookingId, complaintType, content);
            // Bao quan tri vien co khieu nai moi (gui nen)
            com.romanticdining.service.CustomerEmailService.newComplaintToAdmins(complaintId, bookingId,
                    complaintType != null ? complaintType.trim().toUpperCase() : "OTHER", content,
                    com.romanticdining.config.AppConfig.getPublicBaseUrl(req) + "/admin/customer_complaints/hien-thi");
            FlashMessageUtil.setSuccess(req, "Đã gửi yêu cầu khiếu nại thành công! Bộ phận CSKH sẽ kiểm tra và phản hồi sớm nhất.");
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Error creating customer complaint", ex);
            FlashMessageUtil.setError(req, "Lỗi gửi khiếu nại.");
        }
        resp.sendRedirect(req.getContextPath() + "/complaints/create" + (bookingId > 0 ? "?bookingId=" + bookingId + "#history" : ""));
    }
}
