package com.romanticdining.repository;

import com.romanticdining.dao.EventOperationsDAO;
import com.romanticdining.entity.cakes_gift.Booking_cake_orders;
import com.romanticdining.hibernate.HibernateUtils;
import org.hibernate.Session;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Don banh kem (module son, Hibernate). Tao don moi qua SonBookingLinkRepository de gan vao don dat ban. */
public class Booking_cake_ordersRepository {

    /** Tat ca don banh, moi nhat truoc, kem ma don dat ban &amp; ten khach. */
    public List<Booking_cake_orders> getAll() {
        return HibernateUtils.read(s -> {
            List<Booking_cake_orders> list = s.createQuery(
                    "FROM Booking_cake_orders o LEFT JOIN FETCH o.cakeCatalog ORDER BY o.cakeOrderId DESC", Booking_cake_orders.class).list();
            attachBookingInfo(s, list);
            return list;
        });
    }

    /** Loc don banh: tu khoa (ten banh, chu viet, mau, ma don), danh muc, huong vi, kich co, trang thai xac nhan mau. */
    public List<Booking_cake_orders> search(String keyword, String category, String flavor, String size, String confirmed) {
        List<Booking_cake_orders> all = getAll();
        String kw = keyword != null ? keyword.trim().toLowerCase() : "";
        return all.stream().filter(o -> {
            if (!kw.isEmpty()) {
                String hay = String.join(" ",
                        o.getCakeCatalog() != null ? nz(o.getCakeCatalog().getCakeName()) : "",
                        nz(o.getCustomWrittenText()), nz(o.getCakeColor()), nz(o.getBookingCode()), nz(o.getCustomerName())).toLowerCase();
                if (!hay.contains(kw)) return false;
            }
            if (notBlank(category) && (o.getCakeCatalog() == null || !category.equals(o.getCakeCatalog().getCategory()))) return false;
            if (notBlank(flavor) && !flavor.equalsIgnoreCase(nz(o.getDisplayFlavor()))) return false;
            if (notBlank(size) && !size.equalsIgnoreCase(nz(o.getDisplaySize()))) return false;
            // Loc theo tien do tu dong: WAITING / IN_PROGRESS / DONE / CANCELLED
            if (notBlank(confirmed) && !confirmed.equalsIgnoreCase(nz(o.getProgressStatus()))) return false;
            return true;
        }).toList();
    }

    public Booking_cake_orders getOne(Integer id) {
        if (id == null) return null;
        return HibernateUtils.read(s -> {
            Booking_cake_orders o = s.find(Booking_cake_orders.class, id);
            if (o != null) attachBookingInfo(s, List.of(o));
            return o;
        });
    }

    /** Bep / quan ly xac nhan (hoac bo xac nhan) mau banh thiet ke rieng. */
    public void setDesignConfirmed(Integer cakeOrderId, boolean confirmed, Integer actorStaffId) {
        HibernateUtils.inTransaction(s -> {
            Booking_cake_orders o = s.find(Booking_cake_orders.class, cakeOrderId);
            if (o == null) throw new IllegalArgumentException("Không tìm thấy đơn bánh #" + cakeOrderId + ".");
            o.setDesignConfirmed(confirmed);
            SonSql.staffAudit(s, actorStaffId, confirmed ? "CONFIRM_CAKE_DESIGN" : "UNCONFIRM_CAKE_DESIGN",
                    "booking_cake_orders", cakeOrderId, (confirmed ? "Xác nhận" : "Bỏ xác nhận") + " mẫu bánh đơn #" + cakeOrderId);
            return null;
        });
    }

    static void attachBookingInfo(Session s, List<Booking_cake_orders> list) {
        if (list.isEmpty()) return;
        Map<Integer, Object[]> byOrder = new HashMap<>();
        for (Object[] r : SonSql.rows(s, """
                SELECT l.[cake_order_id], b.[booking_id], b.[booking_code], COALESCE(b.[booker_name], u.[full_name]),
                       """ + EventOperationsDAO.progressSql("b", EventOperationsDAO.SVC_CAKE) + "\n" + """
                FROM [booking_service_links] l
                INNER JOIN [bookings] b ON b.[booking_id] = l.[booking_id]
                LEFT JOIN [users] u ON u.[user_id] = b.[user_id]
                WHERE l.[cake_order_id] IS NOT NULL""")) {
            byOrder.put(SonSql.toInt(r[0]), r);
        }
        for (Booking_cake_orders o : list) {
            Object[] r = byOrder.get(o.getCakeOrderId());
            if (r != null) {
                o.setBookingId(SonSql.toInt(r[1]));
                o.setBookingCode(SonSql.str(r[2]));
                o.setCustomerName(SonSql.str(r[3]));
                o.setProgressStatus(SonSql.str(r[4]));
            }
        }
    }

    private static String nz(String v) { return v != null ? v : ""; }
    private static boolean notBlank(String v) { return v != null && !v.isBlank(); }

    public static void main(String[] args) {
        System.out.println(new Booking_cake_ordersRepository().getAll());
    }
}
