package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.entity.User;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;

/**
 * Master Booking Checkout Controller (/booking/create, /booking/checkout).
 * Connects Table/Slot selection, all 5 Phase-4 services in BookingDraft, Coupon validation,
 * and atomic Master Booking creation.
 */
@WebServlet(name = "BookingCheckoutServlet", urlPatterns = {"/booking/create", "/booking/checkout"})
public class BookingCheckoutServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(BookingCheckoutServlet.class);
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final BookingService bookingService = new BookingService();
    private final AuthService authService = new AuthService();
    private final PaymentCouponService paymentCouponService = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        try {
            if (currentUser != null && !authService.isEmailVerified(currentUser.getUserId())) {
                FlashMessageUtil.setWarning(req, "Vui lòng xác thực Email trước khi đặt bàn.");
                resp.sendRedirect(req.getContextPath() + "/auth/verify-otp?type=EMAIL");
                return;
            }
        } catch (SQLException ex) {
            LOGGER.warn("Could not check email verification status", ex);
        }
        BookingDraft draft = getOrCreateDraft(req);

        // Pre-populate draft from query params when arriving from /restaurants/detail floor plan
        Integer qRestId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        Integer qTableId = ValidationUtil.parseIntOrNull(req.getParameter("tableId"));
        Integer qSlotId = ValidationUtil.parseIntOrNull(req.getParameter("slotId"));
        LocalDate qDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));

        if (qRestId != null) draft.setRestaurantId(qRestId);
        if (qTableId != null) draft.setTableId(qTableId);
        if (qSlotId != null) draft.setSlotId(qSlotId);
        if (qDate != null && !qDate.isBefore(LocalDate.now())) draft.setBookingDate(qDate);
        if (draft.getBookingDate() == null || draft.getBookingDate().isBefore(LocalDate.now())) {
            draft.setBookingDate(LocalDate.now().plusDays(1));
        }

        try {
            int primaryId = AppConfig.getPrimaryRestaurantId();
            draft.setRestaurantId(primaryId);
            Restaurant primary = spaceService.getRestaurantById(primaryId, null);
            req.setAttribute("restaurants", List.of(primary));

            if (draft.getRestaurantId() != null) {
                List<TimeSlot> slots = spaceService.getOpenTimeSlotsByRestaurantAndDate(draft.getRestaurantId(), draft.getBookingDate());
                if ((draft.getSlotId() == null || slots.stream().noneMatch(s -> s.getSlotId() == draft.getSlotId()))
                        && !slots.isEmpty()) {
                    draft.setSlotId(slots.get(0).getSlotId());
                }
                List<DiningTable> tables = spaceService.getLiveTableMap(
                        draft.getRestaurantId(), draft.getBookingDate(), draft.getSlotId(),
                        null, null, null, null, null);
                RestaurantPolicy policy = spaceService.getRestaurantPolicy(draft.getRestaurantId());

                req.setAttribute("timeSlots", slots);
                req.setAttribute("tables", tables);
                req.setAttribute("policy", policy);
            }
            req.setAttribute("activeCoupons", paymentCouponService.getActiveCoupons());
        } catch (SQLException ex) {
            LOGGER.error("Error loading booking checkout page", ex);
            FlashMessageUtil.setError(req, "Không thể tải dữ liệu đặt bàn lúc này.");
        }

        req.setAttribute("draft", draft);
        req.setAttribute("currentUser", currentUser);
        LocalDate today = LocalDate.now();
        req.setAttribute("todayDate", today);
        req.setAttribute("maxDate", today.plusDays(10));
        req.setAttribute("pageTitle", "Hoàn tất Đặt bàn Hẹn hò | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/booking/create.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        HttpSession session = req.getSession();
        User currentUser = (User) session.getAttribute(SessionKeys.CURRENT_USER);
        try {
            if (currentUser != null && !authService.isEmailVerified(currentUser.getUserId())) {
                FlashMessageUtil.setWarning(req, "Vui lòng xác thực Email trước khi đặt bàn.");
                resp.sendRedirect(req.getContextPath() + "/auth/verify-otp?type=EMAIL");
                return;
            }
        } catch (SQLException ex) {
            LOGGER.warn("Could not check email verification status", ex);
        }
        BookingDraft draft = getOrCreateDraft(req);

        // Bind latest form values into draft
        draft.setRestaurantId(ValidationUtil.parseIntOrNull(req.getParameter("restaurantId")));
        draft.setTableId(ValidationUtil.parseIntOrNull(req.getParameter("tableId")));
        draft.setSlotId(ValidationUtil.parseIntOrNull(req.getParameter("slotId")));
        draft.setBookingDate(ValidationUtil.parseDateOrNull(req.getParameter("bookingDate")));
        draft.setGuestCount(ValidationUtil.parseIntOrDefault(req.getParameter("guestCount"), 2));
        BigDecimal dur = ValidationUtil.parseBigDecimalOrNull(req.getParameter("durationHours"));
        draft.setDurationHours(dur != null ? dur : new BigDecimal("2.0"));

        String bookerName = req.getParameter("bookerName");
        String bookerPhone = req.getParameter("bookerPhone");
        String partnerName = req.getParameter("partnerName");
        String specialNotes = req.getParameter("specialNotes");
        String couponCode = req.getParameter("couponCode");
        String initialPayType = req.getParameter("initialPaymentType"); // NONE, DEPOSIT, FULL_PREPAY
        String initialPayMethod = req.getParameter("initialPaymentMethod");

        try {
            int bookingId = bookingService.createMasterBooking(
                    currentUser.getUserId(), draft, bookerName, bookerPhone, partnerName, specialNotes, couponCode);

            // Optional immediate payment during checkout
            if ("DEPOSIT".equalsIgnoreCase(initialPayType) || "FULL_PREPAY".equalsIgnoreCase(initialPayType)) {
                int paymentId = paymentCouponService.processPayment(
                        bookingId, currentUser.getUserId(), initialPayType, initialPayMethod, null, null);
                session.removeAttribute(SessionKeys.BOOKING_DRAFT);
                if (!"CASH".equalsIgnoreCase(initialPayMethod)) {
                    FlashMessageUtil.setInfo(req, "Đơn đặt bàn đã được tạo. Quét mã QR bên dưới bằng điện thoại và bấm xác nhận để hoàn tất thanh toán.");
                    resp.sendRedirect(req.getContextPath() + "/payments/qr?id=" + paymentId);
                    return;
                }
                FlashMessageUtil.setSuccess(req, "Tạo đơn đặt bàn thành công! Vui lòng thanh toán tiền mặt khi đến nhà hàng.");
            } else {
                FlashMessageUtil.setSuccess(req, "Tạo đơn đặt bàn thành công! Vui lòng thanh toán cọc để xác nhận giữ bàn.");
            }

            // Clear draft after successful commit
            session.removeAttribute(SessionKeys.BOOKING_DRAFT);
            resp.sendRedirect(req.getContextPath() + "/booking/detail?id=" + bookingId);
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/booking/create");
        } catch (SQLException ex) {
            LOGGER.error("Master booking transaction error", ex);
            FlashMessageUtil.setError(req, "Lỗi hệ thống khi tạo đơn đặt bàn. Toàn bộ giao dịch đã được hoàn tác an toàn.");
            resp.sendRedirect(req.getContextPath() + "/booking/create");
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
