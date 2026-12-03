package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.MenuComboService;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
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
import java.util.Map;

/**
 * Unified Customer Favorites Controller:
 *   - GET  /favorites                  (Favorite Restaurants + Favorite Combos & Menu Items)
 *   - POST /api/favorites/restaurant   (AJAX toggle [user_favorite_restaurants])
 *   - POST /api/favorites/menu         (AJAX toggle [user_favorite_menu_items])
 */
@WebServlet(name = "FavoriteServlet", urlPatterns = {"/favorites", "/api/favorites/restaurant", "/api/favorites/menu"})
public class FavoriteServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(FavoriteServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final MenuComboService menuService = new MenuComboService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        try {
            req.setAttribute("favoriteRestaurants", spaceService.getFavoriteRestaurants(currentUser.getUserId()));
            req.setAttribute("favoriteMenus", menuService.getFavoriteMenuByUser(currentUser.getUserId()));
        } catch (SQLException ex) {
            LOGGER.error("Error loading favorites", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách yêu thích.");
        }
        req.setAttribute("pageTitle", "Nhà hàng & Thực đơn Yêu thích | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/account/favorites.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User currentUser = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String servletPath = req.getServletPath();

        // [VŨ - R224] Xử lý bấm nút trái tim lưu/bỏ lưu Món ăn hoặc Combo yêu thích (bảng user_favorite_menu_items)
        if ("/api/favorites/menu".equals(servletPath) || "menu".equals(req.getParameter("target"))) {
            Integer comboId = ValidationUtil.parseIntOrNull(req.getParameter("comboId"));
            Integer itemId = ValidationUtil.parseIntOrNull(req.getParameter("itemId"));
            try {
                boolean fav = menuService.toggleFavoriteMenu(currentUser.getUserId(), comboId, itemId);
                String msg = fav ? "Đã lưu vào Combo/Món ăn yêu thích." : "Đã bỏ khỏi mục yêu thích.";
                if ("/api/favorites/menu".equals(servletPath)) {
                    JsonResponseUtil.sendSuccess(resp, msg, Map.of("favorited", fav));
                } else {
                    FlashMessageUtil.setSuccess(req, msg);
                    resp.sendRedirect(req.getContextPath() + "/favorites");
                }
            } catch (BusinessException ex) {
                if ("/api/favorites/menu".equals(servletPath)) {
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST, ex.getMessage());
                } else {
                    FlashMessageUtil.setError(req, ex.getMessage());
                    resp.sendRedirect(req.getContextPath() + "/favorites");
                }
            } catch (SQLException ex) {
                LOGGER.error("Error toggling favorite menu", ex);
                if ("/api/favorites/menu".equals(servletPath)) {
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể cập nhật yêu thích.");
                } else {
                    FlashMessageUtil.setError(req, "Lỗi cập nhật mục yêu thích.");
                    resp.sendRedirect(req.getContextPath() + "/favorites");
                }
            }
            return;
        }

        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        if (restaurantId == null) {
            if ("/api/favorites/restaurant".equals(servletPath)) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST, "Thiếu mã nhà hàng.");
            } else {
                resp.sendRedirect(req.getContextPath() + "/favorites");
            }
            return;
        }

        try {
            boolean favorited = spaceService.toggleFavoriteRestaurant(currentUser.getUserId(), restaurantId);
            String msg = favorited ? "Đã thêm nhà hàng vào danh sách yêu thích." : "Đã bỏ khỏi danh sách yêu thích.";
            if ("/api/favorites/restaurant".equals(servletPath)) {
                JsonResponseUtil.sendSuccess(resp, msg, Map.of("restaurantId", restaurantId, "favorited", favorited));
            } else {
                FlashMessageUtil.setSuccess(req, msg);
                resp.sendRedirect(req.getContextPath() + "/favorites");
            }
        } catch (SQLException ex) {
            LOGGER.error("Error toggling favorite restaurant", ex);
            if ("/api/favorites/restaurant".equals(servletPath)) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể cập nhật yêu thích.");
            } else {
                FlashMessageUtil.setError(req, "Không thể cập nhật danh sách yêu thích.");
                resp.sendRedirect(req.getContextPath() + "/favorites");
            }
        }
    }
}
