package com.romanticdining.repository;

import com.romanticdining.entity.reviews_claims.Booking_reviews;
import com.romanticdining.entity.reviews_claims.Review_photos;
import com.romanticdining.hibernate.HibernateUtils;
import org.hibernate.Session;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** Danh gia cua khach (module son, Hibernate): gui danh gia, tim kiem, phan hoi, xoa. */
public class Booking_reviewsResponsitory {

    public List<Booking_reviews> getAll() {
        return search(null, null, null, null);
    }

    /**
     * @param keyword    ma don / ten khach / noi dung
     * @param rating     so sao (1-5) cua tieu chi {@code criteria}
     * @param criteria   overall | privacy | food | decor | service (mac dinh overall)
     * @param isResponded "1" da phan hoi, "0" chua phan hoi
     */
    public List<Booking_reviews> search(String keyword, Integer rating, String criteria, String isResponded) {
        return HibernateUtils.read(s -> {
            String field = switch (criteria == null ? "" : criteria) {
                case "privacy" -> "r.privacyRating";
                case "food" -> "r.foodRating";
                case "decor" -> "r.decorRating";
                case "service" -> "r.serviceRating";
                default -> "r.overallRating";
            };
            StringBuilder hql = new StringBuilder("FROM Booking_reviews r WHERE 1=1");
            if (rating != null) hql.append(" AND ").append(field).append(" = :rating");
            if ("1".equals(isResponded)) hql.append(" AND r.isResponded = true");
            if ("0".equals(isResponded)) hql.append(" AND r.isResponded = false");
            hql.append(" ORDER BY r.reviewId DESC");
            var q = s.createQuery(hql.toString(), Booking_reviews.class);
            if (rating != null) q.setParameter("rating", rating);
            List<Booking_reviews> list = q.list();
            attachInfo(s, list);
            if (keyword != null && !keyword.isBlank()) {
                String kw = keyword.trim().toLowerCase();
                list = list.stream().filter(r -> (nz(r.getBookingCode()) + " " + nz(r.getCustomerName()) + " " + nz(r.getComment())
                        + " #" + r.getReviewId()).toLowerCase().contains(kw)).toList();
            }
            return list;
        });
    }

    public Booking_reviews getOne(Integer id) {
        if (id == null) return null;
        return HibernateUtils.read(s -> {
            Booking_reviews r = s.find(Booking_reviews.class, id);
            if (r != null) attachInfo(s, List.of(r));
            return r;
        });
    }

    /** reviewId -> danh sach URL anh. */
    public Map<Integer, List<String>> photosByReview() {
        return HibernateUtils.read(s -> {
            Map<Integer, List<String>> map = new HashMap<>();
            for (Review_photos p : s.createQuery("FROM Review_photos p ORDER BY p.photoId", Review_photos.class).list()) {
                if (p.getBookingReviews() == null) continue;
                map.computeIfAbsent(p.getBookingReviews().getReviewId(), k -> new ArrayList<>()).add(p.getPhoto_url());
            }
            return map;
        });
    }

