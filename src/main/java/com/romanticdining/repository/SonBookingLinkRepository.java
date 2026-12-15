package com.romanticdining.repository;

import com.romanticdining.entity.cakes_gift.Booking_cake_orders;
import com.romanticdining.entity.cakes_gift.Booking_gift_orders;
import com.romanticdining.entity.cakes_gift.Cake_catalog;
import com.romanticdining.entity.cakes_gift.Gift_catalog;
import com.romanticdining.hibernate.HibernateUtils;
import com.romanticdining.dao.EventOperationsDAO;
import com.romanticdining.service.CakeGiftOptions;
import org.hibernate.Session;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Gan don banh / hoa &amp; qua (tao tu trang khach cua module son) vao DON DAT BAN cua khach, trong 1 transaction Hibernate:
 * <ol>
 *   <li>Khoa don dat ban, kiem tra dung chu don, don con hieu luc (cho coc / da xac nhan / dang ngoi).</li>
 *   <li>Moi don chi 1 banh va 1 phan qua (bang booking_service_links).</li>
 *   <li>Luu don banh / qua (Hibernate persist), gan vao booking_service_links.</li>
 *   <li>Cong tien vao hoa don (cake_cost / gift_cost), tinh lai tong &amp; con phai thu.</li>
 *   <li>Them viec can chuan bi (event_prep_checklists) va nhat ky don (event_progress_logs).</li>
 * </ol>
 * Gia luon lay tu danh muc o server (khach khong tu dat gia).
 */
public class SonBookingLinkRepository {

    public static final List<String> ACTIVE_STATUSES = List.of("PENDING", "CONFIRMED", "ARRIVED");

    /** Cac don dat ban con hieu luc cua khach (hom nay tro di), kem co / chua co banh, qua. */
    public List<Map<String, Object>> findActiveBookings(int userId) {
        return HibernateUtils.read(s -> {
            List<Map<String, Object>> list = new ArrayList<>();
            for (Object[] r : SonSql.rows(s, """
                    SELECT b.[booking_id], b.[booking_code], b.[booking_date], b.[start_time], b.[booking_status],
                           l.[cake_order_id], l.[gift_order_id], t.[table_number], b.[end_time]
                    FROM [bookings] b
                    LEFT JOIN [booking_service_links] l ON l.[booking_id] = b.[booking_id]
                    LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                    WHERE b.[user_id] = ?1 AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')
                      AND b.[booking_date] >= CAST(GETDATE() AS DATE)
                    ORDER BY b.[booking_date], b.[start_time], b.[booking_id]""", userId)) {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("bookingId", SonSql.toInt(r[0]));
                m.put("bookingCode", SonSql.str(r[1]));
                LocalDate d = SonSql.toDate(r[2]);
                m.put("bookingDate", d);
                m.put("bookingDateLabel", d != null ? String.format("%02d/%02d/%d", d.getDayOfMonth(), d.getMonthValue(), d.getYear()) : "");
                var t = SonSql.toTime(r[3]);
                m.put("startTime", t != null ? t.toString().substring(0, 5) : "");
                m.put("status", SonSql.str(r[4]));
                m.put("hasCake", r[5] != null);
                m.put("hasGift", r[6] != null);
                m.put("tableNumber", SonSql.str(r[7]));
                var e = SonSql.toTime(r[8]);
                m.put("endTime", e != null ? e.toString().substring(0, 5) : "");
                // So gio con lai den gio hen (de trang khach bao truoc banh thiet ke rieng / tuy chinh co kip khong)
                m.put("hoursUntil", d != null && t != null
                        ? java.time.Duration.between(LocalDateTime.now(), d.atTime(t)).toMinutes() / 60.0 : 0.0);
                list.add(m);
            }
            return list;
        });
    }

