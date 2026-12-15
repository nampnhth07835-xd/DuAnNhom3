package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.CakeGiftService;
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

/**
 * Customer Cake, Flowers & Gift Catalog + Customizer (/cakes-gifts).
 */
@WebServlet(name = "CakeGiftServlet", urlPatterns = {"/cakes-gifts"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 10 * 1024 * 1024, maxRequestSize = 12 * 1024 * 1024)
public class CakeGiftServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(CakeGiftServlet.class);
    private final CakeGiftService service = new CakeGiftService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "cakes");

        String cakeCategory = ValidationUtil.trimOrNull(req.getParameter("cakeCategory"));
        String cakeSize = ValidationUtil.trimOrNull(req.getParameter("cakeSize"));
        String cakeFlavor = ValidationUtil.trimOrNull(req.getParameter("cakeFlavor"));
        String giftCategory = ValidationUtil.trimOrNull(req.getParameter("giftCategory"));
        BigDecimal minPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("minPrice"));
        BigDecimal maxPrice = ValidationUtil.parseBigDecimalOrNull(req.getParameter("maxPrice"));
        String sortBy = ValidationUtil.isBlank(req.getParameter("sortBy")) ? "price_asc" : req.getParameter("sortBy");

        try {
            req.setAttribute("cakes", service.findCakes(cakeCategory, cakeSize, cakeFlavor, minPrice, maxPrice, sortBy));
            req.setAttribute("gifts", service.findGifts(giftCategory, minPrice, maxPrice, sortBy));
            // Mau goc cho form "Dat Banh Thiet Ke Rieng" (tinh gia tam tinh o trinh duyet, server tinh lai khi luu)
            java.util.List<com.romanticdining.entity.CakeItem> customTpl = service.findCakes("CUSTOM", null, null, null, null, "price_asc");
            req.setAttribute("customCakeTemplate", customTpl.isEmpty() ? null : customTpl.get(0));
        } catch (SQLException ex) {
            LOGGER.error("Error loading cakes and gifts", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh mục bánh kem và hoa/quà tặng.");
        }

        req.setAttribute("cakeCategory", cakeCategory);
        req.setAttribute("cakeSize", cakeSize);
        req.setAttribute("cakeFlavor", cakeFlavor);
        req.setAttribute("giftCategory", giftCategory);
        req.setAttribute("minPrice", minPrice);
        req.setAttribute("maxPrice", maxPrice);
        req.setAttribute("sortBy", sortBy);
        BookingDraft stayDraft = getOrCreateDraft(req);
        req.setAttribute("draft", stayDraft);
        com.romanticdining.util.StayWindow.exposeTo(req, stayDraft);
        // Bang tuy chinh banh / hoa (gia tinh lai o server theo CakeGiftOptions)
        req.setAttribute("cakeSizeFees", com.romanticdining.service.CakeGiftOptions.CAKE_SIZE_FEE);
        req.setAttribute("cakeSizeLabels", com.romanticdining.service.CakeGiftOptions.CAKE_SIZE_LABEL);
        req.setAttribute("candleFees", com.romanticdining.service.CakeGiftOptions.CANDLE_FEE);
        req.setAttribute("customBasePrice", com.romanticdining.service.CakeGiftOptions.CUSTOM_BASE_PRICE.longValue());
        req.setAttribute("cakeFlavors", com.romanticdining.service.CakeGiftOptions.CAKE_FLAVORS);
        req.setAttribute("flavorLabels", com.romanticdining.service.CakeGiftOptions.CAKE_FLAVOR_LABEL);
        req.setAttribute("giftSizeFactors", com.romanticdining.service.CakeGiftOptions.GIFT_SIZE_FACTOR);
        req.setAttribute("giftSizeLabels", com.romanticdining.service.CakeGiftOptions.GIFT_SIZE_LABEL);
        req.setAttribute("giftColorTones", com.romanticdining.service.CakeGiftOptions.GIFT_COLOR_TONES);
        req.setAttribute("pageTitle", "Bánh sự kiện, hoa tươi & quà tặng | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/cakes/catalog.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        BookingDraft draft = getOrCreateDraft(req);
        String action = req.getParameter("action");

        try {
            if ("saveCake".equals(action)) {
                Integer cakeId = ValidationUtil.parseIntOrNull(req.getParameter("cakeId"));
                String writtenText = req.getParameter("cakeWrittenText");
                String candleType = req.getParameter("candleType");
                LocalTime surpriseTime = ValidationUtil.parseTimeOrNull(req.getParameter("surpriseServingTime"));

                String refImgUrl = null;
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part part = req.getPart("cakeRefImage");
                    refImgUrl = FileUploadUtil.saveImage(part, getServletContext(), "cakes");
                }
                service.applyCakeToDraft(draft, cakeId, writtenText, refImgUrl, candleType, surpriseTime,
                        req.getParameter("cakeSize"), req.getParameter("cakeFlavor"), req.getParameter("cakeColor"),
                        req.getParameter("cakeSpecialRequest"));
                FlashMessageUtil.setSuccess(req, "Đã thêm bánh sự kiện vào đơn đặt bàn!");

            } else if ("saveCustomCake".equals(action)) {
                service.applyCustomCakeToDraft(draft, req.getParameter("cakeFlavor"), req.getParameter("cakeSize"),
                        req.getParameter("cakeColor"), req.getParameter("cakeWrittenText"), req.getParameter("cakeRefImageUrl"),
                        req.getParameter("candleType"), ValidationUtil.parseTimeOrNull(req.getParameter("servingTime")),
                        ValidationUtil.parseTimeOrNull(req.getParameter("surpriseServingTime")),
                        "true".equals(req.getParameter("designConfirmed")));
                FlashMessageUtil.setSuccess(req, "Đã thêm bánh thiết kế riêng vào đơn đặt bàn!");

            } else if ("clearCake".equals(action)) {
                service.clearCakeFromDraft(draft);
                FlashMessageUtil.setInfo(req, "Đã gỡ bánh sự kiện khỏi đơn đặt bàn.");

            } else if ("saveGift".equals(action)) {
                Integer giftId = ValidationUtil.parseIntOrNull(req.getParameter("giftId"));
                String cardMessage = req.getParameter("cardMessage");
                LocalTime deliveryTime = ValidationUtil.parseTimeOrNull(req.getParameter("deliveryTimeSpot"));
                service.applyGiftToDraft(draft, giftId, cardMessage, deliveryTime,
                        req.getParameter("giftSize"), req.getParameter("giftColorTone"), req.getParameter("giftSpecialRequest"));
                FlashMessageUtil.setSuccess(req, "Đã thêm hoa / quà tặng kèm thiệp vào đơn đặt bàn!");

            } else if ("clearGift".equals(action)) {
                service.clearGiftFromDraft(draft);
                FlashMessageUtil.setInfo(req, "Đã gỡ hoa/quà tặng khỏi đơn đặt bàn.");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Error saving cake/gift selection", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu thông tin bánh/quà vào đơn đặt bàn.");
        }

        if ("1".equals(req.getParameter("goCheckout"))) {
            resp.sendRedirect(req.getContextPath() + "/booking/create");
        } else {
            String tabParam = ("saveGift".equals(action) || "clearGift".equals(action)) ? "?tab=gifts" : "";
            resp.sendRedirect(req.getContextPath() + "/cakes-gifts" + tabParam);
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
