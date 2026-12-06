package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;

/**
 * Dedicated Login & Logout for Admin (/admin/login, /admin/logout)
 * and Staff (/staff/login, /staff/logout) portals.
 * Keeps CUSTOMER_USER session completely independent so Admin + Customer tabs run in parallel.
 */
@WebServlet(name = "PortalAuthServlet", urlPatterns = {"/admin/login", "/admin/logout", "/staff/login", "/staff/logout"})
public class PortalAuthServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(PortalAuthServlet.class);
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        String path = req.getServletPath();
        switch (path) {
            case "/admin/login" -> {
                req.setAttribute("returnUrl", req.getParameter("returnUrl"));
                req.setAttribute("pageTitle", "Đăng nhập quản lý | L'Amour Ops");
                req.getRequestDispatcher("/WEB-INF/views/auth/admin-login.jsp").forward(req, resp);
            }
            case "/staff/login" -> {
                req.setAttribute("returnUrl", req.getParameter("returnUrl"));
                req.setAttribute("pageTitle", "Đăng nhập nhân viên | L'Amour Staff");
                req.getRequestDispatcher("/WEB-INF/views/auth/staff-login.jsp").forward(req, resp);
            }
            case "/admin/logout" -> {
                User admin = SessionKeys.getAdminUser(req);
                authService.logStaffLogout(admin);
                SessionKeys.clearPortalSession(req, "admin");
                FlashMessageUtil.setInfo(req, "Đã đăng xuất khỏi Cổng Quản lý.");
                resp.sendRedirect(req.getContextPath() + "/admin/login");
            }
            case "/staff/logout" -> {
                User staff = SessionKeys.getStaffUser(req);
                authService.logStaffLogout(staff);
                SessionKeys.clearPortalSession(req, "staff");
                FlashMessageUtil.setInfo(req, "Đã đăng xuất khỏi Cổng Nhân viên.");
                resp.sendRedirect(req.getContextPath() + "/staff/login");
            }
            default -> resp.sendRedirect(req.getContextPath() + "/home");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String path = req.getServletPath();
        if ("/admin/logout".equals(path) || "/staff/logout".equals(path)) {
            doGet(req, resp);
            return;
        }

        boolean isAdminPortal = "/admin/login".equals(path);
        String email = req.getParameter("email");
        String password = req.getParameter("password");
        String returnUrl = req.getParameter("returnUrl");
        String targetPortal = req.getParameter("targetPortal");

        try {
            User authenticated = authService.login(email, password);
            if (isAdminPortal) {
                if (!authenticated.isAdmin()) {
                    throw new BusinessException("Tài khoản này không có quyền Quản trị viên (Admin). Nhân viên vui lòng đăng nhập tại Cổng Nhân viên.");
                }
                SessionKeys.setAdminSession(req, authenticated);
                String okMsg = "Đăng nhập Quản trị thành công: " + authenticated.getFullName();
                if ("staff".equalsIgnoreCase(targetPortal)) {
                    FlashMessageUtil.setSuccessFor(req, "staff", okMsg);
                    resp.sendRedirect(req.getContextPath() + "/staff/checkin");
                } else if (isSafeRelativeReturnUrl(returnUrl) && (returnUrl.startsWith("/admin") || returnUrl.startsWith("/staff"))) {
                    FlashMessageUtil.setSuccessFor(req, returnUrl.startsWith("/staff") ? "staff" : "admin", okMsg);
                    resp.sendRedirect(req.getContextPath() + returnUrl);
                } else {
                    FlashMessageUtil.setSuccessFor(req, "admin", okMsg);
                    resp.sendRedirect(req.getContextPath() + "/admin/analytics");
                }
            } else {
                if (!authenticated.isStaff()) {
                    throw new BusinessException("Tài khoản khách hàng không có quyền đăng nhập Cổng Nhân viên.");
                }
                SessionKeys.setStaffSession(req, authenticated);
                FlashMessageUtil.setSuccess(req, "Đăng nhập Cổng Nhân viên thành công: " + authenticated.getFullName());
                if (isSafeRelativeReturnUrl(returnUrl) && returnUrl.startsWith("/staff")) {
                    resp.sendRedirect(req.getContextPath() + returnUrl);
                } else {
                    resp.sendRedirect(req.getContextPath() + "/staff/checkin");
                }
            }
        } catch (BusinessException ex) {
            req.setAttribute("errorMessage", ex.getMessage());
            req.setAttribute("emailValue", email);
            req.setAttribute("returnUrl", returnUrl);
            req.setAttribute("targetPortal", targetPortal);
            String view = isAdminPortal ? "/WEB-INF/views/auth/admin-login.jsp" : "/WEB-INF/views/auth/staff-login.jsp";
            req.getRequestDispatcher(view).forward(req, resp);
        } catch (SQLException ex) {
            LOGGER.error("Portal login error", ex);
            req.setAttribute("errorMessage", "Lỗi kết nối cơ sở dữ liệu. Vui lòng thử lại.");
            req.setAttribute("emailValue", email);
            String view = isAdminPortal ? "/WEB-INF/views/auth/admin-login.jsp" : "/WEB-INF/views/auth/staff-login.jsp";
            req.getRequestDispatcher(view).forward(req, resp);
        }
    }

    private boolean isSafeRelativeReturnUrl(String returnUrl) {
        return returnUrl != null && returnUrl.startsWith("/") && !returnUrl.startsWith("//");
    }
}
