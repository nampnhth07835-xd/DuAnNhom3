package com.romanticdining.controller;

import com.romanticdining.service.AdminUserService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;

/**
 * Operational Dashboard landing page for Admin & Staff roles (/admin, /admin/dashboard).
 */
@WebServlet(name = "AdminDashboardServlet", urlPatterns = {"/admin", "/admin/dashboard"})
public class AdminDashboardServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminDashboardServlet.class);
    private final AdminUserService adminUserService = new AdminUserService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        try {
            req.setAttribute("metrics", adminUserService.getDashboardMetrics());
            req.setAttribute("recentLogs", adminUserService.getRecentAuditLogs(10));
        } catch (SQLException ex) {
            LOGGER.error("Failed loading admin dashboard KPIs", ex);
            FlashMessageUtil.setError(req, "Không thể tải số liệu tổng quan từ SQL Server.");
        }

        forwardAdminView(req, resp, "/WEB-INF/views/admin/dashboard.jsp", "dashboard",
                "Bảng điều khiển | L'Amour Ops",
                "Bảng điều khiển Vận hành",
                "Tổng quan khách hàng, nhân sự, đặt bàn và nhật ký hoạt động theo thời gian thực");
    }
}
