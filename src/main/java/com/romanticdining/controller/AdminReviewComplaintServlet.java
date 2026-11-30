package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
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
import java.math.BigDecimal;
import java.sql.SQLException;

/**
 * Admin / CSKH Reviews Moderation & Complaints/Compensations Resolution Controller
 * (/admin/reviews, /admin/complaints).
 */
@WebServlet(name = "AdminReviewComplaintServlet", urlPatterns = {"/admin/reviews", "/admin/complaints"})
public class AdminReviewComplaintServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminReviewComplaintServlet.class);
    private final ReviewComplaintService service = new ReviewComplaintService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        String path = req.getServletPath();
        String activeTab = "/admin/complaints".equals(path) ? "complaints" : ValidationUtil.trimOrNull(req.getParameter("tab"));
        if (activeTab == null) activeTab = "reviews";

        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        Integer minRating = ValidationUtil.parseIntOrNull(req.getParameter("minRating"));
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String complaintStatus = ValidationUtil.trimOrNull(req.getParameter("complaintStatus"));
        String complaintType = ValidationUtil.trimOrNull(req.getParameter("complaintType"));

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
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "reviews");
        req.setAttribute("pageTitle", "Đánh giá & Khiếu nại | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Đánh giá 5 Tiêu chí & Xử lý Khiếu nại");
        req.setAttribute("pageSubtitle", "Kiểm duyệt phản hồi khách hàng, theo dõi sự cố và cấp bồi hoàn / voucher xin lỗi");
        req.getRequestDispatcher("/WEB-INF/views/admin/reviews-complaints.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        String redirectTab = "complaints";

        try {
            if ("deleteReview".equals(action)) {
                redirectTab = "reviews";
                int reviewId = ValidationUtil.parseIntOrDefault(req.getParameter("reviewId"), 0);
                service.deleteReviewByAdmin(reviewId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa đánh giá #" + reviewId + " và tính lại điểm nhà hàng.");

            } else if ("updateComplaintStatus".equals(action)) {
                int complaintId = ValidationUtil.parseIntOrDefault(req.getParameter("complaintId"), 0);
                String status = req.getParameter("status");
                service.updateComplaintStatusByStaff(complaintId, status, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật trạng thái khiếu nại #" + complaintId + " -> " + status);

            } else if ("resolveCompensation".equals(action)) {
                int complaintId = ValidationUtil.parseIntOrDefault(req.getParameter("complaintId"), 0);
                String compType = req.getParameter("compensationType");
                BigDecimal amount = ValidationUtil.parseBigDecimalOrNull(req.getParameter("amount"));
                String voucherCode = req.getParameter("voucherCode");
                String note = req.getParameter("resolutionNote");
                service.resolveComplaintWithCompensation(complaintId, compType, amount, voucherCode, note, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã ghi nhận phương án bồi hoàn và đóng khiếu nại #" + complaintId + " (RESOLVED).");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin review/complaint operation failed", ex);
            FlashMessageUtil.setError(req, "Lỗi cập nhật đánh giá / khiếu nại.");
        }

        resp.sendRedirect(req.getContextPath() + "/admin/reviews?tab=" + redirectTab);
    }
}
