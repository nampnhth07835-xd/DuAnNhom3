package com.romanticdining.repository;

import com.romanticdining.entity.reviews_claims.Customer_complaints;
import com.romanticdining.hibernate.HibernateUtils;
import org.hibernate.Session;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

/**
 * Khieu nai cua khach (module son, Hibernate): xem, loc, doi trang thai.
 * Xu ly boi hoan (kem cap voucher rieng cho khach) dung lai ReviewComplaintService (JDBC) de giu logic tao ma giam gia.
 */
public class Customer_complaintsRepository {

    public static final Set<String> STATUSES = Set.of("OPEN", "INVESTIGATING", "RESOLVED", "REJECTED");

    public List<Customer_complaints> search(String status, String type, String keyword) {
        return HibernateUtils.read(s -> {
            StringBuilder hql = new StringBuilder("FROM Customer_complaints c LEFT JOIN FETCH c.compensation WHERE 1=1");
            if (notBlank(status)) hql.append(" AND c.status = :status");
            if (notBlank(type)) hql.append(" AND c.complaint_type = :type");
            // Phieu chua xong luon o tren: da xac minh nhung chua boi hoan (INVESTIGATING) dau tien, roi phieu moi (OPEN).
            // Chi khi da boi hoan (RESOLVED, da gui email cho khach) hoac tu choi (REJECTED) moi xuong duoi.
            hql.append(" ORDER BY CASE c.status WHEN 'INVESTIGATING' THEN 0 WHEN 'OPEN' THEN 1 ELSE 2 END, c.complaint_id DESC");
            var q = s.createQuery(hql.toString(), Customer_complaints.class);
            if (notBlank(status)) q.setParameter("status", status.trim().toUpperCase());
            if (notBlank(type)) q.setParameter("type", type.trim().toUpperCase());
            List<Customer_complaints> list = q.list();
            attachInfo(s, list);
            if (notBlank(keyword)) {
                String kw = keyword.trim().toLowerCase();
                list = list.stream().filter(c -> (nz(c.getBookingCode()) + " " + nz(c.getCustomerName()) + " " + nz(c.getCustomerPhone())
                        + " " + nz(c.getContent()) + " #" + c.getComplaint_id()).toLowerCase().contains(kw)).toList();
            }
            return list;
        });
    }

    public Customer_complaints getOne(Integer id) {
        if (id == null) return null;
        return HibernateUtils.read(s -> {
            Customer_complaints c = s.find(Customer_complaints.class, id);
            if (c != null) attachInfo(s, List.of(c));
            return c;
        });
    }

    /** So khieu nai dang mo (de hien huy hieu tren trang). */
    public long countOpen() {
        return HibernateUtils.read(s -> s.createQuery(
                "SELECT COUNT(c) FROM Customer_complaints c WHERE c.status IN ('OPEN', 'INVESTIGATING')", Long.class).uniqueResult());
    }

    public void updateStatus(Integer complaintId, String status, Integer actorStaffId) {
        String st = status != null ? status.trim().toUpperCase() : "";
        if (!STATUSES.contains(st)) throw new IllegalArgumentException("Trạng thái khiếu nại không hợp lệ.");
        HibernateUtils.inTransaction(s -> {
            Customer_complaints c = s.find(Customer_complaints.class, complaintId);
            if (c == null) throw new IllegalArgumentException("Không tìm thấy khiếu nại #" + complaintId + ".");
            c.setStatus(st);
            SonSql.staffAudit(s, actorStaffId, "UPDATE_STATUS", "customer_complaints", complaintId,
                    "Cập nhật trạng thái khiếu nại #" + complaintId + " -> " + st);
            return null;
        });
    }

    private static void attachInfo(Session s, List<Customer_complaints> list) {
        if (list.isEmpty()) return;
        Map<Integer, Object[]> byId = new HashMap<>();
        for (Object[] r : SonSql.rows(s, """
                SELECT c.[complaint_id], b.[booking_code], COALESCE(u.[full_name], b.[booker_name]), COALESCE(u.[phone_number], b.[booker_phone])
                FROM [customer_complaints] c
                LEFT JOIN [bookings] b ON b.[booking_id] = c.[booking_id]
                LEFT JOIN [users] u ON u.[user_id] = c.[user_id]""")) {
            byId.put(SonSql.toInt(r[0]), r);
        }
        for (Customer_complaints c : list) {
            Object[] r = byId.get(c.getComplaint_id());
            if (r != null) {
                c.setBookingCode(SonSql.str(r[1]));
                c.setCustomerName(SonSql.str(r[2]));
                c.setCustomerPhone(SonSql.str(r[3]));
            }
        }
    }

    private static boolean notBlank(String v) { return v != null && !v.isBlank(); }
    private static String nz(String v) { return v != null ? v : ""; }
}
