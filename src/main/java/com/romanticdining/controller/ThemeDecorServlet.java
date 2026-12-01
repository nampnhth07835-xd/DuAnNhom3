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
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalTime;
import java.util.Enumeration;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Customer Romantic Themes & Personalized Decor Configurator (/themes).
 * Saves customer selection directly into Session BookingDraft for Master Booking Checkout.
 */
@WebServlet(name = "ThemeDecorServlet", urlPatterns = {"/themes"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class ThemeDecorServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(ThemeDecorServlet.class);
    private final ThemeDecorService service = new ThemeDecorService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "themes");

        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        String category = ValidationUtil.trimOrNull(req.getParameter("category"));
        BigDecimal minPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("minPrice"));
        BigDecimal maxPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("maxPrice"));
        String sortBy = ValidationUtil.isBlank(req.getParameter("sortBy")) ? "price_asc" : req.getParameter("sortBy");

        try {
            req.setAttribute("themes", service.findThemes(keyword, sortBy));
            req.setAttribute("colorTones", service.getColorTones());
            req.setAttribute("decorServices", service.findDecorServices(category, minPrice, maxPrice, sortBy));
        } catch (SQLException ex) {
            LOGGER.error("Failed loading themes and decor services", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh mục chủ đề và dịch vụ trang trí.");
        }

        req.setAttribute("keyword", keyword);
        req.setAttribute("categoryFilter", category);
        req.setAttribute("minPrice", minPrice);
        req.setAttribute("maxPrice", maxPrice);
        req.setAttribute("sortBy", sortBy);
        req.setAttribute("draft", getOrCreateDraft(req));
        req.setAttribute("pageTitle", "Chủ đề Hẹn hò & Dịch vụ Trang trí | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/themes/catalog.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        BookingDraft draft = getOrCreateDraft(req);
        String action = req.getParameter("action");

        try {
            if ("clearDecor".equals(action)) {
                service.clearDecorFromDraft(draft);
                FlashMessageUtil.setInfo(req, "Đã gỡ lựa chọn trang trí khỏi đơn đặt bàn.");
            } else {
                Integer themeId = ValidationUtil.parseIntOrNull(req.getParameter("themeId"));
                String colorTone = req.getParameter("colorTone");
                String tableStyle = req.getParameter("tableStyle");
                String customText = req.getParameter("customTextContent");
                boolean keepSecret = "1".equals(req.getParameter("keepSecret")) || "on".equals(req.getParameter("keepSecret"));
                LocalTime setupDeadline = ValidationUtil.parseTimeOrNull(req.getParameter("setupDeadlineTime"));

                String uploadedUrl = null;
                if (!"autoSaveDraft".equals(action)
                        && req.getContentType() != null
                        && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("referencePhoto");
                    uploadedUrl = FileUploadUtil.saveImage(part, getServletContext(), "decor");
                }

                Map<Integer, Integer> serviceQuantities = new LinkedHashMap<>();
                Enumeration<String> names = req.getParameterNames();
                while (names.hasMoreElements()) {
                    String param = names.nextElement();
                    if (param.startsWith("svcQty_")) {
                        Integer svcId = ValidationUtil.parseIntOrNull(param.substring("svcQty_".length()));
                        Integer qty = ValidationUtil.parseIntOrNull(req.getParameter(param));
                        if (svcId != null && qty != null && qty > 0) {
                            serviceQuantities.put(svcId, qty);
                        }
                    }
                }

                service.applyDecorToDraft(draft, themeId, colorTone, tableStyle, customText,
                        uploadedUrl, keepSecret, setupDeadline, serviceQuantities);
                if ("autoSaveDraft".equals(action)) {
                    resp.setContentType("application/json; charset=UTF-8");
                    resp.getWriter().write("{\"success\":true}");
                    return;
                }
                FlashMessageUtil.setSuccess(req, "Đã lưu chủ đề & dịch vụ trang trí vào đơn đặt bàn của bạn!");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            if ("autoSaveDraft".equals(action)) {
                resp.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                resp.setContentType("application/json; charset=UTF-8");
                resp.getWriter().write("{\"success\":false}");
                return;
            }
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            if ("autoSaveDraft".equals(action)) {
                resp.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                resp.setContentType("application/json; charset=UTF-8");
                resp.getWriter().write("{\"success\":false}");
                return;
            }
            LOGGER.error("Error applying decor to draft", ex);
            FlashMessageUtil.setError(req, "Không thể lưu cấu hình trang trí lúc này.");
        }

        if ("1".equals(req.getParameter("goCheckout"))) {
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
