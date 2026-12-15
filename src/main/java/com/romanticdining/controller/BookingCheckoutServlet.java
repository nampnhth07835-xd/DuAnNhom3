package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.CakeGiftDAO;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.dao.SurpriseDAO;
import com.romanticdining.dao.ThemeDecorDAO;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.DiningTable;
import com.romanticdining.entity.Restaurant;
import com.romanticdining.entity.RestaurantPolicy;
import com.romanticdining.entity.TimeSlot;
import com.romanticdining.entity.User;
import com.romanticdining.service.AuthService;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.CakeGiftOptions;
import com.romanticdining.service.CakeGiftService;
import com.romanticdining.service.MenuComboService;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.service.SurpriseService;
import com.romanticdining.service.ThemeDecorService;
import com.romanticdining.util.CodeLabels;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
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
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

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
    private final MenuComboDAO menuComboDAO = new MenuComboDAO();
    private final ThemeDecorDAO themeDecorDAO = new ThemeDecorDAO();
    private final CakeGiftDAO cakeGiftDAO = new CakeGiftDAO();
    private final SurpriseDAO surpriseDAO = new SurpriseDAO();
    private final ThemeDecorService themeDecorService = new ThemeDecorService();
    private final CakeGiftService cakeGiftService = new CakeGiftService();
    private final MenuComboService menuComboService = new MenuComboService();
    private final SurpriseService surpriseService = new SurpriseService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = SessionKeys.getCustomerUser(req);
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

        // Nhan san gia tri khi di tu so do ban (/restaurants/detail)
        Integer qTableId = ValidationUtil.parseIntOrNull(req.getParameter("tableId"));
        LocalDate qDate = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));
        LocalTime qTime = ValidationUtil.parseTimeOrNull(req.getParameter("arrivalTime"));
        Integer qSlotId = ValidationUtil.parseIntOrNull(req.getParameter("slotId"));
        if (qTableId != null) draft.setTableId(qTableId);
        if (qDate != null && !qDate.isBefore(LocalDate.now())) draft.setBookingDate(qDate);
        if (qTime != null) draft.setArrivalTime(qTime);

        LocalDate today = LocalDate.now();
        if (draft.getBookingDate() == null || draft.getBookingDate().isBefore(today)) {
            draft.setBookingDate(today);
        }

        try {
            int primaryId = AppConfig.getPrimaryRestaurantId();
            draft.setRestaurantId(primaryId);
            Restaurant primary = spaceService.getRestaurantById(primaryId, null);
            boolean restaurantClosed = (primary == null || !"ACTIVE".equalsIgnoreCase(primary.getStatus()));
            req.setAttribute("restaurantClosed", restaurantClosed);
            if (restaurantClosed) {
                FlashMessageUtil.setWarning(req, "Nhà hàng hiện đang tạm ngừng nhận đặt bàn trực tuyến.");
            }
            req.setAttribute("restaurants", primary != null ? List.of(primary) : List.of());

            List<TimeSlot> slots = spaceService.getOpenTimeSlotsByRestaurantAndDate(primaryId, draft.getBookingDate());
            if (qSlotId != null && qTime == null) {
                // Di tu so do ban theo ca -> mac dinh gio den = dau ca do neu gio dang chon khong thuoc ca
                TimeSlot current = BookingService.resolveSlotForTime(slots, draft.getArrivalTime());
                if (current == null || current.getSlotId() != qSlotId) {
                    slots.stream().filter(t -> t.getSlotId() == qSlotId).findFirst()
                            .ifPresent(t -> draft.setArrivalTime(t.getStartTime()));
                }
            }
            // Chua chon gio / gio da qua hoac qua sat (duoi thoi gian dat truoc toi thieu) -> goi y gio som nhat hop le
            if (draft.getArrivalTime() == null
                    || BookingService.draftArrivalError(draft, 0) != null) {
                LocalDateTime earliest = BookingService.earliestArrival(BookingService.leadRequirement(draft).minutes());
                if (!draft.getBookingDate().isAfter(earliest.toLocalDate())) {
                    boolean dateChanged = !draft.getBookingDate().equals(earliest.toLocalDate());
                    draft.setBookingDate(earliest.toLocalDate());
                    draft.setArrivalTime(earliest.toLocalTime());
                    if (dateChanged) slots = spaceService.getOpenTimeSlotsByRestaurantAndDate(primaryId, draft.getBookingDate());
                }
            }
            TimeSlot slot = BookingService.resolveSlotForTime(slots, draft.getArrivalTime());
            if (slot == null && !slots.isEmpty()) {
                // Gio chua chon / nam ngoai gio mo cua -> goi y gio hop le som nhat (trong ca, sau thoi gian dat truoc toi thieu)
                LocalDateTime earliest = BookingService.earliestArrival(BookingService.leadRequirement(draft).minutes());
                for (TimeSlot ts : slots) {
                    LocalTime cand = ts.getStartTime();
                    if (cand == null) continue;
                    if (draft.getBookingDate().equals(earliest.toLocalDate()) && cand.isBefore(earliest.toLocalTime())) {
                        cand = earliest.toLocalTime();
                    }
                    if (BookingService.resolveSlotForTime(List.of(ts), cand) != null) {
                        draft.setArrivalTime(cand);
                        slot = ts;
                        break;
                    }
                }
                if (slot == null) {
                    slot = slots.get(0);
                    if (draft.getArrivalTime() == null) draft.setArrivalTime(slot.getStartTime());
                }
            }
            draft.setSlotId(slot != null ? slot.getSlotId() : null);
            List<DiningTable> tables = slot != null
                    ? spaceService.getLiveTableMap(primaryId, draft.getBookingDate(), slot.getSlotId(),
                    null, null, null, null, null)
                    : List.of();
            RestaurantPolicy policy = spaceService.getRestaurantPolicy(primaryId);

            req.setAttribute("timeSlots", slots);
            req.setAttribute("tables", tables);
            // Dat online chi chon 1 ban -> so khach toi da = suc chua ban lon nhat dang phuc vu (doan dong hon goi hotline ghep ban)
            // (tinh ca ban dang co khach luc nay vi khung gio khac van dat duoc)
            int maxCap = tables.stream().mapToInt(DiningTable::getCapacity).max().orElse(20);
            req.setAttribute("maxOnlineGuests", maxCap > 0 ? maxCap : 20);
            if (currentUser != null) {
                // Tai khoan dang giu don chua hoan tat -> don moi la dat ho, nhac khach nhap ten + SDT nguoi dung bua
                List<com.romanticdining.entity.Booking> openBookings = new java.util.ArrayList<>();
                for (com.romanticdining.entity.Booking b : bookingService.findCustomerBookings(currentUser.getUserId(), null, null)) {
                    String st = b.getBookingStatus();
                    if ("PENDING".equalsIgnoreCase(st) || "CONFIRMED".equalsIgnoreCase(st) || "ARRIVED".equalsIgnoreCase(st)) {
                        openBookings.add(b);
                    }
                }
                req.setAttribute("openBookings", openBookings);
            }
            req.setAttribute("policy", policy);
            if (!restaurantClosed) {
                Integer uid = currentUser != null ? currentUser.getUserId() : null;
                req.setAttribute("combos", menuComboService.findCustomerCombos(primaryId, null, null, null, null, null, null, null, "price_asc", uid, draft.getFoodAllergies()));
                req.setAttribute("menuItems", menuComboService.findCustomerMenuItems(primaryId, null, null, null, null, null, "name", uid, draft.getFoodAllergies()));
                req.setAttribute("themes", themeDecorDAO.findAllThemes(null, null));
                req.setAttribute("decorStyles", themeDecorDAO.findAllDecorStyles(true));
                req.setAttribute("decorServices", themeDecorDAO.findDecorServices(null, null, null, null, "category"));
                req.setAttribute("colorTones", themeDecorDAO.findDistinctColorTones());
                req.setAttribute("cakes", cakeGiftDAO.findCakes(null, null, null, null, null, "price_asc"));
                req.setAttribute("gifts", cakeGiftDAO.findGifts(null, null, null, "price_asc"));
                req.setAttribute("cakeSizeFees", CakeGiftOptions.CAKE_SIZE_FEE);
                req.setAttribute("cakeSizeLabels", CakeGiftOptions.CAKE_SIZE_LABEL);
                req.setAttribute("candleFees", CakeGiftOptions.CANDLE_FEE);
                req.setAttribute("cakeFlavors", CakeGiftOptions.CAKE_FLAVORS);
                req.setAttribute("flavorLabels", CakeGiftOptions.CAKE_FLAVOR_LABEL);
                req.setAttribute("giftSizeFactors", CakeGiftOptions.GIFT_SIZE_FACTOR);
                req.setAttribute("giftSizeLabels", CakeGiftOptions.GIFT_SIZE_LABEL);
                req.setAttribute("giftColorTones", CakeGiftOptions.GIFT_COLOR_TONES);
                req.setAttribute("scripts", surpriseDAO.findAllScripts(null));
                req.setAttribute("photoPricing", SurpriseDAO.photoPricing());
                req.setAttribute("photoMaxMinutes", SurpriseDAO.photoMaxMinutes());
                req.setAttribute("decorLeadHours", BookingService.decorLeadHours());
                req.setAttribute("cakeCustomLeadHours", BookingService.cakeCustomLeadHours());
                req.setAttribute("cakeModifyLeadHours", BookingService.cakeModifyLeadHours());
                req.setAttribute("giftModifyLeadHours", BookingService.giftModifyLeadHours());
            }
        } catch (SQLException ex) {
            LOGGER.error("Error loading booking checkout page", ex);
            FlashMessageUtil.setError(req, "Không thể tải dữ liệu đặt bàn lúc này.");
        }

        req.setAttribute("draft", draft);
        req.setAttribute("comboSwapLines", describeSwaps(draft));
        req.setAttribute("hasServices", draft.hasAnyServiceSelection());
        req.setAttribute("currentUser", currentUser);
        req.setAttribute("todayDate", today);
        req.setAttribute("maxDate", today.plusDays(BookingService.maxAdvanceDays()));
        req.setAttribute("depositMinutes", BookingService.depositPaymentMinutes());
        req.setAttribute("maxAdvanceDays", BookingService.maxAdvanceDays());
        req.setAttribute("freeStayHours", BookingService.freeStayHours());
        req.setAttribute("extraHourFee", BookingService.extraHourFee());
        req.setAttribute("maxStayHours", (double) BookingService.maxStayHours());
        // Thoi gian dat truoc toi thieu cua don nay: quy dinh chung hoac lau hon neu co trang tri / banh / qua can chuan bi
        BookingService.LeadRequirement lead = BookingService.leadRequirement(draft);
        req.setAttribute("minLeadMinutes", lead.minutes());
        req.setAttribute("leadLabel", lead.label());
        req.setAttribute("leadReason", lead.reason());
        req.setAttribute("pageTitle", "Đặt bàn | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/booking/create.jsp").forward(req, resp);
    }

    /** "Mon goc → mon moi" cho tung lan doi mon trong combo cua gio tam (de khach thay lai truoc khi dat). */
    private static java.util.List<String> describeSwaps(BookingDraft draft) {
        java.util.List<String> out = new java.util.ArrayList<>();
        if (draft.getComboId() == null || draft.getSwappedComboItems() == null) return out;
        com.romanticdining.dao.MenuComboDAO dao = new com.romanticdining.dao.MenuComboDAO();
        for (java.util.Map.Entry<Integer, Integer> e : draft.getSwappedComboItems().entrySet()) {
            try {
                com.romanticdining.entity.MenuItem from = dao.findMenuItemById(e.getKey());
                com.romanticdining.entity.MenuItem to = dao.findMenuItemById(e.getValue());
                Integer portions = draft.getSwappedComboQty().get(e.getKey());
                out.add((portions != null ? portions + " phần " : "") + (from != null ? from.getItemName() : "#" + e.getKey())
                        + " → " + (to != null ? to.getItemName() : "#" + e.getValue()));
            } catch (SQLException ex) {
                LOGGER.warn("Cannot describe combo swap {}: {}", e, ex.getMessage());
            }
        }
        return out;
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        HttpSession session = req.getSession();
        BookingDraft draft = getOrCreateDraft(req);
        bindDraft(req, draft);

        // Luu tam lua chon (ngay, gio, so nguoi, ban) truoc khi khach di chon dich vu -> quay lai khong phai chon lai
        String action = req.getParameter("action");
        if ("saveDraft".equals(action)) {
            JsonResponseUtil.sendSuccess(resp, "Đã lưu lựa chọn", null);
            return;
        }
        if (action != null && action.startsWith("save") && action.endsWith("Popup")) {
            handleServicePopupSave(req, resp, draft, action);
            return;
        }

        User currentUser = SessionKeys.getCustomerUser(req);
        try {
            if (currentUser != null && !authService.isEmailVerified(currentUser.getUserId())) {
                FlashMessageUtil.setWarning(req, "Vui lòng xác thực Email trước khi đặt bàn.");
                resp.sendRedirect(req.getContextPath() + "/auth/verify-otp?type=EMAIL");
                return;
            }
        } catch (SQLException ex) {
            LOGGER.warn("Could not check email verification status", ex);
        }

        String bookerName = req.getParameter("bookerName");
        String bookerPhone = req.getParameter("bookerPhone");
        String partnerName = req.getParameter("partnerName");
        String specialNotes = req.getParameter("specialNotes");
        boolean proxyBooking = "PROXY".equalsIgnoreCase(req.getParameter("bookingMode"));
        // Dat cho chinh minh: ho ten / SDT luon lay theo tai khoan (o nhap bi khoa, khong tin du lieu gui len)
        if (!proxyBooking) {
            String ownName = currentUser.getFullName(), ownPhone = currentUser.getPhoneNumber();
            if (ownName != null && ownName.trim().length() >= 2) bookerName = ownName;
            if (ownPhone != null && ownPhone.replaceAll("\\s+", "").matches("0\\d{9}")) bookerPhone = ownPhone;
        }

        try {
            Restaurant primary = spaceService.getRestaurantById(AppConfig.getPrimaryRestaurantId(), null);
            if (primary == null || !"ACTIVE".equalsIgnoreCase(primary.getStatus())) {
                FlashMessageUtil.setError(req, "Nhà hàng hiện đang tạm ngừng nhận đặt bàn trực tuyến.");
                resp.sendRedirect(req.getContextPath() + "/booking/create");
                return;
            }
            BookingService.OnlineBookingResult result = bookingService.createOnlineBooking(
                    currentUser.getUserId(), draft, bookerName, bookerPhone, partnerName, specialNotes, null, proxyBooking);
            session.removeAttribute(SessionKeys.BOOKING_DRAFT);

            if (result.depositRequired()) {
                // Dat online bat buoc chuyen khoan QR tien coc, co 10 phut truoc khi don tu huy
                int paymentId;
                try {
                    paymentId = paymentCouponService.processPayment(
                            result.bookingId(), currentUser.getUserId(), "DEPOSIT", "QR", null, null);
                } catch (BusinessException | SQLException payEx) {
                    // Don da tao thanh cong: dua khach toi chi tiet don de bam thanh toan coc lai, khong bao loi dat ban
                    LOGGER.warn("Create deposit QR failed for booking {}", result.bookingId(), payEx);
                    FlashMessageUtil.setWarning(req, "Đã giữ bàn nhưng chưa tạo được mã QR tiền cọc. Vui lòng bấm thanh toán cọc trong "
                            + BookingService.depositPaymentMinutes() + " phút.");
                    resp.sendRedirect(req.getContextPath() + "/booking/detail?id=" + result.bookingId());
                    return;
                }
                FlashMessageUtil.setInfo(req, "Đã giữ bàn cho bạn. Vui lòng chuyển khoản tiền cọc trong "
                        + BookingService.depositPaymentMinutes() + " phút, quá hạn đơn sẽ tự hủy.");
                resp.sendRedirect(req.getContextPath() + "/payments/qr?id=" + paymentId);
                return;
            }

            bookingService.sendConfirmationEmailQuietly(result.bookingId());
            FlashMessageUtil.setSuccess(req, "Đặt bàn thành công! Đơn không cần đặt cọc, bạn thanh toán khi dùng bữa tại nhà hàng.");
            resp.sendRedirect(req.getContextPath() + "/booking/detail?id=" + result.bookingId());
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/booking/create#step-review");
        } catch (SQLException ex) {
            LOGGER.error("Master booking transaction error", ex);
            FlashMessageUtil.setError(req, "Lỗi hệ thống khi tạo đơn đặt bàn. Vui lòng thử lại.");
            resp.sendRedirect(req.getContextPath() + "/booking/create");
        }
    }

    /** Chi ghi de cac truong co gui len (luu tam tung phan khong lam mat cac lua chon khac). */
    private void bindDraft(HttpServletRequest req, BookingDraft draft) {
        draft.setRestaurantId(AppConfig.getPrimaryRestaurantId());
        if (req.getParameter("tableId") != null) {
            draft.setTableId(ValidationUtil.parseIntOrNull(req.getParameter("tableId")));
        }
        if (req.getParameter("bookingDate") != null) {
            LocalDate d = ValidationUtil.parseDateOrNull(req.getParameter("bookingDate"));
            if (d != null) draft.setBookingDate(d);
        }
        if (req.getParameter("arrivalTime") != null) {
            LocalTime t = ValidationUtil.parseTimeOrNull(req.getParameter("arrivalTime"));
            if (t != null) draft.setArrivalTime(t);
        }
        if (req.getParameter("guestCount") != null) {
            draft.setGuestCount(ValidationUtil.parseIntOrDefault(req.getParameter("guestCount"), 2));
        }
        if (req.getParameter("durationHours") != null) {
            BigDecimal dur = ValidationUtil.parseBigDecimalOrNull(req.getParameter("durationHours"));
            if (dur != null) draft.setDurationHours(dur);
        }
    }

    private void handleServicePopupSave(HttpServletRequest req, HttpServletResponse resp,
                                        BookingDraft draft, String action) throws IOException {
        try {
            switch (action) {
                case "saveDecorPopup": {
                    Integer themeId = ValidationUtil.parseIntOrNull(req.getParameter("themeId"));
                    if (themeId != null && themeId > 0) {
                        themeDecorService.applyThemeToDraft(draft, themeId, req.getParameter("themeColorTone"));
                    } else {
                        themeDecorService.clearThemeFromDraft(draft);
                    }
                    Map<Integer, Integer> svcQty = new LinkedHashMap<>();
                    for (String name : Collections.list(req.getParameterNames())) {
                        if (!name.startsWith("svcQty_")) continue;
                        Integer sid = ValidationUtil.parseIntOrNull(name.substring("svcQty_".length()));
                        int q = ValidationUtil.parseIntOrDefault(req.getParameter(name), 0);
                        if (sid != null && q > 0) svcQty.put(sid, q);
                    }
                    Integer decorStyleId = ValidationUtil.parseIntOrNull(req.getParameter("decorStyleId"));
                    String colorTone = ValidationUtil.trimOrNull(req.getParameter("colorTone"));
                    String customText = ValidationUtil.trimOrNull(req.getParameter("customTextContent"));
                    LocalTime deadline = ValidationUtil.parseTimeOrNull(req.getParameter("setupDeadlineTime"));
                    boolean keepSecret = "1".equals(req.getParameter("keepSecret"));
                    if ((themeId == null || themeId <= 0)
                            && (decorStyleId == null || decorStyleId <= 0)
                            && svcQty.isEmpty()
                            && colorTone == null
                            && customText == null
                            && deadline == null) {
                        themeDecorService.clearDecorFromDraft(draft);
                    } else {
                        themeDecorService.applyDecorServicesToDraft(draft, decorStyleId, null,
                                colorTone, null, customText, null, keepSecret, deadline, svcQty, true);
                    }
                    break;
                }
                case "saveCakePopup": {
                    cakeGiftService.applyCakeToDraft(draft,
                            ValidationUtil.parseIntOrNull(req.getParameter("cakeId")),
                            req.getParameter("cakeWrittenText"), null,
                            req.getParameter("candleType"),
                            ValidationUtil.parseTimeOrNull(req.getParameter("cakeServingTime")),
                            req.getParameter("cakeSize"), req.getParameter("cakeFlavor"),
                            req.getParameter("cakeColor"), req.getParameter("cakeSpecialRequest"));
                    break;
                }
                case "saveGiftPopup": {
                    cakeGiftService.applyGiftToDraft(draft,
                            ValidationUtil.parseIntOrNull(req.getParameter("giftId")),
                            req.getParameter("giftCardMessage"),
                            ValidationUtil.parseTimeOrNull(req.getParameter("giftDeliveryTime")),
                            req.getParameter("giftSize"), req.getParameter("giftColorTone"),
                            req.getParameter("giftSpecialRequest"));
                    break;
                }
                case "saveMenuPopup": {
                    Integer comboId = ValidationUtil.parseIntOrNull(req.getParameter("comboId"));
                    Map<Integer, Integer> swaps = new LinkedHashMap<>();
                    Map<Integer, Integer> swapQty = new LinkedHashMap<>();
                    if (comboId != null && comboId > 0) {
                        String prefix = "swap_" + comboId + "_";
                        for (String name : Collections.list(req.getParameterNames())) {
                            if (!name.startsWith(prefix)) continue;
                            Integer orig = ValidationUtil.parseIntOrNull(name.substring(prefix.length()));
                            Integer repl = ValidationUtil.parseIntOrNull(req.getParameter(name));
                            if (orig != null && repl != null && repl > 0 && !repl.equals(orig)) {
                                swaps.put(orig, repl);
                                Integer portions = ValidationUtil.parseIntOrNull(req.getParameter("swapqty_" + comboId + "_" + orig));
                                if (portions != null && portions > 0) swapQty.put(orig, portions);
                            }
                        }
                    }
                    draft.setSwappedComboQty(swapQty);

                    Map<Integer, Integer> extras = new LinkedHashMap<>();
                    String[] itemIds = req.getParameterValues("menuItemId");
                    String[] qtys = req.getParameterValues("menuItemQty");
                    String[] opts = req.getParameterValues("menuItemOption");
                    StringBuilder optSummary = new StringBuilder();
                    if (itemIds != null && qtys != null) {
                        for (int i = 0; i < itemIds.length && i < qtys.length; i++) {
                            Integer id = ValidationUtil.parseIntOrNull(itemIds[i]);
                            int q = ValidationUtil.parseIntOrDefault(qtys[i], 0);
                            if (id != null && q > 0) {
                                extras.merge(id, Math.min(q, 20), Integer::sum);
                                if (opts != null && i < opts.length && opts[i] != null && !opts[i].isBlank()) {
                                    if (optSummary.length() > 0) optSummary.append("; ");
                                    optSummary.append(opts[i].trim());
                                }
                            }
                        }
                    }
                    String baseSeasoning = ValidationUtil.trimOrNull(req.getParameter("seasoningRequest"));
                    String combinedSeasoning = optSummary.length() > 0
                            ? ((baseSeasoning != null ? baseSeasoning + "; " : "") + optSummary)
                            : baseSeasoning;
                    menuComboService.applyMenuToDraft(draft, comboId, swaps, extras,
                            req.getParameter("servingScheduleNote"),
                            req.getParameter("foodAllergies"),
                            "1".equals(req.getParameter("isVegetarian")),
                            req.getParameter("excludedIngredients"),
                            combinedSeasoning);
                    break;
                }
                case "saveSurprisePopup": {
                    surpriseService.applySurpriseToDraft(draft,
                            ValidationUtil.parseIntOrNull(req.getParameter("scriptId")),
                            req.getParameter("songTitle"),
                            req.getParameter("artistName"),
                            req.getParameter("customVideoUrl"),
                            ValidationUtil.parseTimeOrNull(req.getParameter("playTimeSpot")),
                            "1".equals(req.getParameter("useProjector")),
                            req.getParameter("photoServiceType"),
                            ValidationUtil.parseIntOrNull(req.getParameter("photoDurationMinutes")),
                            req.getParameter("secretPasscode"));
                    break;
                }
                default:
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST, "Hành động không hợp lệ.");
                    return;
            }
            JsonResponseUtil.sendSuccess(resp, "Đã cập nhật dịch vụ.", buildPopupPayload(draft));
        } catch (BusinessException | IllegalArgumentException ex) {
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_BAD_REQUEST, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Save popup service error", ex);
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể lưu dịch vụ lúc này.");
        }
    }

    private Map<String, Object> buildPopupPayload(BookingDraft d) {
        BigDecimal decorCost = nz(d.getEstimatedDecorCost());
        BigDecimal cakeCost = nz(d.getCakePrice());
        BigDecimal giftCost = nz(d.getGiftPrice());
        BigDecimal menuCost = nz(d.getEstimatedMenuCost());
        BigDecimal photoFee = nz(d.getPhotographyFee());
        BigDecimal svcTotal = decorCost.add(cakeCost).add(giftCost).add(menuCost).add(photoFee);

        List<String> reviewParts = new ArrayList<>();
        if (d.hasDecorSelection()) reviewParts.add("Trang trí");
        if (d.hasCakeSelection()) reviewParts.add("Bánh");
        if (d.hasGiftSelection()) reviewParts.add("Hoa/quà");
        if (d.hasMenuSelection()) reviewParts.add("Thực đơn");
        if (d.hasSurpriseSelection()) reviewParts.add("Bất ngờ");

        BookingService.LeadRequirement lead = BookingService.leadRequirement(d);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("hasServices", d.hasAnyServiceSelection());
        out.put("decorCost", decorCost);
        out.put("cakeCost", cakeCost);
        out.put("giftCost", giftCost);
        out.put("menuCost", menuCost);
        out.put("photoFee", photoFee);
        out.put("servicesTotal", svcTotal);

        out.put("hasDecor", d.hasDecorSelection());
        out.put("decorThemeName", d.getThemeName());
        out.put("decorStyleName", d.getTableStyle());
        out.put("decorColorTone", d.getColorTone());
        out.put("decorKeepSecret", d.isKeepSecret());
        out.put("decorText", d.getCustomTextContent());
        out.put("decorSvcCount", d.getDecorServiceQuantities() != null ? d.getDecorServiceQuantities().size() : 0);

        out.put("hasCake", d.hasCakeSelection());
        out.put("cakeName", d.getCakeName());
        out.put("cakeText", d.getCakeWrittenText());
        out.put("cakeCandle", d.getCandleType());
        out.put("cakeTime", d.getCakeSurpriseServingTime() != null ? d.getCakeSurpriseServingTime().toString() : null);

        out.put("hasGift", d.hasGiftSelection());
        out.put("giftName", d.getGiftName());
        out.put("giftCardMsg", d.getGiftCardMessage());
        out.put("giftTime", d.getGiftDeliveryTimeSpot() != null ? d.getGiftDeliveryTimeSpot().toString() : null);

        out.put("hasMenu", d.hasMenuSelection());
        out.put("menuComboName", d.getComboName());
        out.put("menuExtrasCount", d.getExtraMenuItemQuantities() != null ? d.getExtraMenuItemQuantities().size() : 0);
        out.put("menuSwapLines", describeSwaps(d));
        out.put("menuSwapSurcharge", nz(d.getComboSwapSurcharge()));
        out.put("menuAllergies", d.getFoodAllergies());
        out.put("menuVegetarian", d.isVegetarian());

        out.put("hasSurprise", d.hasSurpriseSelection());
        out.put("surpriseScriptTitle", d.getScriptTitle());
        out.put("surpriseSongTitle", d.getSongTitle());
        out.put("surprisePhotoLabel", d.getPhotoServiceType() != null ? CodeLabels.of(d.getPhotoServiceType()) : null);
        out.put("surprisePasscode", d.getSecretPasscode());

        out.put("reviewServicesText", reviewParts.isEmpty() ? "Không chọn" : String.join(" · ", reviewParts));
        out.put("minLeadMinutes", lead.minutes());
        out.put("leadLabel", lead.label());
        out.put("leadReason", lead.reason());
        return out;
    }

    private static BigDecimal nz(BigDecimal v) {
        return v != null ? v : BigDecimal.ZERO;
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
