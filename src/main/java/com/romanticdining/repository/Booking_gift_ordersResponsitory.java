package com.romanticdining.repository;

import com.romanticdining.dao.EventOperationsDAO;
import com.romanticdining.entity.cakes_gift.Booking_gift_orders;
import com.romanticdining.hibernate.HibernateUtils;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Don hoa &amp; qua tang (module son, Hibernate). Tao don moi qua SonBookingLinkRepository. */
public class Booking_gift_ordersResponsitory {

    public List<Booking_gift_orders> getAll() {
        return HibernateUtils.read(s -> {
            List<Booking_gift_orders> list = s.createQuery(
                    "FROM Booking_gift_orders o LEFT JOIN FETCH o.giftCatalog ORDER BY o.giftOrderId DESC", Booking_gift_orders.class).list();
            Map<Integer, Object[]> byOrder = new HashMap<>();
            for (Object[] r : SonSql.rows(s, """
                    SELECT l.[gift_order_id], b.[booking_id], b.[booking_code],
                    """ + EventOperationsDAO.progressSql("b", EventOperationsDAO.SVC_GIFT) + "\n" + """
                    FROM [booking_service_links] l INNER JOIN [bookings] b ON b.[booking_id] = l.[booking_id]
                    WHERE l.[gift_order_id] IS NOT NULL""")) {
                byOrder.put(SonSql.toInt(r[0]), r);
            }
            for (Booking_gift_orders o : list) {
                Object[] r = byOrder.get(o.getGiftOrderId());
                if (r != null) {
                    o.setBookingId(SonSql.toInt(r[1]));
                    o.setBookingCode(SonSql.str(r[2]));
                    o.setProgressStatus(SonSql.str(r[3]));
                }
            }
            return list;
        });
    }

    public Booking_gift_orders getOne(Integer id) {
        if (id == null) return null;
        return HibernateUtils.read(s -> s.find(Booking_gift_orders.class, id));
    }

    public static void main(String[] args) {
        System.out.println(new Booking_gift_ordersResponsitory().getAll());
    }
}
