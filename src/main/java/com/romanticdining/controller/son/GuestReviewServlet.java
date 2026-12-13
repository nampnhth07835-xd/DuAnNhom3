package com.romanticdining.controller.son;

import com.romanticdining.controller.BaseServlet;
import com.romanticdining.entity.reviews_claims.Booking_reviews;
import com.romanticdining.repository.Booking_reviewsResponsitory;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Danh gia KHONG CAN TAI KHOAN cho khach an truc tiep tai quan (cong khai).
 * Khach quet ma QR in tren hoa don (hoac go link), nhap so dien thoai nguoi dat de xac minh dung don,
 * roi cham 5 tieu chi + nhan xet + anh nhu khach dat online. Moi don chi danh gia 1 lan.
 * <ul>
 *   <li>GET  /review[?code=BK...]  : form xac minh (ma don + SDT) hoac form danh gia neu da xac minh</li>
 *   <li>POST /review/verify        : code, phone</li>
 *   <li>POST /review/add           : multipart, don lay tu phien da xac minh</li>
 * </ul>
 */
@WebServlet(name = "GuestReviewServlet", urlPatterns = {"/review", "/review/*"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 55 * 1024 * 1024)
public class GuestReviewServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(GuestReviewServlet.class);
    private static final String VERIFIED_KEY = "guestReviewBookingId";
    private static final String ATTEMPT_KEY = "guestReviewAttempts";
    private static final int MAX_ATTEMPTS = 8;
    private static final int MAX_PHOTOS = 5;

    private final Booking_reviewsResponsitory reviewRepo = new Booking_reviewsResponsitory();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        HttpSession session = request.getSession();
        String code = trimUpper(getStr(request, "code"));
        Map<String, Object> target = session.getAttribute("guestReviewTarget") instanceof Map<?, ?> m
                ? castMap(m) : null;
        // Doi sang ma don khac -> phai xac minh lai
        if (target != null && code != null && !code.equals(target.get("bookingCode"))) {
            target = null;
            session.removeAttribute("guestReviewTarget");
            session.removeAttribute(VERIFIED_KEY);
        }
        request.setAttribute("guestCode", code != null ? code : (target != null ? target.get("bookingCode") : null));
        if (target == null) {
            forwardView(request, response, "/WEB-INF/views/son/Booking_reviewsGuest.jsp", "Đánh giá bữa ăn tại L'Amour | L'Amour Dining");
            return;
        }
        int bookingId = (Integer) target.get("bookingId");
        try {
            Booking_reviews existing = reviewRepo.findByBooking(bookingId);
            request.setAttribute("guestMode", true);
            request.setAttribute("singleMode", true);
            request.setAttribute("photosByReviewId", reviewRepo.photosByReview());
            if (existing != null) {
                request.setAttribute("selectedReview", existing);
            } else if ("COMPLETED".equalsIgnoreCase(String.valueOf(target.get("bookingStatus")))) {
                request.setAttribute("selectedBooking", target);
            } else {
                request.setAttribute("guestNotReady", true);
            }
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai trang danh gia cho khach tai quan", ex);
            FlashMessageUtil.setError(request, "Không thể tải trang đánh giá. Vui lòng thử lại sau.");
        }
        forwardView(request, response, "/WEB-INF/views/son/Booking_reviewsClient.jsp", "Đánh giá bữa ăn tại L'Amour | L'Amour Dining");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = SonPaths.action(request);
        HttpSession session = request.getSession();
        if ("verify".equals(action)) {
            String code = trimUpper(getStr(request, "code"));
            int attempts = session.getAttribute(ATTEMPT_KEY) instanceof Integer i ? i : 0;
            if (attempts >= MAX_ATTEMPTS) {
                FlashMessageUtil.setError(request, "Bạn đã nhập sai quá nhiều lần. Vui lòng nhờ nhân viên hỗ trợ hoặc thử lại sau.");
                redirectTo(request, response, "/review" + (code != null ? "?code=" + code : ""));
                return;
            }
            Map<String, Object> target = null;
            try {
                target = reviewRepo.findGuestReviewTarget(code, getStr(request, "phone"));
            } catch (RuntimeException ex) {
                LOGGER.error("Loi xac minh don danh gia", ex);
            }
            if (target == null) {
                session.setAttribute(ATTEMPT_KEY, attempts + 1);
                FlashMessageUtil.setError(request, "Mã đơn hoặc số điện thoại không khớp. Hãy kiểm tra mã đơn in trên hóa đơn "
                        + "và nhập đúng số điện thoại đã dùng khi đặt bàn / gọi món.");
                redirectTo(request, response, "/review" + (code != null ? "?code=" + code : ""));
                return;
            }
            session.removeAttribute(ATTEMPT_KEY);
            session.setAttribute("guestReviewTarget", target);
            session.setAttribute(VERIFIED_KEY, target.get("bookingId"));
            redirectTo(request, response, "/review?code=" + target.get("bookingCode"));
            return;
        }
        if (!"add".equals(action)) {
            redirectTo(request, response, "/review");
            return;
        }
        Map<String, Object> target = session.getAttribute("guestReviewTarget") instanceof Map<?, ?> m ? castMap(m) : null;
        if (target == null) {
            FlashMessageUtil.setError(request, "Phiên xác minh đã hết hạn, vui lòng nhập lại mã đơn và số điện thoại.");
            redirectTo(request, response, "/review");
            return;
        }
        String back = "/review?code=" + target.get("bookingCode");
        try {
            Booking_reviews review = new Booking_reviews();
            review.setBookingId((Integer) target.get("bookingId"));
            review.setUserId((Integer) target.get("userId"));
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
            com.romanticdining.service.CustomerEmailService.newReviewToAdmins(review.getBookingId(), review.getOverallRating(),
                    review.getPrivacyRating(), review.getFoodRating(), review.getDecorRating(), review.getServiceRating(),
                    review.getComment(), true,
                    com.romanticdining.config.AppConfig.getPublicBaseUrl(request) + "/admin/review_photo/hien-thi");
            FlashMessageUtil.setSuccess(request, "Cảm ơn bạn đã dành thời gian đánh giá! Nhà hàng sẽ phản hồi tại trang này.");
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi gui danh gia cua khach tai quan", ex);
            FlashMessageUtil.setError(request, "Không thể gửi đánh giá lúc này. Vui lòng thử lại.");
        }
        redirectTo(request, response, back);
    }

    private static String trimUpper(String v) {
        return v == null || v.isBlank() ? null : v.trim().toUpperCase();
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> castMap(Map<?, ?> m) {
        return (Map<String, Object>) m;
    }
}
