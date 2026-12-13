package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.entity.User;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Authenticated Customer Booking Self-Service Controller:
 *   - GET  /booking/my-bookings
 *   - GET  /booking/detail?id=...
 *   - GET  /booking/invoice?id=...
 *   - POST /booking/reschedule
 *   - POST /booking/cancel
 */
@WebServlet(name = "CustomerBookingServlet", urlPatterns = {
        "/booking/my-bookings", "/booking/detail", "/booking/invoice", "/booking/reschedule", "/booking/cancel"
})
public class CustomerBookingServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(CustomerBookingServlet.class);
    private final BookingService bookingService = new BookingService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final com.romanticdining.service.PaymentCouponService paymentCouponService = new com.romanticdining.service.PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        User currentUser = SessionKeys.resolvePortalUser(req);
        String path = req.getServletPath();

        if ("/booking/my-bookings".equals(path)) {
            String keyword = ValidationUtil.trimOrNull(req.getParameter("keyword"));
            String status = ValidationUtil.trimOrNull(req.getParameter("status"));
            try {
                req.setAttribute("bookings", bookingService.findCustomerBookings(currentUser.getUserId(), keyword, status));
            } catch (SQLException ex) {
                LOGGER.error("Error listing customer bookings", ex);
                FlashMessageUtil.setError(req, "Không thể tải danh sách đơn đặt bàn của bạn.");
            }
            try {
                // Don da danh gia -> nut "Xem danh gia" (+ nhan "Nha hang da phan hoi"), chua danh gia -> nut "Danh gia"
                req.setAttribute("reviewStatus", new com.romanticdining.repository.Booking_reviewsResponsitory().reviewStatusByUser(currentUser.getUserId()));
            } catch (RuntimeException ex) {
                LOGGER.warn("Khong doc duoc trang thai danh gia: {}", ex.getMessage());
            }
            req.setAttribute("keyword", keyword);
            req.setAttribute("statusFilter", status);
            req.setAttribute("pageTitle", "Đơn đặt bàn của tôi | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/booking/my-bookings.jsp").forward(req, resp);
            return;
        }

        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("id"));
        if (bookingId == null) {
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
            return;
        }

        // Staff may view any invoice/detail; customers may only view their own
        Integer ownerGuard = (currentUser != null && currentUser.isStaff()
                && (SessionKeys.getCustomerUser(req) == null || "staff".equalsIgnoreCase(req.getParameter("portal")) || "admin".equalsIgnoreCase(req.getParameter("portal"))))
                ? null : currentUser.getUserId();
        // Phieu tam tinh: khach dang ngoi ban (ARRIVED), chua thanh toan het. Nhan vien mo -> cap nhat phi ngoi qua gio truoc.
        boolean provisional = "/booking/invoice".equals(path) && "1".equals(req.getParameter("provisional"));
        if (provisional && ownerGuard == null) {
            try { new BookingDAO().syncStayOvertime(bookingId); } catch (Exception ignored) { /* khong chan in phieu */ }
        }
        try {
            BookingService.BookingDetailBundle bundle = bookingService.getBookingDetail(bookingId, ownerGuard);
            req.setAttribute("booking", bundle.booking());
            req.setAttribute("bill", bundle.bill());
            req.setAttribute("linkedServices", bundle.linkedServices());
            req.setAttribute("payments", bundle.payments());
            req.setAttribute("refunds", bundle.refunds());
            if (provisional && !"ARRIVED".equalsIgnoreCase(bundle.booking().getBookingStatus())) {
                provisional = false; // chi don dang phuc vu moi co phieu tam tinh
            }
            req.setAttribute("provisional", provisional);
            if (!provisional && "COMPLETED".equalsIgnoreCase(bundle.booking().getBookingStatus())) {
                // Ma QR danh gia in tren hoa don: khach an tai quan quet -> nhap SDT -> danh gia, khong can tai khoan
                String reviewLink = com.romanticdining.config.AppConfig.getPublicBaseUrl(req)
                        + "/review?code=" + bundle.booking().getBookingCode();
                req.setAttribute("reviewLink", reviewLink);
                req.setAttribute("reviewQrUrl", com.romanticdining.config.AppConfig.qrImageUrl(reviewLink, 150));
            }
            req.setAttribute("paySplit", paymentSplit(bundle.payments()));
            setServingStaff(req, java.util.List.of(bookingId));

            boolean wantGroup = "1".equals(req.getParameter("group")) || provisional;
            if ("/booking/invoice".equals(path) && wantGroup
                    && buildGroupInvoice(req, bookingId, ownerGuard, provisional && ownerGuard == null)) {
                // Hoa don gop: ca nhom ban lien ket (don goc + khach den them + ban tach) in chung 1 to
                java.util.Map<?, ?> totals = (java.util.Map<?, ?>) req.getAttribute("groupTotals");
                Object rootCode = totals.get("rootCode");
                if (provisional) {
                    java.math.BigDecimal remain = (java.math.BigDecimal) totals.get("remaining");
                    setTransferQr(req, remain, String.valueOf(rootCode));
                }
                req.setAttribute("pageTitle", (provisional ? "Phiếu tạm tính " : "Hóa đơn gộp ") + rootCode + " | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/booking/invoice-group.jsp").forward(req, resp);
                return;
            }
            if (provisional) {
                setTransferQr(req, bundle.bill() != null ? bundle.bill().getRemainingAmount() : null,
                        bundle.booking().getBookingCode());
            }

            if ("/booking/invoice".equals(path)) {
                // Hoa don chi tiet: liet ke tung mon da goi
                try {
                    req.setAttribute("menuLines", new com.romanticdining.dao.MenuComboDAO().findBookingMenuLines(bookingId));
                    try { req.setAttribute("extraTables", new com.romanticdining.dao.TableOpsDAO().findExtraTables(bookingId)); } catch (java.sql.SQLException ignoredExtra) { /* chua co bang ban gop */ }
                } catch (Exception ignored) {
                    // khong chan in hoa don neu khong doc duoc chi tiet mon
                }
                if ("CANCELLED".equals(bundle.booking().getBookingStatus())) {
                    // Hoa don huy: in kem chinh sach hoan coc cua nha hang
                    try { req.setAttribute("restaurantPolicy", spaceService.getRestaurantPolicy(bundle.booking().getRestaurantId())); } catch (Exception ignoredPolicy) { /* dung mac dinh */ }
                }
                req.setAttribute("pageTitle", (provisional ? "Phiếu tạm tính " : "Hóa đơn ") + bundle.booking().getBookingCode() + " | L'Amour Dining");
                req.getRequestDispatcher("/WEB-INF/views/booking/invoice.jsp").forward(req, resp);
                return;
            }

            // Load slots & tables of the same restaurant for reschedule modal
            int restId = bundle.booking().getRestaurantId();
            req.setAttribute("restaurantPolicy", spaceService.getRestaurantPolicy(restId));
            req.setAttribute("restaurantSlots", spaceService.getTimeSlotsByRestaurant(restId));
            req.setAttribute("restaurantTables", spaceService.getLiveTableMap(
                    restId, bundle.booking().getBookingDate(), bundle.booking().getSlotId(),
                    null, null, null, null, null));
            req.setAttribute("todayDate", LocalDate.now());
            req.setAttribute("maxDate", LocalDate.now().plusDays(com.romanticdining.service.BookingService.maxAdvanceDays()));
            req.setAttribute("walletCoupons", paymentCouponService.getCouponsForBooking(bundle.booking(), bundle.bill()));
            req.setAttribute("appliedCouponCode", paymentCouponService.getAppliedCouponCode(bundle.booking().getBookingId()));
            if (bundle.booking().isReviewable()) {
                try {
                    req.setAttribute("myReview", new com.romanticdining.repository.Booking_reviewsResponsitory().findByBooking(bundle.booking().getBookingId()));
                } catch (RuntimeException ex) {
                    LOGGER.warn("Khong doc duoc danh gia cua don: {}", ex.getMessage());
                }
            }
            req.setAttribute("pageTitle", "Chi tiết đơn " + bundle.booking().getBookingCode() + " | L'Amour Dining");
            req.getRequestDispatcher("/WEB-INF/views/booking/detail.jsp").forward(req, resp);
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
        } catch (SQLException ex) {
            LOGGER.error("Error loading booking detail", ex);
            FlashMessageUtil.setError(req, "Lỗi tải chi tiết đơn đặt bàn.");
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User currentUser = SessionKeys.getCustomerUser(req);
        String path = req.getServletPath();
        Integer bookingId = ValidationUtil.parseIntOrNull(req.getParameter("bookingId"));

        if (bookingId == null) {
            resp.sendRedirect(req.getContextPath() + "/booking/my-bookings");
            return;
        }

        try {
            if ("/booking/reschedule".equals(path)) {
                LocalDate newDate = ValidationUtil.parseDateOrNull(req.getParameter("newDate"));
                int newSlotId = ValidationUtil.parseIntOrDefault(req.getParameter("newSlotId"), 0);
                int newTableId = ValidationUtil.parseIntOrDefault(req.getParameter("newTableId"), 0);
                int newGuests = ValidationUtil.parseIntOrDefault(req.getParameter("newGuestCount"), 2);
                java.math.BigDecimal depositDue = bookingService.rescheduleBooking(bookingId, currentUser.getUserId(),
                        newDate, newSlotId, newTableId, newGuests, null);
                if (depositDue != null && depositDue.signum() > 0) {
                    FlashMessageUtil.setInfo(req, "Đã đổi lịch. Lựa chọn mới yêu cầu đặt cọc thêm "
                            + String.format("%,d", depositDue.longValue()).replace(',', '.')
                            + " đ: vui lòng thanh toán cọc ở mục \"Thanh toán trực tuyến\" bên dưới để giữ bàn.");
                } else {
                    FlashMessageUtil.setSuccess(req, "Đã cập nhật lịch hẹn / vị trí bàn và đồng bộ hóa đơn thành công!");
                }

            } else if ("/booking/cancel".equals(path)) {
                String reason = req.getParameter("cancellationReason");
                BookingDAO.CancellationResult res = bookingService.cancelBooking(
                        bookingId, currentUser.getUserId(), reason, null);
                if (res.refundAmount().signum() > 0) {
                    FlashMessageUtil.setInfo(req, "Đã hủy đơn thành công. Số tiền hoàn cọc dự kiến: "
                            + res.refundAmount().longValue() + "đ (đang chờ thu ngân xử lý).");
                } else {
                    FlashMessageUtil.setInfo(req, "Đã hủy đơn đặt bàn và giải phóng bàn trống.");
                }
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Booking modification failed", ex);
            FlashMessageUtil.setError(req, "Lỗi xử lý thay đổi đơn đặt bàn.");
        }

        resp.sendRedirect(req.getContextPath() + "/booking/detail?id=" + bookingId);
    }

    /**
     * Hoa don gop cho nhom ban lien ket (don goc + khach den them + ban tach): moi ban mot muc rieng,
     * cong don tong tien / da tra / con lai. Tra ve false neu don khong thuoc nhom nao (in hoa don thuong).
     * Khach hang chi thay cac ban do chinh minh dat; nhan vien thay ca nhom.
     */
    private boolean buildGroupInvoice(HttpServletRequest req, int bookingId, Integer ownerGuard, boolean syncOvertime) {
        try {
            com.romanticdining.service.GroupBillService.GroupBill g =
                    new com.romanticdining.service.GroupBillService().load(bookingId, ownerGuard, syncOvertime);
            if (g == null) return false;
            req.setAttribute("groupSections", g.sections());
            req.setAttribute("groupTotals", g.totals());
            // Tach tien mat / chuyen khoan cho ca nhom
            java.util.List<com.romanticdining.entity.BookingPayment> all = new java.util.ArrayList<>();
            for (java.util.Map<String, Object> sec : g.sections()) {
                Object ps = sec.get("payments");
                if (ps instanceof java.util.List<?> l) {
                    for (Object o : l) if (o instanceof com.romanticdining.entity.BookingPayment bp) all.add(bp);
                }
            }
            req.setAttribute("paySplit", paymentSplit(all));
            java.util.List<Integer> ids = new java.util.ArrayList<>();
            for (java.util.Map<String, Object> sec : g.sections()) {
                if (sec.get("booking") instanceof com.romanticdining.entity.Booking sb) ids.add(sb.getBookingId());
            }
            setServingStaff(req, ids);
            return true;
        } catch (SQLException ex) {
            LOGGER.error("Cannot build group invoice for booking {}", bookingId, ex);
            return false;
        }
    }

    /**
     * Nhan vien phuc vu in tren hoa don: nhan su duoc phan cong cho don (Phu trach chinh truoc), bo trung ten.
     */
    private static void setServingStaff(HttpServletRequest req, java.util.List<Integer> bookingIds) {
        java.util.Map<Integer, com.romanticdining.entity.EventStaffAssignment> byStaff = new java.util.LinkedHashMap<>();
        try {
            com.romanticdining.dao.EventOperationsDAO dao = new com.romanticdining.dao.EventOperationsDAO();
            for (Integer id : bookingIds) {
                for (com.romanticdining.entity.EventStaffAssignment a : dao.findAssignmentsByBooking(id)) {
                    com.romanticdining.entity.EventStaffAssignment old = byStaff.get(a.getStaffId());
                    if (old == null || ("EVENT_LEAD".equals(a.getAssignedRole()) && !"EVENT_LEAD".equals(old.getAssignedRole()))) {
                        byStaff.put(a.getStaffId(), a);
                    }
                }
            }
        } catch (SQLException ex) {
            LOGGER.warn("Cannot load serving staff for invoice: {}", ex.getMessage());
        }
        java.util.List<com.romanticdining.entity.EventStaffAssignment> list = new java.util.ArrayList<>(byStaff.values());
        list.sort(java.util.Comparator.comparing(a -> "EVENT_LEAD".equals(a.getAssignedRole()) ? 0 : 1));
        req.setAttribute("servingStaff", list);
    }

    /** Tong tien da thu theo phuong thuc (chi giao dich PAID): cash = tien mat, transfer = chuyen khoan / QR / cong online. */
    private static java.util.Map<String, java.math.BigDecimal> paymentSplit(
            java.util.List<com.romanticdining.entity.BookingPayment> payments) {
        java.math.BigDecimal cash = java.math.BigDecimal.ZERO, transfer = java.math.BigDecimal.ZERO, deposit = java.math.BigDecimal.ZERO;
        java.math.BigDecimal cashGiven = java.math.BigDecimal.ZERO, cashChange = java.math.BigDecimal.ZERO;
        if (payments != null) {
            for (com.romanticdining.entity.BookingPayment p : payments) {
                if (p == null || p.getAmount() == null || !"PAID".equalsIgnoreCase(p.getPaymentStatus())) continue;
                if ("DEPOSIT".equalsIgnoreCase(p.getPaymentType())) deposit = deposit.add(p.getAmount());
                if ("CASH".equalsIgnoreCase(p.getPaymentMethod())) {
                    cash = cash.add(p.getAmount());
                    // Tien khach dua / tien thoi (thu ngan nhap luc thu tien mat); khong nhap -> coi nhu dua vua du
                    cashGiven = cashGiven.add(p.getCashReceived() != null ? p.getCashReceived() : p.getAmount());
                    if (p.getChangeAmount() != null) cashChange = cashChange.add(p.getChangeAmount());
                } else transfer = transfer.add(p.getAmount());
            }
        }
        java.util.Map<String, java.math.BigDecimal> m = new java.util.LinkedHashMap<>();
        m.put("cash", cash);
        m.put("transfer", transfer);
        m.put("total", cash.add(transfer));
        m.put("deposit", deposit);
        m.put("cashGiven", cashGiven);
        m.put("cashChange", cashChange);
        return m;
    }

    /**
     * Ma QR chuyen khoan cho phieu tam tinh: anh VietQR (so tai khoan + so tien + noi dung),
     * kem anh du phong (QR chua thong tin chuyen khoan dang chu) neu dich vu VietQR khong tai duoc.
     */
    private static void setTransferQr(HttpServletRequest req, java.math.BigDecimal amount, String code) {
        if (amount == null || amount.signum() <= 0) return;
        long vnd = amount.setScale(0, java.math.RoundingMode.HALF_UP).longValue();
        String bank = com.romanticdining.config.AppConfig.getBankName();
        String acct = com.romanticdining.config.AppConfig.getBankAccount();
        String owner = com.romanticdining.config.AppConfig.getBankOwner();
        String content = "TT " + code;
        String enc = java.nio.charset.StandardCharsets.UTF_8.name();
        try {
            String bankId = bank == null ? "" : bank.replaceAll("[^A-Za-z0-9]", "");
            String vietQr = "https://img.vietqr.io/image/" + java.net.URLEncoder.encode(bankId, enc) + "-"
                    + java.net.URLEncoder.encode(acct == null ? "" : acct.trim(), enc) + "-compact2.png?amount=" + vnd
                    + "&addInfo=" + java.net.URLEncoder.encode(content, enc)
                    + "&accountName=" + java.net.URLEncoder.encode(owner == null ? "" : owner, enc);
            req.setAttribute("transferQrImage", vietQr);
        } catch (java.io.UnsupportedEncodingException ignored) { /* UTF-8 luon co */ }
        req.setAttribute("transferQrFallback", com.romanticdining.config.AppConfig.qrImageUrl(
                "Ngan hang: " + bank + " | STK: " + acct + " | Chu TK: " + owner
                        + " | So tien: " + vnd + " | Noi dung: " + content, 220));
        req.setAttribute("transferAmount", vnd);
        req.setAttribute("transferContent", content);
        req.setAttribute("bankName", bank);
        req.setAttribute("bankAccount", acct);
        req.setAttribute("bankOwner", owner);
    }
}
