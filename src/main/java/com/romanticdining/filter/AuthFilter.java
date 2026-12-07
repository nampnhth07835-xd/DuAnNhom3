package com.romanticdining.filter;

import com.romanticdining.constant.RoleConstants;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.Set;

/**
 * Multi-portal AuthFilter:
 *   - Cong Quan ly (/admin/*, dang nhap tai /admin/login): chi ADMIN duoc phep truy cap (Staff bi chan 403).
 *   - Cong Nhan vien (/staff/*, dang nhap tai /staff/login): STAFF va ADMIN deu co the truy cap.
 *   - Cong Khach hang (cac URL con lai, dang nhap tai /auth/login): tach biet phien CUSTOMER de mo song song voi tab Admin.
 */
public class AuthFilter implements Filter {
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        String path = SessionKeys.extractRelativePath(req);

        if (isStaticResource(path)) {
            chain.doFilter(request, response);
            return;
        }

        ensureCsrfToken(req);

        req.setAttribute("brandName", com.romanticdining.service.RestaurantSpaceService.getPrimaryRestaurantName());
        req.setAttribute("brandImageUrl", com.romanticdining.service.RestaurantSpaceService.getPrimaryRestaurantFeaturedImage());

        User portalUser = SessionKeys.resolvePortalUser(req);
        req.setAttribute(SessionKeys.CURRENT_USER, portalUser);

        // Danh dau cong dang truy cap de JSP dung chung (sidebar, link, form action) render dung theo tung cong
        String portal = SessionKeys.resolvePortal(path);
        req.setAttribute("portal", portal);
        req.setAttribute("portalBase", "admin".equals(portal) ? "/admin" : ("staff".equals(portal) ? "/staff" : ""));

        if (isPublicPath(path)) {
            chain.doFilter(request, response);
            return;
        }

