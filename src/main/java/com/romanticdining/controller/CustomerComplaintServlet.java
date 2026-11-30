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
        User currentUser = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        Integer selectedBookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));

        try {
            req.setAttribute("myBookings", bookingService.findCustomerBookings(currentUser.getUserId(), null, null));
            req.setAttribute("myComplaints", service.getCustomerComplaints(currentUser.getUserId()));
        } catch (SQLException ex) {
            LOGGER.error("Error loading customer complaints page", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách khiếu nại.");
        }

        req.setAttribute("selectedBookingId", selectedBookingId);
        req.setAttribute("pageTitle", "Khiếu nại & Hỗ trợ Bồi hoàn | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/complaints/create.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User currentUser = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        int bookingId = ValidationUtil.parseIntOrDefault(req.getParameter("bookingId"), 0);
        String complaintType = req.getParameter("complaintType");
        String content = req.getParameter("content");

        try {
            service.submitCustomerComplaint(currentUser.getUserId(), bookingId, complaintType, content);
            FlashMessageUtil.setSuccess(req, "Đã gửi yêu cầu khiếu nại thành công! Bộ phận CSKH sẽ kiểm tra và phản hồi sớm nhất.");
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Error creating customer complaint", ex);
            FlashMessageUtil.setError(req, "Lỗi gửi khiếu nại.");
        }
        resp.sendRedirect(req.getContextPath() + "/complaints/create");
    }
}
