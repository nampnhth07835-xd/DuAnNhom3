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
import java.net.URI;
import java.net.URLDecoder;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.Base64;
import java.util.Set;

/**
 * Multi-portal AuthFilter:
 *   - Cong Quan ly (/admin/*, dang nhap tai /admin/login): chi ADMIN duoc phep truy cap (Staff bi chan 403).
 * - Cong Nhan vien (/staff/*, dang nhap chung tai /admin/login, chon "Nhan vien"): STAFF va ADMIN deu co the truy cap.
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

        if (isStateChangingMethod(req.getMethod()) && !passesCsrfCheck(req, path)) {
            handleForbidden(req, resp, "Phiên làm việc hoặc mã bảo mật không hợp lệ. Vui lòng tải lại trang và thử lại.");
            return;
        }

        // Tai khoan vua bi khoa / vua doi mat khau o noi khac -> dang xuat ngay cong tuong ung (kiem tra DB, cache 5 giay)
        String kickedMessage = enforceActiveAccounts(req, SessionKeys.resolvePortal(path));
        if (kickedMessage != null) {
            String portalNow = SessionKeys.resolvePortal(path);
            String loginPath = "admin".equals(portalNow) ? "/admin/login" : ("staff".equals(portalNow) ? "/admin/login?portal=staff" : "/auth/login");
            if (isAjaxOrApiRequest(req, path)) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, kickedMessage);
            } else {
                FlashMessageUtil.setWarning(req, kickedMessage);
                String back = "GET".equalsIgnoreCase(req.getMethod()) ? path + (req.getQueryString() != null ? "?" + req.getQueryString() : "") : null;
                resp.sendRedirect(req.getContextPath() + loginPath + (back == null ? ""
                        : (loginPath.contains("?") ? "&" : "?") + "returnUrl=" + URLEncoder.encode(back, StandardCharsets.UTF_8)));
            }
            return;
        }

        req.setAttribute("brandName", com.romanticdining.service.RestaurantSpaceService.getPrimaryRestaurantName());
        req.setAttribute("openingHours", com.romanticdining.service.RestaurantSpaceService.getOpeningHoursText());
        int[] guestRange = com.romanticdining.service.RestaurantSpaceService.getGuestRange();
        req.setAttribute("guestMin", guestRange[0]);
        req.setAttribute("guestMax", guestRange[1]);
        String brandImage = com.romanticdining.service.RestaurantSpaceService.getPrimaryRestaurantFeaturedImage();
        req.setAttribute("brandImageUrl", brandImage);
        // Anh chinh co the la video (.mp4...) -> khong dung lam anh dang nhap
        String brandStill = brandImage != null && brandImage.toLowerCase().matches(".*\\.(mp4|webm|mov|m4v|ogg)(\\?.*)?$") ? null : brandImage;
        // Anh trang dang nhap (doi o Cau hinh nha hang): banner trong the + anh nen; chua dat -> dung anh dai dien nha hang
        String loginBanner = com.romanticdining.dao.SystemParameterDAO.get("login_banner_url");
        String loginBg = com.romanticdining.dao.SystemParameterDAO.get("login_background_url");
        req.setAttribute("loginBannerUrl", loginBanner != null ? loginBanner : brandStill);
        req.setAttribute("loginBackgroundUrl", loginBg != null ? loginBg : (loginBanner != null ? loginBanner : brandStill));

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
                // Chua dang nhap cong Quan ly (ke ca khi tab khac dang dang nhap Nhan vien) -> ve trang dang nhap Quan ly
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

        // 1b. Actuator (env, threads, metrics...) lo thong tin he thong -> chi ADMIN (rieng /actuator/health cong khai)
        if (path.equals("/actuator") || path.startsWith("/actuator/")) {
            User adminUser = SessionKeys.getAdminUser(req);
            if (adminUser == null || !adminUser.isActive() || !adminUser.isAdmin()) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_UNAUTHORIZED, "Chỉ Quản trị viên mới xem được thông tin hệ thống.");
                return;
            }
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

    /**
     * Kiem tra 3 phien (Quan ly / Nhan vien / Khach) trong session: tai khoan khong con ACTIVE hoac mat khau trong DB
     * khac voi luc dang nhap -> xoa phien cua cong do. Tra ve thong bao neu phien cua CONG DANG TRUY CAP bi xoa
     * (de chuyen ve trang dang nhap); phien cong khac bi xoa thi chi ghi thong bao, khong chan request hien tai.
     */
    private String enforceActiveAccounts(HttpServletRequest req, String currentPortal) {
        jakarta.servlet.http.HttpSession session = req.getSession(false);
        if (session == null) return null;
        String result = null;
        String[][] slots = {
                {SessionKeys.ADMIN_USER, "admin"}, {SessionKeys.STAFF_USER, "staff"}, {SessionKeys.CUSTOMER_USER, "customer"}
        };
        for (String[] slot : slots) {
            Object o = session.getAttribute(slot[0]);
            if (!(o instanceof User u) || u.getUserId() <= 0) continue;
            AccountStatusGuard.Entry e = AccountStatusGuard.current(u.getUserId());
            if (e == null) continue; // DB loi: khong dang xuat nham
            String message = null;
            if (!e.exists() || !"ACTIVE".equalsIgnoreCase(e.status())) {
                message = "LOCKED".equalsIgnoreCase(e.status())
                        ? "Tài khoản của bạn đã bị khóa. Vui lòng liên hệ quản trị viên."
                        : "Tài khoản không còn hoạt động, phiên đăng nhập đã kết thúc.";
            } else if (u.getPasswordHash() != null && e.passwordHash() != null && !u.getPasswordHash().equals(e.passwordHash())) {
                message = "Mật khẩu tài khoản vừa được thay đổi. Vui lòng đăng nhập lại.";
            }
            if (message == null) continue;
            SessionKeys.clearPortalSession(req, slot[1]);
            boolean hitsCurrent = slot[1].equals(currentPortal)
                    || ("staff".equals(currentPortal) && "admin".equals(slot[1]) && session.getAttribute(SessionKeys.STAFF_USER) == null);
            if (hitsCurrent) result = message;
            else FlashMessageUtil.setWarning(req, message);
        }
        return result;
    }

    private boolean isStaticResource(String path) {
        return path.startsWith("/assets/") || path.startsWith("/uploads/") || path.startsWith("/media/")
                || path.startsWith("/proof/") || path.equals("/favicon.ico");
        // Luu y: KHONG coi "/reviews/" la tai nguyen tinh -> /reviews/create phai qua kiem tra dang nhap
        // (anh danh gia nam o /uploads/reviews/... da duoc bo qua o tren).
    }

    private boolean isPublicPath(String path) {
        return path.equals("/") || path.equals("/home") || path.equals("/access-denied")
                || path.equals("/api/health") || path.equals("/actuator/health")
                || path.startsWith("/auth/")
                || path.equals("/admin/login") || path.equals("/staff/login")
                || path.equals("/payments/qr-confirm") || path.equals("/api/payments/qr-status")
                // QR tai ban: khach quet ma tren ban, khong can dang nhap (ma chi hop le khi don dang ARRIVED)
                || path.equals("/table-qr") || path.equals("/table-qr/status")
                // Phieu cho ban: khach quet QR tren phieu de goi mon truoc (ma rieng tung phieu)
                || path.equals("/wait-order")
                // Danh gia khong can tai khoan cho khach an tai quan (quet QR tren hoa don, xac minh bang SDT)
                || path.equals("/review") || path.startsWith("/review/")
                // Tra cuu don cong khai (thong tin ca nhan da che) + widget chat cua khach vang lai
                || path.equals("/booking/lookup") || path.startsWith("/api/chat/");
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
                || path.startsWith("/api/booking/hold") || path.startsWith("/api/favorites")
                // Module son: dat banh / hoa & qua cho don da dat, danh gia sau bua toi (bat buoc dang nhap)
                || path.startsWith("/booking_cake_order") || path.startsWith("/booking_gift_orders")
                || path.startsWith("/booking_reviews_client");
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

    private static boolean isStateChangingMethod(String method) {
        if (method == null) return false;
        return "POST".equalsIgnoreCase(method) || "PUT".equalsIgnoreCase(method)
                || "DELETE".equalsIgnoreCase(method) || "PATCH".equalsIgnoreCase(method);
    }

    private static boolean isPreAuthForm(String path) {
        return "/auth/login".equals(path) || "/auth/register".equals(path) || "/auth/forgot-password".equals(path)
                || "/admin/login".equals(path) || "/staff/login".equals(path);
    }

    private boolean passesCsrfCheck(HttpServletRequest req, String path) {
        HttpSession session = req.getSession(false);
        String expected = session != null ? (String) session.getAttribute(SessionKeys.CSRF_TOKEN) : null;
        String provided = extractCsrfToken(req);
        if (expected != null && provided != null
                && MessageDigest.isEqual(expected.getBytes(StandardCharsets.UTF_8), provided.getBytes(StandardCharsets.UTF_8))) {
            return true;
        }
        // Form dang nhap / dang ky cong khai: neu phien cu het han (hoac chua co cookie), cho phep neu dung cung nguon (Origin/Referer)
        if (isPreAuthForm(path) && isSameOriginHeader(req)) {
            return true;
        }
        // Cac route can dang nhap nhung het phien -> de bo loc auth phia duoi chuyen ve trang dang nhap thay vi bao 403
        User portalUser = SessionKeys.resolvePortalUser(req);
        if ((portalUser == null || !portalUser.isActive())
                && (path.equals("/admin") || path.startsWith("/admin/")
                    || path.equals("/staff") || path.startsWith("/staff/")
                    || requiresCustomerLogin(path))) {
            return true;
        }
        return false;
    }

    private static String extractCsrfToken(HttpServletRequest req) {
        String header = req.getHeader("X-CSRF-Token");
        if (header != null && !header.isBlank()) return header.trim();
        String ct = req.getContentType();
        if (ct != null && ct.toLowerCase().startsWith("multipart/form-data")) {
            return queryParam(req.getQueryString(), "_csrf");
        }
        String param = req.getParameter("_csrf");
        if (param != null && !param.isBlank()) return param.trim();
        return queryParam(req.getQueryString(), "_csrf");
    }

    private static String queryParam(String qs, String name) {
        if (qs == null || qs.isEmpty()) return null;
        for (String pair : qs.split("&")) {
            int eq = pair.indexOf('=');
            if (eq > 0 && name.equals(pair.substring(0, eq))) {
                return URLDecoder.decode(pair.substring(eq + 1), StandardCharsets.UTF_8);
            }
        }
        return null;
    }

    private static boolean isSameOriginHeader(HttpServletRequest req) {
        String origin = req.getHeader("Origin");
        String ref = req.getHeader("Referer");
        String candidate = (origin != null && !origin.isBlank() && !"null".equalsIgnoreCase(origin)) ? origin : ref;
        if (candidate == null || candidate.isBlank()) return false;
        try {
            URI u = URI.create(candidate);
            return u.getHost() != null && u.getHost().equalsIgnoreCase(req.getServerName());
        } catch (Exception ex) {
            return false;
        }
    }
}
