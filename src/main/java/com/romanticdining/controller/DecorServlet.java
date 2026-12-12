package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.DecorServiceItem;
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
 * Customer Decor Services Configurator (/decor) — Separated from Romantic Themes (/themes).
 * Covers all 11 decor service categories, table decor style selection, theme-matched color tones,
 * sample image reference selection, custom photo upload, live cost summary, removing services,
 * and confirming the decor request.
 */
@WebServlet(name = "DecorServlet", urlPatterns = {"/decor"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class DecorServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(DecorServlet.class);
    private final ThemeDecorService service = new ThemeDecorService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "decor");

        String category = ValidationUtil.trimOrNull(req.getParameter("category"));
        String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
        BigDecimal minPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("minPrice"));
        BigDecimal maxPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("maxPrice"));
        String sortBy = ValidationUtil.isBlank(req.getParameter("sortBy")) ? "category" : req.getParameter("sortBy");

        BookingDraft draft = getOrCreateDraft(req);

        try {
            req.setAttribute("decorServices", service.findDecorServices(category, keyword, minPrice, maxPrice, sortBy));
            req.setAttribute("allServicesMap", service.findDecorServiceMap());
            req.setAttribute("decorStyles", service.findDecorStyles(true));
            req.setAttribute("colorTones", service.getColorTones());
            req.setAttribute("sampleGallery", service.findGalleryImages(null));
            if (draft.getThemeId() != null) {
                req.setAttribute("selectedTheme", service.findThemeById(draft.getThemeId()));
            }
        } catch (SQLException ex) {
            LOGGER.error("Failed loading decor services", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách dịch vụ trang trí.");
        }

        req.setAttribute("categoryFilter", category);
        req.setAttribute("keyword", keyword);
        req.setAttribute("minPrice", minPrice);
        req.setAttribute("maxPrice", maxPrice);
        req.setAttribute("sortBy", sortBy);
        com.romanticdining.util.StayWindow.exposeTo(req, draft);
        req.setAttribute("draft", draft);
        req.setAttribute("pageTitle", "Dịch vụ trang trí | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/decor/catalog.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        BookingDraft draft = getOrCreateDraft(req);
        String action = req.getParameter("action");

        try {
            if ("clearDecorServices".equals(action)) {
                service.clearDecorServicesFromDraft(draft);
                FlashMessageUtil.setInfo(req, "Đã xóa toàn bộ dịch vụ trang trí khỏi đơn đặt bàn.");

            } else if ("removeService".equals(action)) {
                int serviceId = ValidationUtil.parseIntOrDefault(req.getParameter("serviceId"), 0);
                service.removeDecorServiceFromDraft(draft, serviceId);
                FlashMessageUtil.setInfo(req, "Đã xóa dịch vụ trang trí khỏi danh sách chọn.");

            } else {
                Integer decorStyleId = ValidationUtil.parseIntOrNull(req.getParameter("decorStyleId"));
                String customTableStyle = req.getParameter("customTableStyle");
                String colorTone = req.getParameter("colorTone");
                String selectedSampleImageUrl = req.getParameter("selectedSampleImageUrl");
                String customText = req.getParameter("customTextContent");
                boolean keepSecret = "1".equals(req.getParameter("keepSecret")) || "on".equals(req.getParameter("keepSecret"));
                LocalTime setupDeadline = ValidationUtil.parseTimeOrNull(req.getParameter("setupDeadlineTime"));
                boolean confirmRequest = "confirmDecor".equals(action) || "1".equals(req.getParameter("confirmRequest"));

                String uploadedUrl = null;
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("referencePhoto");
                    uploadedUrl = FileUploadUtil.saveImage(part, getServletContext(), "decor");
                }

                // Start from existing quantities when filtered by category so filtered-out services are preserved
                Map<Integer, Integer> serviceQuantities = new LinkedHashMap<>();
                if (draft.getDecorServiceQuantities() != null) {
                    serviceQuantities.putAll(draft.getDecorServiceQuantities());
                }
                Enumeration<String> names = req.getParameterNames();
                while (names.hasMoreElements()) {
                    String param = names.nextElement();
                    if (param.startsWith("svcQty_")) {
                        Integer svcId = ValidationUtil.parseIntOrNull(param.substring("svcQty_".length()));
                        Integer qty = ValidationUtil.parseIntOrNull(req.getParameter(param));
                        if (svcId != null) {
                            if (qty != null && qty > 0) {
                                serviceQuantities.put(svcId, qty);
                            } else {
                                serviceQuantities.remove(svcId);
                            }
                        }
                    }
                }

                service.applyDecorServicesToDraft(draft, decorStyleId, customTableStyle, colorTone,
                        selectedSampleImageUrl, customText, uploadedUrl, keepSecret, setupDeadline,
                        serviceQuantities, confirmRequest);

                if (confirmRequest) {
                    FlashMessageUtil.setSuccess(req, "Đã xác nhận yêu cầu trang trí! Bạn có thể tiếp tục hoàn tất đặt bàn.");
                } else {
                    FlashMessageUtil.setSuccess(req, "Đã lưu lựa chọn dịch vụ trang trí vào đơn đặt bàn!");
                }
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Error applying decor services to draft", ex);
            FlashMessageUtil.setError(req, "Không thể lưu cấu hình dịch vụ trang trí lúc này.");
        }

        if ("1".equals(req.getParameter("goCheckout"))) {
            resp.sendRedirect(req.getContextPath() + "/booking/create");
        } else {
            resp.sendRedirect(req.getContextPath() + "/decor");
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
