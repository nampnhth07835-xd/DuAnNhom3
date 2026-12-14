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
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;

/**
 * Dang nhap / dang xuat noi bo cho ca Quan ly va Nhan vien tai MOT trang duy nhat (/admin/login).
 * Nguoi dung chon "Quan ly" hoac "Nhan vien"; he thong kiem tra email la cua Quan tri vien hay Nhan vien:
 * tai khoan Nhan vien khong vao duoc trang Quan ly. Trang /staff/login cu chi con chuyen huong ve day.
 * Phien khach hang (CUSTOMER_USER) van doc lap, nen tab Quan ly va tab Khach chay song song duoc.
 */
@WebServlet(name = "PortalAuthServlet", urlPatterns = {"/admin/login", "/admin/logout", "/staff/login", "/staff/logout"})
public class PortalAuthServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(PortalAuthServlet.class);
    private static final String LOGIN_VIEW = "/WEB-INF/views/auth/admin-login.jsp";
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String path = req.getServletPath();
        switch (path) {
            case "/admin/login" -> {
                FlashMessageUtil.consumeToRequest(req);
                String returnUrl = req.getParameter("returnUrl");
                req.setAttribute("returnUrl", returnUrl);
                req.setAttribute("targetPortal", resolveTarget(req.getParameter("portal"), returnUrl));
                req.setAttribute("pageTitle", "Đăng nhập nhân sự | L'Amour");
                req.getRequestDispatcher(LOGIN_VIEW).forward(req, resp);
            }
            case "/staff/login" -> {
                // Giu link cu (bookmark, chuyen huong cua bo loc): dua ve trang dang nhap chung, chon san "Nhan vien"
                String returnUrl = req.getParameter("returnUrl");
                String target = req.getContextPath() + "/admin/login?portal=staff"
                        + (isSafeRelativeReturnUrl(returnUrl) ? "&returnUrl=" + URLEncoder.encode(returnUrl, StandardCharsets.UTF_8) : "");
                resp.sendRedirect(target);
            }
            // Dang xuat bat buoc qua POST (co CSRF token); GET chi chuyen ve trang dang nhap ma khong huy phien
            case "/admin/logout" -> resp.sendRedirect(req.getContextPath() + "/admin/login");
            case "/staff/logout" -> resp.sendRedirect(req.getContextPath() + "/admin/login?portal=staff");
            default -> resp.sendRedirect(req.getContextPath() + "/home");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        String path = req.getServletPath();
        if ("/admin/logout".equals(path)) {
            User admin = SessionKeys.getAdminUser(req);
            authService.logStaffLogout(admin);
            SessionKeys.clearPortalSession(req, "admin");
            FlashMessageUtil.setInfo(req, "Đã đăng xuất khỏi trang Quản lý.");
            resp.sendRedirect(req.getContextPath() + "/admin/login");
            return;
        }
        if ("/staff/logout".equals(path)) {
            User staff = SessionKeys.getStaffUser(req);
            authService.logStaffLogout(staff);
            SessionKeys.clearPortalSession(req, "staff");
            FlashMessageUtil.setInfo(req, "Đã đăng xuất khỏi trang Nhân viên.");
            resp.sendRedirect(req.getContextPath() + "/admin/login?portal=staff");
            return;
        }

        String email = req.getParameter("email");
        String password = req.getParameter("password");
        String returnUrl = req.getParameter("returnUrl");
        // Form cu gui toi /staff/login (khong co targetPortal) -> coi nhu chon "Nhan vien"
        String rawTarget = req.getParameter("targetPortal");
        if (rawTarget == null && "/staff/login".equals(path)) rawTarget = "staff";
        String target = resolveTarget(rawTarget, returnUrl);

        try {
            User authenticated = authService.login(email, password);
            if (!authenticated.isStaff()) {
                throw new BusinessException("Đây là tài khoản khách hàng. Khách hàng vui lòng đăng nhập ở trang khách hàng (nút \"Đăng nhập\" trên trang chủ).");
            }

            if ("admin".equals(target)) {
                if (!authenticated.isAdmin()) {
                    target = "staff";
                    throw new BusinessException("Tài khoản này là tài khoản Nhân viên nên không vào được trang Quản lý. Đã chọn sẵn \"Nhân viên\", bạn nhập lại mật khẩu để vào quầy làm việc.");
                }
                SessionKeys.setAdminSession(req, authenticated);
                authService.logStaffLogin(authenticated, "Quản lý");
                String okMsg = "Đăng nhập Quản lý thành công: " + authenticated.getFullName();
                if (isSafeRelativeReturnUrl(returnUrl) && (returnUrl.startsWith("/admin") || returnUrl.startsWith("/staff"))
                        && !returnUrl.startsWith("/admin/login")) {
                    FlashMessageUtil.setSuccessFor(req, returnUrl.startsWith("/staff") ? "staff" : "admin", okMsg);
                    resp.sendRedirect(req.getContextPath() + returnUrl);
                } else {
                    FlashMessageUtil.setSuccessFor(req, "admin", okMsg);
                    resp.sendRedirect(req.getContextPath() + "/admin/analytics");
                }
                return;
            }

            // Vao trang Nhan vien: Quan tri vien dung phien Quan ly (vao duoc ca 2 trang), Nhan vien dung phien Nhan vien
            String okMsg = "Đăng nhập trang Nhân viên thành công: " + authenticated.getFullName();
            if (authenticated.isAdmin()) {
                SessionKeys.setAdminSession(req, authenticated);
            } else {
                SessionKeys.setStaffSession(req, authenticated);
            }
            authService.logStaffLogin(authenticated, "Nhân viên");
            FlashMessageUtil.setSuccessFor(req, "staff", okMsg);
            if (isSafeRelativeReturnUrl(returnUrl) && returnUrl.startsWith("/staff") && !returnUrl.startsWith("/staff/login")) {
                resp.sendRedirect(req.getContextPath() + returnUrl);
            } else {
                resp.sendRedirect(req.getContextPath() + "/staff/checkin");
            }
        } catch (BusinessException ex) {
            renderLogin(req, resp, ex.getMessage(), email, returnUrl, target);
        } catch (SQLException ex) {
            LOGGER.error("Portal login error", ex);
            renderLogin(req, resp, "Lỗi kết nối cơ sở dữ liệu. Vui lòng thử lại.", email, returnUrl, target);
        }
    }

    private void renderLogin(HttpServletRequest req, HttpServletResponse resp, String error, String email,
                             String returnUrl, String target) throws ServletException, IOException {
        req.setAttribute("errorMessage", error);
        req.setAttribute("emailValue", email);
        req.setAttribute("returnUrl", returnUrl);
        req.setAttribute("targetPortal", target);
        req.setAttribute("pageTitle", "Đăng nhập nhân sự | L'Amour");
        req.getRequestDispatcher(LOGIN_VIEW).forward(req, resp);
    }

    /** "staff" khi nguoi dung chon Nhan vien (hoac dang quay lai mot trang /staff/...), con lai la "admin". */
    private String resolveTarget(String raw, String returnUrl) {
        if ("staff".equalsIgnoreCase(raw)) return "staff";
        if ("admin".equalsIgnoreCase(raw)) return "admin";
        return isSafeRelativeReturnUrl(returnUrl) && returnUrl.startsWith("/staff") ? "staff" : "admin";
    }

    private boolean isSafeRelativeReturnUrl(String returnUrl) {
        return returnUrl != null && returnUrl.startsWith("/") && !returnUrl.startsWith("//");
    }
}
