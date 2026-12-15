package com.romanticdining.controller;

import com.romanticdining.config.AppConfig;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.TableQrDAO;
import com.romanticdining.dao.WaitlistDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.service.BookingService;
import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.JsonResponseUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalTime;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Hang cho ban tai quay (dung chung Admin / Nhan vien):
 *   GET  /staff/waitlist | /admin/waitlist                danh sach phieu hom nay, ban trong ngay, thong ke
 *   GET  /staff/waitlist/ticket?id= | /admin/...          phieu cho in (PDF) kem ma QR xem thuc don
 *   POST /staff/waitlist | /admin/waitlist  action=
 *        create  (name, phone, guests, note | priorityBookingId)  lay so W.. / P..
 *        call    (id, tableId) -> JSON: tang so lan goi, tra cau doc loa
 *        seat    (id, tableId) -> walk-in moi vao ban (ARRIVED) hoac check-in don uu tien vao ban da chon
 *        skip | cancel | restore (id)
 */
@WebServlet(name = "WaitlistServlet", urlPatterns = {
        "/staff/waitlist", "/admin/waitlist", "/staff/waitlist/ticket", "/admin/waitlist/ticket"
})
public class WaitlistServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(WaitlistServlet.class);
    private final WaitlistDAO waitlistDAO = new WaitlistDAO();
    private final BookingService bookingService = new BookingService();
    private final BookingDAO bookingDAO = new BookingDAO();
    private final com.romanticdining.service.PaymentCouponService paymentCouponService = new com.romanticdining.service.PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        boolean staff = req.getServletPath().startsWith("/staff");
        String base = staff ? "/staff" : "/admin";
        prepareFlash(req);
        try {
            if (req.getServletPath().endsWith("/ticket")) {
                Integer id = getIntOrNull(req, "id");
                Map<String, Object> t = id != null ? waitlistDAO.find(id) : null;
                if (t == null) {
                    redirectError(req, resp, base + "/waitlist", "Không tìm thấy phiếu chờ.");
                    return;
                }
                String orderToken = waitlistDAO.ensureOrderToken(id);
                // QR rieng cua phieu: khach xem so thu tu + goi mon truoc (khong can dang nhap)
                String menuUrl = AppConfig.getPublicBaseUrl(req) + "/wait-order?t=" + orderToken;
                req.setAttribute("ticket", t);
                req.setAttribute("menuUrl", menuUrl);
                req.setAttribute("menuQrImage", AppConfig.qrImageUrl(menuUrl, 260));
                req.setAttribute("aheadCount", countAhead(t));
                req.setAttribute("pageTitle", "Phiếu chờ " + t.get("ticketCode"));
                forwardView(req, resp, "/WEB-INF/views/admin/waitlist-ticket.jsp");
                return;
            }
            syncQuietly();
            List<Map<String, Object>> entries = waitlistDAO.findToday();
            annotateDeposits(entries, "priorityBookingId");
            List<Map<String, Object>> freeTables = waitlistDAO.findFreeTablesNow();
            req.setAttribute("entries", entries);
            req.setAttribute("freeTables", freeTables);
            req.setAttribute("freeTablesJson", new com.google.gson.Gson().toJson(freeTables).replace("</", "<\\/"));
            req.setAttribute("stats", waitlistDAO.statsToday());
            List<Map<String, Object>> candidates = waitlistDAO.findPriorityCandidates();
            annotateDeposits(candidates, "bookingId");
            req.setAttribute("priorityCandidates", candidates);
            forwardAdminView(req, resp, "/WEB-INF/views/admin/waitlist.jsp", "waitlist",
                    "Hàng chờ bàn" + (staff ? " | L'Amour Staff" : " | L'Amour Ops"),
                    "Hàng chờ bàn", "Lấy số cho khách chờ bàn, gọi khách và xếp vào bàn trống");
        } catch (SQLException ex) {
            LOGGER.error("Cannot load waitlist", ex);
            redirectError(req, resp, base + "/checkin", "Không tải được hàng chờ.");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        boolean staff = req.getServletPath().startsWith("/staff");
        String base = staff ? "/staff" : "/admin";
        String action = getStr(req, "action");
        int actorId = getCurrentUserId(req);
        Integer id = getIntOrNull(req, "id");

        syncQuietly();
        if ("call".equals(action)) {
            handleCall(req, resp, id);
            return;
        }
        String redirect = base + "/waitlist";
        try {
            switch (action == null ? "" : action) {
                case "create" -> {
                    Map<String, Object> created = create(req);
                    FlashMessageUtil.setSuccess(req, "Đã cấp số " + created.get("ticketCode") + " cho khách "
                            + created.get("name") + ". In phiếu cho khách nếu cần.");
                    redirect = base + "/waitlist?printId=" + created.get("id");
                }
                case "seat" -> {
                    String msg = seat(id, getIntOrNull(req, "tableId"), actorId, "1".equals(getStr(req, "collectDeposit")));
                    FlashMessageUtil.setSuccess(req, msg);
                }
                case "depositQr" -> {
                    // Khach o quay muon chuyen khoan coc: tao ma QR coc roi mo man quet ma; tra xong quay lai bam "Cho vao ban"
                    Map<String, Object> t = id != null ? waitlistDAO.find(id) : null;
                    Integer bid = t != null ? (Integer) t.get("priorityBookingId") : null;
                    if (bid == null) throw new BusinessException("Phiếu này không gắn đơn đặt trước.");
                    if (depositDue(bid).signum() <= 0) throw new BusinessException("Đơn đã đủ tiền cọc, có thể cho khách vào bàn.");
                    com.romanticdining.entity.BookingPayment qr = paymentCouponService.createDepositQrForCounter(bid, actorId);
                    redirect = base + "/bookings/checkout/qr?paymentId=" + qr.getPaymentId();
                }
                case "skip" -> {
                    requireChange(id, WaitlistDAO.ST_WAITING, WaitlistDAO.ST_SKIPPED);
                    FlashMessageUtil.setInfo(req, "Đã chuyển phiếu sang Quá lượt. Có thể khôi phục khi khách quay lại.");
                }
                case "cancel" -> {
                    Map<String, Object> t = id != null ? waitlistDAO.find(id) : null;
                    String from = t != null ? (String) t.get("status") : WaitlistDAO.ST_WAITING;
                    if (!WaitlistDAO.ST_WAITING.equals(from) && !WaitlistDAO.ST_SKIPPED.equals(from)) from = WaitlistDAO.ST_WAITING;
                    requireChange(id, from, WaitlistDAO.ST_CANCELLED);
                    FlashMessageUtil.setInfo(req, "Đã ghi nhận khách bỏ về.");
                }
                case "restore" -> {
                    requireChange(id, WaitlistDAO.ST_SKIPPED, WaitlistDAO.ST_WAITING);
                    FlashMessageUtil.setSuccess(req, "Đã đưa phiếu trở lại hàng chờ.");
                }
                default -> throw new BusinessException("Thao tác không hợp lệ.");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Waitlist action {} failed", action, ex);
            FlashMessageUtil.setError(req, "Lỗi xử lý hàng chờ, vui lòng thử lại.");
        }
        redirectTo(req, resp, redirect);
    }

    private Map<String, Object> create(HttpServletRequest req) throws SQLException {
        Integer priorityBookingId = getIntOrNull(req, "priorityBookingId");
        String name = getStr(req, "customerName");
        String phone = getStr(req, "phone");
        int guests = getInt(req, "guestCount", 2);
        String note = getStr(req, "note");
        // Khach muon ngoi dung 1 ban dang ban (chon tu so do ban o trang Check-in)
        Integer wantedTableId = getIntOrNull(req, "wantedTableId");
        if (priorityBookingId != null) {
            // Khach da dat truoc nhung ban chua san sang: lay thong tin tu don
            Booking b = bookingDAO.findBookingById(priorityBookingId);
            if (b == null) throw new BusinessException("Không tìm thấy đơn đặt trước.");
            String st = b.getBookingStatus() == null ? "" : b.getBookingStatus().toUpperCase();
            if (!"PENDING".equals(st) && !"CONFIRMED".equals(st)) {
                throw new BusinessException("Đơn " + b.getBookingCode() + " không ở trạng thái chờ vào bàn.");
            }
            if (b.getBookingDate() == null || !b.getBookingDate().isEqual(java.time.LocalDate.now())) {
                throw new BusinessException("Chỉ cấp số ưu tiên cho đơn hẹn hôm nay.");
            }
            if (waitlistDAO.hasActivePriority(priorityBookingId)) {
                throw new BusinessException("Đơn " + b.getBookingCode() + " đã có số ưu tiên đang chờ.");
            }
            name = b.getBookerName();
            phone = b.getBookerPhone();
            guests = b.getGuestCount();
            note = "Đơn đặt trước " + b.getBookingCode() + (note != null ? " · " + note : "");
        } else {
            if (name == null || name.length() < 2) throw new BusinessException("Vui lòng nhập tên khách.");
            if (name.length() > 150) name = name.substring(0, 150);
            if (!ValidationUtil.isValidPhone(phone)) {
                throw new BusinessException("Số điện thoại khách không hợp lệ (VD: 0901234567) - cần để tạo đơn khi khách vào bàn.");
            }
            if (guests < 1 || guests > 30) throw new BusinessException("Số khách phải từ 1 đến 30.");
            // Moi SDT chi giu 1 so dang cho (tranh cap trung phieu cho cung 1 khach)
            Map<String, Object> dup = waitlistDAO.findWaitingByPhone(phone.trim());
            if (dup != null) {
                throw new BusinessException("SĐT " + phone.trim() + " đang giữ số " + dup.get("ticketCode")
                        + " (khách " + dup.get("customerName") + ") chưa vào bàn. Mỗi số điện thoại chỉ lấy 1 số chờ; "
                        + "muốn đổi số khách / ghi chú hãy bỏ phiếu cũ rồi cấp lại.");
            }
            // Moi tai khoan chi giu 1 don dang hoat dong: SDT da co don mo thi luc xep ban se loi -> bao ngay khi lay so
            com.romanticdining.entity.User owner = new com.romanticdining.dao.UserDAO().findByPhone(phone.trim());
            if (owner != null && owner.isCustomer() && !ValidationUtil.isBlank(owner.getFullName())) {
                // SDT trung tai khoan khach -> phieu (va don khi vao ban) gan vao tai khoan do, dung ten trong tai khoan
                name = owner.getFullName().trim();
            }
            Map<String, Object> open = bookingDAO.findOpenBookingSummaryByPhoneToday(phone.trim());
            if (open != null) {
                throw new BusinessException("SĐT " + phone.trim() + " đang có đơn hôm nay " + open.get("bookingCode")
                        + " (" + open.get("statusLabel") + "). "
                        + "Nếu khách đến theo đơn đó, hãy cấp số ưu tiên ở trang Check-in; nếu là khách khác, dùng SĐT của người đó.");
            }
        }
        if (wantedTableId != null) {
            com.romanticdining.entity.DiningTable wt = new com.romanticdining.dao.AreaTableDAO().findTableById(wantedTableId);
            if (wt == null) throw new BusinessException("Không tìm thấy bàn khách muốn chờ.");
            if (wt.getCapacity() < guests) {
                throw new BusinessException("Bàn " + wt.getTableNumber() + " chỉ có " + wt.getCapacity() + " chỗ, không đủ cho " + guests + " khách.");
            }
            String want = "Chờ đúng Bàn " + wt.getTableNumber();
            note = note == null ? want : want + " · " + note;
        }
        if (note != null && note.length() > 500) note = note.substring(0, 500);
        Map<String, Object> created;
        try {
            created = waitlistDAO.create(name, phone, guests, note, priorityBookingId, wantedTableId);
        } catch (IllegalArgumentException ex) {
            throw new BusinessException(ex.getMessage(), ex);
        }
        created.put("name", name);
        return created;
    }

    /** Goi khach: tang so lan goi + ghi ban; tra ve cau doc loa de trinh duyet phat bang giong tieng Viet. */
    private void handleCall(HttpServletRequest req, HttpServletResponse resp, Integer id) throws IOException {
        try {
            Map<String, Object> t = id != null ? waitlistDAO.find(id) : null;
            if (t == null || !WaitlistDAO.ST_WAITING.equals(t.get("status"))) {
                JsonResponseUtil.sendError(resp, HttpServletResponse.SC_CONFLICT, "Phiếu không còn trong hàng chờ.");
                return;
            }
            Integer tableId = getIntOrNull(req, "tableId");
            String tableNumber = null;
            if (tableId != null) {
                for (Map<String, Object> ft : waitlistDAO.findFreeTablesNow()) {
                    if (tableId.equals(ft.get("tableId"))) tableNumber = (String) ft.get("tableNumber");
                }
                if (tableNumber == null && Boolean.TRUE.equals(t.get("priorityTableFree"))
                        && tableId.equals(t.get("priorityTableId"))) {
                    tableNumber = (String) t.get("priorityTableNumber");
                }
                if (tableNumber == null) {
                    JsonResponseUtil.sendError(resp, HttpServletResponse.SC_CONFLICT, "Bàn đã chọn không còn trống.");
                    return;
                }
            }
            waitlistDAO.call(id, tableId);
            int calls = ((Integer) t.get("callCount")) + 1;
            String speech = "Xin mời quý khách số " + spellCode((String) t.get("ticketCode"))
                    + ", anh chị " + t.get("customerName")
                    + (tableNumber != null ? ", vào bàn " + spellCode(tableNumber) : ", đến quầy lễ tân") + ".";
            // Doc loa 2 thu tieng: tieng Viet truoc, tieng Anh sau (ten khach bo dau de giong tieng Anh doc ro)
            String speechEn = "Calling ticket number " + spellCode((String) t.get("ticketCode"))
                    + ", " + stripAccents(String.valueOf(t.get("customerName")))
                    + (tableNumber != null ? ", please proceed to table " + spellCode(tableNumber)
                                           : ", please come to the reception desk") + ". Thank you.";
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("speech", speech);
            data.put("speechEn", speechEn);
            data.put("callCount", calls);
            data.put("tableNumber", tableNumber);
            JsonResponseUtil.sendSuccess(resp, "Đã gọi khách", data);
        } catch (SQLException ex) {
            LOGGER.error("Waitlist call failed", ex);
            JsonResponseUtil.sendError(resp, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Lỗi gọi khách.");
        }
    }

    /** Xep khach vao ban: so uu tien -> check-in don da dat (doi sang ban da chon); so thuong -> tao don walk-in ARRIVED. */
    /** Tien coc con thieu cua don dat truoc dang cho xu ly (PENDING); don da xac nhan / da coc du = 0. */
    private BigDecimal depositDue(int bookingId) throws SQLException {
        Booking b = bookingDAO.findBookingById(bookingId);
        if (b == null || !"PENDING".equalsIgnoreCase(b.getBookingStatus())) return BigDecimal.ZERO;
        com.romanticdining.entity.BookingBillSummary bill = bookingDAO.findBillByBookingId(bookingId);
        BigDecimal deposit = bill != null && bill.getDepositAmount() != null ? bill.getDepositAmount() : BigDecimal.ZERO;
        BigDecimal paid = b.getTotalPaid() != null ? b.getTotalPaid() : BigDecimal.ZERO;
        return deposit.subtract(paid).max(BigDecimal.ZERO);
    }

    /** Gan so tien coc con thieu (+ han chuyen khoan) vao phieu uu tien / don goi y de trang hang cho hien truoc. */
    private void annotateDeposits(List<Map<String, Object>> rows, String bookingIdKey) {
        for (Map<String, Object> r : rows) {
            Object bid = r.get(bookingIdKey);
            if (!(bid instanceof Integer)) continue;
            try {
                BigDecimal due = depositDue((Integer) bid);
                if (due.signum() > 0) {
                    r.put("depositDue", due);
                    Booking b = bookingDAO.findBookingById((Integer) bid);
                    if (b != null && b.getPaymentDeadline() != null) {
                        r.put("depositDeadline", b.getPaymentDeadline().toLocalTime().toString().substring(0, 5));
                    }
                }
            } catch (SQLException ex) {
                LOGGER.warn("Cannot read deposit of booking {}: {}", bid, ex.getMessage());
            }
        }
    }

    private String seat(Integer id, Integer tableId, int actorId, boolean collectDeposit) throws SQLException {
        if (id == null) throw new BusinessException("Không tìm thấy phiếu chờ.");
        Object[] res = com.romanticdining.config.DBContext.executeInJoinedTransaction(conn -> {
            if (!waitlistDAO.lockWaitingForSeat(conn, id)) {
                Map<String, Object> cur = waitlistDAO.find(id);
                if (cur == null) throw new BusinessException("Không tìm thấy phiếu chờ.");
                throw new BusinessException("Phiếu " + cur.get("ticketCode") + " không còn trong hàng chờ (" + cur.get("statusLabel") + ").");
            }
            Map<String, Object> t = waitlistDAO.find(id);
            if (t == null || !WaitlistDAO.ST_WAITING.equals(t.get("status"))) {
                throw new BusinessException("Không tìm thấy phiếu chờ hợp lệ.");
            }
            Integer chosenTableId = tableId != null ? tableId : (Integer) t.get("assignedTableId");
            if (chosenTableId == null) throw new BusinessException("Vui lòng chọn bàn cho khách.");

            int bookingId;
            String depositNote = "";
            Integer priorityBookingId = (Integer) t.get("priorityBookingId");
            if (priorityBookingId != null) {
                Booking b = bookingDAO.findBookingById(priorityBookingId);
                if (b == null) throw new BusinessException("Đơn đặt trước của phiếu không còn tồn tại.");
                String st = b.getBookingStatus() == null ? "" : b.getBookingStatus().toUpperCase();
                BigDecimal due = depositDue(priorityBookingId);
                if (due.signum() > 0) {
                    if (!collectDeposit) {
                        throw new BusinessException("Đơn " + b.getBookingCode() + " chưa trả tiền cọc " + vnd(due)
                                + ". Bấm \"Thu cọc tiền mặt & vào bàn\" hoặc \"Mã QR cọc\" trên phiếu để thu cọc trước.");
                    }
                    if (b.getBookingDate() == null || !b.getBookingDate().isEqual(java.time.LocalDate.now())) {
                        throw new BusinessException("Đơn " + b.getBookingCode() + " không hẹn hôm nay, chưa thu cọc.");
                    }
                    paymentCouponService.processPayment(priorityBookingId, null, "DEPOSIT", "CASH", null, actorId);
                    depositNote = " Đã thu cọc tiền mặt " + vnd(due) + ".";
                    Booking paid = bookingDAO.findBookingById(priorityBookingId);
                    st = paid != null && paid.getBookingStatus() != null ? paid.getBookingStatus().toUpperCase() : st;
                    if ("PENDING".equals(st)) {
                        bookingService.updateBookingStatusByStaff(priorityBookingId, "CONFIRMED", actorId, null, null);
                    }
                }
                if (!"ARRIVED".equals(st)) {
                    bookingService.updateBookingStatusByStaff(priorityBookingId, "ARRIVED", actorId, b.getBookerPhone(),
                            chosenTableId.equals(b.getTableId()) ? null : chosenTableId, true);
                }
                bookingId = priorityBookingId;
            } else {
                BookingDraft draft = new BookingDraft();
                draft.setRestaurantId(AppConfig.getPrimaryRestaurantId());
                draft.setTableId(chosenTableId);
                draft.setBookingDate(java.time.LocalDate.now());
                draft.setArrivalTime(LocalTime.now().withSecond(0).withNano(0));
                draft.setGuestCount((Integer) t.get("guestCount"));
                draft.setDurationHours(BigDecimal.valueOf(BookingService.defaultStayHours()));
                BookingService.CounterBookingResult r = bookingService.createCounterBooking("WALK_IN",
                        (String) t.get("customerName"), (String) t.get("phone"), null, draft, null,
                        "Khách từ hàng chờ số " + t.get("ticketCode")
                                + (t.get("note") != null ? " · " + t.get("note") : ""), true);
                bookingId = r.bookingId();
            }
            if (!waitlistDAO.markSeated(id, chosenTableId, bookingId)) {
                throw new BusinessException("Phiếu vừa được nhân viên khác xử lý trước đó.");
            }
            return new Object[]{bookingId, depositNote, t, chosenTableId};
        });
        int bookingId = (Integer) res[0];
        String depositNote = (String) res[1];
        @SuppressWarnings("unchecked")
        Map<String, Object> t = (Map<String, Object>) res[2];
        int chosenTableId = (Integer) res[3];
        TableQrDAO.ensureTokensQuietly();
        String preorderNote = transferPreorder(id, bookingId, actorId);
        Booking seated = bookingDAO.findBookingById(bookingId);
        String tableNo = seated != null ? seated.getTableNumber() : String.valueOf(chosenTableId);
        return "Đã xếp khách số " + t.get("ticketCode") + " (" + t.get("customerName") + ") vào Bàn " + tableNo
                + (seated != null ? " · đơn " + seated.getBookingCode() : "") + "." + depositNote + preorderNote;
    }

    private static String vnd(BigDecimal v) {
        return String.format("%,d", (v == null ? BigDecimal.ZERO : v).longValue()).replace(',', '.') + "đ";
    }

    /** Dong bo phieu uu tien voi trang thai don (don check-in / huy o trang khac). Loi khong chan trang. */
    private void syncQuietly() {
        try {
            waitlistDAO.syncPriorityTickets();
        } catch (SQLException ex) {
            LOGGER.warn("Cannot sync priority waitlist tickets: {}", ex.getMessage());
        }
    }

    /**
     * Chuyen cac mon khach goi truoc (quet QR phieu cho) vao don vua vao ban, tinh vao hoa don.
     * Mon het hang / loi tung mon thi bo qua va bao lai cho nhan vien.
     */
    private String transferPreorder(int waitlistId, int bookingId, int actorId) {
        try {
            java.util.List<Map<String, Object>> pre = waitlistDAO.findPreorder(waitlistId);
            if (pre.isEmpty()) return "";
            com.romanticdining.dao.MenuComboDAO menuDAO = new com.romanticdining.dao.MenuComboDAO();
            int moved = 0;
            java.util.List<String> failed = new java.util.ArrayList<>();
            for (Map<String, Object> p : pre) {
                int itemId = (Integer) p.get("itemId");
                int qty = (Integer) p.get("quantity");
                try {
                    menuDAO.addExtraItemByStaff(bookingId, itemId, qty, actorId);
                    moved += qty;
                } catch (IllegalArgumentException | SQLException ex) {
                    failed.add(qty + "x " + p.get("itemName"));
                }
            }
            waitlistDAO.clearPreorder(waitlistId);
            return (moved > 0 ? " Đã chuyển " + moved + " món khách gọi trước vào đơn." : "")
                    + (failed.isEmpty() ? "" : " Không chuyển được: " + String.join(", ", failed) + " (hết món), vui lòng báo khách.");
        } catch (SQLException ex) {
            LOGGER.warn("Cannot transfer waitlist preorder {}: {}", waitlistId, ex.getMessage());
            return " Chưa chuyển được món gọi trước, vui lòng kiểm tra lại.";
        }
    }

    private void requireChange(Integer id, String from, String to) throws SQLException {
        if (id == null || !waitlistDAO.changeStatus(id, from, to)) {
            throw new BusinessException("Phiếu đã được xử lý trước đó, vui lòng tải lại trang.");
        }
    }

    private int countAhead(Map<String, Object> t) throws SQLException {
        if (!WaitlistDAO.ST_WAITING.equals(t.get("status"))) return 0;
        int ahead = 0;
        for (Map<String, Object> e : waitlistDAO.findToday()) {
            if (e.get("id").equals(t.get("id"))) break;
            if (WaitlistDAO.ST_WAITING.equals(e.get("status"))) ahead++;
        }
        return ahead;
    }

    /** "W01" -> "W 01", "B05" -> "B 05": giong doc doc tung phan cho ro. */
    private static String stripAccents(String s) {
        if (s == null) return "";
        String n = java.text.Normalizer.normalize(s.replace('đ', 'd').replace('Đ', 'D'), java.text.Normalizer.Form.NFD);
        return n.replaceAll("\\p{M}+", "");
    }

    private static String spellCode(String code) {
        if (code == null) return "";
        return code.replaceAll("([A-Za-z]+)(\\d+)", "$1 $2");
    }
}
