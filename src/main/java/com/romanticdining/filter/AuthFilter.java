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
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;

public class AuthFilter implements Filter {
    private static final SecureRandom SECURE_RANDOM = new SecureRandom();
    private static final Map<String, Set<String>> ADMIN_RBAC_RULES = new LinkedHashMap<>();

    static {
        ADMIN_RBAC_RULES.put("/admin/roles", RoleConstants.ADMIN_ONLY);
        ADMIN_RBAC_RULES.put("/admin/staff", RoleConstants.ADMIN_ONLY);
        ADMIN_RBAC_RULES.put("/admin/users", RoleConstants.ADMIN_ONLY);
        ADMIN_RBAC_RULES.put("/admin/customers", RoleConstants.BOOKING_OPERATIONS_ROLES);
        ADMIN_RBAC_RULES.put("/admin/audit-logs", RoleConstants.ADMIN_ONLY);
        ADMIN_RBAC_RULES.put("/admin/restaurants", RoleConstants.SPACE_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/areas", RoleConstants.SPACE_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/tables", RoleConstants.SPACE_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/slots", RoleConstants.SPACE_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/themes", RoleConstants.DECOR_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/decor", RoleConstants.DECOR_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/cakes", RoleConstants.CAKE_GIFT_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/gifts", RoleConstants.CAKE_GIFT_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/menu", RoleConstants.MENU_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/combos", RoleConstants.MENU_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/surprises", RoleConstants.DECOR_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/bookings", RoleConstants.BOOKING_OPERATIONS_ROLES);
        ADMIN_RBAC_RULES.put("/admin/coupons", RoleConstants.BOOKING_OPERATIONS_ROLES);
        ADMIN_RBAC_RULES.put("/admin/payments", RoleConstants.FINANCE_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/refunds", RoleConstants.FINANCE_MANAGE_ROLES);
        ADMIN_RBAC_RULES.put("/admin/events", RoleConstants.ALL_STAFF_ROLES);
        ADMIN_RBAC_RULES.put("/admin/reviews", RoleConstants.REVIEW_COMPLAINT_ROLES);
        ADMIN_RBAC_RULES.put("/admin/complaints", RoleConstants.REVIEW_COMPLAINT_ROLES);
        ADMIN_RBAC_RULES.put("/admin/analytics", RoleConstants.ANALYTICS_ROLES);
        ADMIN_RBAC_RULES.put("/admin/reports", RoleConstants.ANALYTICS_ROLES);
        ADMIN_RBAC_RULES.put("/admin", RoleConstants.ALL_STAFF_ROLES);
    }

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        String path = req.getRequestURI().substring(req.getContextPath().length());

        if (isStaticResource(path)) {
            chain.doFilter(request, response);
            return;
        }

        ensureCsrfToken(req);

        req.setAttribute("brandName", com.romanticdining.service.RestaurantSpaceService.getPrimaryRestaurantName());
        req.setAttribute("brandImageUrl", com.romanticdining.service.RestaurantSpaceService.getPrimaryRestaurantFeaturedImage());

        if (isPublicPath(path)) {
            chain.doFilter(request, response);
            return;
        }

        HttpSession session = req.getSession(false);
        User currentUser = (session != null) ? (User) session.getAttribute(SessionKeys.CURRENT_USER) : null;

        boolean restaurantActive = com.romanticdining.service.RestaurantSpaceService.isPrimaryRestaurantActive();
        req.setAttribute("restaurantInactive", !restaurantActive);
        if (!restaurantActive && (currentUser == null || !currentUser.isStaff()) && isCustomerFeaturePath(path)) {
            if (isAjaxOrApiRequest(req, path)) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_SERVICE_UNAVAILABLE,
                        "Nhà hàng hiện đang tạm ngừng hoạt động.");
            } else {
                FlashMessageUtil.setWarning(req, "Nhà hàng hiện đang tạm ngừng hoạt động. Các chức năng đặt bàn tạm khóa.");
                resp.sendRedirect(req.getContextPath() + "/home");
            }
            return;
        }

