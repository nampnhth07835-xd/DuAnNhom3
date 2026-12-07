package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.entity.BookingPayment;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Booking Operations Controller dung chung cho 2 cong:
 *   - Cong Quan ly: /admin/bookings, /admin/bookings/detail
 *   - Cong Nhan vien: /staff/checkin (don hom nay, tra cuu SDT), /staff/bookings (ban dang phuc vu), /staff/bookings/detail
 *   Nhan vien khong duoc huy don & hoan coc (chi Quan ly).
 *
 *   - GET  /admin/bookings        (list & filter by code/name/phone, status, bookingDate)
 *   - GET  /admin/bookings/detail (complete service bundle, bill, payments, refunds, status controls)
 *   - POST /admin/bookings        (confirm, check-in ARRIVED, COMPLETE, CANCEL+refund, record at-store payment)
 */
@WebServlet(name = "AdminBookingServlet", urlPatterns = {
        "/admin/bookings", "/admin/checkin", "/admin/checkin/detail", "/admin/bookings/detail", "/admin/bookings/new", "/admin/bookings/customer-lookup",
        "/admin/bookings/checkout", "/admin/bookings/checkout/qr", "/admin/bookings/checkout/done",
        "/staff", "/staff/checkin", "/staff/bookings", "/staff/bookings/detail", "/staff/bookings/new", "/staff/bookings/customer-lookup",
        "/staff/bookings/checkout", "/staff/bookings/checkout/qr", "/staff/bookings/checkout/done"
})
public class AdminBookingServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminBookingServlet.class);
    private final BookingService bookingService = new BookingService();
    private final PaymentCouponService paymentCouponService = new PaymentCouponService();
    private final BookingDAO bookingDAO = new BookingDAO();
    private final MenuComboDAO menuComboDAO = new MenuComboDAO();
    private final com.romanticdining.dao.ThemeDecorDAO themeDecorDAO = new com.romanticdining.dao.ThemeDecorDAO();
    private final com.romanticdining.dao.CakeGiftDAO cakeGiftDAO = new com.romanticdining.dao.CakeGiftDAO();
    private final com.romanticdining.dao.SurpriseDAO surpriseDAO = new com.romanticdining.dao.SurpriseDAO();
    private final com.romanticdining.dao.EventOperationsDAO eventOpsDAO = new com.romanticdining.dao.EventOperationsDAO();
    private final com.romanticdining.dao.TableOpsDAO tableOpsDAO = new com.romanticdining.dao.TableOpsDAO();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        String path = req.getServletPath();
        boolean staffPortal = path.startsWith("/staff");
        String base = staffPortal ? "/staff" : "/admin";

        if ("/staff".equals(path)) {
            redirectTo(req, resp, "/staff/checkin");
            return;
        }

        if (path.contains("/bookings/checkout")) {
            handleCheckoutGet(req, resp, path, base, staffPortal);
            return;
        }
        if (path.endsWith("/bookings/new")) {
            showNewBookingForm(req, resp, staffPortal);
            return;
        }
        if (path.endsWith("/bookings/customer-lookup")) {
            lookupCustomer(req, resp);
            return;
        }

        if (path.endsWith("/bookings/detail") || "/admin/checkin/detail".equals(path)) {
            // /admin/bookings/detail (mo tu Quan ly dat ban) va /admin/checkin/detail deu cho Admin THAO TAC DAY DU
            // (check-in, goi mon, len dich vu, gop / tach ban, thanh toan, huy & hoan coc). Chi khac trang quay lai.
            // Phan quyen giu nguyen: Staff chi vao /staff/* (AuthFilter chan /admin/*) va khong duoc huy don / hoan coc.
            boolean fromBookings = "/admin/bookings/detail".equals(path);
            Integer id = getIntOrNull(req, "id");
            if (id == null) {
                redirectTo(req, resp, staffPortal ? "/staff/checkin" : (fromBookings ? "/admin/bookings" : "/admin/checkin"));
                return;
            }
            req.setAttribute("readOnly", false);
            // Sau moi thao tac quay lai dung trang chi tiet dang mo
            req.setAttribute("detailReturn", fromBookings ? "view" : "detail");
            try {
                // Thoi gian dung bua thuc te + phu phi ngoi qua gio (tinh truoc de hoa don ben duoi da gom phi nay)
                req.setAttribute("stayInfo", loadStayInfo(id));
                BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(id, null);
                req.setAttribute("booking", bundle.booking());
                req.setAttribute("bill", bundle.bill());
                req.setAttribute("linkedServices", bundle.linkedServices());
                req.setAttribute("payments", bundle.payments());
                req.setAttribute("refunds", bundle.refunds());
                req.setAttribute("bookingListPath", staffPortal ? "/staff/bookings" : (fromBookings ? "/admin/bookings" : "/admin/checkin"));
                // Goi mon tai ban: danh sach mon da goi + thuc don dang phuc vu
                req.setAttribute("menuLines", menuComboDAO.findBookingMenuLines(id));
                req.setAttribute("menuItems", menuComboDAO.findMenuItems(AppConfig.getPrimaryRestaurantId(),
                        null, null, null, null, "name", true, null));
                req.setAttribute("pendingChecklist", bookingDAO.countIncompleteChecklist(id, false));
                req.setAttribute("checklists", eventOpsDAO.findChecklistsByBooking(id));
                // Goi them banh / qua / trang tri tai ban (chi khi don da xac nhan hoac khach dang ngoi)
                String stNow = bundle.booking().getBookingStatus();
                if ("CONFIRMED".equalsIgnoreCase(stNow) || "ARRIVED".equalsIgnoreCase(stNow)) {
                    try {
                        req.setAttribute("addCakes", cakeGiftDAO.findCakes(null, null, null, null, null, null));
                        req.setAttribute("addGifts", cakeGiftDAO.findGifts(null, null, null, null));
                        req.setAttribute("addThemes", themeDecorDAO.findAllThemes(null, null));
                        req.setAttribute("addDecorStyles", themeDecorDAO.findAllDecorStyles(true));
                    } catch (SQLException ex) {
                        LOGGER.warn("Load add-service catalogs failed for booking {}", id, ex);
                    }
                }
                // Gop / tach ban
                try {
                    req.setAttribute("extraTables", tableOpsDAO.findExtraTables(id));
                    String st = bundle.booking().getBookingStatus();
                    if ("CONFIRMED".equalsIgnoreCase(st) || "ARRIVED".equalsIgnoreCase(st)) {
                        req.setAttribute("freeTables", tableOpsDAO.findFreeTablesForBooking(id));
                        req.setAttribute("mergeCandidates", tableOpsDAO.findMergeCandidates(id));
                    }
                    // Check-in co the doi sang ban trong khac
                    if ("CONFIRMED".equalsIgnoreCase(st) || "PENDING".equalsIgnoreCase(st)) {
                        req.setAttribute("checkinTables", tableOpsDAO.findCheckinTablesForBooking(id));
                    }
                } catch (SQLException tableOpsEx) {
                    LOGGER.warn("Load merge/split data failed: {}", tableOpsEx.getMessage());
                }
                forwardAdminView(req, resp, "/WEB-INF/views/admin/booking-detail.jsp",
                        staffPortal ? "staff-bookings" : (fromBookings ? "bookings" : "checkin"),
                        "Đơn " + bundle.booking().getBookingCode() + (staffPortal ? " | L'Amour Staff" : " | L'Amour Ops"),
                        "Chi tiết đơn đặt bàn " + bundle.booking().getBookingCode(),
                        bundle.booking().getRestaurantName() + " · Bàn " + bundle.booking().getTableNumber());
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Admin booking detail error", ex,
                        "Lỗi tải chi tiết đơn đặt bàn.");
                redirectTo(req, resp, base + (staffPortal ? "/bookings" : "/checkin"));
            }
            return;
        }

        // Quay le tan: so do ban + khach sap den + ban dang phuc vu (noi thao tac cac luong dat ban)
        if ("/staff/checkin".equals(path) || "/admin/checkin".equals(path)) {
            showCheckinDesk(req, resp, staffPortal);
            return;
        }
        // Nhan vien phuc vu: cac ban dang co khach, con mon / dich vu nao chua len, con bao nhieu tien
        if ("/staff/bookings".equals(path)) {
            showServingTables(req, resp);
            return;
        }

        // Quan ly dat ban (Admin): CHI tra cuu danh sach don; so lieu tong hop nam o trang Thong ke
        String keyword = getStr(req, "keyword");
        String status = getStr(req, "status");
        LocalDate bookingDate = getDate(req, "bookingDate");
        String channel = getStr(req, "channel");
        LocalDate today = LocalDate.now();
        try {
            java.util.List<com.romanticdining.entity.Booking> all =
                    bookingService.findAllAdminBookings(keyword, status, bookingDate, channel);
            // Muc 1: don hom nay (theo gio den); Muc 2: tat ca don con lai (moi nhat truoc)
            java.util.List<com.romanticdining.entity.Booking> todayList = all.stream()
                    .filter(b -> today.equals(b.getBookingDate())).sorted(BY_DATE_TIME).toList();
            java.util.List<com.romanticdining.entity.Booking> others = all.stream()
                    .filter(b -> !today.equals(b.getBookingDate())).toList();
            req.setAttribute("todayBookings", todayList);
            req.setAttribute("bookings", others);
            req.setAttribute("bookingTotal", all.size());
            // So lieu nhanh cua hom nay (khong phu thuoc bo loc)
            java.util.List<com.romanticdining.entity.Booking> todayAll = bookingService.findAllAdminBookings(null, null, today);
            java.util.Map<String, Long> todayStats = new java.util.LinkedHashMap<>();
            todayStats.put("total", (long) todayAll.size());
            for (String st : new String[]{"PENDING", "CONFIRMED", "ARRIVED", "COMPLETED", "CANCELLED"}) {
                todayStats.put(st, todayAll.stream().filter(b -> st.equalsIgnoreCase(b.getBookingStatus())).count());
            }
            req.setAttribute("todayStats", todayStats);
        } catch (SQLException ex) {
            LOGGER.error("Admin booking list error", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách đơn đặt bàn.");
        }
        req.setAttribute("keyword", keyword);
        req.setAttribute("todayDate", LocalDate.now());
        req.setAttribute("statusFilter", status);
        req.setAttribute("channelFilter", channel == null ? "" : channel.toUpperCase());
        req.setAttribute("bookingDateFilter", bookingDate != null ? bookingDate.toString() : "");
        req.setAttribute("bookingListPath", path);
        forwardAdminView(req, resp, "/WEB-INF/views/admin/bookings.jsp", "bookings",
                "Quản lý đặt bàn | L'Amour Ops",
                "Quản lý đặt bàn",
                "Tra cứu toàn bộ đơn đặt bàn (chỉ xem). Thao tác check-in, đặt bàn, thanh toán ở mục Check-in & đặt bàn.");
    }

    private static final java.util.Comparator<com.romanticdining.entity.Booking> BY_DATE_TIME =
            java.util.Comparator.comparing(com.romanticdining.entity.Booking::getBookingDate,
                            java.util.Comparator.nullsLast(java.util.Comparator.naturalOrder()))
                    .thenComparing(com.romanticdining.entity.Booking::getDisplayTime,
                            java.util.Comparator.nullsLast(java.util.Comparator.naturalOrder()));

    /**
     * Man hinh quay check-in (dung chung Admin / Nhan vien):
     *  - So do ban theo tang tai ngay / gio dang xem (trong, cho coc, da dat, khach dang ngoi, bao tri)
     *  - Tim nhanh khach theo SDT / ma don
     *  - Khach sap den trong ngay (cho xac nhan / cho coc / da xac nhan) -> check-in ngay tren danh sach
     *  - Ban dang phuc vu (da check-in) -> len do, thanh toan, hoan tat
     */
    private void showCheckinDesk(HttpServletRequest req, HttpServletResponse resp, boolean staffPortal)
            throws ServletException, IOException {
        LocalDate date = getDate(req, "date");
        if (date == null) date = LocalDate.now();
        java.time.LocalTime time = getTime(req, "time");
        if (time == null) time = java.time.LocalTime.now().withSecond(0).withNano(0);
        String keyword = getStr(req, "keyword");

        FloorMapServlet.populateFloorMap(req, date, time);
        try {
            java.util.List<com.romanticdining.entity.Booking> day = bookingService.findAllAdminBookings(null, null, date);
            // Khach sap den: don trong ngay dang xem + don cua hom sau trong vong 24 gio toi (quan mo qua dem)
            final java.time.LocalTime until = time;
            java.util.List<com.romanticdining.entity.Booking> arrivals = java.util.stream.Stream.concat(
                            day.stream(),
                            bookingService.findAllAdminBookings(null, null, date.plusDays(1)).stream()
                                    .filter(b -> b.getDisplayTime() != null && b.getDisplayTime().isBefore(until)))
                    .filter(b -> "PENDING".equalsIgnoreCase(b.getBookingStatus()) || "CONFIRMED".equalsIgnoreCase(b.getBookingStatus()))
                    .sorted(BY_DATE_TIME).toList();
            java.util.List<com.romanticdining.entity.Booking> serving = bookingService.findAllAdminBookings(null, "ARRIVED", null)
                    .stream().sorted(BY_DATE_TIME).toList();
            long doneCount = day.stream().filter(b -> "COMPLETED".equalsIgnoreCase(b.getBookingStatus())).count();

            java.util.List<com.romanticdining.entity.Booking> results = null;
            if (keyword != null) {
                LocalDate today = LocalDate.now();
                results = bookingService.findAllAdminBookings(keyword, null, null).stream()
                        .filter(b -> !"CANCELLED".equalsIgnoreCase(b.getBookingStatus())
                                && !"COMPLETED".equalsIgnoreCase(b.getBookingStatus()))
                        .filter(b -> "ARRIVED".equalsIgnoreCase(b.getBookingStatus())
                                || (b.getBookingDate() != null && !b.getBookingDate().isBefore(today)))
                        .sorted(BY_DATE_TIME).limit(30).toList();
            }

            // So hang muc (mon / trang tri / banh / qua...) chua len cho tung don
            java.util.Map<Integer, Integer> pendingServices = new java.util.HashMap<>();
            java.util.Map<Integer, Integer> pendingDecor = new java.util.HashMap<>();
            for (com.romanticdining.entity.Booking b : serving) {
                pendingServices.put(b.getBookingId(), bookingDAO.countIncompleteChecklist(b.getBookingId(), false));
            }
            for (com.romanticdining.entity.Booking b : arrivals) {
                pendingDecor.put(b.getBookingId(), bookingDAO.countIncompleteChecklist(b.getBookingId(), true));
            }
            // Check-in doi ban: ban trong hop le cho tung don check-in duoc hom nay (danh sach + panel so do ban)
            java.util.Map<Integer, java.util.List<java.util.Map<String, Object>>> checkinTables = new java.util.LinkedHashMap<>();
            LocalDate todayDesk = LocalDate.now();
            java.util.List<com.romanticdining.entity.Booking> candidates = new java.util.ArrayList<>(arrivals);
            if (results != null) candidates.addAll(results);
            for (com.romanticdining.entity.Booking b : candidates) {
                if (checkinTables.containsKey(b.getBookingId()) || b.isAwaitingDeposit()
                        || !todayDesk.equals(b.getBookingDate())
                        || !("PENDING".equalsIgnoreCase(b.getBookingStatus()) || "CONFIRMED".equalsIgnoreCase(b.getBookingStatus()))) continue;
                try {
                    checkinTables.put(b.getBookingId(), tableOpsDAO.findCheckinTablesForBooking(b.getBookingId()));
                } catch (SQLException tblEx) {
                    LOGGER.warn("Load check-in tables failed for booking {}: {}", b.getBookingId(), tblEx.getMessage());
                }
            }
            req.setAttribute("checkinTables", checkinTables);
            req.setAttribute("checkinTablesJson", new com.google.gson.Gson().toJson(checkinTables).replace("</", "<\\/"));

            req.setAttribute("arrivals", arrivals);
            req.setAttribute("serving", serving);
            req.setAttribute("searchResults", results);
            req.setAttribute("doneCount", doneCount);
            req.setAttribute("pendingServices", pendingServices);
            req.setAttribute("pendingDecor", pendingDecor);
        } catch (SQLException ex) {
            LOGGER.error("Check-in desk load error", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách khách.");
        }
        // Tim bang SDT -> dien san SDT vao o check-in (nhan vien da doi chieu voi khach khi tim)
        boolean phoneSearch = keyword != null && keyword.replaceAll("[\\s.\\-+]", "").matches("\\d{8,12}");
        req.setAttribute("keyword", keyword);
        req.setAttribute("phoneSearch", phoneSearch);
        req.setAttribute("todayDate", LocalDate.now());
        req.setAttribute("bookingListPath", staffPortal ? "/staff/checkin" : "/admin/checkin");
        forwardAdminView(req, resp, "/WEB-INF/views/admin/checkin.jsp", "checkin",
                staffPortal ? "Quầy check-in | L'Amour Staff" : "Check-in & đặt bàn | L'Amour Ops",
                staffPortal ? "Quầy check-in & sơ đồ bàn" : "Check-in & đặt bàn",
                "Sơ đồ bàn trực tiếp, khách sắp đến và bàn đang phục vụ");
    }

    /** Nhan vien phuc vu: danh sach ban dang co khach kem tien do len mon / dich vu va so tien con lai. */
    private void showServingTables(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        try {
            java.util.List<com.romanticdining.entity.Booking> serving = bookingService.findAllAdminBookings(null, "ARRIVED", null)
                    .stream().sorted(BY_DATE_TIME).toList();
            java.util.Map<Integer, java.util.List<com.romanticdining.entity.EventPrepChecklist>> todo = new java.util.HashMap<>();
            java.util.Map<Integer, java.util.List<com.romanticdining.entity.EventPrepChecklist>> done = new java.util.HashMap<>();
            java.util.Map<Integer, Integer> total = new java.util.HashMap<>();
            for (com.romanticdining.entity.Booking b : serving) {
                java.util.List<com.romanticdining.entity.EventPrepChecklist> all = eventOpsDAO.findChecklistsByBooking(b.getBookingId());
                todo.put(b.getBookingId(), all.stream().filter(c -> !c.isCompleted()).toList());
                done.put(b.getBookingId(), all.stream().filter(com.romanticdining.entity.EventPrepChecklist::isCompleted).toList());
                total.put(b.getBookingId(), all.size());
            }
            req.setAttribute("serving", serving);
            req.setAttribute("todoByBooking", todo);
            // Tien do "x/y dich vu da len" + danh sach muc da len (de hoan tac khi bam nham)
            req.setAttribute("doneByBooking", done);
            req.setAttribute("totalByBooking", total);
        } catch (SQLException ex) {
            LOGGER.error("Serving tables load error", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách bàn đang phục vụ.");
        }
        req.setAttribute("todayDate", LocalDate.now());
        req.setAttribute("bookingListPath", "/staff/bookings");
        forwardAdminView(req, resp, "/WEB-INF/views/admin/serving.jsp", "staff-bookings",
                "Bàn đang phục vụ | L'Amour Staff", "Bàn đang phục vụ",
                "Các bàn khách đang ngồi: món & dịch vụ còn phải lên và số tiền còn phải thu");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String path = req.getServletPath();
        boolean staffPortal = path.startsWith("/staff");
        String base = staffPortal ? "/staff" : "/admin";
        String action = getStr(req, "action");
        Integer bookingId = getIntOrNull(req, "bookingId");
        String returnTo = getStr(req, "returnTo");

        // Dat ban tai quay (WALK_IN) / Quan ly dat ban cho khach (ADMIN) -> mo ngay chi tiet don de len mon / thanh toan
        if ("counterBooking".equals(action)) {
            try {
                BookingDraft draft = new BookingDraft();
                draft.setRestaurantId(AppConfig.getPrimaryRestaurantId());
                draft.setTableId(getIntOrNull(req, "tableId"));
                draft.setBookingDate(getDate(req, "bookingDate"));
                draft.setArrivalTime(getTime(req, "arrivalTime"));
                draft.setGuestCount(getInt(req, "guestCount", 2));
                BigDecimal dur = getDecimal(req, "durationHours");
                draft.setDurationHours(dur != null ? dur : BigDecimal.valueOf(BookingService.defaultStayHours()));
                bindServices(req, draft);
                // Cong Nhan vien = Dat ban nhanh tai quay; Cong Quan ly = Dat ban cho khach (khach da co tai khoan)
                String channel = staffPortal ? "WALK_IN" : "ADMIN";
                boolean skipDeposit = "NONE".equals(getStr(req, "depositMode"));

                BookingService.CounterBookingResult r = bookingService.createCounterBooking(channel,
                        getStr(req, "customerName"), getStr(req, "customerPhone"), getStr(req, "customerEmail"),
                        draft, getStr(req, "partnerName"), getStr(req, "specialNotes"), skipDeposit);

                if (r.walkIn()) {
                    // Dat nhanh tai quay: khach vao an ngay, khong coc -> mo thang hoa don de thanh toan
                    FlashMessageUtil.setSuccess(req, "Đã đặt bàn và check-in cho khách. Lên món, dịch vụ rồi thanh toán.");
                    redirectTo(req, resp, base + "/bookings/checkout?id=" + r.bookingId());
                    return;
                }
                if (r.depositRequired()) {
                    // Khach o nha goi dien dat ho: tao ma QR coc, gui email kem link thanh toan coc (10 phut)
                    BookingPayment qr = paymentCouponService.createDepositQrForCounter(r.bookingId(), actorId);
                    String link = QrPaymentServlet.buildLanConfirmUrl(req, qr.getTransactionCode());
                    boolean sent = r.emailTo() != null && bookingService.sendConfirmationEmailQuietly(r.bookingId(), r.emailTo(), link);
                    FlashMessageUtil.setSuccess(req, "Đã giữ bàn. Khách cần chuyển khoản cọc trong "
                            + BookingService.depositPaymentMinutes() + " phút" + (sent ? " (đã gửi link thanh toán qua email " + r.emailTo() + ")." : "."));
                    if (!sent) {
                        FlashMessageUtil.setWarning(req, "Chưa gửi được email cho khách (kiểm tra cấu hình SMTP). Hãy cho khách quét mã QR trên màn hình.");
                    }
                    redirectTo(req, resp, base + "/bookings/checkout/qr?paymentId=" + qr.getPaymentId());
                    return;
                }
                boolean sent = r.emailTo() != null && bookingService.sendConfirmationEmailQuietly(r.bookingId(), r.emailTo());
                FlashMessageUtil.setSuccess(req, "Đã đặt bàn và xác nhận đơn cho khách" + (sent ? ", đã gửi email tới " + r.emailTo() + "." : "."));
                if (!sent) {
                    FlashMessageUtil.setWarning(req, "Chưa gửi được email xác nhận (kiểm tra cấu hình SMTP). Có thể bấm \"Gửi lại email\" trong chi tiết đơn.");
                }
                redirectTo(req, resp, opsDetail(staffPortal) + r.bookingId());
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Counter booking failed", ex, "Lỗi đặt bàn cho khách.");
                redirectTo(req, resp, base + "/bookings/new");
            }
            return;
        }

        try {
            if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");

            if ("updateStatus".equals(action)) {
                String newStatus = req.getParameter("bookingStatus");
                if (staffPortal && "CANCELLED".equalsIgnoreCase(newStatus)) {
                    throw new BusinessException("Nhân viên không có quyền hủy đơn. Vui lòng liên hệ Quản lý.");
                }
                // Hoan tat don khi van con dich vu chua len -> phai xac nhan ro (form gui kem confirmPendingServices=1)
                if ("COMPLETED".equalsIgnoreCase(newStatus) && !"1".equals(getStr(req, "confirmPendingServices"))) {
                    int pending = bookingDAO.countIncompleteChecklist(bookingId, false);
                    if (pending > 0) {
                        throw new BusinessException("Đơn còn " + pending + " dịch vụ chưa lên cho khách. Mở chi tiết đơn để lên nốt dịch vụ"
                                + " hoặc xác nhận hoàn tất dù còn dịch vụ chưa làm.");
                    }
                }
                // Check-in co the doi sang ban trong khac (targetTableId); ban cu de bao lai cho nhan vien
                Integer targetTableId = "ARRIVED".equalsIgnoreCase(newStatus) ? getIntOrNull(req, "targetTableId") : null;
                com.romanticdining.entity.Booking before = targetTableId != null ? bookingDAO.findBookingById(bookingId) : null;
                bookingService.updateBookingStatusByStaff(bookingId, newStatus, actorId, getStr(req, "confirmPhone"), targetTableId);
                String movedFrom = before != null && before.getTableId() != targetTableId ? before.getTableNumber() : null;
                String label = switch (newStatus == null ? "" : newStatus.toUpperCase()) {
                    case "CONFIRMED" -> "Đã xác nhận đơn";
                    case "ARRIVED" -> "Đã check-in khách vào bàn";
                    case "COMPLETED" -> "Đã hoàn tất đơn";
                    case "CANCELLED" -> "Đã hủy đơn";
                    default -> "Đã cập nhật đơn";
                };
                com.romanticdining.entity.Booking updated = bookingDAO.findBookingById(bookingId);
                FlashMessageUtil.setSuccess(req, label + (updated != null ? " " + updated.getBookingCode()
                        + ("ARRIVED".equalsIgnoreCase(newStatus) ? " · bàn " + updated.getTableNumber()
                                + (movedFrom != null ? " (đổi từ bàn " + movedFrom + ", đã tính lại phụ phí bàn)" : "") : "") : "") + ".");
                // Trang tri phai xong truoc khi khach vao ban
                if ("ARRIVED".equalsIgnoreCase(newStatus) && bookingDAO.countIncompleteChecklist(bookingId, true) > 0) {
                    FlashMessageUtil.setWarning(req, "Khách đã check-in nhưng phần trang trí bàn chưa hoàn tất. Cần hoàn thiện ngay!");
                }

            } else if ("completeService".equals(action) || "undoService".equals(action)) {
                // CONFIRMED: chi danh dau "da chuan bi truoc" (trang tri, banh...); ARRIVED: "da len cho khach".
                // Hoan tac (undoService) khi bam nham, mien la don chua hoan tat / huy.
                boolean undo = "undoService".equals(action);
                com.romanticdining.entity.Booking bk = bookingDAO.findBookingById(bookingId);
                if (bk == null) throw new BusinessException("Không tìm thấy đơn đặt bàn.");
                String st = bk.getBookingStatus() == null ? "" : bk.getBookingStatus().toUpperCase();
                if (!"CONFIRMED".equals(st) && !"ARRIVED".equals(st)) {
                    throw new BusinessException(undo
                            ? "Đơn " + bk.getBookingCode() + " đã kết thúc, không thể hoàn tác dịch vụ."
                            : "Đơn " + bk.getBookingCode() + " chưa được xác nhận, chưa thể lên dịch vụ.");
                }
                Integer checklistId = getIntOrNull(req, "checklistId");
                if (checklistId == null) throw new BusinessException("Thiếu hạng mục dịch vụ.");
                com.romanticdining.entity.EventPrepChecklist item = eventOpsDAO.findChecklistsByBooking(bookingId).stream()
                        .filter(c -> c.getChecklistId() == checklistId).findFirst().orElse(null);
                if (item == null) throw new BusinessException("Hạng mục không thuộc đơn này.");
                if (undo) {
                    if (!item.isCompleted()) throw new BusinessException("Hạng mục \"" + item.getItemName() + "\" chưa được đánh dấu.");
                    eventOpsDAO.toggleChecklistItem(checklistId, false, actorId);
                    FlashMessageUtil.setSuccess(req, "Đã hoàn tác: \"" + item.getItemName() + "\" chuyển lại thành chưa lên.");
                } else {
                    if (item.isCompleted()) throw new BusinessException("Hạng mục \"" + item.getItemName() + "\" đã được đánh dấu trước đó.");
                    eventOpsDAO.toggleChecklistItem(checklistId, true, actorId);
                    FlashMessageUtil.setSuccess(req, "ARRIVED".equals(st)
                            ? "Đã lên cho khách: " + item.getItemName() + "."
                            : "Đã chuẩn bị trước: " + item.getItemName() + " (khách chưa check-in).");
                    notifyIfBookingFinished(req, bookingId, actorId);
                }

            } else if ("completeAllServices".equals(action)) {
                com.romanticdining.entity.Booking bk = bookingDAO.findBookingById(bookingId);
                if (bk == null || !"ARRIVED".equalsIgnoreCase(bk.getBookingStatus())) {
                    throw new BusinessException("Khách chưa check-in, chưa thể lên đồ cho khách. Chỉ có thể đánh dấu chuẩn bị trước từng mục.");
                }
                bookingDAO.completeAllServices(bookingId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lên đầy đủ món ăn và dịch vụ cho khách.");
                notifyIfBookingFinished(req, bookingId, actorId);

            } else if ("updateMenuItemQty".equals(action)) {
                int delta = getInt(req, "delta", 0);
                int newQty;
                try {
                    newQty = menuComboDAO.updateExtraItemQuantityByStaff(bookingId, getInt(req, "detailId", 0), delta, actorId);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                FlashMessageUtil.setSuccess(req, newQty == 0 ? "Đã hủy món khỏi đơn." : "Đã cập nhật số lượng: " + newQty + " phần.");

            } else if ("addServices".equals(action)) {
                // Goi them banh / hoa & qua / trang tri khi don da xac nhan hoac khach dang ngoi -> cong thang vao hoa don
                BookingDraft extra = new BookingDraft();
                extra.setThemeId(getIntOrNull(req, "themeId"));
                extra.setDecorStyleId(getIntOrNull(req, "decorStyleId"));
                if (extra.getThemeId() != null || extra.getDecorStyleId() != null) {
                    extra.setCustomTextContent(getStr(req, "decorText"));
                }
                extra.setCakeId(getIntOrNull(req, "cakeId"));
                extra.setCakeWrittenText(getStr(req, "cakeWrittenText"));
                extra.setGiftId(getIntOrNull(req, "giftId"));
                extra.setGiftCardMessage(getStr(req, "giftCardMessage"));
                java.util.List<String> added;
                try {
                    added = bookingDAO.addServicesDuringStay(bookingId, extra, actorId);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                FlashMessageUtil.setSuccess(req, "Đã thêm " + String.join(", ", added)
                        + " vào hóa đơn. Thu thêm khi khách thanh toán.");

            } else if ("resendEmail".equals(action)) {
                // Gui lai email xac nhan (vd. sau khi da len them mon / dich vu cho khach)
                if (bookingService.sendConfirmationEmailQuietly(bookingId)) {
                    FlashMessageUtil.setSuccess(req, "Đã gửi lại email xác nhận đặt bàn cho khách.");
                } else {
                    FlashMessageUtil.setWarning(req, "Không gửi được email: khách chưa có email thật hoặc SMTP chưa được cấu hình.");
                }

            } else if ("addMenuItem".equals(action)) {
                try {
                    menuComboDAO.addExtraItemByStaff(bookingId, getInt(req, "itemId", 0), getInt(req, "quantity", 1), actorId);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                FlashMessageUtil.setSuccess(req, "Đã gọi thêm món cho bàn.");

            } else if ("removeMenuItem".equals(action)) {
                try {
                    menuComboDAO.removeExtraItemByStaff(bookingId, getInt(req, "detailId", 0), actorId);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                FlashMessageUtil.setSuccess(req, "Đã xóa món.");

            } else if ("applyCoupon".equals(action)) {
                BigDecimal discount = paymentCouponService.applyCouponToBooking(bookingId, getStr(req, "couponCode"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã áp mã giảm " + String.format("%,d", discount.longValue()).replace(',', '.') + "đ.");

            } else if ("counterPay".equals(action)) {
                PaymentCouponService.CounterPaymentResult r = paymentCouponService.processCounterPayment(
                        bookingId, getStr(req, "paymentMethod"), getDecimal(req, "cashReceived"), actorId);
                if ("QR".equals(r.method())) {
                    redirectTo(req, resp, base + "/bookings/checkout/qr?paymentId=" + r.paymentId());
                } else {
                    redirectTo(req, resp, base + "/bookings/checkout/done?id=" + bookingId + "&paymentId=" + r.paymentId());
                }
                return;

            } else if ("cancelWithRefund".equals(action)) {
                if (staffPortal) {
                    throw new BusinessException("Nhân viên không có quyền hủy đơn và hoàn cọc. Vui lòng liên hệ Quản lý.");
                }
                bookingService.cancelBooking(bookingId, null, req.getParameter("cancellationReason"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã hủy đơn #" + bookingId + ", giải phóng bàn và tạo phiếu hoàn cọc.");

            } else if ("addExtraTable".equals(action) || "removeExtraTable".equals(action)
                    || "mergeBooking".equals(action) || "splitBooking".equals(action)) {
                handleTableOperation(req, action, bookingId, actorId);

            } else if ("recordStorePayment".equals(action)) {
                String method = req.getParameter("paymentMethod");
                BigDecimal amount = getDecimal(req, "amount");
                paymentCouponService.processPayment(
                        bookingId, null, "REMAINING_AT_STORE", method, amount, actorId);
                FlashMessageUtil.setSuccess(req, "Đã ghi nhận thanh toán trực tiếp tại nhà hàng.");
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin booking operation failed", ex,
                    "Lỗi cập nhật đơn đặt bàn.");
        }

        if ("floormap".equals(returnTo)) {
            String d = getStr(req, "mapDate");
            String t = getStr(req, "mapTime");
            redirectTo(req, resp, base + "/checkin" + (d != null ? "?date=" + d + (t != null ? "&time=" + t : "") : ""));
        } else if ("checkin".equals(returnTo)) {
            String kw = getStr(req, "keyword");
            redirectTo(req, resp, base + "/checkin" + (kw != null
                    ? "?keyword=" + java.net.URLEncoder.encode(kw, java.nio.charset.StandardCharsets.UTF_8) : ""));
        } else if ("serving".equals(returnTo)) {
            redirectTo(req, resp, "/staff/bookings");
        } else if (("checkout".equals(returnTo) || "counterPay".equals(action)) && bookingId != null) {
            redirectTo(req, resp, base + "/bookings/checkout?id=" + bookingId);
        } else if ("view".equals(returnTo) && bookingId != null && !staffPortal) {
            // Len mon / dich vu ngay tren trang xem don cua Quan ly dat ban -> o lai trang do
            redirectTo(req, resp, "/admin/bookings/detail?id=" + bookingId);
        } else if ("detail".equals(returnTo) && bookingId != null) {
            redirectTo(req, resp, opsDetail(staffPortal) + bookingId);
        } else if (bookingId != null && path.endsWith("/bookings")) {
            // Thao tac tren 1 don ma khong noi quay ve dau -> mo trang thao tac cua don do
            redirectTo(req, resp, opsDetail(staffPortal) + bookingId);
        } else if (path.endsWith("/bookings/detail")) {
            redirectTo(req, resp, base + (staffPortal ? "/bookings" : "/checkin"));
        } else {
            redirectTo(req, resp, path);
        }
    }

    /** Gop ban / tach ban / gop don - hoa don cac don lien quan duoc tinh lai trong cung transaction. */
    private void handleTableOperation(HttpServletRequest req, String action, int bookingId, int actorId)
            throws Exception {
        try {
            switch (action) {
                case "addExtraTable" -> {
                    tableOpsDAO.addExtraTable(bookingId, getInt(req, "tableId", 0), actorId);
                    FlashMessageUtil.setSuccess(req, "Đã gộp thêm bàn vào đơn, phụ phí bàn đã cộng vào hóa đơn.");
                }
                case "removeExtraTable" -> {
                    tableOpsDAO.removeExtraTable(bookingId, getInt(req, "tableId", 0), actorId);
                    FlashMessageUtil.setSuccess(req, "Đã trả lại bàn gộp và cập nhật hóa đơn.");
                }
                case "mergeBooking" -> {
                    tableOpsDAO.mergeBookings(bookingId, getInt(req, "sourceBookingId", 0), actorId);
                    FlashMessageUtil.setSuccess(req, "Đã gộp đơn: bàn, món, dịch vụ và các khoản đã thanh toán được gom về một hóa đơn.");
                }
                case "splitBooking" -> {
                    java.util.Map<Integer, Integer> qty = new java.util.LinkedHashMap<>();
                    String[] ids = req.getParameterValues("detailId");
                    String[] qs = req.getParameterValues("moveQty");
                    if (ids != null && qs != null) {
                        for (int i = 0; i < ids.length && i < qs.length; i++) {
                            Integer id = com.romanticdining.util.ValidationUtil.parseIntOrNull(ids[i]);
                            Integer q = com.romanticdining.util.ValidationUtil.parseIntOrNull(qs[i]);
                            if (id != null && q != null && q > 0) qty.put(id, q);
                        }
                    }
                    int newId = tableOpsDAO.splitBooking(bookingId, getInt(req, "tableId", 0),
                            getInt(req, "guestCount", 1), qty, actorId);
                    com.romanticdining.entity.Booking nb = bookingDAO.findBookingById(newId);
                    FlashMessageUtil.setSuccess(req, "Đã tách bàn thành đơn mới " + (nb != null ? nb.getBookingCode() : "#" + newId)
                            + " với hóa đơn riêng.");
                }
                default -> throw new BusinessException("Thao tác không hợp lệ.");
            }
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
    }

    /**
     * Thanh toan tai quay:
     *  /checkout       : xem hoa don, chon voucher cua khach, chon Tien mat / QR, buoc xac nhan trung gian
     *  /checkout/qr    : hien ma QR cua quan, cho khach quet & xac nhan tren dien thoai (tu dong cap nhat)
     *  /checkout/done  : ket qua thanh toan, tien thoi, in hoa don; canh bao neu dich vu chua hoan tat
     */
    private void handleCheckoutGet(HttpServletRequest req, HttpServletResponse resp, String path, String base,
                                   boolean staffPortal) throws ServletException, IOException {
        String title = staffPortal ? " | L'Amour Staff" : " | L'Amour Ops";
        String sidebar = staffPortal ? "staff-payments" : "payments";
        try {
            if (path.endsWith("/checkout/qr")) {
                Integer paymentId = getIntOrNull(req, "paymentId");
                BookingPayment p = paymentId != null ? paymentCouponService.getPaymentById(paymentId) : null;
                if (p == null) {
                    redirectError(req, resp, base + (staffPortal ? "/bookings" : "/checkin"), "Không tìm thấy giao dịch.");
                    return;
                }
                String confirmUrl = QrPaymentServlet.buildLanConfirmUrl(req, p.getTransactionCode());
                req.setAttribute("payment", p);
                req.setAttribute("confirmUrl", confirmUrl);
                req.setAttribute("qrImageUrl", "https://api.qrserver.com/v1/create-qr-code/?size=260x260&data="
                        + java.net.URLEncoder.encode(confirmUrl, java.nio.charset.StandardCharsets.UTF_8));
                setBankAttributes(req);
                forwardAdminView(req, resp, "/WEB-INF/views/admin/checkout-qr.jsp", sidebar,
                        "Quét QR" + title, "Khách quét mã QR để chuyển khoản", null);
                return;
            }

            Integer id = getIntOrNull(req, "id");
            if (id == null) {
                redirectTo(req, resp, base + (staffPortal ? "/bookings" : "/checkin"));
                return;
            }

            if (path.endsWith("/checkout/done")) {
                Integer paymentId = getIntOrNull(req, "paymentId");
                BookingPayment p = paymentId != null ? paymentCouponService.getPaymentById(paymentId) : null;
                boolean completed = bookingDAO.completeIfFullyPaidAndServed(id, getCurrentUserId(req));
                BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(id, null);
                req.setAttribute("booking", bundle.booking());
                req.setAttribute("bill", bundle.bill());
                req.setAttribute("payment", p);
                req.setAttribute("servicesDone", completed);
                req.setAttribute("pendingChecklist", bookingDAO.countIncompleteChecklist(id, false));
                forwardAdminView(req, resp, "/WEB-INF/views/admin/checkout-done.jsp", sidebar,
                        "Thanh toán thành công" + title, "Thanh toán thành công", null);
                return;
            }

            req.setAttribute("stayInfo", loadStayInfo(id));
            BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(id, null);
            req.setAttribute("booking", bundle.booking());
            req.setAttribute("bill", bundle.bill());
            req.setAttribute("payments", bundle.payments());
            req.setAttribute("menuLines", menuComboDAO.findBookingMenuLines(id));
            req.setAttribute("coupons", paymentCouponService.getCouponsForBooking(bundle.booking(), bundle.bill()));
            req.setAttribute("pendingChecklist", bookingDAO.countIncompleteChecklist(id, false));
            setBankAttributes(req);
            forwardAdminView(req, resp, "/WEB-INF/views/admin/checkout.jsp", sidebar,
                    "Thanh toán " + bundle.booking().getBookingCode() + title,
                    "Thanh toán đơn " + bundle.booking().getBookingCode(),
                    "Bàn " + bundle.booking().getTableNumber() + " · " + bundle.booking().getBookerName());
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Checkout page error", ex, "Không thể mở trang thanh toán.");
            redirectTo(req, resp, base + (staffPortal ? "/bookings" : "/checkin"));
        }
    }

    /** Da thanh toan du + len het dich vu -> tu dong hoan tat don va nhac in hoa don. */
    private void notifyIfBookingFinished(HttpServletRequest req, int bookingId, int actorId) throws SQLException {
        com.romanticdining.entity.Booking before = bookingDAO.findBookingById(bookingId);
        if (before == null || !"ARRIVED".equalsIgnoreCase(before.getBookingStatus())) return;
        if (bookingDAO.completeIfFullyPaidAndServed(bookingId, actorId)) {
            FlashMessageUtil.setSuccess(req, "Khách đã thanh toán đủ và đã lên hết dịch vụ: đơn " + before.getBookingCode()
                    + " đã HOÀN TẤT. Có thể in hóa đơn chi tiết cho khách.");
        } else if (before.getRemainingAmount().signum() > 0 && bookingDAO.countIncompleteChecklist(bookingId, false) == 0) {
            FlashMessageUtil.setInfo(req, "Đã lên hết dịch vụ. Đơn còn "
                    + String.format("%,d", before.getRemainingAmount().longValue()).replace(',', '.') + "đ chưa thanh toán.");
        }
    }

    /** Doc cac dich vu nhan su chon cho khach (mon an, combo, trang tri, banh, qua, kich ban bat ngo) vao draft. */
    /** Thoi gian ngoi + phu phi qua gio; loi (VD chua nang cap CSDL) thi bo qua, khong lam hong trang. */
    private java.util.Map<String, Object> loadStayInfo(int bookingId) {
        try {
            return bookingDAO.syncStayOvertime(bookingId);
        } catch (Exception ex) {
            LOGGER.warn("Stay overtime sync failed for booking {}: {}", bookingId, ex.getMessage());
            return java.util.Map.of();
        }
    }

    private void bindServices(HttpServletRequest req, BookingDraft draft) throws SQLException {
        draft.setComboId(getIntOrNull(req, "comboId"));
        java.util.Map<Integer, Integer> extras = new java.util.LinkedHashMap<>();
        String[] itemIds = req.getParameterValues("menuItemId");
        String[] qtys = req.getParameterValues("menuItemQty");
        if (itemIds != null && qtys != null) {
            for (int i = 0; i < itemIds.length && i < qtys.length; i++) {
                Integer id = com.romanticdining.util.ValidationUtil.parseIntOrNull(itemIds[i]);
                int q = com.romanticdining.util.ValidationUtil.parseIntOrDefault(qtys[i], 0);
                if (id != null && q > 0) extras.merge(id, Math.min(q, 50), Integer::sum);
            }
        }
        draft.setExtraMenuItemQuantities(extras);
        draft.setFoodAllergies(getStr(req, "foodAllergies"));
        draft.setThemeId(getIntOrNull(req, "themeId"));
        draft.setDecorStyleId(getIntOrNull(req, "decorStyleId"));
        draft.setCakeId(getIntOrNull(req, "cakeId"));
        draft.setCakeWrittenText(getStr(req, "cakeWrittenText"));
        draft.setGiftId(getIntOrNull(req, "giftId"));
        draft.setGiftCardMessage(getStr(req, "giftCardMessage"));
        // Kich ban bat ngo day du (kich ban + nhac/video + may chieu + chup/quay + mat ma): cung kiem tra & tinh phi nhu trang khach
        new com.romanticdining.service.SurpriseService().applySurpriseToDraft(
                draft,
                getIntOrNull(req, "scriptId"),
                getStr(req, "songTitle"),
                getStr(req, "artistName"),
                getStr(req, "customVideoUrl"),
                getTime(req, "playTimeSpot"),
                "1".equals(req.getParameter("useProjector")),
                getStr(req, "photoServiceType"),
                getIntOrNull(req, "photoDurationMinutes"),
                getStr(req, "secretPasscode"));
    }

    /** Trang Dat ban cho khach (Quan ly) / Dat ban nhanh (Nhan vien): ban + day du dich vu. */
    private void showNewBookingForm(HttpServletRequest req, HttpServletResponse resp, boolean staffPortal)
            throws ServletException, IOException {
        int rid = AppConfig.getPrimaryRestaurantId();
        try {
            req.setAttribute("combos", menuComboDAO.findCombos(rid, null, null, null, null, null, true, null));
            req.setAttribute("menuItems", menuComboDAO.findMenuItems(rid, null, null, null, null, "name", true, null));
            req.setAttribute("themes", themeDecorDAO.findAllThemes(null, null));
            req.setAttribute("decorStyles", themeDecorDAO.findAllDecorStyles(true));
            req.setAttribute("cakes", cakeGiftDAO.findCakes(null, null, null, null, null, null));
            req.setAttribute("gifts", cakeGiftDAO.findGifts(null, null, null, null));
            req.setAttribute("scripts", surpriseDAO.findAllScripts(null));
            // Ti le coc theo chinh sach nha hang (mac dinh 30% nhu luc tao don) -> hien tien coc du kien o Tam tinh
            com.romanticdining.entity.RestaurantPolicy policy = new com.romanticdining.service.RestaurantSpaceService().getRestaurantPolicy(rid);
            req.setAttribute("depositPercent", policy != null && policy.getDepositRequirementPercent() != null
                    ? policy.getDepositRequirementPercent() : new BigDecimal("30"));
        } catch (SQLException ex) {
            LOGGER.error("Load service catalogs failed", ex);
            FlashMessageUtil.setError(req, "Không tải được danh mục dịch vụ.");
        }
        req.setAttribute("todayDate", LocalDate.now());
        req.setAttribute("maxDate", LocalDate.now().plusDays(BookingService.maxAdvanceDays()));
        req.setAttribute("freeStayHours", (double) BookingService.freeStayHours());
        req.setAttribute("extraHourFee", BookingService.extraHourFee());
        req.setAttribute("maxStayHours", (double) BookingService.maxStayHours());
        req.setAttribute("depositMinutes", BookingService.depositPaymentMinutes());
        req.setAttribute("bookingListPath", staffPortal ? "/staff/checkin" : "/admin/checkin");
        forwardAdminView(req, resp, "/WEB-INF/views/admin/booking-new.jsp", "checkin",
                (staffPortal ? "Đặt bàn nhanh | L'Amour Staff" : "Đặt bàn cho khách | L'Amour Ops"),
                staffPortal ? "Đặt bàn nhanh tại quầy" : "Đặt bàn cho khách", null);
    }

    /** Trang chi tiet co thao tac: Nhan vien = /staff/bookings/detail, Quan ly = /admin/checkin/detail (khong phai trang chi xem). */
    private static String opsDetail(boolean staffPortal) {
        return (staffPortal ? "/staff/bookings/detail" : "/admin/checkin/detail") + "?id=";
    }

    /** Tra cuu tai khoan khach da dang ky theo email / SDT (Quan ly dat ho). */
    private void lookupCustomer(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        String q = getStr(req, "q");
        try {
            if ("1".equals(req.getParameter("suggest"))) {
                java.util.List<java.util.Map<String, Object>> list = q == null || q.trim().length() < 2
                        ? java.util.List.of() : new com.romanticdining.dao.UserDAO().suggestCustomers(q, 8);
                com.romanticdining.util.JsonResponseUtil.sendSuccess(resp, "OK", list);
                return;
            }
            com.romanticdining.entity.User u = q == null ? null
                    : (q.contains("@") ? bookingService.findRegisteredCustomer(q, null) : bookingService.findRegisteredCustomer(null, q));
            if (u == null) {
                com.romanticdining.util.JsonResponseUtil.sendError(resp, HttpServletResponse.SC_NOT_FOUND,
                        "Không tìm thấy tài khoản khách hàng. Khách cần đăng ký trên web trước.");
                return;
            }
            java.util.Map<String, Object> data = new java.util.LinkedHashMap<>();
            data.put("userId", u.getUserId());
            data.put("fullName", u.getFullName());
            String phone = u.getPhoneNumber();
            if (phone == null || phone.isBlank()) {
                // Tai khoan chua luu SDT -> lay SDT cua lan dat ban gan nhat
                phone = new com.romanticdining.dao.UserDAO().suggestCustomers(
                                u.getEmail() != null ? u.getEmail() : q, 5).stream()
                        .filter(m -> Integer.valueOf(u.getUserId()).equals(m.get("userId")))
                        .map(m -> (String) m.get("phone")).findFirst().orElse(null);
            }
            data.put("phone", phone);
            data.put("email", u.getEmail());
            com.romanticdining.util.JsonResponseUtil.sendSuccess(resp, "OK", data);
        } catch (SQLException ex) {
            com.romanticdining.util.JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Lỗi tra cứu khách hàng.");
        }
    }

    private void setBankAttributes(HttpServletRequest req) {
        req.setAttribute("bankName", AppConfig.getBankName());
        req.setAttribute("bankAccount", AppConfig.getBankAccount());
        req.setAttribute("bankOwner", AppConfig.getBankOwner());
    }
}