    /**
     * Khach gui danh gia: chi don DA HOAN TAT cua chinh khach, moi don 1 lan. Luu danh gia + anh, tinh lai diem nha hang.
     * @return review id
     */
    public int add(Booking_reviews review, List<String> photoUrls) {
        for (Integer v : new Integer[]{review.getOverallRating(), review.getPrivacyRating(), review.getFoodRating(),
                review.getDecorRating(), review.getServiceRating()}) {
            if (v == null || v < 1 || v > 5) throw new IllegalArgumentException("Điểm đánh giá phải từ 1 đến 5 sao.");
        }
        if (review.getComment() != null && review.getComment().length() > 2000) {
            throw new IllegalArgumentException("Nội dung đánh giá tối đa 2000 ký tự.");
        }
        if (photoUrls != null && photoUrls.size() > 5) {
            throw new IllegalArgumentException("Tối đa 5 ảnh cho mỗi đánh giá.");
        }
        return HibernateUtils.inTransaction(s -> {
            List<Object[]> rows = SonSql.rows(s,
                    "SELECT [user_id], [booking_status], [booking_code], [restaurant_id] FROM [bookings] WITH (UPDLOCK, HOLDLOCK) WHERE [booking_id] = ?1",
                    review.getBookingId());
            if (rows.isEmpty() || !review.getUserId().equals(SonSql.toInt(rows.get(0)[0]))) {
                throw new IllegalArgumentException("Không tìm thấy đơn đặt bàn hợp lệ thuộc tài khoản của bạn.");
            }
            if (!"COMPLETED".equalsIgnoreCase(SonSql.str(rows.get(0)[1]))) {
                throw new IllegalArgumentException("Chỉ đánh giá được đơn đã hoàn tất bữa tối.");
            }
            Integer exists = SonSql.toInt(SonSql.one(s, "SELECT COUNT(*) FROM [booking_reviews] WHERE [booking_id] = ?1", review.getBookingId()));
            if (exists != null && exists > 0) {
                throw new IllegalArgumentException("Đơn " + SonSql.str(rows.get(0)[2]) + " đã được đánh giá trước đó.");
            }
            review.setCreatedAt(LocalDateTime.now());
            review.setIsResponded(false);
            s.persist(review);
            if (photoUrls != null) {
                for (String url : photoUrls) {
                    if (url == null || url.isBlank()) continue;
                    Review_photos p = new Review_photos();
                    p.setPhoto_url(url);
                    p.setBookingReviews(review);
                    s.persist(p);
                }
            }
            s.flush();
            recalcRestaurantRating(s, SonSql.toInt(rows.get(0)[3]));
            return review.getReviewId();
        });
    }

    /** Nha hang phan hoi danh gia (sua lai duoc). Noi dung rong = bo phan hoi. */
    public void respond(Integer reviewId, String response, Integer actorStaffId) {
        HibernateUtils.inTransaction(s -> {
            Booking_reviews r = s.find(Booking_reviews.class, reviewId);
            if (r == null) throw new IllegalArgumentException("Không tìm thấy đánh giá #" + reviewId + ".");
            attachInfo(s, List.of(r));
            if (r.isGuestReview()) throw new IllegalArgumentException("Đánh giá của khách vãng lai (không có tài khoản web) không phản hồi được.");
            String text = response != null ? response.trim() : "";
            if (text.length() > 2000) throw new IllegalArgumentException("Phản hồi tối đa 2000 ký tự.");
            r.setReviewResponse(text.isEmpty() ? null : text);
            r.setIsResponded(!text.isEmpty());
            r.setRespondedAt(text.isEmpty() ? null : LocalDateTime.now());
            SonSql.staffAudit(s, actorStaffId, "RESPOND", "booking_reviews", reviewId,
                    (text.isEmpty() ? "Bỏ phản hồi" : "Phản hồi") + " đánh giá #" + reviewId);
            return null;
        });
    }

    /** Xoa danh gia vi pham (kem anh), tinh lai diem nha hang. */
    public void delete(Integer reviewId, Integer actorStaffId) {
        HibernateUtils.inTransaction(s -> {
            Booking_reviews r = s.find(Booking_reviews.class, reviewId);
            if (r == null) throw new IllegalArgumentException("Không tìm thấy đánh giá #" + reviewId + ".");
            Integer restaurantId = SonSql.toInt(SonSql.one(s, "SELECT [restaurant_id] FROM [bookings] WHERE [booking_id] = ?1", r.getBookingId()));
            for (Review_photos p : s.createQuery("FROM Review_photos p WHERE p.bookingReviews.reviewId = :id", Review_photos.class)
                    .setParameter("id", reviewId).list()) {
                s.remove(p);
            }
            s.remove(r);
            s.flush();
            recalcRestaurantRating(s, restaurantId);
            SonSql.staffAudit(s, actorStaffId, "DELETE", "booking_reviews", reviewId, "Xóa đánh giá vi phạm #" + reviewId);
            return null;
        });
    }

