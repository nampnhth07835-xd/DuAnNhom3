package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.User;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;

import java.io.IOException;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;

/**
 * Lop cha cho tat ca Servlet trong he thong.
 * Dong goi cac thao tac dung chung: lay user dang nhap, doc tham so, upload anh, forward JSP va redirect flash message.
 */
public abstract class BaseServlet extends HttpServlet {

    protected User getCurrentUser(HttpServletRequest req) {
        HttpSession session = req.getSession(false);
        if (session == null) {
            return null;
        }
        return (User) session.getAttribute(SessionKeys.CURRENT_USER);
    }

    protected int getCurrentUserId(HttpServletRequest req) {
        User user = getCurrentUser(req);
        return user != null ? user.getUserId() : 0;
    }

    protected void prepareFlash(HttpServletRequest req) {
        FlashMessageUtil.consumeToRequest(req);
    }

    protected void forwardView(HttpServletRequest req, HttpServletResponse resp, String viewPath)
            throws ServletException, IOException {
        req.getRequestDispatcher(viewPath).forward(req, resp);
    }

    protected void forwardView(HttpServletRequest req, HttpServletResponse resp, String viewPath, String pageTitle)
            throws ServletException, IOException {
        if (pageTitle != null) {
            req.setAttribute("pageTitle", pageTitle);
        }
        forwardView(req, resp, viewPath);
    }

    protected void redirectTo(HttpServletRequest req, HttpServletResponse resp, String relativePath)
            throws IOException {
        resp.sendRedirect(req.getContextPath() + relativePath);
    }

    protected void redirectSuccess(HttpServletRequest req, HttpServletResponse resp, String relativePath, String message)
            throws IOException {
        FlashMessageUtil.setSuccess(req, message);
        redirectTo(req, resp, relativePath);
    }

    protected void redirectError(HttpServletRequest req, HttpServletResponse resp, String relativePath, String message)
            throws IOException {
        FlashMessageUtil.setError(req, message);
        redirectTo(req, resp, relativePath);
    }

    protected String getStr(HttpServletRequest req, String name) {
        return ValidationUtil.trimOrNull(req.getParameter(name));
    }

    protected int getInt(HttpServletRequest req, String name, int defaultVal) {
        return ValidationUtil.parseIntOrDefault(req.getParameter(name), defaultVal);
    }

    protected Integer getIntOrNull(HttpServletRequest req, String name) {
        return ValidationUtil.parseIntOrNull(req.getParameter(name));
    }

    protected BigDecimal getDecimal(HttpServletRequest req, String name) {
        return ValidationUtil.parseBigDecimalOrNull(req.getParameter(name));
    }

    protected LocalDate getDate(HttpServletRequest req, String name) {
        return ValidationUtil.parseDateOrNull(req.getParameter(name));
    }

    protected LocalTime getTime(HttpServletRequest req, String name) {
        return ValidationUtil.parseTimeOrNull(req.getParameter(name));
    }

    protected boolean isChecked(HttpServletRequest req, String name) {
        String val = req.getParameter(name);
        return "1".equals(val) || "true".equalsIgnoreCase(val) || "on".equalsIgnoreCase(val);
    }

    /**
     * Tai anh tu form multipart; neu khong chon file thi lay URL du phong tu o nhap lieu.
     */
    protected String uploadImage(HttpServletRequest req, String partName, String folder, String fallbackUrlParam)
            throws IOException, ServletException {
        if (isMultipart(req)) {
            Part part = req.getPart(partName);
            if (part != null && part.getSize() > 0) {
                String uploaded = FileUploadUtil.saveImage(part, getServletContext(), folder);
                if (uploaded != null) {
                    return uploaded;
                }
            }
        }
        return fallbackUrlParam != null ? getStr(req, fallbackUrlParam) : null;
    }

    /**
     * Tai anh hoac video tu form multipart; neu khong chon file thi lay URL du phong.
     */
    protected String uploadMedia(HttpServletRequest req, String partName, String folder, String fallbackUrlParam)
            throws IOException, ServletException {
        if (isMultipart(req)) {
            Part part = req.getPart(partName);
            if (part != null && part.getSize() > 0) {
                String uploaded = FileUploadUtil.saveMedia(part, getServletContext(), folder);
                if (uploaded != null) {
                    return uploaded;
                }
            }
        }
        return fallbackUrlParam != null ? getStr(req, fallbackUrlParam) : null;
    }

    private boolean isMultipart(HttpServletRequest req) {
        String ct = req.getContentType();
        return ct != null && ct.toLowerCase().startsWith("multipart/");
    }
}
