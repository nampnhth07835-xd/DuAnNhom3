package com.romanticdining.controller;

import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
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
public class AdminRestaurantServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminRestaurantServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);

        if ("/admin/restaurants/detail".equals(req.getServletPath())) {
            Integer id = getIntOrNull(req, "id");
            if (id == null) {
                redirectTo(req, resp, "/admin/restaurants");
                return;
            }
            try {
                Restaurant r = spaceService.getRestaurantById(id, null);
                req.setAttribute("restaurant", r);
                req.setAttribute("loginBannerCustom", com.romanticdining.dao.SystemParameterDAO.get("login_banner_url"));
                req.setAttribute("loginBgCustom", com.romanticdining.dao.SystemParameterDAO.get("login_background_url"));
                req.setAttribute("mediaList", spaceService.getRestaurantMedia(id));
                req.setAttribute("policy", spaceService.getRestaurantPolicy(id));
                forwardAdminView(req, resp, "/WEB-INF/views/admin/restaurant-detail.jsp", "restaurants",
                        "Cấu hình nhà hàng | L'Amour Ops",
                        "Cấu hình: " + r.getRestaurantName(),
                        "Chính sách cọc/hoàn tiền và thư viện hình ảnh không gian");
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Admin restaurant detail error", ex,
                        "Lỗi tải thông tin nhà hàng.");
                redirectTo(req, resp, "/admin/restaurants");
            }
            return;
        }

        String keyword = getStr(req, "keyword");
        try {
            req.setAttribute("restaurants", spaceService.findAllAdminRestaurants(keyword));
        } catch (SQLException ex) {
            LOGGER.error("Admin restaurant list error", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách nhà hàng.");
        }
        req.setAttribute("keyword", keyword);
        forwardAdminView(req, resp, "/WEB-INF/views/admin/restaurants.jsp", "restaurants",
                "Quản lý nhà hàng & chính sách | L'Amour Ops",
                "Quản lý nhà hàng & chính sách",
                "Quản lý danh mục nhà hàng, media không gian và tỷ lệ cọc/hoàn tiền");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");
        Integer restaurantId = getIntOrNull(req, "restaurantId");

        try {
            if ("createRestaurant".equals(action)) {
                Restaurant r = extractRestaurantFromRequest(req);
                int newId = spaceService.createRestaurant(r, actorId);
                redirectSuccess(req, resp, "/admin/restaurants/detail?id=" + newId,
                        "Đã thêm nhà hàng mới #" + newId + " kèm chính sách mặc định.");
                return;

            } else if ("updateRestaurant".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                Restaurant r = extractRestaurantFromRequest(req);
                r.setRestaurantId(restaurantId);
                spaceService.updateRestaurant(r, actorId);
                FlashMessageUtil.setSuccess(req, "Đã cập nhật thông tin nhà hàng.");

            } else if ("savePolicy".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                RestaurantPolicy p = new RestaurantPolicy();
                p.setRestaurantId(restaurantId);
                p.setCancellationLeadHours(getInt(req, "cancellationLeadHours", 24));
                p.setRefundPercentage(getDecimal(req, "refundPercentage"));
                p.setDepositRequirementPercent(getDecimal(req, "depositRequirementPercent"));
                p.setMaxHoldTimeMinutes(getInt(req, "maxHoldTimeMinutes", 15));
                p.setPolicyTerms(req.getParameter("policyTerms"));
                spaceService.savePolicy(p, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu chính sách đặt bàn, cọc & hoàn tiền.");

            } else if ("addMedia".equals(action)) {
                if (restaurantId == null) throw new BusinessException("Thiếu mã nhà hàng.");
                String mediaUrl = uploadMedia(req, "mediaFile", "media", "mediaUrl");
                spaceService.addMedia(
                        restaurantId,
                        req.getParameter("mediaType"),
                        mediaUrl,
                        req.getParameter("caption"),
                        "1".equals(req.getParameter("isFeatured")) || "on".equals(req.getParameter("isFeatured")),
                        actorId
                );
                FlashMessageUtil.setSuccess(req, "Đã thêm hình ảnh/video không gian nhà hàng.");

            } else if ("setLoginImage".equals(action)) {
                // Anh trang dang nhap cua khach: banner (anh trong the ben trai) hoac anh nen ca trang
                boolean bg = "background".equals(req.getParameter("kind"));
                String key = bg ? "login_background_url" : "login_banner_url";
                String label = bg ? "Ảnh nền trang đăng nhập" : "Ảnh banner trang đăng nhập";
                String url = "1".equals(req.getParameter("reset")) ? "" : uploadMedia(req, "mediaFile", "media", "mediaUrl");
                if (!"1".equals(req.getParameter("reset")) && ValidationUtil.isBlank(url)) {
                    throw new BusinessException("Vui lòng chọn ảnh hoặc nhập URL ảnh.");
                }
                new com.romanticdining.dao.SystemParameterDAO().saveRaw(key, url, "Giao diện", label, actorId);
                FlashMessageUtil.setSuccess(req, ValidationUtil.isBlank(url)
                        ? "Đã bỏ " + label.toLowerCase() + " riêng (dùng lại ảnh đại diện nhà hàng)."
                        : "Đã cập nhật " + label.toLowerCase() + ".");

            } else if ("deleteMedia".equals(action)) {
                Integer mediaId = getIntOrNull(req, "mediaId");
                if (restaurantId == null || mediaId == null) throw new BusinessException("Thiếu mã media.");
                spaceService.deleteMedia(mediaId, restaurantId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa hình ảnh/video.");
            }
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin restaurant write error", ex,
                    "Lỗi lưu cấu hình nhà hàng vào cơ sở dữ liệu.");
        }

        if (restaurantId != null && !"createRestaurant".equals(action)) {
            redirectTo(req, resp, "/admin/restaurants/detail?id=" + restaurantId);
        } else {
            redirectTo(req, resp, "/admin/restaurants");
        }
    }

    private Restaurant extractRestaurantFromRequest(HttpServletRequest req) {
        Restaurant r = new Restaurant();
        r.setRestaurantName(req.getParameter("restaurantName"));
        r.setPhone(req.getParameter("phone"));
        r.setEmail(getStr(req, "email"));
        r.setAddress(req.getParameter("address"));
        r.setDistrict(req.getParameter("district"));
        r.setCity(req.getParameter("city"));
        r.setCuisineType(req.getParameter("cuisineType"));
        r.setAvgPricePerCouple(getDecimal(req, "avgPricePerCouple"));
        BigDecimal rating = getDecimal(req, "romanticRating");
        r.setRomanticRating(rating != null ? rating : new BigDecimal("5.00"));
        String status = getStr(req, "status");
        r.setStatus(status != null ? status : "ACTIVE");
        return r;
    }
}
