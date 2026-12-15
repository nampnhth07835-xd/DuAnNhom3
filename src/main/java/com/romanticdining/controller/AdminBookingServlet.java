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
    private final com.romanticdining.service.EventOperationsService eventOpsService = new com.romanticdining.service.EventOperationsService();
    private final com.romanticdining.dao.TableOpsDAO tableOpsDAO = new com.romanticdining.dao.TableOpsDAO();

    /** Thao tac len / hoan tac dich vu va mon cho ban: o trang nhan vien chi nguoi duoc phan cong moi lam duoc. */
    private static final java.util.Set<String> SERVICE_ACTIONS = java.util.Set.of(
            "completeService", "undoService", "completeAllServices", "serveMenuItem", "unserveMenuItem", "serveAllMenuItems");

    /** Don da phan cong nhan vien thi chi nhan vien do duoc len dich vu; chua phan cong thi ai cung lam duoc. */
    private void requireAssignedStaff(int bookingId, int actorId) throws SQLException {
        java.util.List<com.romanticdining.entity.EventStaffAssignment> list = eventOpsDAO.findAssignmentsByBooking(bookingId);
        if (list.isEmpty() || list.stream().anyMatch(a -> a.getStaffId() == actorId)) return;
        String names = list.stream().map(com.romanticdining.entity.EventStaffAssignment::getStaffName)
                .filter(java.util.Objects::nonNull).distinct().collect(java.util.stream.Collectors.joining(", "));
        throw new BusinessException("Bàn này đã phân công cho " + names + ". Chỉ nhân viên được phân công mới được lên dịch vụ.");
    }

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
        if (path.endsWith("/bookings/new") && "1".equals(req.getParameter("floorMap"))) {
            // So do ban (luoi ban + dong thoi gian) cho trang "Dat ban cho khach": du lieu JSON theo ngay / gio dang chon
            LocalDate d = getDate(req, "date");
            if (d == null || staffPortal) d = LocalDate.now();
            java.time.LocalTime t = staffPortal ? null : getTime(req, "time");
            if (t == null) t = java.time.LocalTime.now().withSecond(0).withNano(0);
            FloorMapServlet.populateFloorMap(req, d, t);
            resp.setContentType("application/json; charset=UTF-8");
            resp.setHeader("Cache-Control", "no-store");
            Object json = req.getAttribute("floorMapJson");
            resp.getWriter().write(json != null ? json.toString() : "{}");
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
                req.setAttribute("orderCombos", menuComboDAO.findCombos(AppConfig.getPrimaryRestaurantId(), null, null, null, null, null, true, null));
                req.setAttribute("pendingChecklist", bookingDAO.countIncompleteChecklist(id, false));
                req.setAttribute("checklists", eventOpsDAO.findChecklistsByBooking(id));
                try {
                    req.setAttribute("assignments", eventOpsDAO.findAssignmentsByBooking(id));
                    String assignBlockReason = eventOpsService.assignmentBlockReason(bundle.booking());
                    req.setAttribute("assignmentBlockReason", assignBlockReason);
                    req.setAttribute("canAssignStaff", assignBlockReason == null);
                    if (!staffPortal && assignBlockReason == null) {
                        req.setAttribute("staffList", eventOpsService.getAssignableStaff());
                    }
                } catch (SQLException assignEx) {
                    LOGGER.warn("Load staff assignments failed for booking {}: {}", id, assignEx.getMessage());
                }
                // QR tai ban: ma cua luot ngoi + yeu cau khach gui tu dien thoai (goi mon, goi nhan vien, thanh toan)
                try {
                    com.romanticdining.dao.TableQrDAO qrDao = new com.romanticdining.dao.TableQrDAO();
                    req.setAttribute("tableQrToken", qrDao.findTokenForBooking(id));
                    req.setAttribute("qrRequests", qrDao.findRequestsByBooking(id, 30));
                } catch (SQLException qrEx) {
                    LOGGER.warn("Load table QR data failed for booking {}: {}", id, qrEx.getMessage());
                }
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
                    req.setAttribute("linkedBookings", tableOpsDAO.findLinkedBookings(id));
                    req.setAttribute("splitMinGuests", com.romanticdining.dao.TableOpsDAO.splitMinGuests());
                    req.setAttribute("maxExtraChairs", BookingService.maxExtraChairs());
                    req.setAttribute("seatCapacity", tableOpsDAO.seatCapacity(id));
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
        // Dong thoi gian / lich thang: dung chung Quan ly (/admin/bookings?view=) va Nhan vien (/staff/bookings?view=)
        String boardView = getStr(req, "view");
        if (("/staff/bookings".equals(path) || "/admin/bookings".equals(path))
                && ("timeline".equals(boardView) || "calendar".equals(boardView))) {
            showBookingBoard(req, resp, path, boardView);
            return;
        }
        // Nhan vien phuc vu: cac ban dang co khach, con mon / dich vu nao chua len, con bao nhieu tien
        if ("/staff/bookings".equals(path)) {
            showServingTables(req, resp);
            return;
        }

        // Quan ly dat ban (Admin): 3 cach xem - danh sach (mac dinh) | dong thoi gian theo ban | lich thang
        req.setAttribute("bkView", "list");
        String keyword = getStr(req, "keyword");
        String status = getStr(req, "status");
        LocalDate bookingDate = getDate(req, "bookingDate");
        String channel = getStr(req, "channel");
        LocalDate today = LocalDate.now();
        try {
            java.util.List<com.romanticdining.entity.Booking> all =
                    bookingService.findAllAdminBookings(keyword, status, bookingDate, channel);
            // Muc 1: don hom nay (don moi dat nhat len dau); Muc 2: tat ca don con lai (moi nhat truoc)
            java.util.List<com.romanticdining.entity.Booking> todayList = all.stream()
                    .filter(b -> today.equals(b.getBookingDate()))
                    .sorted(java.util.Comparator.comparingInt(com.romanticdining.entity.Booking::getBookingId).reversed()).toList();
            java.util.List<com.romanticdining.entity.Booking> others = all.stream()
                    .filter(b -> !today.equals(b.getBookingDate())).toList();
            req.setAttribute("todayBookings", todayList);
            req.setAttribute("bookings", others);
            req.setAttribute("bookingTotal", all.size());
            // Moc noi ban tach / khach den them
            try {
                req.setAttribute("linkCodes", tableOpsDAO.findLinkCodes(
                        all.stream().map(com.romanticdining.entity.Booking::getBookingId).toList()));
            } catch (SQLException linkEx) {
                LOGGER.warn("Load booking link codes failed: {}", linkEx.getMessage());
            }
            // So lieu nhanh theo ngay dang xem (mac dinh hom nay; bam ngay tu Lich thang -> so lieu cua ngay do).
            // Ngay da qua chi con y nghia Hoan tat / Da huy -> trang hien dang gon (statsPast).
            LocalDate statsDate = bookingDate != null ? bookingDate : today;
            java.util.List<com.romanticdining.entity.Booking> dayAll = bookingService.findAllAdminBookings(null, null, statsDate);
            java.util.Map<String, Long> todayStats = new java.util.LinkedHashMap<>();
            todayStats.put("total", (long) dayAll.size());
            for (String st : new String[]{"PENDING", "CONFIRMED", "ARRIVED", "COMPLETED", "CANCELLED"}) {
                todayStats.put(st, dayAll.stream().filter(b -> st.equalsIgnoreCase(b.getBookingStatus())).count());
            }
            req.setAttribute("todayStats", todayStats);
            req.setAttribute("statsDate", statsDate);
            req.setAttribute("statsIsToday", statsDate.equals(today));
            req.setAttribute("statsPast", statsDate.isBefore(today));
            req.setAttribute("statsDateLabel", statsDate.format(java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy")));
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

    /**
     * Tab "Dong thoi gian": truc gio mo cua -> dong cua, moi ban 1 hang (theo tang / khu), thanh don theo trang thai
     * (dung lai so do ban floor-map.js o che do timeline). Tab "Lich thang": tong don moi ngay + the don gon.
     */
    private void showBookingBoard(HttpServletRequest req, HttpServletResponse resp, String path, String view)
            throws ServletException, IOException {
        req.setAttribute("bkView", view);
        req.setAttribute("bookingListPath", path);
        req.setAttribute("todayDate", LocalDate.now());
        if ("timeline".equals(view)) {
            LocalDate date = getDate(req, "date");
            if (date == null) date = LocalDate.now();
            java.time.LocalTime time = date.equals(LocalDate.now())
                    ? java.time.LocalTime.now().withSecond(0).withNano(0) : java.time.LocalTime.of(12, 0);
            FloorMapServlet.populateFloorMap(req, date, time);
            req.setAttribute("tlDate", date.toString());
            req.setAttribute("tlPrev", date.minusDays(1).toString());
            req.setAttribute("tlNext", date.plusDays(1).toString());
        } else {
            java.time.YearMonth ym;
            try {
                String m = getStr(req, "month");
                ym = m != null ? java.time.YearMonth.parse(m) : java.time.YearMonth.now();
            } catch (java.time.format.DateTimeParseException ex) {
                ym = java.time.YearMonth.now();
            }
            try {
                java.util.List<java.util.List<java.util.Map<String, Object>>> weeks =
                        new com.romanticdining.dao.BookingCalendarDAO().buildMonth(ym);
                req.setAttribute("calWeeks", weeks);
                int total = 0, active = 0, cancelled = 0, guests = 0;
                for (java.util.List<java.util.Map<String, Object>> w : weeks) {
                    for (java.util.Map<String, Object> d : w) {
                        if (!Boolean.TRUE.equals(d.get("inMonth"))) continue;
                        total += (Integer) d.get("total");
                        active += (Integer) d.get("active");
                        cancelled += (Integer) d.get("cancelled");
                        guests += (Integer) d.get("guests");
                    }
                }
                req.setAttribute("calTotal", total);
                req.setAttribute("calActive", active);
                req.setAttribute("calCancelled", cancelled);
                req.setAttribute("calGuests", guests);
            } catch (SQLException ex) {
                LOGGER.error("Booking calendar error", ex);
                FlashMessageUtil.setError(req, "Không tải được lịch tháng.");
            }
            req.setAttribute("calMonth", ym.toString());
            req.setAttribute("calMonthLabel", "Tháng " + ym.getMonthValue() + "/" + ym.getYear());
            req.setAttribute("calPrev", ym.minusMonths(1).toString());
            req.setAttribute("calNext", ym.plusMonths(1).toString());
        }
        boolean staffBoard = path.startsWith("/staff");
        forwardAdminView(req, resp, "/WEB-INF/views/admin/bookings.jsp", staffBoard ? "checkin" : "bookings",
                (staffBoard ? "Lịch đặt bàn | L'Amour Staff" : "Quản lý đặt bàn | L'Amour Ops"), staffBoard ? "Lịch đặt bàn" : "Quản lý đặt bàn",
                "timeline".equals(view) ? "Dòng thời gian theo bàn: bấm thanh đơn để xem chi tiết, bấm khoảng trống để đặt bàn nhanh."
                        : "Lịch tháng: tổng đơn mỗi ngày, bấm vào ngày để xem danh sách đơn của ngày đó.");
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
        // Check-in chi lam viec voi HOM NAY theo gio thuc (bo qua ?date / ?time): xem ngay khac / gio khac
        // dung Quan ly dat ban (Dong thoi gian, Lich thang) hoac Dat ban cho khach.
        LocalDate date = LocalDate.now();
        java.time.LocalTime time = null;
        req.setAttribute("mapLive", true);
        if (time == null) time = java.time.LocalTime.now().withSecond(0).withNano(0);
        req.setAttribute("serverSec", java.time.LocalTime.now().getSecond());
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
            // Cap nhat phi ngoi qua gio cho moi ban dang co khach truoc khi hien so tien con phai thu
            for (com.romanticdining.entity.Booking ab : bookingService.findAllAdminBookings(null, "ARRIVED", null)) {
                loadStayInfo(ab.getBookingId());
            }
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
            // Don dang co so cho uu tien (hien "Đang chờ ★P.." thay cho nut cap so)
            try {
                req.setAttribute("waitlistCodes", new com.romanticdining.dao.WaitlistDAO().findActivePriorityCodes());
            } catch (SQLException wlEx) {
                LOGGER.warn("Load waitlist codes failed: {}", wlEx.getMessage());
            }
            req.setAttribute("checkinTablesJson", new com.google.gson.Gson().toJson(checkinTables).replace("</", "<\\/"));
            // QR tai ban: so yeu cau khach dang cho xu ly theo tung don (hien tren panel so do ban)
            try {
                req.setAttribute("qrWaitingJson", new com.google.gson.Gson().toJson(new com.romanticdining.dao.TableQrDAO().countWaitingByBooking()));
            } catch (SQLException qrEx) {
                LOGGER.warn("Load table QR waiting counts failed: {}", qrEx.getMessage());
            }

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
            // Cap nhat phi ngoi qua gio cho moi ban dang co khach truoc khi hien so tien con phai thu
            for (com.romanticdining.entity.Booking ab : bookingService.findAllAdminBookings(null, "ARRIVED", null)) {
                loadStayInfo(ab.getBookingId());
            }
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
            // Nhom ban lien ket (khach quen nhau ngoi nhieu ban): gan nhan nhom + thu tien chung, xep cac ban cung nhom canh nhau
            java.util.Map<Integer, java.util.Map<String, Object>> groupOf = new java.util.HashMap<>();
            for (com.romanticdining.entity.Booking b : serving) {
                if (groupOf.containsKey(b.getBookingId())) continue;
                java.util.List<java.util.Map<String, Object>> linked;
                try { linked = tableOpsDAO.findLinkedBookings(b.getBookingId()); } catch (SQLException ex) { continue; }
                if (linked == null || linked.size() < 2) continue;
                java.util.Map<String, Object> g = new java.util.LinkedHashMap<>();
                BigDecimal due = BigDecimal.ZERO;
                java.util.List<String> tables = new java.util.ArrayList<>();
                int active = 0;
                for (java.util.Map<String, Object> m : linked) {
                    if ("CANCELLED".equalsIgnoreCase((String) m.get("status"))) continue;
                    active++;
                    due = due.add((BigDecimal) m.get("remaining"));
                    if (m.get("tableNumber") != null) tables.add((String) m.get("tableNumber"));
                }
                if (active < 2) continue;
                java.util.Map<String, Object> root = linked.get(0);
                g.put("rootId", root.get("bookingId"));
                g.put("rootCode", root.get("bookingCode"));
                g.put("rootBooker", root.get("bookerName"));
                g.put("count", active);
                g.put("due", due);
                g.put("tables", String.join(" · ", tables));
                java.util.List<Integer> ids = new java.util.ArrayList<>();
                for (java.util.Map<String, Object> m : linked) ids.add((Integer) m.get("bookingId"));
                g.put("ids", ids);
                for (java.util.Map<String, Object> m : linked) groupOf.put((Integer) m.get("bookingId"), g);
            }
            if (!groupOf.isEmpty()) {
                java.util.List<com.romanticdining.entity.Booking> ordered = new java.util.ArrayList<>();
                java.util.Set<Integer> placed = new java.util.HashSet<>();
                for (com.romanticdining.entity.Booking b : serving) {
                    if (placed.contains(b.getBookingId())) continue;
                    java.util.Map<String, Object> g = groupOf.get(b.getBookingId());
                    if (g == null) {
                        if (placed.add(b.getBookingId())) ordered.add(b);
                        continue;
                    }
                    // Cac ban cung nhom dung canh nhau, don goc dung dau
                    @SuppressWarnings("unchecked")
                    java.util.List<Integer> ids = (java.util.List<Integer>) g.get("ids");
                    for (Integer mid : ids) {
                        for (com.romanticdining.entity.Booking x : serving) {
                            if (x.getBookingId() == mid && placed.add(mid)) ordered.add(x);
                        }
                    }
                }
                serving = ordered;
            }
            req.setAttribute("groupOf", groupOf);
            req.setAttribute("serving", serving);
            req.setAttribute("todoByBooking", todo);
            // Tien do "x/y dich vu da len" + danh sach muc da len (de hoan tac khi bam nham)
            req.setAttribute("doneByBooking", done);
            req.setAttribute("totalByBooking", total);
            req.setAttribute("menuItems", menuComboDAO.findMenuItems(AppConfig.getPrimaryRestaurantId(),
                    null, null, null, null, "name", true, null));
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
                // Doan dong: cac ban ghep them cung tang voi ban chinh
                java.util.List<Integer> extraIds = new java.util.ArrayList<>();
                String[] extraRaw = req.getParameterValues("extraTableIds");
                if (extraRaw != null) {
                    for (String s : extraRaw) {
                        try { extraIds.add(Integer.parseInt(s.trim())); } catch (NumberFormatException ignored) { }
                    }
                }
                draft.setExtraTableIds(extraIds);
                draft.setBookingDate(getDate(req, "bookingDate"));
                draft.setArrivalTime(getTime(req, "arrivalTime"));
                draft.setGuestCount(getInt(req, "guestCount", 2));
                BigDecimal dur = getDecimal(req, "durationHours");
                draft.setDurationHours(dur != null ? dur : BigDecimal.valueOf(BookingService.defaultStayHours()));
                bindServices(req, draft);
                // Cong Nhan vien = Dat ban nhanh tai quay; Cong Quan ly = Dat ban cho khach (khach da co tai khoan)
                boolean walkInMode = isWalkInMode(getStr(req, "bookingMode"), staffPortal);
                String channel = walkInMode ? "WALK_IN" : "ADMIN";
                boolean skipDeposit = "NONE".equals(getStr(req, "depositMode"));

                // Khach vang lai vao ngoi ngay: ton trong hang cho (khach lay so truoc duoc xep truoc)
                java.util.Map<String, Object> ownTicket = null;
                if (walkInMode) {
                    StringBuilder block = new StringBuilder();
                    ownTicket = checkWalkInQueue(draft, getStr(req, "customerPhone"), "1".equals(getStr(req, "waitlistOverride")), block);
                    if (block.length() > 0) {
                        FlashMessageUtil.setWarning(req, block.toString());
                        redirectTo(req, resp, base + "/bookings/new?mode=walkin"
                                + (draft.getTableId() != null ? "&tableId=" + draft.getTableId() : ""));
                        return;
                    }
                }

                BookingService.CounterBookingResult r = bookingService.createCounterBooking(channel,
                        getStr(req, "customerName"), getStr(req, "customerPhone"), getStr(req, "customerEmail"),
                        draft, getStr(req, "partnerName"), getStr(req, "specialNotes"), skipDeposit,
                        !walkInMode && "1".equals(getStr(req, "guestMode")),
                        !walkInMode && "1".equals(getStr(req, "arriveSoon")));

                if (r.walkIn()) {
                    com.romanticdining.dao.TableQrDAO.ensureTokensQuietly();
                    // Khach nay dang cam so trong hang cho -> dong phieu cho (da vao ban)
                    if (ownTicket != null && draft.getTableId() != null) {
                        try {
                            new com.romanticdining.dao.WaitlistDAO().markSeated((Integer) ownTicket.get("id"), draft.getTableId(), r.bookingId());
                        } catch (SQLException wlEx) {
                            LOGGER.warn("Mark waitlist seated failed: {}", wlEx.getMessage());
                        }
                    }
                    // Khach cho email: gui xac nhan dat ban ngay (chay nen, quay khong phai cho SMTP).
                    // Nho dia chi web cong khai de email cam on sau khi thanh toan kem duoc link danh gia.
                    com.romanticdining.config.AppConfig.getPublicBaseUrl(req);
                    if (r.emailTo() != null) {
                        final int newId = r.bookingId();
                        final String to = r.emailTo();
                        com.romanticdining.service.ScheduledReportEmailService.runInBackground(
                                () -> new BookingService().sendConfirmationEmailQuietly(newId, to));
                    }
                    // Dat nhanh tai quay: khach vao an ngay, khong coc -> mo thang hoa don de thanh toan
                    FlashMessageUtil.setSuccess(req, "Đã đặt bàn và check-in cho khách. Lên món, dịch vụ rồi thanh toán."
                            + (r.emailTo() != null ? " Đã gửi email xác nhận tới " + r.emailTo()
                               + "; sau khi thanh toán khách nhận thêm email cảm ơn kèm link đánh giá." : ""));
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
                redirectTo(req, resp, base + "/bookings/new?mode=" + (isWalkInMode(getStr(req, "bookingMode"), staffPortal) ? "walkin" : "customer"));
            }
            return;
        }

        // Nhan vien xac nhan don ban xong som (bo trang thai "Dang don") - chi can ma ban
        if ("finishCleaning".equals(action)) {
            try {
                Integer tableId = getIntOrNull(req, "tableId");
                if (tableId == null) throw new BusinessException("Thiếu mã bàn.");
                new com.romanticdining.dao.AreaTableDAO().clearTableCleaning(tableId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xác nhận dọn xong bàn, bàn sẵn sàng đón khách.");
            } catch (IllegalArgumentException ex) {
                FlashMessageUtil.setError(req, ex.getMessage());
            } catch (Exception ex) {
                handleWriteError(req, LOGGER, "Finish cleaning failed", ex, "Lỗi cập nhật trạng thái dọn bàn.");
            }
            String d = getStr(req, "mapDate");
            String t = getStr(req, "mapTime");
            redirectTo(req, resp, base + "/checkin" + (d != null ? "?date=" + d + (t != null ? "&time=" + t : "") : ""));
            return;
        }

        try {
            if (bookingId == null) throw new BusinessException("Thiếu mã đơn đặt bàn.");
            if (staffPortal && SERVICE_ACTIONS.contains(action)) requireAssignedStaff(bookingId, actorId);

            if ("moveTable".equals(action)) {
                // Keo tha / doi ban nhanh cho khach dang ngoi: ban cu chuyen sang "Dang don"
                try {
                    String[] moved = tableOpsDAO.moveServingTable(bookingId, getInt(req, "targetTableId", 0), actorId);
                    // Doi ban khong lam moi gio ngoi: van tinh tu luc vao ban dau tien, chot phi ngoi qua gio ngay
                    java.util.Map<String, Object> stay = loadStayInfo(bookingId);
                    Object fee = stay.get("extraFee");
                    String overNote = "";
                    if (fee instanceof BigDecimal f && f.signum() > 0) {
                        overNote = " Khách đã ngồi " + stay.get("stayedLabel") + " (đặt " + stay.get("bookedLabel")
                                + "), hóa đơn có phí ngồi quá giờ " + String.format("%,d", f.longValue()).replace(',', '.') + " đ.";
                    }
                    FlashMessageUtil.setSuccess(req, "Đã chuyển khách từ Bàn " + moved[0] + " sang Bàn " + moved[1]
                            + ". Hóa đơn đã tính lại phụ phí bàn, Bàn " + moved[0] + " chuyển sang đang dọn." + overNote);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
            } else if ("updateStatus".equals(action)) {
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
                // Gio ra tu dong lay thoi diem hien tai (khong nhap tay gio ra)
                bookingService.updateBookingStatusByStaff(bookingId, newStatus, actorId, getStr(req, "confirmPhone"), targetTableId,
                        false, null);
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

            } else if ("serveAllMenuItems".equals(action)) {
                // Len tat ca mon chua len cho khach dang ngoi
                int served = menuComboDAO.markAllMenuItemsServed(bookingId, actorId);
                if (served == 0) throw new BusinessException("Không còn món nào chưa lên (hoặc khách chưa check-in).");
                FlashMessageUtil.setSuccess(req, "Đã lên tất cả " + served + " món cho khách.");
                notifyIfBookingFinished(req, bookingId, actorId);

            } else if ("serveMenuItem".equals(action) || "unserveMenuItem".equals(action)) {
                // Len tung mon cho khach dang ngoi (Dang lam -> Da xong) hoac hoan tac khi bam nham
                boolean serve = "serveMenuItem".equals(action);
                String name;
                try {
                    name = menuComboDAO.setMenuItemServed(bookingId, getInt(req, "detailId", 0), serve, actorId);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                FlashMessageUtil.setSuccess(req, serve ? "Đã lên món: " + name + "." : "Đã hoàn tác: " + name + " quay lại Đang làm.");
                if (serve) notifyIfBookingFinished(req, bookingId, actorId);

            } else if ("updateMenuItemQty".equals(action)) {
                int delta = getInt(req, "delta", 0);
                int newQty;
                try {
                    newQty = menuComboDAO.updateExtraItemQuantityByStaff(bookingId, getInt(req, "detailId", 0), delta, actorId);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                eventOpsDAO.syncMenuChecklist(bookingId, actorId);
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

            } else if ("assignStaff".equals(action)) {
                if (staffPortal) throw new BusinessException("Chỉ Quản lý mới được phân công nhân sự.");
                eventOpsService.assignStaffToEvent(bookingId, getInt(req, "staffId", 0), req.getParameter("assignedRole"), actorId);
                try {
                    new com.romanticdining.dao.StaffNotificationDAO().markReadForBooking(bookingId,
                            com.romanticdining.dao.StaffNotificationDAO.TYPE_ASSIGN_STAFF);
                } catch (SQLException ignored) { /* khong chan phan cong */ }
                FlashMessageUtil.setSuccess(req, "Đã phân công nhân viên phụ trách đơn đặt bàn.");

            } else if ("removeAssignment".equals(action)) {
                if (staffPortal) throw new BusinessException("Chỉ Quản lý mới được gỡ phân công nhân sự.");
                eventOpsService.removeAssignment(getInt(req, "assignmentId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã gỡ phân công nhân viên.");

            } else if ("addMenuItem".equals(action)) {
                try {
                    String[] ids = req.getParameterValues("menuItemId");
                    String[] qtys = req.getParameterValues("menuItemQty");
                    String[] opts = req.getParameterValues("menuItemOption");
                    // Combo goi them (nhieu combo, moi combo nhieu suat)
                    String[] cIds = req.getParameterValues("comboId");
                    String[] cQty = req.getParameterValues("comboQty");
                    int combosAdded = 0;
                    if (cIds != null && cQty != null) {
                        int[] ci = new int[cIds.length], cq = new int[cIds.length];
                        for (int i = 0; i < cIds.length && i < cQty.length; i++) {
                            ci[i] = com.romanticdining.util.ValidationUtil.parseIntOrDefault(cIds[i], 0);
                            cq[i] = com.romanticdining.util.ValidationUtil.parseIntOrDefault(cQty[i], 0);
                        }
                        combosAdded = menuComboDAO.addCombosByStaff(bookingId, ci, cq, actorId);
                    }
                    boolean anyItem = false;
                    if (qtys != null) for (String q : qtys) if (com.romanticdining.util.ValidationUtil.parseIntOrDefault(q, 0) > 0) anyItem = true;
                    if (combosAdded > 0 && !anyItem) {
                        eventOpsDAO.syncMenuChecklist(bookingId, actorId);
                        FlashMessageUtil.setSuccess(req, "Đã gọi thêm " + combosAdded + " combo cho bàn.");
                    } else if (ids != null && qtys != null && ids.length > 0) {
                        int[] itemIds = new int[ids.length];
                        int[] qArr = new int[ids.length];
                        String[] optArr = new String[ids.length];
                        for (int i = 0; i < ids.length && i < qtys.length; i++) {
                            itemIds[i] = com.romanticdining.util.ValidationUtil.parseIntOrDefault(ids[i], 0);
                            qArr[i] = com.romanticdining.util.ValidationUtil.parseIntOrDefault(qtys[i], 0);
                            optArr[i] = opts != null && i < opts.length ? opts[i] : null;
                        }
                        int added = menuComboDAO.addExtraItemsBatchByStaff(bookingId, itemIds, qArr, optArr, actorId);
                        if (added == 0 && combosAdded == 0) throw new BusinessException("Vui lòng chọn ít nhất 1 món hoặc 1 combo.");
                        eventOpsDAO.syncMenuChecklist(bookingId, actorId);
                        FlashMessageUtil.setSuccess(req, "Đã gọi thêm " + added + " món" + (combosAdded > 0 ? " và " + combosAdded + " combo" : "") + " cho bàn.");
                    } else {
                        menuComboDAO.addExtraItemByStaff(bookingId, getInt(req, "itemId", 0), getInt(req, "quantity", 1),
                                getStr(req, "optionNote"), actorId);
                        eventOpsDAO.syncMenuChecklist(bookingId, actorId);
                        FlashMessageUtil.setSuccess(req, "Đã gọi thêm món cho bàn.");
                    }
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }

            } else if ("removeExtraCombo".equals(action)) {
                try {
                    String name = menuComboDAO.removeExtraComboByStaff(bookingId, getInt(req, "detailId", 0), actorId);
                    eventOpsDAO.syncMenuChecklist(bookingId, actorId);
                    FlashMessageUtil.setSuccess(req, "Đã hủy combo gọi thêm " + (name != null ? name : "") + " và trừ tiền trên hóa đơn.");
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }

            } else if ("removeMenuItem".equals(action)) {
                try {
                    menuComboDAO.removeExtraItemByStaff(bookingId, getInt(req, "detailId", 0), actorId);
                } catch (IllegalArgumentException ex) {
                    throw new BusinessException(ex.getMessage(), ex);
                }
                eventOpsDAO.syncMenuChecklist(bookingId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa món.");

            } else if ("applyCoupon".equals(action)) {
                BigDecimal discount = paymentCouponService.applyCouponToBooking(bookingId, getStr(req, "couponCode"), actorId);
                FlashMessageUtil.setSuccess(req, "Đã áp mã giảm " + String.format("%,d", discount.longValue()).replace(',', '.') + "đ.");

            } else if ("removeCoupon".equals(action)) {
                paymentCouponService.removeCouponFromBooking(bookingId, actorId);
                FlashMessageUtil.setSuccess(req, "Đã bỏ mã giảm giá khỏi đơn, mã được trả lại lượt cho khách.");

            } else if ("counterPay".equals(action)) {
                try { bookingDAO.ensureAllServedBeforePayment(bookingId); }
                catch (IllegalArgumentException ex) { throw new BusinessException(ex.getMessage(), ex); }
                PaymentCouponService.CounterPaymentResult r = paymentCouponService.processCounterPayment(
                        bookingId, getStr(req, "paymentMethod"), getDecimal(req, "cashReceived"), getDecimal(req, "cashPart"), actorId);
                if ("MIXED".equalsIgnoreCase(getStr(req, "paymentMethod")) && r.cashReceived() != null) {
                    FlashMessageUtil.setSuccess(req, "Đã thu " + vnd(r.cashReceived()) + " tiền mặt. Khách quét mã QR để chuyển khoản phần còn lại "
                            + vnd(r.amount()) + ".");
                }
                if ("QR".equals(r.method())) {
                    redirectTo(req, resp, base + "/bookings/checkout/qr?paymentId=" + r.paymentId());
                } else {
                    redirectTo(req, resp, base + "/bookings/checkout/done?id=" + bookingId + "&paymentId=" + r.paymentId());
                }
                return;

            } else if ("groupCounterPay".equals(action)) {
                // Khach quen nhau ngoi nhieu ban lien ket: thu 1 lan cho ca nhom, chia vao tung don
                com.romanticdining.service.GroupBillService.GroupBill g =
                        new com.romanticdining.service.GroupBillService().load(bookingId, null, true);
                if (g == null) throw new BusinessException("Đơn này không thuộc nhóm bàn liên kết nào.");
                java.util.List<Integer> payIds = g.payableIds();
                for (Integer id : payIds) {
                    try { bookingDAO.ensureAllServedBeforePayment(id); }
                    catch (IllegalArgumentException ex) { throw new BusinessException("Bàn " + tableOf(g, id) + ": " + ex.getMessage(), ex); }
                }
                PaymentCouponService.GroupPaymentResult r = paymentCouponService.processGroupCounterPayment(
                        payIds, getStr(req, "paymentMethod"), getDecimal(req, "cashReceived"), getDecimal(req, "cashPart"), actorId);
                if ("MIXED".equalsIgnoreCase(getStr(req, "paymentMethod")) && r.cashReceived() != null) {
                    FlashMessageUtil.setSuccess(req, "Đã thu " + vnd(r.cashReceived()) + " tiền mặt cho cả nhóm. Khách quét mã QR để chuyển khoản phần còn lại "
                            + vnd(r.amount()) + ".");
                }
                if ("QR".equals(r.method())) {
                    redirectTo(req, resp, base + "/bookings/checkout/qr?paymentId=" + r.paymentId() + "&group=1&id=" + bookingId);
                } else {
                    redirectTo(req, resp, base + "/bookings/checkout/done?id=" + bookingId + "&paymentId=" + r.paymentId()
                            + "&group=1&cash=" + r.cashReceived().toBigInteger() + "&change=" + r.change().toBigInteger());
                }
                return;

            } else if ("cancelWithRefund".equals(action)) {
                if (staffPortal) {
                    throw new BusinessException("Nhân viên không có quyền hủy đơn và hoàn cọc. Vui lòng liên hệ Quản lý.");
                }
                bookingService.cancelBooking(bookingId, null, req.getParameter("cancellationReason"), actorId,
                        "RESTAURANT".equals(req.getParameter("cancelSide")));
                FlashMessageUtil.setSuccess(req, "Đã hủy đơn #" + bookingId + ", giải phóng bàn, tạo phiếu hoàn cọc (nếu có) và gửi email báo hủy cho khách (nếu khách có email). Trạng thái đã cập nhật ở mọi trang quản lý và trang nhân viên.");

            } else if ("addExtraTable".equals(action) || "removeExtraTable".equals(action)
                    || "mergeBooking".equals(action) || "splitBooking".equals(action)
                    || "companionGuests".equals(action) || "groupMove".equals(action)) {
                handleTableOperation(req, action, bookingId, actorId);

            } else if ("recordStorePayment".equals(action)) {
                try { bookingDAO.ensureAllServedBeforePayment(bookingId); }
                catch (IllegalArgumentException ex) { throw new BusinessException(ex.getMessage(), ex); }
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
        // Don vua chuyen ARRIVED (check-in / doi ban / khach den them / tach ban...) -> sinh ma QR tai ban
        com.romanticdining.dao.TableQrDAO.ensureTokensQuietly();

        Object groupMoveTo = req.getAttribute("groupMoveRedirect");
        if (groupMoveTo != null && !"floormap".equals(returnTo) && !"checkin".equals(returnTo)) {
            // Don nguon da gop het vao don kia -> mo don dich thay vi don da dong
            redirectTo(req, resp, opsDetail(staffPortal) + groupMoveTo);
            return;
        }
        if ("floormap".equals(returnTo)) {
            String d = getStr(req, "mapDate");
            String t = getStr(req, "mapTime");
            redirectTo(req, resp, base + "/checkin" + (d != null ? "?date=" + d + (t != null ? "&time=" + t : "") : ""));
        } else if ("checkin".equals(returnTo)) {
            String kw = getStr(req, "keyword");
            redirectTo(req, resp, base + "/checkin" + (kw != null
                    ? "?keyword=" + java.net.URLEncoder.encode(kw, java.nio.charset.StandardCharsets.UTF_8) : ""));
        } else if ("list".equals(returnTo)) {
            redirectTo(req, resp, base + "/bookings");
        } else if ("serving".equals(returnTo)) {
            redirectTo(req, resp, "/staff/bookings");
        } else if ("groupCounterPay".equals(action) && bookingId != null) {
            redirectTo(req, resp, base + "/bookings/checkout?id=" + bookingId + "&group=1");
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
                            getInt(req, "guestCount", 1), qty, getStr(req, "representativeName"),
                            "1".equals(getStr(req, "moveCake")), "1".equals(getStr(req, "moveGift")), actorId);
                    com.romanticdining.entity.Booking nb = bookingDAO.findBookingById(newId);
                    FlashMessageUtil.setSuccess(req, "Đã tách bàn thành đơn mới " + (nb != null ? nb.getBookingCode() : "#" + newId)
                            + " với hóa đơn riêng.");
                }
                case "groupMove" -> {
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
                    int toId = getInt(req, "targetBookingId", 0);
                    boolean mergedAll = tableOpsDAO.moveWithinGroup(bookingId, toId, getInt(req, "moveGuests", 0), qty,
                            "1".equals(getStr(req, "moveCombo")), "1".equals(getStr(req, "moveCake")),
                            "1".equals(getStr(req, "moveGift")), "1".equals(getStr(req, "waiveTable")), actorId);
                    com.romanticdining.entity.Booking tb = bookingDAO.findBookingById(toId);
                    String toLabel = tb != null ? "bàn " + tb.getTableNumber() + " (đơn " + tb.getBookingCode() + ")" : "đơn #" + toId;
                    if (mergedAll) {
                        FlashMessageUtil.setSuccess(req, "Đã chuyển hết khách về " + toLabel
                                + ": món, dịch vụ và tiền đã trả gộp vào đơn đó, bàn cũ đã được trả lại.");
                        req.setAttribute("groupMoveRedirect", toId);
                    } else {
                        FlashMessageUtil.setSuccess(req, "Đã chuyển sang " + toLabel + ". Hóa đơn hai bàn đã được tính lại.");
                    }
                }
                case "companionGuests" -> {
                    String mode = getStr(req, "companionMode");
                    Integer chosenTableId = "NEW_TABLE".equalsIgnoreCase(mode)
                            ? getIntOrNull(req, "tableId")
                            : getIntOrNull(req, "mergeTableId");
                    java.util.List<Integer> mergeIds = new java.util.ArrayList<>();
                    String[] picked = req.getParameterValues("mergeTableIds");
                    if (picked != null && "MERGE_TABLE".equalsIgnoreCase(mode)) {
                        for (String s : picked) {
                            try { mergeIds.add(Integer.parseInt(s.trim())); } catch (NumberFormatException ignored) { }
                        }
                    }
                    int id2 = tableOpsDAO.addCompanionGuests(bookingId, mode, getInt(req, "extraGuests", 0),
                            chosenTableId, mergeIds, getStr(req, "representativeName"), actorId);
                    if ("MERGE_TABLE".equalsIgnoreCase(mode) || ("JOIN".equalsIgnoreCase(mode) && chosenTableId != null && chosenTableId > 0)) {
                        FlashMessageUtil.setSuccess(req, "Đã gộp thêm " + Math.max(1, mergeIds.size()) + " bàn trống và cập nhật đủ chỗ cho khách đến thêm (chung 1 hóa đơn tổng).");
                    } else if ("JOIN".equalsIgnoreCase(mode)) {
                        FlashMessageUtil.setSuccess(req, "Đã thêm khách ngồi chung bàn, số khách của đơn đã cập nhật.");
                    } else {
                        com.romanticdining.entity.Booking nb = bookingDAO.findBookingById(id2);
                        FlashMessageUtil.setSuccess(req, "Đã mở bàn mới liên kết cho khách đến thêm: "
                                + (nb != null ? nb.getBookingCode() + " (bàn " + nb.getTableNumber() + ")" : "#" + id2)
                                + " (tính chung 1 hóa đơn tổng).");
                    }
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
                // QR thu gop ca nhom: so tien da la tong ca nhom; xong thi ve trang ket qua cua nhom
                if (PaymentCouponService.isGroupQrMaster(p.getTransactionCode())) {
                    Integer backId = getIntOrNull(req, "id");
                    req.setAttribute("groupDoneUrl", base + "/bookings/checkout/done?id=" + (backId != null ? backId : p.getBookingId())
                            + "&paymentId=" + p.getPaymentId() + "&group=1");
                }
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

            if (path.endsWith("/checkout/done") && "1".equals(req.getParameter("group"))) {
                // Ket qua thu gop: hoan tat tung ban da tra du + len du dich vu, roi hien tong ket ca nhom
                com.romanticdining.service.GroupBillService groupSvc = new com.romanticdining.service.GroupBillService();
                com.romanticdining.service.GroupBillService.GroupBill g0 = groupSvc.load(id, null, false);
                int completedCount = 0;
                if (g0 != null) {
                    for (Integer mid : g0.memberIds()) {
                        if (bookingDAO.completeIfFullyPaidAndServed(mid, getCurrentUserId(req))) completedCount++;
                    }
                }
                com.romanticdining.service.GroupBillService.GroupBill g = groupSvc.load(id, null, false);
                if (g == null) {
                    redirectTo(req, resp, base + "/bookings/checkout/done?id=" + id + "&paymentId=" + req.getParameter("paymentId"));
                    return;
                }
                Integer paymentId = getIntOrNull(req, "paymentId");
                req.setAttribute("payment", paymentId != null ? paymentCouponService.getPaymentById(paymentId) : null);
                req.setAttribute("booking", bookingService.getBookingDetail(id, null).booking());
                req.setAttribute("groupSections", g.sections());
                req.setAttribute("groupTotals", g.totals());
                req.setAttribute("completedCount", completedCount);
                req.setAttribute("cashGiven", getDecimal(req, "cash"));
                req.setAttribute("cashChange", getDecimal(req, "change"));
                forwardAdminView(req, resp, "/WEB-INF/views/admin/checkout-group-done.jsp", sidebar,
                        "Thanh toán cả nhóm thành công" + title, "Thanh toán cả nhóm thành công", null);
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

            // Nguyen tac 1 hoa don duy nhat: neu don co ban lien ket (>= 2 ban) -> tu dong thanh toan toan bo ca nhom
            com.romanticdining.service.GroupBillService.GroupBill g =
                    new com.romanticdining.service.GroupBillService().load(id, null, false);
            if (g != null) {
                java.util.Map<Integer, Integer> unserved = new java.util.HashMap<>();
                int unservedTotal = 0;
                for (java.util.Map<String, Object> s : g.sections()) {
                    com.romanticdining.entity.Booking mb = (com.romanticdining.entity.Booking) s.get("booking");
                    com.romanticdining.entity.BookingBillSummary mbill = (com.romanticdining.entity.BookingBillSummary) s.get("bill");
                    int n = "ARRIVED".equalsIgnoreCase(mb.getBookingStatus()) && mbill != null
                            && mbill.getRemainingAmount() != null && mbill.getRemainingAmount().signum() > 0
                            ? bookingDAO.countUnservedForPayment(mb.getBookingId()) : 0;
                    unserved.put(mb.getBookingId(), n);
                    unservedTotal += n;
                }
                com.romanticdining.entity.Booking voucherTargetBooking = null;
                com.romanticdining.entity.BookingBillSummary voucherTargetBill = null;
                String groupAppliedCode = null;
                for (java.util.Map<String, Object> s : g.sections()) {
                    com.romanticdining.entity.Booking mb = (com.romanticdining.entity.Booking) s.get("booking");
                    com.romanticdining.entity.BookingBillSummary mbill = (com.romanticdining.entity.BookingBillSummary) s.get("bill");
                    String code = paymentCouponService.getAppliedCouponCode(mb.getBookingId());
                    if (code != null && !code.isBlank()) {
                        groupAppliedCode = code;
                        voucherTargetBooking = mb;
                        voucherTargetBill = mbill;
                        break;
                    }
                }
                if (voucherTargetBooking == null) {
                    for (java.util.Map<String, Object> s : g.sections()) {
                        com.romanticdining.entity.Booking mb = (com.romanticdining.entity.Booking) s.get("booking");
                        com.romanticdining.entity.BookingBillSummary mbill = (com.romanticdining.entity.BookingBillSummary) s.get("bill");
                        if (mbill == null) continue;
                        if (voucherTargetBooking == null
                                || (mbill.getRemainingAmount() != null && voucherTargetBill.getRemainingAmount() != null
                                    && mbill.getRemainingAmount().compareTo(voucherTargetBill.getRemainingAmount()) > 0)) {
                            voucherTargetBooking = mb;
                            voucherTargetBill = mbill;
                        }
                    }
                }
                if (voucherTargetBooking != null && voucherTargetBill != null) {
                    req.setAttribute("voucherTargetId", voucherTargetBooking.getBookingId());
                    req.setAttribute("voucherTargetBill", voucherTargetBill);
                    req.setAttribute("coupons", paymentCouponService.getCouponsForCheckout(voucherTargetBooking, voucherTargetBill));
                    req.setAttribute("couponGuest", paymentCouponService.isGuestBooking(voucherTargetBooking));
                    req.setAttribute("appliedCouponCode", groupAppliedCode);
                }
                req.setAttribute("booking", bookingService.getBookingDetail(id, null).booking());
                req.setAttribute("groupSections", g.sections());
                req.setAttribute("groupTotals", g.totals());
                req.setAttribute("unservedByBooking", unserved);
                req.setAttribute("unservedTotal", unservedTotal);
                setBankAttributes(req);
                forwardAdminView(req, resp, "/WEB-INF/views/admin/checkout-group.jsp", sidebar,
                        "Thanh toán hóa đơn " + g.totals().get("rootCode") + title,
                        "Thanh toán hóa đơn tổng",
                        "Bàn " + g.totals().get("tables") + " · " + g.totals().get("guests") + " khách");
                return;
            }

            req.setAttribute("stayInfo", loadStayInfo(id));
            BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(id, null);
            req.setAttribute("booking", bundle.booking());
            req.setAttribute("bill", bundle.bill());
            req.setAttribute("payments", bundle.payments());
            req.setAttribute("menuLines", menuComboDAO.findBookingMenuLines(id));
            try {
                java.util.List<java.util.Map<String, Object>> linked = tableOpsDAO.findLinkedBookings(id);
                if (linked != null && linked.size() > 1) req.setAttribute("groupTableCount", linked.size());
            } catch (SQLException ignored) {
                // khong co nhom ban -> chi thanh toan rieng
            }
            req.setAttribute("coupons", paymentCouponService.getCouponsForCheckout(bundle.booking(), bundle.bill()));
            req.setAttribute("couponGuest", paymentCouponService.isGuestBooking(bundle.booking()));
            req.setAttribute("appliedCouponCode", paymentCouponService.getAppliedCouponCode(id));
            req.setAttribute("pendingChecklist", bookingDAO.countIncompleteChecklist(id, false));
            req.setAttribute("unservedCount", "ARRIVED".equalsIgnoreCase(bundle.booking().getBookingStatus())
                    ? bookingDAO.countUnservedForPayment(id) : 0);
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
    private static String tableOf(com.romanticdining.service.GroupBillService.GroupBill g, int bookingId) {
        for (java.util.Map<String, Object> s : g.sections()) {
            com.romanticdining.entity.Booking b = (com.romanticdining.entity.Booking) s.get("booking");
            if (b.getBookingId() == bookingId) return b.getTableNumber();
        }
        return "#" + bookingId;
    }

    private static String vnd(BigDecimal v) {
        return String.format("%,d", (v == null ? BigDecimal.ZERO : v).longValue()).replace(',', '.') + " đ";
    }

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
        // Doi mon trong combo (o swap_{comboId}_{itemId}): chi lay o cua combo dang chon, kiem tra cung loai / combo cho phep doi
        java.util.Map<Integer, Integer> swaps = new java.util.LinkedHashMap<>();
        java.util.Map<Integer, Integer> swapQty = new java.util.LinkedHashMap<>();
        Integer chosenCombo = draft.getComboId();
        if (chosenCombo != null && chosenCombo > 0) {
            String prefix = "swap_" + chosenCombo + "_";
            for (String name : java.util.Collections.list(req.getParameterNames())) {
                if (!name.startsWith(prefix)) continue;
                Integer orig = com.romanticdining.util.ValidationUtil.parseIntOrNull(name.substring(prefix.length()));
                Integer repl = com.romanticdining.util.ValidationUtil.parseIntOrNull(req.getParameter(name));
                if (orig == null || repl == null || repl <= 0 || repl.equals(orig)) continue;
                if (menuComboDAO.quoteSwap(chosenCombo, orig, repl) == null) {
                    throw new IllegalArgumentException("Món đổi trong combo không hợp lệ: chỉ đổi sang món cùng loại đang phục vụ, ở món combo cho phép đổi.");
                }
                swaps.put(orig, repl);
                // Mon nhieu phan: so phan muon doi (swapqty_{comboId}_{itemId}); khong gui = doi het
                Integer portions = com.romanticdining.util.ValidationUtil.parseIntOrNull(req.getParameter("swapqty_" + chosenCombo + "_" + orig));
                if (portions != null && portions > 0) swapQty.put(orig, portions);
            }
        }
        draft.setSwappedComboQty(swapQty);
        draft.setSwappedComboItems(swaps);
        java.util.Map<Integer, Integer> extras = new java.util.LinkedHashMap<>();
        String[] itemIds = req.getParameterValues("menuItemId");
        String[] qtys = req.getParameterValues("menuItemQty");
        String[] opts = req.getParameterValues("menuItemOption");
        StringBuilder optSummary = new StringBuilder();
        if (itemIds != null && qtys != null) {
            for (int i = 0; i < itemIds.length && i < qtys.length; i++) {
                Integer id = com.romanticdining.util.ValidationUtil.parseIntOrNull(itemIds[i]);
                int q = com.romanticdining.util.ValidationUtil.parseIntOrDefault(qtys[i], 0);
                if (id != null && q > 0) {
                    extras.merge(id, Math.min(q, 50), Integer::sum);
                    if (opts != null && i < opts.length && opts[i] != null && !opts[i].isBlank()) {
                        if (optSummary.length() > 0) optSummary.append("; ");
                        optSummary.append(opts[i].trim());
                    }
                }
            }
        }
        draft.setExtraMenuItemQuantities(extras);
        draft.setFoodAllergies(getStr(req, "foodAllergies"));
        String baseSeasoning = getStr(req, "seasoningRequest");
        if (optSummary.length() > 0) {
            draft.setSeasoningRequest((baseSeasoning != null && !baseSeasoning.isBlank() ? baseSeasoning + "; " : "") + optSummary);
        } else {
            draft.setSeasoningRequest(baseSeasoning);
        }
        draft.setThemeId(getIntOrNull(req, "themeId"));
        draft.setDecorStyleId(getIntOrNull(req, "decorStyleId"));
        java.time.LocalTime setupDeadline = getTime(req, "setupDeadlineTime");
        com.romanticdining.util.StayWindow.require(draft, setupDeadline, "Giờ hoàn tất trang trí");
        draft.setSetupDeadlineTime(setupDeadline);
        // Banh / hoa & qua: tuy chinh va tinh gia giong het trang khach (CakeGiftService kiem tra co, vi, nen, gio trong khung ngoi)
        com.romanticdining.service.CakeGiftService cakeGift = new com.romanticdining.service.CakeGiftService();
        cakeGift.applyCakeToDraft(draft, getIntOrNull(req, "cakeId"), getStr(req, "cakeWrittenText"), null,
                getStr(req, "candleType"), getTime(req, "cakeServingTime"),
                getStr(req, "cakeSize"), getStr(req, "cakeFlavor"), getStr(req, "cakeColor"), getStr(req, "cakeSpecialRequest"));
        cakeGift.applyGiftToDraft(draft, getIntOrNull(req, "giftId"), getStr(req, "giftCardMessage"), getTime(req, "giftDeliveryTime"),
                getStr(req, "giftSize"), getStr(req, "giftColorTone"), getStr(req, "giftSpecialRequest"));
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
            // Bang tuy chinh banh / hoa (dung chung voi trang khach)
            req.setAttribute("cakeSizeFees", com.romanticdining.service.CakeGiftOptions.CAKE_SIZE_FEE);
            req.setAttribute("cakeSizeLabels", com.romanticdining.service.CakeGiftOptions.CAKE_SIZE_LABEL);
            req.setAttribute("candleFees", com.romanticdining.service.CakeGiftOptions.CANDLE_FEE);
            req.setAttribute("cakeFlavors", com.romanticdining.service.CakeGiftOptions.CAKE_FLAVORS);
            req.setAttribute("flavorLabels", com.romanticdining.service.CakeGiftOptions.CAKE_FLAVOR_LABEL);
            req.setAttribute("giftSizeFactors", com.romanticdining.service.CakeGiftOptions.GIFT_SIZE_FACTOR);
            req.setAttribute("giftSizeLabels", com.romanticdining.service.CakeGiftOptions.GIFT_SIZE_LABEL);
            req.setAttribute("giftColorTones", com.romanticdining.service.CakeGiftOptions.GIFT_COLOR_TONES);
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
        req.setAttribute("photoPricing", com.romanticdining.dao.SurpriseDAO.photoPricing());
        req.setAttribute("maxExtraChairs", BookingService.maxExtraChairs());
        req.setAttribute("photoMaxMinutes", com.romanticdining.dao.SurpriseDAO.photoMaxMinutes());
        req.setAttribute("depositMinutes", BookingService.depositPaymentMinutes());
        req.setAttribute("minLeadMinutes", BookingService.minLeadMinutes());
        // Dich vu can chuan bi truoc (giong luong online): form tinh thoi gian dat truoc theo dich vu dang chon
        req.setAttribute("decorLeadHours", BookingService.decorLeadHours());
        req.setAttribute("cakeCustomLeadHours", BookingService.cakeCustomLeadHours());
        req.setAttribute("cakeModifyLeadHours", BookingService.cakeModifyLeadHours());
        req.setAttribute("giftModifyLeadHours", BookingService.giftModifyLeadHours());
        req.setAttribute("bookingListPath", staffPortal ? "/staff/checkin" : "/admin/checkin");
        // Ca Quan ly va Nhan vien deu dung duoc 2 che do: dat ban cho khach (hen truoc) va dat nhanh tai quay (vao ngoi ngay)
        boolean walkIn = isWalkInMode(getStr(req, "mode"), staffPortal);
        req.setAttribute("walkInMode", walkIn);
        // Khach vang lai den sau phai xep sau hang cho: hien danh sach dang cho de nhan vien biet
        if (walkIn) {
            try {
                req.setAttribute("waitingQueue", waitingEntries());
            } catch (SQLException wlEx) {
                LOGGER.warn("Load waitlist for walk-in failed: {}", wlEx.getMessage());
            }
        }
        forwardAdminView(req, resp, "/WEB-INF/views/admin/booking-new.jsp", "checkin",
                (walkIn ? "Đặt bàn nhanh tại quầy" : "Đặt bàn cho khách") + (staffPortal ? " | L'Amour Staff" : " | L'Amour Ops"),
                walkIn ? "Đặt bàn nhanh tại quầy" : "Đặt bàn cho khách", null);
    }

    /** Phieu dang cho trong hang cho hom nay (uu tien truoc, den truoc). */
    private static java.util.List<java.util.Map<String, Object>> waitingEntries() throws SQLException {
        java.util.List<java.util.Map<String, Object>> list = new java.util.ArrayList<>();
        for (java.util.Map<String, Object> e : new com.romanticdining.dao.WaitlistDAO().findToday()) {
            if (com.romanticdining.dao.WaitlistDAO.ST_WAITING.equals(e.get("status"))) list.add(e);
        }
        return list;
    }

    private static String digitsOnly(String s) { return s == null ? "" : s.replaceAll("[^0-9]", ""); }

    /**
     * Khach vang lai dat nhanh tai quay khi hang cho con khach: ban nay vua cho khach dang cho nao thi phai uu tien ho
     * (tra ve thong bao loi), tru khi nhan vien xac nhan van xep ngay. Khach chinh la nguoi dang cho -> tra ve phieu cua ho.
     */
    private static java.util.Map<String, Object> checkWalkInQueue(BookingDraft draft, String phone, boolean override,
                                                                   StringBuilder blockMessage) throws SQLException {
        java.util.List<java.util.Map<String, Object>> waiting = waitingEntries();
        if (waiting.isEmpty()) return null;
        String ph = digitsOnly(phone);
        for (java.util.Map<String, Object> e : waiting) {
            if (!ph.isEmpty() && ph.equals(digitsOnly((String) e.get("phone")))) return e;
        }
        if (override) return null;
        int capacity = 0;
        com.romanticdining.dao.AreaTableDAO tables = new com.romanticdining.dao.AreaTableDAO();
        java.util.List<Integer> ids = new java.util.ArrayList<>();
        if (draft.getTableId() != null) ids.add(draft.getTableId());
        if (draft.getExtraTableIds() != null) ids.addAll(draft.getExtraTableIds());
        for (Integer id : ids) {
            com.romanticdining.entity.DiningTable t = tables.findTableById(id);
            if (t != null) capacity += t.getCapacity();
        }
        StringBuilder who = new StringBuilder();
        int fit = 0;
        for (java.util.Map<String, Object> e : waiting) {
            int g = (Integer) e.get("guestCount");
            if (capacity > 0 && g > capacity) continue;
            fit++;
            if (fit <= 3) {
                if (who.length() > 0) who.append(", ");
                who.append(e.get("ticketCode")).append(" · ").append(g).append(" khách · chờ ").append(e.get("waitedMin")).append(" phút");
            }
        }
        if (fit == 0) return null;
        blockMessage.append("Đang có ").append(fit).append(" khách trong hàng chờ vừa bàn này (").append(who)
                .append(fit > 3 ? ", ..." : "").append("). Khách vãng lai đến sau cần lấy số chờ sau họ. ")
                .append("Bấm \"Cấp số chờ cho khách này\", hoặc tích \"Vẫn xếp bàn ngay\" nếu có lý do (khách đang chờ đã đồng ý, bàn không phù hợp với họ...).");
        return null;
    }

    /** mode=walkin: khach vao ngoi ngay; mode=customer: dat truoc cho khach; khong chon thi theo cong (Nhan vien = tai quay). */
    private static boolean isWalkInMode(String mode, boolean staffPortal) {
        if (mode == null || mode.isBlank()) return staffPortal;
        return "walkin".equalsIgnoreCase(mode) || "WALK_IN".equalsIgnoreCase(mode);
    }

    /** Trang chi tiet co thao tac: Nhan vien = /staff/bookings/detail, Quan ly = /admin/checkin/detail (khong phai trang chi xem). */
    private static String opsDetail(boolean staffPortal) {
        return (staffPortal ? "/staff/bookings/detail" : "/admin/checkin/detail") + "?id=";
    }

    /** Tra cuu tai khoan khach da dang ky theo email / SDT (Quan ly dat ho). */
    /** "1,2,3" -> [1, 2, 3]; bo gia tri khong phai so, toi da 200 id. */
    private static java.util.List<Integer> idList(String raw) {
        java.util.List<Integer> out = new java.util.ArrayList<>();
        if (raw == null) return out;
        for (String p : raw.split(",")) {
            if (out.size() >= 200) break;
            if (p.trim().matches("\\d{1,9}")) out.add(Integer.parseInt(p.trim()));
        }
        return out;
    }

    private void lookupCustomer(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        String q = getStr(req, "q");
        try {
            if ("1".equals(req.getParameter("suggest"))) {
                java.util.List<java.util.Map<String, Object>> list = q == null || q.trim().length() < 2
                        ? java.util.List.of() : new com.romanticdining.dao.UserDAO().suggestCustomers(q, 8);
                com.romanticdining.util.JsonResponseUtil.sendSuccess(resp, "OK", list);
                return;
            }
            if ("1".equals(req.getParameter("cards"))) {
                // Avatar khach trong cac danh sach quan tri (customer-card.js): u = userId, b = bookingId
                com.romanticdining.util.JsonResponseUtil.sendSuccess(resp, "OK",
                        new com.romanticdining.dao.UserDAO().findCustomerCards(idList(req.getParameter("u")), idList(req.getParameter("b"))));
                return;
            }
            if ("1".equals(req.getParameter("card"))) {
                Integer uid = getIntOrNull(req, "id");
                java.util.Map<String, Object> card = uid == null ? null : new com.romanticdining.dao.UserDAO().findCustomerCardDetail(uid);
                if (card == null) {
                    com.romanticdining.util.JsonResponseUtil.sendError(resp, HttpServletResponse.SC_NOT_FOUND, "Khách này không có tài khoản web.");
                    return;
                }
                java.util.List<java.util.Map<String, Object>> vouchers = new java.util.ArrayList<>();
                for (com.romanticdining.entity.Coupon c : paymentCouponService.getCouponsForCustomer(uid)) {
                    if (!"active".equals(c.getStatusKey()) || c.getUserRemainingUses() <= 0) continue;
                    java.util.Map<String, Object> v = new java.util.LinkedHashMap<>();
                    v.put("code", c.getCode());
                    v.put("label", c.getDiscountLabel());
                    v.put("endDate", c.getEndDateText());
                    vouchers.add(v);
                }
                card.put("vouchers", vouchers);
                card.put("detailUrl", req.getServletPath().startsWith("/admin") ? req.getContextPath() + "/admin/customers/detail?id=" + uid : null);
                com.romanticdining.util.JsonResponseUtil.sendSuccess(resp, "OK", card);
                return;
            }
            if ("1".equals(req.getParameter("check"))) {
                // Form dat tai quay: kiem tra SDT / email khach ngay khi go -> da co tai khoan web chua, co don dang mo khong
                String phone = com.romanticdining.util.ValidationUtil.trimOrNull(req.getParameter("phone"));
                String email = com.romanticdining.util.ValidationUtil.trimOrNull(req.getParameter("email"));
                com.romanticdining.dao.UserDAO userDAO = new com.romanticdining.dao.UserDAO();
                // Cung thu tu voi luc tao don tai quay: tim theo email truoc, roi theo SDT
                com.romanticdining.entity.User any = email != null ? userDAO.findByEmail(email) : null;
                if (any == null && phone != null) any = userDAO.findByPhone(phone);
                com.romanticdining.entity.User reg = any != null ? bookingService.findRegisteredCustomer(any.getEmail(), null) : null;
                if (reg != null && reg.getUserId() != any.getUserId()) reg = null;
                java.util.Map<String, Object> data = new java.util.LinkedHashMap<>();
                data.put("registered", reg != null);
                data.put("staffAccount", any != null && any.isStaff() && !any.isCustomer());
                if (reg != null) {
                    data.put("fullName", reg.getFullName());
                    data.put("email", reg.getEmail());
                    data.put("phone", reg.getPhoneNumber());
                    data.put("voucherCount", paymentCouponService.getCouponsForCustomer(reg.getUserId()).stream()
                            .filter(c -> "active".equals(c.getStatusKey()) && c.getUserRemainingUses() > 0).count());
                }
                data.put("openBooking", any != null ? bookingDAO.findOpenBookingSummary(any.getUserId()) : null);
                com.romanticdining.util.JsonResponseUtil.sendSuccess(resp, "OK", data);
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
