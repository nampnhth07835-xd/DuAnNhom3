package com.romanticdining.util;

import com.romanticdining.constant.SessionKeys;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

/**
 * Thong bao flash tach rieng theo tung cong (admin / staff / customer).
 * Cac tab Admin, Nhan vien va Khach hang dung chung 1 phien trinh duyet, nen neu dung chung khoa
 * thi thong bao cua tab nay se bi hien (va bi "an mat") o tab kia khi mo song song.
 */
public final class FlashMessageUtil {
    private FlashMessageUtil() {}

    private static final String[] KEYS = {
            SessionKeys.FLASH_SUCCESS, SessionKeys.FLASH_ERROR, SessionKeys.FLASH_WARNING, SessionKeys.FLASH_INFO
    };

    public static void setSuccess(HttpServletRequest req, String message) {
        put(req, SessionKeys.FLASH_SUCCESS, message);
    }
    public static void setError(HttpServletRequest req, String message) {
        put(req, SessionKeys.FLASH_ERROR, message);
    }
    public static void setWarning(HttpServletRequest req, String message) {
        put(req, SessionKeys.FLASH_WARNING, message);
    }
    public static void setInfo(HttpServletRequest req, String message) {
        put(req, SessionKeys.FLASH_INFO, message);
    }

    /** Dat thong bao cho mot cong cu the (vd. Admin dang nhap roi chuyen thang sang trang Nhan vien). */
    public static void setSuccessFor(HttpServletRequest req, String portal, String message) {
        req.getSession(true).setAttribute(SessionKeys.FLASH_SUCCESS + ":" + portal, message);
    }

    public static void consumeToRequest(HttpServletRequest req) {
        HttpSession session = req.getSession(false);
        if (session == null) return;
        String portal = portalOf(req);
        for (String key : KEYS) {
            String scoped = key + ":" + portal;
            Object val = session.getAttribute(scoped);
            if (val != null) {
                req.setAttribute(key, val);
                session.removeAttribute(scoped);
            }
        }
    }

    private static void put(HttpServletRequest req, String key, String message) {
        req.getSession(true).setAttribute(key + ":" + portalOf(req), message);
    }

    /** Cong cua request: theo duong dan, rieng /auth/logout, /booking/invoice, /api/... theo tham so ?portal=. */
    private static String portalOf(HttpServletRequest req) {
        String portal = SessionKeys.resolvePortal(SessionKeys.extractRelativePath(req));
        if ("customer".equals(portal)) {
            String param = req.getParameter("portal");
            if ("admin".equalsIgnoreCase(param)) return "admin";
            if ("staff".equalsIgnoreCase(param)) return "staff";
        }
        return portal;
    }
}
