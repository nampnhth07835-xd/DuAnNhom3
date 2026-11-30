package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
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
import java.math.BigDecimal;
import java.sql.SQLException;

/**
 * Admin Restaurant Master, Media, Policy & Service Fee Management Controller:
 *   - GET/POST /admin/restaurants
 *   - GET/POST /admin/restaurants/detail?id=...
 */
@WebServlet(name = "AdminRestaurantServlet", urlPatterns = {"/admin/restaurants", "/admin/restaurants/detail"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class AdminRestaurantServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminRestaurantServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "restaurants");

        if ("/admin/restaurants/detail".equals(req.getServletPath())) {
            Integer id = ValidationUtil.parseIntOrNull(req.getParameter("id"));
            if (id == null) {
                resp.sendRedirect(req.getContextPath() + "/admin/restaurants");
                return;
            }
            try {
                Restaurant r = spaceService.getRestaurantById(id, null);
                req.setAttribute("restaurant", r);
                req.setAttribute("mediaList", spaceService.getRestaurantMedia(id));
                req.setAttribute("policy", spaceService.getRestaurantPolicy(id));
                req.setAttribute("serviceFees", spaceService.getRestaurantServiceFees(id));
                req.setAttribute("pageTitle", "Cấu hình Nhà hàng | L'Amour Ops");
                req.setAttribute("pageHeading", "Cấu hình: " + r.getRestaurantName());
                req.setAttribute("pageSubtitle", "Chính sách cọc/hoàn tiền, bảng phụ phí dịch vụ và thư viện hình ảnh không gian");
                req.getRequestDispatcher("/WEB-INF/views/admin/restaurant-detail.jsp").forward(req, resp);
            } catch (BusinessException ex) {
                FlashMessageUtil.setError(req, ex.getMessage());
                resp.sendRedirect(req.getContextPath() + "/admin/restaurants");
            } catch (SQLException ex) {
                LOGGER.error("Admin restaurant detail error", ex);
                FlashMessageUtil.setError(req, "Lỗi tải thông tin nhà hàng.");
                resp.sendRedirect(req.getContextPath() + "/admin/restaurants");
            }
            return;
        }

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        try {
            req.setAttribute("restaurants", spaceService.findAllAdminRestaurants(keyword));
        } catch (SQLException ex) {
            LOGGER.error("Admin restaurant list error", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách nhà hàng.");
        }
        req.setAttribute("keyword", keyword);
        req.setAttribute("pageTitle", "Quản lý Nhà hàng & Chính sách | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Nhà hàng & Chính sách");
        req.setAttribute("pageSubtitle", "Quản lý danh mục nhà hàng, media không gian, tỷ lệ cọc/hoàn tiền và phụ phí");
        req.getRequestDispatcher("/WEB-INF/views/admin/restaurants.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));

        try {
            if ("createRestaurant".equals(action)) {
                Restaurant r = extractRestaurantFromRequest(req);
                int newId = spaceService.createRestaurant(r, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã thêm nhà hàng mới #" + newId + " kèm chính sách mặc định.");
                resp.sendRedirect(req.getContextPath() + "/admin/restaurants/detail?id=" + newId);
                return;

            } else if ("updateRestaurant".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                Restaurant r = extractRestaurantFromRequest(req);
                r.setRestaurantId(restaurantId);
                spaceService.updateRestaurant(r, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã cập nhật thông tin nhà hàng.");

            } else if ("savePolicy".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                RestaurantPolicy p = new RestaurantPolicy();
                p.setRestaurantId(restaurantId);
                p.setCancellationLeadHours(ValidationUtil.parseIntOrDefault(req.getParameter("cancellationLeadHours"), 24));
                p.setRefundPercentage(ValidationUtil.parseBigDecimalOrNull(req.getParameter("refundPercentage")));
                p.setDepositRequirementPercent(ValidationUtil.parseBigDecimalOrNull(req.getParameter("depositRequirementPercent")));
                p.setMaxHoldTimeMinutes(ValidationUtil.parseIntOrDefault(req.getParameter("maxHoldTimeMinutes"), 15));
                p.setPolicyTerms(req.getParameter("policyTerms"));
                spaceService.savePolicy(p, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu chính sách đặt bàn, cọc & hoàn tiền.");

            } else if ("addServiceFee".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                spaceService.addServiceFee(
                        restaurantId,
                        req.getParameter("feeName"),
                        ValidationUtil.parseBigDecimalOrNull(req.getParameter("amount")),
                        "1".equals(req.getParameter("isPercentage")) || "on".equals(req.getParameter("isPercentage")),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã thêm khoản phụ phí dịch vụ.");

            } else if ("deleteServiceFee".equals(action)) {
                Integer feeId = ValidationUtil.parseIntOrNull(req.getParameter("feeId"));
                if (restaurantId == null || feeId == null) throw new BusinessException("Thiếu mã phụ phí.");
                spaceService.deleteServiceFee(feeId, restaurantId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa khoản phụ phí.");

            } else if ("addMedia".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                String mediaUrl = ValidationUtil.trimOrNull(req.getParameter("mediaUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part filePart = req.getPart("mediaFile");
                    String uploaded = FileUploadUtil.saveMedia(filePart, getServletContext(), "media");
                    if (uploaded != null) mediaUrl = uploaded;
                }
                spaceService.addMedia(
                        restaurantId,
                        req.getParameter("mediaType"),
                        mediaUrl,
                        req.getParameter("caption"),
                        "1".equals(req.getParameter("isFeatured")) || "on".equals(req.getParameter("isFeatured")),
                        actor.getUserId()
                );
                FlashMessageUtil.setSuccess(req, "Đã thêm hình ảnh/video không gian nhà hàng.");

            } else if ("deleteMedia".equals(action)) {
                Integer mediaId = ValidationUtil.parseIntOrNull(req.getParameter("mediaId"));
                if (restaurantId == null || mediaId == null) throw new BusinessException("Thiếu mã media.");
                spaceService.deleteMedia(mediaId, restaurantId, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa hình ảnh/video.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin restaurant write error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu cấu hình nhà hàng vào cơ sở dữ liệu.");
        }

        if (restaurantId != null && !"/admin/restaurants".equals(req.getServletPath())) {
            resp.sendRedirect(req.getContextPath() + "/admin/restaurants/detail?id=" + restaurantId);
        } else if (restaurantId != null && !"createRestaurant".equals(action)) {
            resp.sendRedirect(req.getContextPath() + "/admin/restaurants/detail?id=" + restaurantId);
        } else {
            resp.sendRedirect(req.getContextPath() + "/admin/restaurants");
        }
    }

    private Restaurant extractRestaurantFromRequest(HttpServletRequest req) {
        Restaurant r = new Restaurant();
        r.setRestaurantName(req.getParameter("restaurantName"));
        r.setPhone(req.getParameter("phone"));
        r.setEmail(ValidationUtil.trimOrNull(req.getParameter("email")));
        r.setAddress(req.getParameter("address"));
        r.setDistrict(req.getParameter("district"));
        r.setCity(req.getParameter("city"));
        r.setCuisineType(req.getParameter("cuisineType"));
        r.setAvgPricePerCouple(ValidationUtil.parseBigDecimalOrNull(req.getParameter("avgPricePerCouple")));
        BigDecimal rating = ValidationUtil.parseBigDecimalOrNull(req.getParameter("romanticRating"));
        r.setRomanticRating(rating != null ? rating : new BigDecimal("5.00"));
        String status = ValidationUtil.trimOrNull(req.getParameter("status"));
        r.setStatus(status != null ? status : "ACTIVE");
        return r;
    }
}
