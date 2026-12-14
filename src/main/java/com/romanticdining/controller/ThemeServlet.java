package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.ThemeDecorService;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;

/**
 * Customer Romantic Themes Controller (/themes) — Separated from Decor Services (/decor).
 * Supports browsing all dating themes, filtering by 7 romantic categories, viewing sample
 * galleries per theme, selecting theme color tones, and requesting a custom theme design.
 */
@WebServlet(name = "ThemeServlet", urlPatterns = {"/themes"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class ThemeServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(ThemeServlet.class);
    private final ThemeDecorService service = new ThemeDecorService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "themes");

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String themeCategory = ValidationUtil.trimOrNull(req.getParameter("themeCategory"));
        String sortBy = ValidationUtil.isBlank(req.getParameter("sortBy")) ? "price_asc" : req.getParameter("sortBy");

        try {
            req.setAttribute("themes", service.findThemes(keyword, themeCategory, sortBy));
            req.setAttribute("colorTones", service.getColorTones());
        } catch (SQLException ex) {
            LOGGER.error("Failed loading romantic themes", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách chủ đề hẹn hò.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("themeCategory", themeCategory);
        req.setAttribute("sortBy", sortBy);
        BookingDraft draft = getOrCreateDraft(req);
        com.romanticdining.util.StayWindow.exposeTo(req, draft);
        req.setAttribute("draft", draft);
        req.setAttribute("pageTitle", "Chủ đề hẹn hò | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/themes/catalog.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        BookingDraft draft = getOrCreateDraft(req);
        String action = req.getParameter("action");

        try {
            if ("selectTheme".equals(action)) {
                Integer themeId = ValidationUtil.parseIntOrNull(req.getParameter("themeId"));
                String themeColorTone = req.getParameter("themeColorTone");
                service.applyThemeToDraft(draft, themeId, themeColorTone);
                FlashMessageUtil.setSuccess(req, "Đã chọn chủ đề hẹn hò: " + draft.getThemeName() + ".");

            } else if ("requestCustomTheme".equals(action)) {
                String title = req.getParameter("customThemeTitle");
                String idea = req.getParameter("customThemeIdea");
                String preferredColor = req.getParameter("preferredColorTone");
                String customTableStyle = req.getParameter("customTableStyle");
                String customTextContent = req.getParameter("customTextContent");
                java.time.LocalTime setupDeadline = ValidationUtil.parseTimeOrNull(req.getParameter("setupDeadlineTime"));
                boolean keepSecret = "1".equals(req.getParameter("keepSecret")) || "on".equals(req.getParameter("keepSecret"));
                String uploadedUrl = null;
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("customThemePhoto");
                    uploadedUrl = FileUploadUtil.saveImage(part, getServletContext(), "decor");
                }
                service.applyCustomThemeRequestToDraft(draft, title, idea, preferredColor, uploadedUrl,
                        customTableStyle, customTextContent, setupDeadline, keepSecret);
                FlashMessageUtil.setSuccess(req, "Đã ghi nhận yêu cầu thiết kế chủ đề & trang trí riêng vào đơn đặt bàn!");

            } else if ("clearTheme".equals(action)) {
                service.clearThemeFromDraft(draft);
                FlashMessageUtil.setInfo(req, "Đã gỡ chủ đề hẹn hò khỏi đơn đặt bàn.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Error updating theme selection", ex);
            FlashMessageUtil.setError(req, "Không thể lưu lựa chọn chủ đề lúc này.");
        }

        String next = req.getParameter("nextStep");
        if ("decor".equals(next)) {
            resp.sendRedirect(req.getContextPath() + "/decor");
        } else if ("checkout".equals(next)) {
            resp.sendRedirect(req.getContextPath() + "/booking/create");
        } else {
            resp.sendRedirect(req.getContextPath() + "/themes");
        }
    }

    private BookingDraft getOrCreateDraft(HttpServletRequest req) {
        HttpSession session = req.getSession(true);
        BookingDraft draft = (BookingDraft) session.getAttribute(SessionKeys.BOOKING_DRAFT);
        if (draft == null) {
            draft = new BookingDraft();
            session.setAttribute(SessionKeys.BOOKING_DRAFT, draft);
        }
        return draft;
    }
}