    /**
     * Tao don banh (co san / co san da chinh / thiet ke rieng) va gan vao don dat ban. Gia da tinh o server (CakeGiftOptions).
     * @param leadHours so gio toi thieu phai dat truoc gio hen (0 = khong gioi han), theo loai banh
     * @return ma don dat ban
     */
    public String attachCakeOrder(Integer ownerUserId, int bookingId, Booking_cake_orders order, Integer actorStaffId, int leadHours) {
        return HibernateUtils.inTransaction(s -> {
            BookingRef b = lockBooking(s, bookingId, ownerUserId);
            if (b.cakeOrderId != null) {
                throw new IllegalArgumentException("Đơn " + b.code + " đã có bánh. Mỗi đơn đặt bàn chỉ đặt 1 bánh.");
            }
            Cake_catalog cake = order.getCakeCatalog() != null ? s.find(Cake_catalog.class, order.getCakeCatalog().getCakeId()) : null;
            if (cake == null) throw new IllegalArgumentException("Mẫu bánh không tồn tại.");
            boolean custom = "CUSTOM".equalsIgnoreCase(cake.getCategory()) && order.getCustomSize() != null && order.getCakeColor() != null;
            checkLeadTime(b, leadHours, custom ? "Bánh thiết kế riêng" : "Bánh có chỉnh sửa (đổi cỡ / cốt / màu / yêu cầu riêng)");
            // Banh thiet ke rieng co 2 moc: gio phuc vu va gio mang ra bat ngo; banh co san 2 moc trung nhau
            boolean twoTimes = order.getServingTime() != null && !order.getServingTime().equals(order.getSurpriseServingTime());
            if (twoTimes) checkWithinStay(b, order.getServingTime(), "Thời gian dự kiến phục vụ bánh");
            checkWithinStay(b, order.getSurpriseServingTime(), twoTimes ? "Thời điểm mang bánh ra bất ngờ" : "Giờ mang bánh ra");
            order.setCakeCatalog(cake);
            if (order.getPrice() == null || order.getPrice().signum() <= 0) order.setPrice(cake.getBasePrice());
            s.persist(order);
            s.flush();
            link(s, b, "cake_order_id", order.getCakeOrderId());
            addToBill(s, b, "cake_cost", order.getPrice());
            String what = cake.getCakeName() + cakeChanges(order, custom);
            prep(s, b, EventOperationsDAO.SVC_CAKE, "Chuẩn bị bánh " + what
                            + (order.getCustomWrittenText() != null ? " - chữ \"" + order.getCustomWrittenText() + "\"" : "")
                            + (order.getCandleType() != null ? ", nến " + order.getCandleType() : "")
                            + (twoTimes ? ", xong lúc " + fmt(order.getServingTime()) : "")
                            + (order.getSurpriseServingTime() != null ? ", mang ra " + (twoTimes ? "bất ngờ " : "") + "lúc " + fmt(order.getSurpriseServingTime()) : ""),
                    "Khách đặt thêm bánh " + what + " (" + SonSql.vnd(order.getPrice()) + ")."
                            + (order.getSpecialRequest() != null ? " Yêu cầu: " + order.getSpecialRequest() : ""));
            SonSql.staffAudit(s, actorStaffId, "ADD_SERVICE", "bookings", bookingId, "Thêm bánh " + what + " vào đơn " + b.code);
            return b.code;
        });
    }

    /**
     * Tao don hoa / qua kem thiep (co the doi co, tong mau, yeu cau rieng) va gan vao don dat ban.
     * Gia = gia danh muc x he so co (CakeGiftOptions.giftPrice), tinh lai tai day tu CSDL.
     * @param leadHours so gio toi thieu phai dat truoc gio hen khi khach tuy chinh (0 = khong gioi han)
     * @return ma don dat ban
     */
    public String attachGiftOrder(Integer ownerUserId, int bookingId, Booking_gift_orders order, Integer actorStaffId, int leadHours) {
        return HibernateUtils.inTransaction(s -> {
            BookingRef b = lockBooking(s, bookingId, ownerUserId);
            if (b.giftOrderId != null) {
                throw new IllegalArgumentException("Đơn " + b.code + " đã có hoa & quà. Mỗi đơn đặt bàn chỉ đặt 1 phần quà.");
            }
            Gift_catalog gift = order.getGiftCatalog() != null ? s.find(Gift_catalog.class, order.getGiftCatalog().getGiftId()) : null;
            if (gift == null) throw new IllegalArgumentException("Hoa / quà tặng không tồn tại.");
            if (order.isCustomized()) checkLeadTime(b, leadHours, "Hoa & quà có tùy chỉnh (đổi cỡ / tông màu / yêu cầu riêng)");
            checkWithinStay(b, order.getDeliveryTimeSpot(), "Giờ trao quà");
            order.setGiftCatalog(gift);
            order.setPrice(CakeGiftOptions.giftPrice(gift.getPrice(), gift.getCategory(), order.getGiftSize()));
            s.persist(order);
            s.flush();
            link(s, b, "gift_order_id", order.getGiftOrderId());
            addToBill(s, b, "gift_cost", order.getPrice());
            StringBuilder changes = new StringBuilder();
            if (order.getGiftSize() != null) changes.append("cỡ ").append(order.getGiftSize());
            if (order.getColorTone() != null) changes.append(changes.length() > 0 ? ", " : "").append("tông ").append(order.getColorTone());
            String what = gift.getGiftName() + (changes.length() > 0 ? " (" + changes + ")" : "");
            prep(s, b, EventOperationsDAO.SVC_GIFT, "Chuẩn bị " + what + " & thiệp"
                            + (order.getDeliveryTimeSpot() != null ? ", trao lúc " + order.getDeliveryTimeSpot().toString().substring(0, 5) : ""),
                    "Khách đặt thêm " + what + " (" + SonSql.vnd(order.getPrice()) + ")."
                            + (order.getSpecialRequest() != null ? " Yêu cầu: " + order.getSpecialRequest() : ""));
            SonSql.staffAudit(s, actorStaffId, "ADD_SERVICE", "bookings", bookingId, "Thêm " + what + " vào đơn " + b.code);
            return b.code;
        });
    }

