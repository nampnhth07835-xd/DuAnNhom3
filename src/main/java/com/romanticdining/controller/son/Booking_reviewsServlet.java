package com.romanticdining.controller.son;

import com.romanticdining.controller.BaseAdminServlet;
import com.romanticdining.entity.reviews_claims.Booking_reviews;
import com.romanticdining.repository.Booking_reviewsResponsitory;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.List;
import java.util.Map;

/**
 * Quan ly danh gia &amp; anh ky niem (module son, Hibernate). Thay cho tab "Danh gia" cua trang /admin/reviews cu.
 * <ul>
 *   <li>GET  /admin/reviews, /admin/review_photo/hien-thi : danh sach</li>
 *   <li>GET  /admin/review_photo/search : loc tu khoa, so sao theo tieu chi, trang thai phan hoi</li>
 *   <li>GET  /admin/review_photo/detail?reviewId= : chi tiet + toan bo anh</li>
 *   <li>GET  /admin/review_photo/view-update?reviewId= : form phan hoi khach</li>
 *   <li>POST /admin/review_photo/update : luu phan hoi; /delete : xoa danh gia vi pham (tinh lai diem nha hang)</li>
 * </ul>
 */
@WebServlet(name = "Booking_reviewsServlet", urlPatterns = {"/admin/reviews", "/admin/review_photo/*"})
public class Booking_reviewsServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Booking_reviewsServlet.class);
    private static final String LIST_URL = "/admin/review_photo/hien-thi";

    private final Booking_reviewsResponsitory reviewRepo = new Booking_reviewsResponsitory();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        // Link cu /admin/reviews?tab=complaints chuyen sang trang khieu nai moi
        if ("/admin/reviews".equals(request.getServletPath()) && "complaints".equals(request.getParameter("tab"))) {
            redirectTo(request, response, "/admin/customer_complaints/hien-thi");
            return;
        }
        prepareFlash(request);
        String action = SonPaths.action(request);
        try {
            List<Booking_reviews> list;
            if ("search".equals(action)) {
                list = reviewRepo.search(getStr(request, "keyword"), getIntOrNull(request, "rating"),
                        getStr(request, "criteria"), getStr(request, "isResponded"));
                request.setAttribute("isFiltering", true);
            } else {
                list = reviewRepo.getAll();
            }
            Map<Integer, List<String>> photos = reviewRepo.photosByReview();
            request.setAttribute("listBookingReview", list);
            request.setAttribute("photosByReviewId", photos);

            if ("detail".equals(action) || "view-update".equals(action)) {
                Booking_reviews r = reviewRepo.getOne(getIntOrNull(request, "reviewId"));
                if (r == null) {
                    FlashMessageUtil.setError(request, "Không tìm thấy đánh giá.");
                    redirectTo(request, response, LIST_URL);
                    return;
                }
                if ("view-update".equals(action) && r.isGuestReview()) {
                    FlashMessageUtil.setError(request, "Đánh giá của khách vãng lai (không có tài khoản web) không phản hồi được.");
                    redirectTo(request, response, LIST_URL);
                    return;
                }
                request.setAttribute("detail".equals(action) ? "detailReview" : "replyReview", r);
                request.setAttribute("selectedPhotos", photos.getOrDefault(r.getReviewId(), List.of()));
            } else if (!action.isEmpty() && !"hien-thi".equals(action) && !"search".equals(action)) {
                redirectTo(request, response, LIST_URL);
                return;
            }
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai danh gia", ex);
            FlashMessageUtil.setError(request, "Không thể tải đánh giá: " + SonPaths.rootMessage(ex));
            request.setAttribute("listBookingReview", List.of());
        }
        forwardAdminView(request, response, "/WEB-INF/views/son/Booking_reviewsManage.jsp", "reviews",
                "Quản lý đánh giá | L'Amour Ops",
                "Quản lý đánh giá & ảnh kỷ niệm",
                "Đánh giá 5 tiêu chí sau bữa tối, phản hồi khách và kiểm duyệt nội dung (Hibernate)");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = SonPaths.action(request);
        Integer reviewId = getIntOrNull(request, "reviewId");
        String back = LIST_URL;
        try {
            if ("update".equals(action)) {
                back = "/admin/review_photo/view-update?reviewId=" + reviewId;
                String text = request.getParameter("reviewResponse");
                reviewRepo.respond(reviewId, text, getCurrentUserId(request));
                if (text != null && !text.isBlank()) {
                    // Bao khach qua email; link xem lai: khach co tai khoan vao chi tiet don, khach tai quan dung /review
                    Booking_reviews r = reviewRepo.getOne(reviewId);
                    if (r != null) {
                        String link = com.romanticdining.config.AppConfig.getPublicBaseUrl(request)
                                + "/review?code=" + (r.getBookingCode() != null ? r.getBookingCode() : "");
                        com.romanticdining.service.CustomerEmailService.reviewResponded(r.getBookingId(), text, link);
                    }
                }
                FlashMessageUtil.setSuccess(request, text == null || text.isBlank()
                        ? "Đã bỏ phản hồi của đánh giá #" + reviewId + "."
                        : "Đã gửi phản hồi cho đánh giá #" + reviewId + ".");
                back = LIST_URL;
            } else if ("delete".equals(action)) {
                reviewRepo.delete(reviewId, getCurrentUserId(request));
                FlashMessageUtil.setSuccess(request, "Đã xóa đánh giá #" + reviewId + " và tính lại điểm nhà hàng.");
            }
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi cap nhat danh gia", ex);
            FlashMessageUtil.setError(request, "Lỗi cập nhật đánh giá: " + SonPaths.rootMessage(ex));
        }
        redirectTo(request, response, back);
    }
}
