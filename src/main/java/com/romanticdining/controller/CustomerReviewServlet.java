package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingReview;
import com.romanticdining.entity.User;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.ReviewComplaintService;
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
import java.util.ArrayList;
import java.util.List;

/**
 * Customer 5-Criteria Review + Photo Upload Controller (/reviews/create).
 * Enforces strict business rule: only COMPLETED bookings owned by the customer can be reviewed.
 */
@WebServlet(name = "CustomerReviewServlet", urlPatterns = {"/reviews/create"})
@MultipartConfig(maxFileSize = 10 * 1024 * 1024, maxRequestSize = 30 * 1024 * 1024)
public class CustomerReviewServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(CustomerReviewServlet.class);
    private static final int MAX_PHOTOS = 5;
    private final ReviewComplaintService reviewService = new ReviewComplaintService();
    private final BookingService bookingService = new BookingService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = SessionKeys.getCustomerUser(req);
        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));

        try {
            List<Booking> completedBookings = bookingService.findCustomerBookings(
                    currentUser.getUserId(), null, "COMPLETED");
            req.setAttribute("completedBookings", completedBookings);

            if (bookingId == null && !completedBookings.isEmpty()) {
                bookingId = completedBookings.get(0).getBookingId();
            }

            if (bookingId != null) {
                BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(bookingId, currentUser.getUserId());
                req.setAttribute("booking", bundle.booking());
                BookingReview existing = reviewService.getReviewByBooking(bookingId);
                req.setAttribute("existingReview", existing);
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
            return;
        } catch (SQLException ex) {
            LOGGER.error("Error loading review form", ex);
            FlashMessageUtil.setError(req, "Không thể tải thông tin đánh giá.");
        }

        req.setAttribute("pageTitle", "Đánh giá trải nghiệm hẹn hò | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/reviews/create.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User currentUser = SessionKeys.getCustomerUser(req);
        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));
        if (bookingId == null) {
            FlashMessageUtil.setError(req, "Vui lòng chọn đơn đặt bàn đã hoàn tất để đánh giá.");
            resp.sendRedirect(req.getContextPath() + "/reviews/create");
            return;
        }

        int overall = ValidationUtil.parseIntOrDefault(req.getParameter("overallRating"), 5);
        int privacy = ValidationUtil.parseIntOrDefault(req.getParameter("privacyRating"), 5);
        int food = ValidationUtil.parseIntOrDefault(req.getParameter("foodRating"), 5);
        int decor = ValidationUtil.parseIntOrDefault(req.getParameter("decorRating"), 5);
        int service = ValidationUtil.parseIntOrDefault(req.getParameter("serviceRating"), 5);
        String comment = req.getParameter("comment");

        List<String> photoUrls = new ArrayList<>();
        try {
            for (Part part : req.getParts()) {
                if ("reviewPhotos".equals(part.getName()) && part.getSize() > 0) {
                    if (photoUrls.size() >= MAX_PHOTOS) {
                        throw new IllegalArgumentException("Tối đa " + MAX_PHOTOS + " ảnh cho mỗi đánh giá.");
                    }
                    String saved = FileUploadUtil.saveImage(part, getServletContext(), "reviews");
                    if (saved != null) photoUrls.add(saved);
                }
            }
        } catch (ServletException ignored) {
            // Non-multipart submission
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/reviews/create?bookingId=" + bookingId);
            return;
        }

        try {
            reviewService.submitCustomerReview(
                    currentUser.getUserId(), bookingId, overall, privacy, food, decor, service, comment, photoUrls);
            com.romanticdining.service.CustomerEmailService.newReviewToAdmins(
                    bookingId, overall, privacy, food, decor, service, ValidationUtil.trimOrNull(comment), false,
                    com.romanticdining.config.AppConfig.getPublicBaseUrl(req) + "/admin/review_photo/hien-thi");
            FlashMessageUtil.setSuccess(req, "Cảm ơn hai bạn đã chia sẻ đánh giá 5 tiêu chí! Điểm nhà hàng đã được cập nhật.");
            resp.sendRedirect(req.getContextPath() + "/booking/detail?id=" + bookingId);
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/reviews/create?bookingId=" + bookingId);
        } catch (SQLException ex) {
            LOGGER.error("Error submitting review", ex);
            FlashMessageUtil.setError(req, "Lỗi hệ thống khi lưu đánh giá.");
            resp.sendRedirect(req.getContextPath() + "/reviews/create?bookingId=" + bookingId);
        }
    }
}
