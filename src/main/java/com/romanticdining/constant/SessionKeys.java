package com.romanticdining.constant;

import com.romanticdining.entity.User;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

public final class SessionKeys {
    public static final String CURRENT_USER = "currentUser";
    public static final String ADMIN_USER = "adminUser";
    public static final String STAFF_USER = "staffUser";
    public static final String CUSTOMER_USER = "customerUser";
    public static final String USER_ROLES = "userRoles";
    public static final String RETURN_URL = "returnUrl";
    public static final String FLASH_SUCCESS = "flashSuccess";
    public static final String FLASH_ERROR = "flashError";
    public static final String FLASH_WARNING = "flashWarning";
    public static final String FLASH_INFO = "flashInfo";
    public static final String BOOKING_DRAFT = "bookingDraft";
    public static final String CSRF_TOKEN = "csrfToken";

    private SessionKeys() {}

    public static String extractRelativePath(HttpServletRequest req) {
        if (req == null) return "";
        String uri = req.getRequestURI();
        String ctx = req.getContextPath();
        if (uri == null) return "";
        return (ctx != null && !ctx.isEmpty() && uri.startsWith(ctx)) ? uri.substring(ctx.length()) : uri;
    }

    /** Xac dinh cong (admin / staff / customer) theo duong dan tuong doi. */
    public static String resolvePortal(String path) {
        if (path == null) return "customer";
        if (path.equals("/admin") || path.startsWith("/admin/")) return "admin";
        if (path.equals("/staff") || path.startsWith("/staff/")) return "staff";
        return "customer";
    }

    public static User getAdminUser(HttpServletRequest req) {
        HttpSession session = req != null ? req.getSession(false) : null;
        return session != null ? (User) session.getAttribute(ADMIN_USER) : null;
    }

    public static User getStaffUser(HttpServletRequest req) {
        HttpSession session = req != null ? req.getSession(false) : null;
        if (session == null) return null;
        User staff = (User) session.getAttribute(STAFF_USER);
        return staff != null ? staff : (User) session.getAttribute(ADMIN_USER);
    }

    public static User getCustomerUser(HttpServletRequest req) {
        HttpSession session = req != null ? req.getSession(false) : null;
        return session != null ? (User) session.getAttribute(CUSTOMER_USER) : null;
    }

    /**
     * Resolve exact portal user by request path so Admin tab, Staff tab, and Customer tab
     * operate independently in parallel within the same browser without colliding.
     */
    public static User resolvePortalUser(HttpServletRequest req) {
        if (req == null) return null;
        String path = extractRelativePath(req);
        if (path.equals("/admin") || path.startsWith("/admin/")) {
            return getAdminUser(req);
        }
        if (path.equals("/staff") || path.startsWith("/staff/")) {
            return getStaffUser(req);
        }
        if (path.startsWith("/booking/invoice")) {
            String portal = req.getParameter("portal");
            if ("admin".equalsIgnoreCase(portal) && getAdminUser(req) != null) return getAdminUser(req);
            if ("staff".equalsIgnoreCase(portal) && getStaffUser(req) != null) return getStaffUser(req);
            User cust = getCustomerUser(req);
            if (cust != null) return cust;
            return getStaffUser(req);
        }
        if (path.startsWith("/api/")) {
            String portal = req.getParameter("portal");
            if ("admin".equalsIgnoreCase(portal) && getAdminUser(req) != null) return getAdminUser(req);
            if ("staff".equalsIgnoreCase(portal) && getStaffUser(req) != null) return getStaffUser(req);
            User cust = getCustomerUser(req);
            if (cust != null) return cust;
            return getStaffUser(req);
        }
        return getCustomerUser(req);
    }

    public static void setAdminSession(HttpServletRequest req, User admin) {
        HttpSession session = req.getSession(true);
        try { req.changeSessionId(); } catch (IllegalStateException ignored) {}
        session.setAttribute(ADMIN_USER, admin);
        // Admin vao thang trang nhan vien duoc (getStaffUser tu dung ADMIN_USER khi chua co STAFF_USER).
        // Neu tab khac dang dang nhap mot nhan vien KHAC thi giu nguyen, khong ghi de phien nhan vien do.
        User staff = (User) session.getAttribute(STAFF_USER);
        if (staff == null || staff.isAdmin()) {
            session.setAttribute(STAFF_USER, admin);
        }
    }

    public static void setStaffSession(HttpServletRequest req, User staff) {
        HttpSession session = req.getSession(true);
        try { req.changeSessionId(); } catch (IllegalStateException ignored) {}
        // Phien Quan ly (tab khac) giu nguyen: tab admin va tab nhan vien chay doc lap tren cung trinh duyet.
        // Trang nhan vien chi hien link "Quay lai trang quan ly" khi nguoi dang dung tab nhan vien chinh la quan ly do.
        session.setAttribute(STAFF_USER, staff);
    }

    public static void setCustomerSession(HttpServletRequest req, User customer) {
        HttpSession session = req.getSession(true);
        try { req.changeSessionId(); } catch (IllegalStateException ignored) {}
        session.setAttribute(CUSTOMER_USER, customer);
    }

    public static void clearPortalSession(HttpServletRequest req, String portal) {
        HttpSession session = req.getSession(false);
        if (session == null) return;
        if ("admin".equalsIgnoreCase(portal)) {
            User admin = (User) session.getAttribute(ADMIN_USER);
            session.removeAttribute(ADMIN_USER);
            User staff = (User) session.getAttribute(STAFF_USER);
            if (admin != null && staff != null && admin.getUserId() == staff.getUserId()) {
                session.removeAttribute(STAFF_USER);
            }
        } else if ("staff".equalsIgnoreCase(portal)) {
            session.removeAttribute(STAFF_USER);
        } else if ("customer".equalsIgnoreCase(portal)) {
            session.removeAttribute(CUSTOMER_USER);
            session.removeAttribute(BOOKING_DRAFT);
        } else {
            session.removeAttribute(ADMIN_USER);
            session.removeAttribute(STAFF_USER);
            session.removeAttribute(CUSTOMER_USER);
            session.removeAttribute(CURRENT_USER);
            session.removeAttribute(BOOKING_DRAFT);
        }
    }
}
