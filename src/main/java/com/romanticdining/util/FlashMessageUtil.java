package com.romanticdining.util;

import com.romanticdining.constant.SessionKeys;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

public final class FlashMessageUtil {
    private FlashMessageUtil() {}

    public static void setSuccess(HttpServletRequest req, String message) {
        req.getSession(true).setAttribute(SessionKeys.FLASH_SUCCESS, message);
    }
    public static void setError(HttpServletRequest req, String message) {
        req.getSession(true).setAttribute(SessionKeys.FLASH_ERROR, message);
    }
    public static void setWarning(HttpServletRequest req, String message) {
        req.getSession(true).setAttribute(SessionKeys.FLASH_WARNING, message);
    }
    public static void setInfo(HttpServletRequest req, String message) {
        req.getSession(true).setAttribute(SessionKeys.FLASH_INFO, message);
    }

    public static void consumeToRequest(HttpServletRequest req) {
        HttpSession session = req.getSession(false);
        if (session == null) return;
        String[] keys = {SessionKeys.FLASH_SUCCESS, SessionKeys.FLASH_ERROR, SessionKeys.FLASH_WARNING, SessionKeys.FLASH_INFO};
        for (String key : keys) {
            Object val = session.getAttribute(key);
            if (val != null) {
                req.setAttribute(key, val);
                session.removeAttribute(key);
            }
        }
    }
}