        boolean restaurantActive = com.romanticdining.service.RestaurantSpaceService.isPrimaryRestaurantActive();
        req.setAttribute("restaurantInactive", !restaurantActive);
        if (!restaurantActive && isCustomerFeaturePath(path) && SessionKeys.getStaffUser(req) == null) {
            if (isAjaxOrApiRequest(req, path)) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_SERVICE_UNAVAILABLE,
                        "Nhà hàng hiện đang tạm ngừng hoạt động.");
            } else {
                FlashMessageUtil.setWarning(req, "Nhà hàng hiện đang tạm ngừng hoạt động. Các chức năng đặt bàn tạm khóa.");
                resp.sendRedirect(req.getContextPath() + "/home");
            }
            return;
        }

        // 1. Cong Quan tri (/admin/*) — Chi danh cho ADMIN, Nhan vien (STAFF) khong duoc vao
        if (path.equals("/admin") || path.startsWith("/admin/")) {
            User adminUser = SessionKeys.getAdminUser(req);
            if (adminUser == null || !adminUser.isActive()) {
                User staffOnly = SessionKeys.getStaffUser(req);
                if (staffOnly != null && !staffOnly.isAdmin()) {
                    handleForbidden(req, resp, "Tài khoản Nhân viên không có quyền truy cập trang Quản trị (Admin).");
                    return;
                }
                handlePortalUnauthenticated(req, resp, path, "/admin/login");
                return;
            }
            if (!adminUser.isAdmin()) {
                handleForbidden(req, resp, "Chỉ Quản trị viên mới có quyền truy cập khu vực này.");
                return;
            }
            req.setAttribute(SessionKeys.CURRENT_USER, adminUser);
            chain.doFilter(request, response);
            return;
        }

        // 2. Cong Nhan vien (/staff/*) — STAFF va ADMIN deu vao duoc (Admin dang nhap o Admin Portal co the vao thang Staff Portal)
        if (path.equals("/staff") || path.startsWith("/staff/")) {
            User staffUser = SessionKeys.getStaffUser(req);
            if (staffUser == null || !staffUser.isActive()) {
                handlePortalUnauthenticated(req, resp, path, "/staff/login");
                return;
            }
            if (!staffUser.hasAnyRole(Set.of(RoleConstants.ADMIN, RoleConstants.STAFF))) {
                handleForbidden(req, resp, "Khu vực này chỉ dành cho Nhân viên và Quản lý nhà hàng.");
                return;
            }
            req.setAttribute(SessionKeys.CURRENT_USER, staffUser);
            chain.doFilter(request, response);
            return;
        }

        // 3a. Khach CHUA dang nhap chi duoc xem danh muc dich vu; bam "Chon" (POST) phai dang nhap truoc
        if ("POST".equalsIgnoreCase(req.getMethod()) && isServiceSelectionPath(path)
                && (portalUser == null || !portalUser.isActive())) {
            if (isAjaxOrApiRequest(req, path)) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Vui lòng đăng nhập để chọn dịch vụ.");
                return;
            }
            FlashMessageUtil.setWarning(req, "Vui lòng đăng nhập để chọn dịch vụ cho buổi hẹn.");
            resp.sendRedirect(req.getContextPath() + "/auth/login?returnUrl=" + URLEncoder.encode(path, StandardCharsets.UTF_8));
            return;
        }

        // 3. Cong Khach hang — Phien CUSTOMER tach biet hoan toan voi phien ADMIN / STAFF
        if (requiresCustomerLogin(path)) {
            if (portalUser == null || !portalUser.isActive()) {
                handlePortalUnauthenticated(req, resp, path, "/auth/login");
                return;
            }
            req.setAttribute(SessionKeys.CURRENT_USER, portalUser);
            chain.doFilter(request, response);
            return;
        }

        chain.doFilter(request, response);
    }

    private boolean isStaticResource(String path) {
        return path.startsWith("/assets/") || path.startsWith("/uploads/") || path.startsWith("/media/")
                || path.startsWith("/proof/") || path.equals("/favicon.ico");
        // Luu y: KHONG coi "/reviews/" la tai nguyen tinh -> /reviews/create phai qua kiem tra dang nhap
        // (anh danh gia nam o /uploads/reviews/... da duoc bo qua o tren).
    }

    private boolean isPublicPath(String path) {
        return path.equals("/") || path.equals("/home") || path.equals("/access-denied")
                || path.equals("/api/health") || path.startsWith("/auth/")
                || path.equals("/admin/login") || path.equals("/staff/login")
                || path.equals("/payments/qr-confirm") || path.equals("/api/payments/qr-status");
    }

    private boolean isCustomerFeaturePath(String path) {
        return path.startsWith("/restaurants") || path.startsWith("/themes")
                || path.startsWith("/decor") || path.startsWith("/cakes-gifts") || path.startsWith("/menu")
                || path.startsWith("/surprises") || path.startsWith("/booking")
                || path.startsWith("/favorites") || path.startsWith("/reviews")
                || path.startsWith("/complaints") || path.startsWith("/payments")
                || path.startsWith("/api/booking") || path.startsWith("/api/tables")
                || path.startsWith("/api/favorites");
    }

    /** Cac trang chon dich vu kem don (chu de, trang tri, banh & qua, thuc don, kich ban bat ngo). */
    private boolean isServiceSelectionPath(String path) {
        return path.equals("/themes") || path.equals("/decor") || path.equals("/cakes-gifts")
                || path.equals("/menu") || path.equals("/surprises");
    }

    private boolean requiresCustomerLogin(String path) {
        return path.equals("/account") || path.startsWith("/account/") || path.startsWith("/profile/")
                || path.startsWith("/favorites") || path.startsWith("/booking/create")
                || path.startsWith("/booking/checkout") || path.startsWith("/booking/my-bookings")
                || path.startsWith("/booking/detail") || path.startsWith("/booking/invoice")
                || path.startsWith("/booking/cancel")
                || path.startsWith("/booking/reschedule") || path.startsWith("/payments/")
                || path.startsWith("/reviews/create") || path.startsWith("/complaints/create")
                || path.startsWith("/api/booking/hold") || path.startsWith("/api/favorites");
    }

    private boolean isAjaxOrApiRequest(HttpServletRequest req, String path) {
        String xhr = req.getHeader("X-Requested-With");
        String accept = req.getHeader("Accept");
        return "XMLHttpRequest".equalsIgnoreCase(xhr) || path.startsWith("/api/")
                || (accept != null && accept.contains("application/json"));
    }

    private void handlePortalUnauthenticated(HttpServletRequest req, HttpServletResponse resp, String path, String loginPath)
            throws IOException {
        if (isAjaxOrApiRequest(req, path)) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Vui lòng đăng nhập để thực hiện chức năng này.");
            return;
        }
        String query = req.getQueryString();
        String target = path + (query != null ? "?" + query : "");
        FlashMessageUtil.setWarning(req, "Vui lòng đăng nhập để tiếp tục.");
        resp.sendRedirect(req.getContextPath() + loginPath + "?returnUrl=" + URLEncoder.encode(target, StandardCharsets.UTF_8));
    }

    private void handleForbidden(HttpServletRequest req, HttpServletResponse resp, String message)
            throws IOException, ServletException {
        String path = SessionKeys.extractRelativePath(req);
        if (isAjaxOrApiRequest(req, path)) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_FORBIDDEN, message);
            return;
        }
        req.setAttribute("errorMessage", message);
        resp.setStatus(HttpServletResponse.SC_FORBIDDEN);
        req.getRequestDispatcher("/WEB-INF/views/error/403.jsp").forward(req, resp);
    }

    private void ensureCsrfToken(HttpServletRequest req) {
        HttpSession session = req.getSession(true);
        if (session.getAttribute(SessionKeys.CSRF_TOKEN) == null) {
            byte[] bytes = new byte[24];
            SECURE_RANDOM.nextBytes(bytes);
            session.setAttribute(SessionKeys.CSRF_TOKEN, Base64.getUrlEncoder().withoutPadding().encodeToString(bytes));
        }
    }
}