    /** Don DA HOAN TAT cua khach chua danh gia (moi nhat truoc). */
    public List<Map<String, Object>> findReviewableBookings(int userId) {
        return HibernateUtils.read(s -> {
            List<Map<String, Object>> result = new ArrayList<>();
            for (Object[] r : SonSql.rows(s, """
                    SELECT TOP 20 b.[booking_id], b.[booking_code], b.[booking_date], b.[booking_status],
                           b.[start_time], b.[end_time], rs.[restaurant_name], t.[table_number]
                    FROM [bookings] b
                    LEFT JOIN [restaurants] rs ON rs.[restaurant_id] = b.[restaurant_id]
                    LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                    WHERE b.[user_id] = ?1 AND b.[booking_status] = 'COMPLETED'
                      AND NOT EXISTS (SELECT 1 FROM [booking_reviews] rv WHERE rv.[booking_id] = b.[booking_id])
                    ORDER BY b.[booking_date] DESC, b.[booking_id] DESC""", userId)) {
                result.add(toBookingMap(r));
            }
            return result;
        });
    }

    /** Danh gia khach da gui (de hien "Danh gia cua ban"). */
    public List<Booking_reviews> findByUser(int userId) {
        return HibernateUtils.read(s -> {
            List<Booking_reviews> list = s.createQuery("FROM Booking_reviews r WHERE r.userId = :u ORDER BY r.reviewId DESC", Booking_reviews.class)
                    .setParameter("u", userId).list();
            attachInfo(s, list);
            return list;
        });
    }

    /** Danh gia cua 1 don (null neu chua danh gia). */
    public Booking_reviews findByBooking(int bookingId) {
        return HibernateUtils.read(s -> {
            List<Booking_reviews> list = s.createQuery("FROM Booking_reviews r WHERE r.bookingId = :b", Booking_reviews.class)
                    .setParameter("b", bookingId).setMaxResults(1).list();
            attachInfo(s, list);
            return list.isEmpty() ? null : list.get(0);
        });
    }

    /** bookingId -> nha hang da phan hoi chua, cho cac don khach da danh gia (nut "Xem danh gia" o Don cua toi). */
    public Map<Integer, Boolean> reviewStatusByUser(int userId) {
        return HibernateUtils.read(s -> {
            Map<Integer, Boolean> map = new HashMap<>();
            for (Object[] r : SonSql.rows(s, "SELECT [booking_id], [is_responded] FROM [booking_reviews] WHERE [user_id] = ?1", userId)) {
                Object v = r[1];
                map.put(SonSql.toInt(r[0]), v instanceof Boolean bv ? bv : (v instanceof Number n && n.intValue() == 1));
            }
            return map;
        });
    }

    /**
     * Khach an tai quan (khong can tai khoan): tim don theo ma don + so dien thoai nguoi dat (so khop 9 so cuoi).
     * @return thong tin don (bookingId, userId, bookingStatus, ...) hoac null neu sai ma / sai so dien thoai
     */
    public Map<String, Object> findGuestReviewTarget(String bookingCode, String phone) {
        String code = bookingCode == null ? "" : bookingCode.trim().toUpperCase();
        String digits = phone == null ? "" : phone.replaceAll("\\D", "");
        if (code.isEmpty() || digits.length() < 9) return null;
        String tail = digits.substring(digits.length() - 9);
        return HibernateUtils.read(s -> {
            for (Object[] r : SonSql.rows(s, """
                    SELECT b.[booking_id], b.[booking_code], b.[booking_date], b.[booking_status],
                           b.[start_time], b.[end_time], rs.[restaurant_name], t.[table_number],
                           b.[user_id], b.[booker_phone], u.[phone_number], COALESCE(b.[booker_name], u.[full_name])
                    FROM [bookings] b
                    LEFT JOIN [restaurants] rs ON rs.[restaurant_id] = b.[restaurant_id]
                    LEFT JOIN [tables] t ON t.[table_id] = b.[table_id]
                    LEFT JOIN [users] u ON u.[user_id] = b.[user_id]
                    WHERE b.[booking_code] = ?1""", code)) {
                String p1 = SonSql.str(r[9]) == null ? "" : SonSql.str(r[9]).replaceAll("\\D", "");
                String p2 = SonSql.str(r[10]) == null ? "" : SonSql.str(r[10]).replaceAll("\\D", "");
                if (!p1.endsWith(tail) && !p2.endsWith(tail)) return null;
                Map<String, Object> m = toBookingMap(r);
                m.put("userId", SonSql.toInt(r[8]));
                m.put("bookerName", SonSql.str(r[11]));
                return m;
            }
            return null;
        });
    }