    /** Mo ta ngan phan khach da chinh tren banh, vd " (đổi cỡ 18cm, cốt Matcha, màu Hồng pastel)". */
    private static String cakeChanges(Booking_cake_orders o, boolean custom) {
        List<String> parts = new ArrayList<>();
        if (custom) parts.add("thiết kế riêng");
        if (o.getCustomSize() != null) parts.add((custom ? "" : "đổi ") + "cỡ " + o.getCustomSize());
        if (o.getCustomFlavor() != null) parts.add("cốt " + o.getCustomFlavor());
        if (o.getCakeColor() != null) parts.add("màu " + o.getCakeColor());
        return parts.isEmpty() ? "" : " (" + String.join(", ", parts) + ")";
    }

    /** Dich vu can lam truoc: gio hen phai cach hien tai it nhat leadHours gio. */
    private static void checkLeadTime(BookingRef b, int leadHours, String what) {
        if (leadHours <= 0 || b.date == null) return;
        LocalDateTime start = b.date.atTime(b.start != null ? b.start : LocalTime.MIDNIGHT);
        if (LocalDateTime.now().plusHours(leadHours).isAfter(start)) {
            throw new IllegalArgumentException(what + " cần đặt trước giờ hẹn ít nhất " + leadHours
                    + " giờ để bếp kịp chuẩn bị. Đơn " + b.code + " hẹn lúc " + fmt(b.start) + " ngày "
                    + String.format("%02d/%02d", b.date.getDayOfMonth(), b.date.getMonthValue())
                    + " nên không kịp. Bạn có thể chọn mẫu có sẵn giữ nguyên.");
        }
    }

    /** Gio mang banh / trao qua phai nam trong thoi gian khach ngoi tai ban. */
    private static void checkWithinStay(BookingRef b, LocalTime t, String label) {
        if (t == null || b.start == null) return;
        LocalTime end = b.end != null ? b.end : b.start.plusHours(4);
        if (!com.romanticdining.util.StayWindow.contains(b.start, end, t)) { // ho tro ca khung gio qua nua dem
            throw new IllegalArgumentException(label + " phải trong thời gian bạn ngồi tại bàn của đơn " + b.code
                    + " (" + fmt(b.start) + " – " + fmt(end) + ").");
        }
    }

    private static String fmt(LocalTime t) { return t != null ? t.toString().substring(0, 5) : "--:--"; }

    // ------------------------------------------------------------------ noi bo

    private record BookingRef(int id, String code, Integer cakeOrderId, Integer giftOrderId, boolean hasLink,
                              LocalDate date, LocalTime start, LocalTime end) {}

