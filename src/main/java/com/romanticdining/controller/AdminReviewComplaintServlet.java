package com.romanticdining.controller;

import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.service.ReviewComplaintService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;

/**
 * Admin / CSKH Reviews Moderation & Complaints/Compensations Resolution Controller
 * (/admin/reviews, /admin/complaints).
 */
@WebServlet(name = "AdminReviewComplaintServlet", urlPatterns = {"/admin/reviews", "/admin/complaints"})
public class AdminReviewComplaintServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminReviewComplaintServlet.class);
    private final ReviewComplaintService service = new ReviewComplaintService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        String path = req.getServletPath();
        String activeTab = "/admin/complaints".equals(path) ? "complaints" : getStr(req, "tab");
        if (activeTab == null) activeTab = "reviews";

        Integer restaurantId = getIntOrNull(req, "restaurantId");
        Integer minRating = getIntOrNull(req, "minRating");
        String keyword = getStr(req, "keyword");
        String complaintStatus = getStr(req, "complaintStatus");
        String complaintType = getStr(req, "complaintType");

        try {
            req.setAttribute("restaurants", spaceService.findAllAdminRestaurants(null));
            req.setAttribute("reviews", service.searchReviews(restaurantId, minRating, keyword));
            req.setAttribute("complaints", service.searchAdminComplaints(complaintStatus, complaintType));
        } catch (SQLException ex) {
            LOGGER.error("Error loading reviews and complaints console", ex);
            FlashMessageUtil.setError(req, "Không thể tải dữ liệu đánh giá & khiếu nại.");
        }

        req.setAttribute("activeTab", activeTab);
        req.setAttribute("restaurantIdFilter", restaurantId);
        req.setAttribute("minRatingFilter", minRating);
        req.setAttribute("keyword", keyword);
        req.setAttribute("complaintStatusFilter", complaintStatus);
        req.setAttribute("complaintTypeFilter", complaintType);
        forwardAdminView(req, resp, "/WEB-INF/views/admin/reviews-complaints.jsp", "reviews",
                "Đánh giá & Khiếu nại | L'Amour Ops",
                "Quản lý Đánh giá 5 Tiêu chí & Xử lý Khiếu nại",
                "Kiểm duyệt phản hồi khách hàng, theo dõi sự cố và cấp bồi hoàn / voucher xin lỗi");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        String redirectTab = "complaints";

        try {
            if ("deleteReview".equals(action)) {
                redirectTab = "reviews";
                int reviewId = getInt(req, "reviewId", 0);
                service.deleteReviewByAdmin(reviewId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa đánh giá #" + reviewId + " và tính lại điểm nhà hàng.");

            } else if ("updateComplaintStatus".equals(action)) {
                int complaintId = getInt(req, "complaintId", 0);
                String status = req.getParameter("status");
                service.updateComplaintStatusByStaff(complaintId, status, actorId);
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái khiếu nại #" + complaintId + " -> " + status);

            } else if ("resolveCompensation".equals(action)) {
                int complaintId = getInt(req, "complaintId", 0);
                String compType = req.getParameter("compensationType");
                BigDecimal amount = getDecimal(req, "amount");
                String voucherCode = req.getParameter("voucherCode");
                String note = req.getParameter("resolutionNote");
                service.resolveComplaintWithCompensation(complaintId, compType, amount, voucherCode, note, actorId);
                FlashMessageUtil.setSuccess(req, "Đã ghi nhận phương án bồi hoàn và đóng khiếu nại #" + complaintId + " (RESOLVED).");
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin review/complaint operation failed", ex,
                    "Lỗi cập nhật đánh giá / khiếu nại.");
        }

        redirectTo(req, resp, "/admin/reviews?tab=" + redirectTab);
    }
}
