package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;

/**
 * Main Landing Page Controller — loads live featured restaurants directly from SQL Server.
 */
@WebServlet(name = "HomeServlet", urlPatterns = {"/home", ""})
public class HomeServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(HomeServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "home");
        req.setAttribute("pageTitle", "L'Amour Dining — Đặt bàn Nhà hàng Hẹn hò & Kỷ niệm Cặp đôi");

        HttpSession session = req.getSession(false);
        User user = (session != null) ? (User) session.getAttribute(SessionKeys.CURRENT_USER) : null;
        Integer userId = (user != null) ? user.getUserId() : null;
        try {
            int primaryId = AppConfig.getPrimaryRestaurantId();
            Restaurant primary = spaceService.getRestaurantById(primaryId, userId);
            req.setAttribute("primaryRestaurant", primary);
            req.setAttribute("featuredRestaurants", java.util.List.of(primary));
            req.setAttribute("dbConnected", true);
        } catch (SQLException | BusinessException ex) {
            req.setAttribute("dbConnected", false);
            LOGGER.warn("Could not load primary restaurant for home page: {}", ex.getMessage());
        }

        req.getRequestDispatcher("/WEB-INF/views/home.jsp").forward(req, resp);
    }
}