    private BookingRef lockBooking(Session s, int bookingId, Integer ownerUserId) {
        List<Object[]> rows = SonSql.rows(s, """
                SELECT b.[booking_code], b.[user_id], b.[booking_status], b.[booking_date], b.[start_time], b.[end_time]
                FROM [bookings] b WITH (UPDLOCK) WHERE b.[booking_id] = ?1""", bookingId);
        if (rows.isEmpty()) throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn.");
        Object[] r = rows.get(0);
        String code = SonSql.str(r[0]);
        if (ownerUserId != null && !ownerUserId.equals(SonSql.toInt(r[1]))) {
            throw new IllegalArgumentException("Đơn đặt bàn này không thuộc tài khoản của bạn.");
        }
        String status = SonSql.str(r[2]);
        if (status == null || !ACTIVE_STATUSES.contains(status.toUpperCase())) {
            throw new IllegalArgumentException("Đơn " + code + " đã kết thúc hoặc đã hủy, không thêm bánh / quà được.");
        }
        LocalDate date = SonSql.toDate(r[3]);
        if (date != null && date.isBefore(LocalDate.now())) {
            throw new IllegalArgumentException("Đơn " + code + " đã qua ngày, không thêm bánh / quà được.");
        }
        List<Object[]> link = SonSql.rows(s,
                "SELECT [cake_order_id], [gift_order_id] FROM [booking_service_links] WITH (UPDLOCK) WHERE [booking_id] = ?1", bookingId);
        LocalTime start = SonSql.toTime(r[4]), end = SonSql.toTime(r[5]);
        if (link.isEmpty()) return new BookingRef(bookingId, code, null, null, false, date, start, end);
        return new BookingRef(bookingId, code, SonSql.toInt(link.get(0)[0]), SonSql.toInt(link.get(0)[1]), true, date, start, end);
    }

    private void link(Session s, BookingRef b, String column, Integer orderId) {
        if (b.hasLink) {
            SonSql.exec(s, "UPDATE [booking_service_links] SET [" + column + "] = ?1 WHERE [booking_id] = ?2", orderId, b.id);
        } else {
            SonSql.exec(s, "INSERT INTO [booking_service_links] ([booking_id], [" + column + "]) VALUES (?1, ?2)", b.id, orderId);
        }
    }

    private void addToBill(Session s, BookingRef b, String column, BigDecimal amount) {
        int n = SonSql.exec(s, "UPDATE [booking_bill_summaries] SET [" + column + "] = [" + column + "] + ?1 WHERE [booking_id] = ?2",
                amount != null ? amount : BigDecimal.ZERO, b.id);
        if (n == 0) throw new IllegalArgumentException("Đơn " + b.code + " chưa có hóa đơn.");
        BigDecimal paid = SonSql.toMoney(SonSql.one(s,
                "SELECT ISNULL(SUM([amount]), 0) FROM [booking_payments] WHERE [booking_id] = ?1 AND [payment_status] = 'PAID'", b.id));
        SonSql.exec(s, """
                UPDATE s
                SET [total_amount] = x.total,
                    [remaining_amount] = CASE WHEN x.total - ?1 > 0 THEN x.total - ?1 ELSE 0 END
                FROM [booking_bill_summaries] s
                CROSS APPLY (SELECT CASE WHEN s.[table_surcharge] + s.[decor_cost] + s.[cake_cost] + s.[gift_cost] + s.[menu_cost]
                                              + s.[photography_cost] - s.[discount_amount] > 0
                                         THEN s.[table_surcharge] + s.[decor_cost] + s.[cake_cost] + s.[gift_cost] + s.[menu_cost]
                                              + s.[photography_cost] - s.[discount_amount] ELSE 0 END AS total) x
                WHERE s.[booking_id] = ?2""", paid, b.id);
        s.doWork(conn -> {
            com.romanticdining.dao.CouponDAO cdao = new com.romanticdining.dao.CouponDAO();
            try {
                cdao.resyncDiscountInTransaction(conn, b.id);
                cdao.refreshDepositInTransaction(conn, b.id);
            } catch (java.sql.SQLException ex) {
                throw new RuntimeException("Không đồng bộ được khuyến mãi & tiền cọc: " + ex.getMessage(), ex);
            }
        });
    }

    private void prep(Session s, BookingRef b, String serviceType, String checklistItem, String logNote) {
        SonSql.exec(s, "INSERT INTO [event_prep_checklists] ([booking_id], [item_name], [is_completed], [service_type]) VALUES (?1, ?2, 0, ?3)",
                b.id, checklistItem.length() > 150 ? checklistItem.substring(0, 147) + "..." : checklistItem, serviceType);
        SonSql.exec(s, "INSERT INTO [event_progress_logs] ([booking_id], [status_step], [note]) VALUES (?1, N'SERVICE_ADDED', ?2)",
                b.id, logNote);
    }
}