        if (path.equals("/admin") || path.startsWith("/admin/")) {
            if (currentUser == null || !currentUser.isActive()) {
                handleUnauthenticated(req, resp, path);
                return;
            }
            if (!currentUser.hasAnyRole(resolveAdminAllowedRoles(path))) {
                handleForbidden(req, resp, "Bạn không có quyền truy cập khu vực quản trị này.");
                return;
            }
            chain.doFilter(request, response);
            return;
        }

        if (path.equals("/staff") || path.startsWith("/staff/")) {
            if (currentUser == null || !currentUser.isActive()) {
                handleUnauthenticated(req, resp, path);
                return;
            }
            if (!currentUser.isStaff()) {
                handleForbidden(req, resp, "Khu vực này chỉ dành cho nhân sự nhà hàng.");
                return;
            }
            chain.doFilter(request, response);
            return;
        }

        if (requiresCustomerLogin(path)) {
            if (currentUser == null || !currentUser.isActive()) {
                handleUnauthenticated(req, resp, path);
                return;
            }
            if (isCustomerBookingCreationPath(path) && currentUser.isStaff() && !currentUser.isAdmin()) {
                if (isAjaxOrApiRequest(req, path)) {
                    handleForbidden(req, resp, "Tài khoản quản trị / nhân viên không sử dụng chức năng đặt bàn của khách hàng.");
                } else {
                    FlashMessageUtil.setWarning(req, "Tài khoản quản trị / nhân viên không sử dụng chức năng đặt bàn của khách hàng.");
                    resp.sendRedirect(req.getContextPath() + "/admin/dashboard");
                }
                return;
            }
            chain.doFilter(request, response);
            return;
        }

        chain.doFilter(request, response);
    }

    private boolean isStaticResource(String path) {
        return path.startsWith("/assets/") || path.startsWith("/uploads/") || path.startsWith("/media/")
                || path.startsWith("/proof/") || path.startsWith("/reviews/") || path.equals("/favicon.ico");
    }

    private boolean isPublicPath(String path) {
        return path.equals("/") || path.equals("/home") || path.equals("/access-denied")
                || path.equals("/api/health") || path.startsWith("/auth/")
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

    private boolean isCustomerBookingCreationPath(String path) {
        return path.startsWith("/booking/create") || path.startsWith("/booking/checkout")
                || path.startsWith("/api/booking/hold");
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

    private Set<String> resolveAdminAllowedRoles(String path) {
        for (Map.Entry<String, Set<String>> entry : ADMIN_RBAC_RULES.entrySet()) {
            String prefix = entry.getKey();
            if (path.equals(prefix) || path.startsWith(prefix + "/")) return entry.getValue();
        }
        return RoleConstants.ALL_STAFF_ROLES;
    }

    private boolean isAjaxOrApiRequest(HttpServletRequest req, String path) {
        String xhr = req.getHeader("X-Requested-With");
        String accept = req.getHeader("Accept");
        return "XMLHttpRequest".equalsIgnoreCase(xhr) || path.startsWith("/api/")
                || (accept != null && accept.contains("application/json"));
    }

    private void handleUnauthenticated(HttpServletRequest req, HttpServletResponse resp, String path) throws IOException {
        if (isAjaxOrApiRequest(req, path)) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Vui lòng đăng nhập để thực hiện chức năng này.");
            return;
        }
        String query = req.getQueryString();
        String target = path + (query != null ? "?" + query : "");
        FlashMessageUtil.setWarning(req, "Vui lòng đăng nhập để tiếp tục.");
        resp.sendRedirect(req.getContextPath() + "/auth/login?returnUrl=" + URLEncoder.encode(target, StandardCharsets.UTF_8));
    }

    private void handleForbidden(HttpServletRequest req, HttpServletResponse resp, String message)
            throws IOException, ServletException {
        String path = req.getRequestURI().substring(req.getContextPath().length());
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