    private static Map<String, Object> toBookingMap(Object[] r) {
        Map<String, Object> m = new LinkedHashMap<>();
        m.put("bookingId", SonSql.toInt(r[0]));
        m.put("bookingCode", SonSql.str(r[1]));
        LocalDate d = SonSql.toDate(r[2]);
        m.put("bookingDate", d != null ? String.format("%02d/%02d/%d", d.getDayOfMonth(), d.getMonthValue(), d.getYear()) : "");
        m.put("bookingStatus", SonSql.str(r[3]));
        var st = SonSql.toTime(r[4]);
        var en = SonSql.toTime(r[5]);
        m.put("timeRange", (st != null ? st.toString().substring(0, 5) : "") + (en != null ? " - " + en.toString().substring(0, 5) : ""));
        m.put("restaurantName", SonSql.str(r[6]));
        m.put("tableNumber", SonSql.str(r[7]));
        return m;
    }

    private static void attachInfo(Session s, List<Booking_reviews> list) {
        if (list.isEmpty()) return;
        Map<Integer, Object[]> byBooking = new HashMap<>();
        for (Object[] r : SonSql.rows(s, """
                SELECT b.[booking_id], b.[booking_code], COALESCE(u.[full_name], b.[booker_name]), rs.[restaurant_name], u.[email]
                FROM [bookings] b
                INNER JOIN [booking_reviews] rv ON rv.[booking_id] = b.[booking_id]
                LEFT JOIN [users] u ON u.[user_id] = rv.[user_id]
                LEFT JOIN [restaurants] rs ON rs.[restaurant_id] = b.[restaurant_id]""")) {
            byBooking.put(SonSql.toInt(r[0]), r);
        }
        for (Booking_reviews rv : list) {
            Object[] r = byBooking.get(rv.getBookingId());
            if (r != null) {
                rv.setBookingCode(SonSql.str(r[1]));
                rv.setCustomerName(SonSql.str(r[2]));
                rv.setRestaurantName(SonSql.str(r[3]));
                String email = SonSql.str(r[4]);
                rv.setGuestReview(email == null || email.endsWith("@guest.lamour.local"));
            }
        }
    }

    /** Diem lang man cua nha hang = trung binh diem tong the cac danh gia (giong logic JDBC cu). */
    static void recalcRestaurantRating(Session s, Integer restaurantId) {
        if (restaurantId == null) return;
        SonSql.exec(s, """
                UPDATE [restaurants]
                SET [romantic_rating] = ISNULL((
                    SELECT CAST(ROUND(AVG(CAST(rv.[overall_rating] AS DECIMAL(10,2))), 2) AS DECIMAL(3,2))
                    FROM [booking_reviews] rv INNER JOIN [bookings] b ON rv.[booking_id] = b.[booking_id]
                    WHERE b.[restaurant_id] = ?1), 5.00)
                WHERE [restaurant_id] = ?1""", restaurantId);
    }

    private static String nz(String v) { return v != null ? v : ""; }

    public static void main(String[] args) {
        System.out.println(new Booking_reviewsResponsitory().getAll());
    }
}
