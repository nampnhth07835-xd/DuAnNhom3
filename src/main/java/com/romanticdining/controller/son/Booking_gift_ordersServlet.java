package com.romanticdining.controller.son;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.controller.BaseServlet;
import com.romanticdining.dao.SystemParameterDAO;
import com.romanticdining.entity.User;
import com.romanticdining.entity.cakes_gift.Booking_gift_orders;
import com.romanticdining.entity.cakes_gift.Gift_catalog;
import com.romanticdining.repository.Gift_catalogRepository;
import com.romanticdining.repository.SonBookingLinkRepository;
import com.romanticdining.service.CakeGiftOptions;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.List;

/**
 * Khach dat hoa tuoi &amp; qua tang kem thiep cho DON DAT BAN DA CO (module son, Hibernate). Bat buoc dang nhap.
 * <ul>
 *   <li>GET  /booking_gift_orders/hien-thi | search</li>
 *   <li>POST /booking_gift_orders/add : giftId, bookingId, loi nhan thiep, gio trao qua</li>
 * </ul>
 */
@WebServlet(name = "Booking_gift_ordersServlet", urlPatterns = {"/booking_gift_orders/*"})
public class Booking_gift_ordersServlet extends BaseServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Booking_gift_ordersServlet.class);
    private static final String PAGE_URL = "/booking_gift_orders/hien-thi";

    private final Gift_catalogRepository giftCataRepo = new Gift_catalogRepository();
    private final SonBookingLinkRepository linkRepo = new SonBookingLinkRepository();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        User customer = SessionKeys.getCustomerUser(request);
        if (customer == null) {
            redirectTo(request, response, "/auth/login");
            return;
        }
        String action = SonPaths.action(request);
        try {
            List<Gift_catalog> list = "search".equals(action)
                    ? giftCataRepo.search(getStr(request, "keyword"), getStr(request, "category"), getStr(request, "priceRange"))
                    : giftCataRepo.getAll();
            request.setAttribute("listGift", list);
            request.setAttribute("activeBookings", linkRepo.findActiveBookings(customer.getUserId()));
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai trang dat qua", ex);
            FlashMessageUtil.setError(request, "Không thể tải danh mục hoa & quà. Vui lòng thử lại sau.");
            request.setAttribute("listGift", List.of());
            request.setAttribute("activeBookings", List.of());
        }
        request.setAttribute("selectedBookingId", getIntOrNull(request, "bookingId"));
        request.setAttribute("giftSizeFactors", CakeGiftOptions.GIFT_SIZE_FACTOR);
        request.setAttribute("giftSizeLabels", CakeGiftOptions.GIFT_SIZE_LABEL);
        request.setAttribute("giftColorTones", CakeGiftOptions.GIFT_COLOR_TONES);
        request.setAttribute("giftLeadHours", SystemParameterDAO.getInt("gift_modify_lead_hours", 3));
        request.setAttribute("activeNav", "cakes");
        forwardView(request, response, "/WEB-INF/views/son/Booking_gift_orders.jsp", "Đặt hoa & quà tặng | L'Amour Dining");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        User customer = SessionKeys.getCustomerUser(request);
        if (customer == null) {
            redirectTo(request, response, "/auth/login");
            return;
        }
        Integer bookingId = getIntOrNull(request, "bookingId");
        try {
            if (!"add".equals(SonPaths.action(request))) throw new IllegalArgumentException("Thao tác không hợp lệ.");
            if (bookingId == null) throw new IllegalArgumentException("Vui lòng chọn đơn đặt bàn để gắn hoa / quà.");
            Gift_catalog gift = giftCataRepo.getOne(getIntOrNull(request, "giftId"));
            if (gift == null) throw new IllegalArgumentException("Vui lòng chọn hoa / quà tặng.");
            String message = getStr(request, "cardMessageContent");
            if (message != null && message.length() > 500) throw new IllegalArgumentException("Lời nhắn trên thiệp tối đa 500 ký tự.");
            Booking_gift_orders order = new Booking_gift_orders();
            order.setGiftCatalog(gift);
            order.setCardMessageContent(message);
            if (getTime(request, "deliveryTimeSpot") == null) throw new IllegalArgumentException("Vui lòng chọn giờ trao quà.");
            order.setDeliveryTimeSpot(getTime(request, "deliveryTimeSpot"));
            // Tuy chinh mau co san: co bo hoa (chi hoa), tong mau, yeu cau them. "Tiêu chuẩn" / "Theo mẫu" = giu nguyen.
            String size = blank(getStr(request, "giftSize"));
            if ("Tiêu chuẩn".equals(size)) size = null;
            if (size != null && !CakeGiftOptions.GIFT_SIZE_FACTOR.containsKey(size)) throw new IllegalArgumentException("Kích cỡ không hợp lệ.");
            if (size != null && !CakeGiftOptions.isResizable(gift.getCategory())) throw new IllegalArgumentException("Sản phẩm này không đổi được kích cỡ.");
            String tone = blank(getStr(request, "colorTone"));
            if (tone != null && !CakeGiftOptions.GIFT_COLOR_TONES.contains(tone)) throw new IllegalArgumentException("Tông màu không hợp lệ.");
            String req = blank(getStr(request, "specialRequest"));
            if (req != null && req.length() > 300) throw new IllegalArgumentException("Yêu cầu thêm tối đa 300 ký tự.");
            order.setGiftSize(size);
            order.setColorTone(tone);
            order.setSpecialRequest(req);
            String code = linkRepo.attachGiftOrder(customer.getUserId(), bookingId, order, null,
                    SystemParameterDAO.getInt("gift_modify_lead_hours", 3));
            FlashMessageUtil.setSuccess(request, "Đã thêm \"" + gift.getGiftName() + "\" vào đơn " + code + " ("
                    + Booking_cake_ordersServlet.vnd(order.getPrice()) + "). Tiền quà đã được cộng vào hóa đơn.");
            redirectTo(request, response, "/booking/detail?id=" + bookingId);
            return;
        } catch (IllegalArgumentException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi dat qua", ex);
            FlashMessageUtil.setError(request, "Không thể đặt hoa / quà lúc này. Vui lòng thử lại.");
        }
        redirectTo(request, response, PAGE_URL + (bookingId != null ? "?bookingId=" + bookingId : ""));
    }

    private static String blank(String v) { return v == null || v.isBlank() ? null : v.trim(); }
}
