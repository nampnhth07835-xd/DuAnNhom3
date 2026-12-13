package com.romanticdining.controller.son;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.controller.BaseServlet;
import com.romanticdining.entity.User;
import com.romanticdining.entity.reviews_claims.Booking_reviews;
import com.romanticdining.repository.Booking_reviewsResponsitory;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.Part;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Khach danh gia buoi hen (module son, Hibernate). Bat buoc dang nhap.
 * Chi danh gia duoc don DA HOAN TAT cua chinh minh, moi don 1 lan; 5 tieu chi 1-5 sao + nhan xet + toi da 5 anh.
 * <ul>
 *   <li>GET  /booking_reviews_client/hien-thi[?bookingId=] : form + danh gia da gui</li>
 *   <li>POST /booking_reviews_client/add (multipart)</li>
 * </ul>
 */
@WebServlet(name = "Booking_reviewsClientServlet", urlPatterns = {"/booking_reviews_client/*"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 55 * 1024 * 1024)
public class Booking_reviewsClientServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Booking_reviewsClientServlet.class);
    private static final String PAGE_URL = "/booking_reviews_client/hien-thi";
    private static final int MAX_PHOTOS = 5;

    private final Booking_reviewsResponsitory reviewRepo = new Booking_reviewsResponsitory();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        User customer = SessionKeys.getCustomerUser(request);
        if (customer == null) {
            redirectTo(request, response, "/auth/login");
            return;
        }
        try {
            List<Map<String, Object>> bookings = reviewRepo.findReviewableBookings(customer.getUserId());
            List<Booking_reviews> mine = reviewRepo.findByUser(customer.getUserId());
            request.setAttribute("reviewableBookings", bookings);
            request.setAttribute("myReviews", mine);
            request.setAttribute("photosByReviewId", reviewRepo.photosByReview());
            // Vao tu 1 don cu the (Don cua toi / chi tiet don): chi hien dung don do - khong co o chon don khac.
            // Don da danh gia -> hien danh gia + phan hoi cua nha hang.
            Integer selected = getIntOrNull(request, "bookingId");
            if (selected != null) {
                request.setAttribute("singleMode", true);
                for (Map<String, Object> b : bookings) {
                    if (selected.equals(b.get("bookingId"))) {
                        request.setAttribute("selectedBooking", b);
                        break;
                    }
                }
                if (request.getAttribute("selectedBooking") == null) {
                    for (Booking_reviews r : mine) {
                        if (selected.equals(r.getBookingId())) {
                            request.setAttribute("selectedReview", r);
                            break;
                        }
                    }
                }
            }
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai trang danh gia", ex);
            FlashMessageUtil.setError(request, "Không thể tải trang đánh giá. Vui lòng thử lại sau.");
            request.setAttribute("reviewableBookings", List.of());
            request.setAttribute("myReviews", List.of());
        }
        forwardView(request, response, "/WEB-INF/views/son/Booking_reviewsClient.jsp", "Đánh giá buổi hẹn | L'Amour Dining");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        User customer = SessionKeys.getCustomerUser(request);
        if (customer == null) {
            redirectTo(request, response, "/auth/login");
            return;
        }
        Integer bookingId = getIntOrNull(request, "bookingId");
        try {
            if (!"add".equals(SonPaths.action(request))) throw new IllegalArgumentException("Thao tác không hợp lệ.");
            if (bookingId == null) throw new IllegalArgumentException("Vui lòng chọn đơn đặt bàn đã hoàn tất để đánh giá.");
            Booking_reviews review = new Booking_reviews();
            review.setBookingId(bookingId);
            review.setUserId(customer.getUserId());
            review.setOverallRating(getIntOrNull(request, "overallRating"));
            review.setPrivacyRating(getIntOrNull(request, "privacyRating"));
            review.setFoodRating(getIntOrNull(request, "foodRating"));
            review.setDecorRating(getIntOrNull(request, "decorRating"));
            review.setServiceRating(getIntOrNull(request, "serviceRating"));
            review.setComment(getStr(request, "comment"));

            List<String> photoUrls = new ArrayList<>();
            for (Part part : request.getParts()) {
                if (!"reviewPhotos".equals(part.getName()) || part.getSize() <= 0) continue;
                if (photoUrls.size() >= MAX_PHOTOS) throw new IllegalArgumentException("Tối đa " + MAX_PHOTOS + " ảnh cho mỗi đánh giá.");
                String saved = FileUploadUtil.saveImage(part, getServletContext(), "reviews");
                if (saved != null) photoUrls.add(saved);
            }
            reviewRepo.add(review, photoUrls);
            com.romanticdining.service.CustomerEmailService.newReviewToAdmins(bookingId, review.getOverallRating(),
                    review.getPrivacyRating(), review.getFoodRating(), review.getDecorRating(), review.getServiceRating(),
                    review.getComment(), false,
                    com.romanticdining.config.AppConfig.getPublicBaseUrl(request) + "/admin/review_photo/hien-thi");
            FlashMessageUtil.setSuccess(request, "Cảm ơn hai bạn đã chia sẻ đánh giá! Điểm nhà hàng đã được cập nhật.");
            redirectTo(request, response, PAGE_URL + "?bookingId=" + bookingId);
            return;
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi gui danh gia", ex);
            FlashMessageUtil.setError(request, "Không thể gửi đánh giá lúc này. Vui lòng thử lại.");
        }
        redirectTo(request, response, PAGE_URL + (bookingId != null ? "?bookingId=" + bookingId : ""));
    }
}
