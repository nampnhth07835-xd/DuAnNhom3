package com.romanticdining.service;

import com.romanticdining.config.DBContext;
import com.romanticdining.dao.BookingDAO;
import com.romanticdining.dao.MenuComboDAO;
import com.romanticdining.dao.TableOpsDAO;
import com.romanticdining.entity.Booking;
import com.romanticdining.entity.BookingBillSummary;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Hoa don / thanh toan gop cho nhom ban lien ket (don goc + khach den them + ban tach).
 * Moi ban van la mot don rieng (bep, dich vu, bao cao theo ban), chi gop lai khi in hoa don va thu tien.
 */
public class GroupBillService {

    private final BookingService bookingService = new BookingService();
    private final BookingDAO bookingDAO = new BookingDAO();
    private final TableOpsDAO tableOpsDAO = new TableOpsDAO();
    private final MenuComboDAO menuComboDAO = new MenuComboDAO();

    /** sections: moi ban mot muc; totals: cong don ca nhom. */
    public record GroupBill(List<Map<String, Object>> sections, Map<String, Object> totals) {
        /** Cac don con phai thu tien (de thu gop). */
        public List<Integer> payableIds() {
            List<Integer> ids = new ArrayList<>();
            for (Map<String, Object> s : sections) {
                BookingBillSummary bill = (BookingBillSummary) s.get("bill");
                if (bill != null && bill.getRemainingAmount() != null && bill.getRemainingAmount().signum() > 0) {
                    ids.add(((Booking) s.get("booking")).getBookingId());
                }
            }
            return ids;
        }

        public List<Integer> memberIds() {
            List<Integer> ids = new ArrayList<>();
            for (Map<String, Object> s : sections) ids.add(((Booking) s.get("booking")).getBookingId());
            return ids;
        }
    }

    /**
     * Tai hoa don ca nhom cua don {@code bookingId}. Tra ve null neu don khong thuoc nhom >= 2 ban.
     *
     * @param ownerGuard    != null: khach hang chi xem cac ban do chinh minh dat
     * @param syncOvertime  true (trang thu ngan): cap nhat phu phi ngoi qua gio cua tung ban truoc khi tinh tien
     */
    public GroupBill load(int bookingId, Integer ownerGuard, boolean syncOvertime) throws SQLException {
        List<Map<String, Object>> members = tableOpsDAO.findLinkedBookings(bookingId);
        if (members == null || members.size() < 2) return null;

        List<Map<String, Object>> sections = new ArrayList<>();
        BigDecimal subtotal = BigDecimal.ZERO, discount = BigDecimal.ZERO, total = BigDecimal.ZERO,
                paid = BigDecimal.ZERO, remaining = BigDecimal.ZERO, overtime = BigDecimal.ZERO;
        int guests = 0;
        List<String> tableNames = new ArrayList<>();
        for (Map<String, Object> m : members) {
            int memberId = ((Number) m.get("bookingId")).intValue();
            Map<String, Object> stayInfo = null;
            if (syncOvertime) {
                try { stayInfo = bookingDAO.syncStayOvertime(memberId); } catch (Exception ignored) { /* khong chan thanh toan */ }
            }
            BookingService.BookingDetailBundle b;
            try {
                b = bookingService.getBookingDetail(memberId, ownerGuard);
            } catch (BusinessException notMine) {
                continue; // ban do nguoi khac dat -> khach khong duoc xem
            }
            if ("CANCELLED".equalsIgnoreCase(b.booking().getBookingStatus())) continue;

            Map<String, Object> sec = new LinkedHashMap<>(m);
            sec.put("booking", b.booking());
            sec.put("bill", b.bill());
            sec.put("linkedServices", b.linkedServices());
            sec.put("payments", b.payments());
            sec.put("stayInfo", stayInfo);
            try { sec.put("menuLines", menuComboDAO.findBookingMenuLines(memberId)); } catch (Exception ignored) { /* khong chan in */ }
            try { sec.put("extraTables", tableOpsDAO.findExtraTables(memberId)); } catch (Exception ignored) { /* chua co ban gop */ }

            // Phu phi ngoi qua gio da cong vao phu thu ban -> tach ra mot dong rieng cho ro
            BigDecimal ot = readOvertimeFee(memberId);
            BigDecimal surcharge = b.bill() != null ? nz(b.bill().getTableSurcharge()) : BigDecimal.ZERO;
            if (ot.compareTo(surcharge) > 0) ot = surcharge;
            sec.put("overtimeFee", ot);
            sec.put("tableFee", surcharge.subtract(ot));
            sections.add(sec);

            if (b.bill() != null) {
                subtotal = subtotal.add(nz(b.bill().getSubtotalBeforeDiscount()));
                discount = discount.add(nz(b.bill().getDiscountAmount()));
                total = total.add(nz(b.bill().getTotalAmount()));
                remaining = remaining.add(nz(b.bill().getRemainingAmount()));
            }
            overtime = overtime.add(ot);
            paid = paid.add(nz(b.booking().getTotalPaid()));
            guests += b.booking().getGuestCount();
            if (b.booking().getTableNumber() != null) tableNames.add(b.booking().getTableNumber());
        }
        if (sections.size() < 2) return null;

        Booking root = (Booking) sections.get(0).get("booking");
        Map<String, Object> totals = new LinkedHashMap<>();
        totals.put("subtotal", subtotal);
        totals.put("discount", discount);
        totals.put("total", total);
        totals.put("paid", paid);
        totals.put("remaining", remaining);
        totals.put("overtime", overtime);
        totals.put("guests", guests);
        totals.put("tables", String.join(" · ", tableNames));
        totals.put("count", sections.size());
        totals.put("rootCode", root.getBookingCode());
        totals.put("rootBooker", root.getBookerName());
        return new GroupBill(sections, totals);
    }

    private BigDecimal readOvertimeFee(int bookingId) {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT ISNULL([overtime_extra_fee], 0) FROM [bookings] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getBigDecimal(1) != null ? rs.getBigDecimal(1) : BigDecimal.ZERO;
            }
        } catch (SQLException ex) {
            return BigDecimal.ZERO; // cot chua co -> coi nhu khong co phi qua gio
        }
    }

    private static BigDecimal nz(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v;
    }
}
