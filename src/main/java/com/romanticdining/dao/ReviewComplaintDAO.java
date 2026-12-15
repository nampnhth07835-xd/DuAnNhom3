package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.BookingReview;
import com.romanticdining.entity.ComplaintCompensation;
import com.romanticdining.entity.CustomerComplaint;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO for Subsystem 10 (Reviews, Photos, Customer Complaints & Compensations):
 *   - [booking_reviews] & [review_photos]
 *   - [customer_complaints] & [complaint_compensations]
 * Also recalculates [restaurants].[romantic_rating] upon review submission/deletion
 * and optionally registers apology vouchers into [coupons].
 */
public class ReviewComplaintDAO extends BaseDAO {

    // ---------- 1. Booking Reviews (5 Criteria + Photos) ----------

    public BookingReview findReviewByBookingId(int bookingId) throws SQLException {
        String sql = """
                SELECT rv.*, b.[booking_code], b.[booking_date], b.[restaurant_id],
                       u.[full_name] AS customer_name, r.[restaurant_name]
                FROM [booking_reviews] rv
                INNER JOIN [bookings] b ON rv.[booking_id] = b.[booking_id]
                INNER JOIN [users] u ON rv.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE rv.[booking_id] = ?
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;
                BookingReview rv = mapReview(rs);
                rv.setPhotoUrls(findReviewPhotos(conn, rv.getReviewId()));
                return rv;
            }
        }
    }

    public List<BookingReview> findReviews(Integer restaurantId, Integer minRating, String keyword) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT rv.*, b.[booking_code], b.[booking_date], b.[restaurant_id],
                       u.[full_name] AS customer_name, r.[restaurant_name]
                FROM [booking_reviews] rv
                INNER JOIN [bookings] b ON rv.[booking_id] = b.[booking_id]
                INNER JOIN [users] u ON rv.[user_id] = u.[user_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND b.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        if (minRating != null && minRating >= 1 && minRating <= 5) {
            sql.append(" AND rv.[overall_rating] >= ? ");
            params.add(minRating);
        }
        if (keyword != null && !keyword.isBlank()) {
            sql.append(" AND (b.[booking_code] LIKE ? OR u.[full_name] LIKE ? OR r.[restaurant_name] LIKE ? OR rv.[comment] LIKE ?) ");
            String kw = "%" + keyword.trim() + "%";
            params.add(kw); params.add(kw); params.add(kw); params.add(kw);
        }
        sql.append(" ORDER BY rv.[created_at] DESC");

        List<BookingReview> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Integer iv) ps.setInt(i + 1, iv);
                else ps.setNString(i + 1, String.valueOf(p));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    BookingReview rv = mapReview(rs);
                    rv.setPhotoUrls(findReviewPhotos(conn, rv.getReviewId()));
                    list.add(rv);
                }
            }
        }
        return list;
    }

    /**
     * Atomically creates a 5-criteria review + attached [review_photos]
     * and recalculates [restaurants].[romantic_rating].
     */
    public int createReviewWithPhotos(BookingReview review, List<String> photoUrls, int restaurantId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            // Khoa dong booking trong transaction de chan gui trung khi bam dup
            try (PreparedStatement lock = conn.prepareStatement(
                    "SELECT 1 FROM [bookings] WITH (UPDLOCK, HOLDLOCK) WHERE [booking_id] = ?")) {
                lock.setInt(1, review.getBookingId());
                try (ResultSet rs = lock.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Đơn đặt bàn không tồn tại.");
                }
            }
            try (PreparedStatement dup = conn.prepareStatement(
                    "SELECT 1 FROM [booking_reviews] WHERE [booking_id] = ?")) {
                dup.setInt(1, review.getBookingId());
                try (ResultSet rs = dup.executeQuery()) {
                    if (rs.next()) throw new IllegalArgumentException("Đơn đặt bàn này đã được bạn đánh giá trước đó.");
                }
            }
            String insSql = """
                    INSERT INTO [booking_reviews]
                        ([booking_id], [user_id], [overall_rating], [privacy_rating], [food_rating], [decor_rating], [service_rating], [comment])
                    VALUES (?, ?, ?, ?, ?, ?, ?, ?)
                    """;
            int reviewId;
            try (PreparedStatement ps = conn.prepareStatement(insSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setInt(1, review.getBookingId());
                ps.setInt(2, review.getUserId());
                ps.setInt(3, review.getOverallRating());
                ps.setInt(4, review.getPrivacyRating());
                ps.setInt(5, review.getFoodRating());
                ps.setInt(6, review.getDecorRating());
                ps.setInt(7, review.getServiceRating());
                setNullableNString(ps, 8, review.getComment());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (!keys.next()) throw new SQLException("Failed to create booking review.");
                    reviewId = keys.getInt(1);
                }
            }

            if (photoUrls != null && !photoUrls.isEmpty()) {
                String photoSql = "INSERT INTO [review_photos] ([review_id], [photo_url]) VALUES (?, ?)";
                try (PreparedStatement ps = conn.prepareStatement(photoSql)) {
                    for (String url : photoUrls) {
                        if (url == null || url.isBlank()) continue;
                        ps.setInt(1, reviewId);
                        ps.setNString(2, url);
                        ps.addBatch();
                    }
                    ps.executeBatch();
                }
            }

            recalculateRestaurantRating(conn, restaurantId);
            return reviewId;
        });
    }

    public void deleteReviewByAdmin(int reviewId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer restaurantId = null;
            String findSql = """
                    SELECT b.[restaurant_id]
                    FROM [booking_reviews] rv
                    INNER JOIN [bookings] b ON rv.[booking_id] = b.[booking_id]
                    WHERE rv.[review_id] = ?
                    """;
            try (PreparedStatement ps = conn.prepareStatement(findSql)) {
                ps.setInt(1, reviewId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) restaurantId = rs.getInt(1);
                }
            }
            if (restaurantId == null) return;

            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [booking_reviews] WHERE [review_id] = ?")) {
                ps.setInt(1, reviewId);
                ps.executeUpdate();
            }
            recalculateRestaurantRating(conn, restaurantId);
            logStaffAudit(conn, actorStaffId, "DELETE", "booking_reviews", reviewId,
                    "Xóa đánh giá vi phạm #" + reviewId);
        });
    }

    private void recalculateRestaurantRating(Connection conn, int restaurantId) throws SQLException {
        String sql = """
                UPDATE [restaurants]
                SET [romantic_rating] = ISNULL((
                    SELECT CAST(ROUND(AVG(CAST(rv.[overall_rating] AS DECIMAL(10,2))), 2) AS DECIMAL(3,2))
                    FROM [booking_reviews] rv
                    INNER JOIN [bookings] b ON rv.[booking_id] = b.[booking_id]
                    WHERE b.[restaurant_id] = ?
                ), 5.00)
                WHERE [restaurant_id] = ?
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, restaurantId);
            ps.setInt(2, restaurantId);
            ps.executeUpdate();
        }
    }

    private List<String> findReviewPhotos(Connection conn, int reviewId) throws SQLException {
        List<String> urls = new ArrayList<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [photo_url] FROM [review_photos] WHERE [review_id] = ? ORDER BY [photo_id] ASC")) {
            ps.setInt(1, reviewId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) urls.add(rs.getNString("photo_url"));
            }
        }
        return urls;
    }

    // ---------- 2. Customer Complaints & Compensations ----------

    public int createComplaint(CustomerComplaint c) throws SQLException {
        String sql = """
                INSERT INTO [customer_complaints] ([booking_id], [user_id], [complaint_type], [content], [status])
                VALUES (?, ?, ?, ?, 'OPEN')
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setInt(1, c.getBookingId());
            ps.setInt(2, c.getUserId());
            ps.setString(3, c.getComplaintType());
            ps.setNString(4, c.getContent());
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                return keys.next() ? keys.getInt(1) : 0;
            }
        }
    }

    public List<CustomerComplaint> findComplaints(Integer userId, String statusFilter, String typeFilter) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT cc.*, b.[booking_code], b.[booker_name], b.[booker_phone], r.[restaurant_name],
                       cp.[compensation_id], cp.[compensation_type], cp.[amount] AS comp_amount,
                       cp.[voucher_code], cp.[resolution_note], cp.[resolved_at]
                FROM [customer_complaints] cc
                INNER JOIN [bookings] b ON cc.[booking_id] = b.[booking_id]
                INNER JOIN [restaurants] r ON b.[restaurant_id] = r.[restaurant_id]
                LEFT JOIN [complaint_compensations] cp ON cc.[complaint_id] = cp.[complaint_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (userId != null) {
            sql.append(" AND cc.[user_id] = ? ");
            params.add(userId);
        }
        if (statusFilter != null && !statusFilter.isBlank()) {
            sql.append(" AND cc.[status] = ? ");
            params.add(statusFilter.trim());
        }
        if (typeFilter != null && !typeFilter.isBlank()) {
            sql.append(" AND cc.[complaint_type] = ? ");
            params.add(typeFilter.trim());
        }
        sql.append(" ORDER BY cc.[created_at] DESC");

        List<CustomerComplaint> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Integer iv) ps.setInt(i + 1, iv);
                else ps.setNString(i + 1, String.valueOf(p));
            }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    CustomerComplaint cc = new CustomerComplaint();
                    cc.setComplaintId(rs.getInt("complaint_id"));
                    cc.setBookingId(rs.getInt("booking_id"));
                    cc.setUserId(rs.getInt("user_id"));
                    cc.setComplaintType(rs.getString("complaint_type"));
                    cc.setContent(rs.getNString("content"));
                    cc.setStatus(rs.getNString("status"));
                    cc.setCreatedAt(getLocalDateTime(rs, "created_at"));
                    cc.setBookingCode(rs.getString("booking_code"));
                    cc.setCustomerName(rs.getNString("booker_name"));
                    cc.setCustomerPhone(rs.getString("booker_phone"));
                    cc.setRestaurantName(rs.getNString("restaurant_name"));

                    Integer compId = getNullableInt(rs, "compensation_id");
                    if (compId != null) {
                        ComplaintCompensation comp = new ComplaintCompensation();
                        comp.setCompensationId(compId);
                        comp.setComplaintId(cc.getComplaintId());
                        comp.setCompensationType(rs.getString("compensation_type"));
                        comp.setAmount(rs.getBigDecimal("comp_amount"));
                        comp.setVoucherCode(rs.getString("voucher_code"));
                        comp.setResolutionNote(rs.getNString("resolution_note"));
                        comp.setResolvedAt(getLocalDateTime(rs, "resolved_at"));
                        cc.setCompensation(comp);
                    }
                    list.add(cc);
                }
            }
        }
        return list;
    }

    public void updateComplaintStatus(int complaintId, String newStatus, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [customer_complaints] SET [status] = ? WHERE [complaint_id] = ?")) {
                ps.setNString(1, newStatus);
                ps.setInt(2, complaintId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE_STATUS", "customer_complaints", complaintId,
                    "Cập nhật trạng thái khiếu nại #" + complaintId + " -> " + newStatus);
        });
    }

    /**
     * Atomically records or updates [complaint_compensations], marks complaint RESOLVED,
     * and if compensation_type == VOUCHER with a valid code & positive amount, registers
     * a single-use apology coupon in [coupons] so the customer can immediately redeem it.
     */
    public void resolveWithCompensation(int complaintId, ComplaintCompensation comp, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            Integer complainantId = null;
            try (PreparedStatement lock = conn.prepareStatement(
                    "SELECT [user_id], [status] FROM [customer_complaints] WITH (UPDLOCK, HOLDLOCK) WHERE [complaint_id] = ?")) {
                lock.setInt(1, complaintId);
                try (ResultSet rs = lock.executeQuery()) {
                    if (!rs.next()) throw new IllegalArgumentException("Không tìm thấy khiếu nại #" + complaintId + ".");
                    // Da boi hoan thi khoa: khong ghi de phuong an cu / cap them voucher (nut Boi hoan tren danh sach cung bi khoa)
                    if ("RESOLVED".equalsIgnoreCase(rs.getString(2))) {
                        throw new IllegalArgumentException("Khiếu nại #" + complaintId + " đã được bồi hoàn, không thể bồi hoàn lại.");
                    }
                    complainantId = rs.getInt(1);
                }
            }
            // Upsert [complaint_compensations] (complaint_id is UNIQUE)
            Integer existingId = null;
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT [compensation_id] FROM [complaint_compensations] WHERE [complaint_id] = ?")) {
                ps.setInt(1, complaintId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) existingId = rs.getInt(1);
                }
            }

            if (existingId != null) {
                String updSql = """
                        UPDATE [complaint_compensations]
                        SET [compensation_type] = ?, [amount] = ?, [voucher_code] = ?,
                            [resolution_note] = ?, [resolved_at] = GETDATE()
                        WHERE [compensation_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(updSql)) {
                    ps.setString(1, comp.getCompensationType());
                    setNullableBigDecimal(ps, 2, comp.getAmount());
                    setNullableNString(ps, 3, comp.getVoucherCode());
                    ps.setNString(4, comp.getResolutionNote());
                    ps.setInt(5, existingId);
                    ps.executeUpdate();
                }
            } else {
                String insSql = """
                        INSERT INTO [complaint_compensations]
                            ([complaint_id], [compensation_type], [amount], [voucher_code], [resolution_note])
                        VALUES (?, ?, ?, ?, ?)
                        """;
                try (PreparedStatement ps = conn.prepareStatement(insSql)) {
                    ps.setInt(1, complaintId);
                    ps.setString(2, comp.getCompensationType());
                    setNullableBigDecimal(ps, 3, comp.getAmount());
                    setNullableNString(ps, 4, comp.getVoucherCode());
                    ps.setNString(5, comp.getResolutionNote());
                    ps.executeUpdate();
                }
            }

            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE [customer_complaints] SET [status] = 'RESOLVED' WHERE [complaint_id] = ?")) {
                ps.setInt(1, complaintId);
                ps.executeUpdate();
            }

            // Cross-subsystem integration: issue usable single-use coupon if VOUCHER type
            boolean couponIssued = com.romanticdining.service.ReviewComplaintService.issuesCoupon(comp.getCompensationType())
                    && comp.getVoucherCode() != null && !comp.getVoucherCode().isBlank()
                    && comp.getAmount() != null && comp.getAmount().compareTo(BigDecimal.ZERO) > 0;
            if (couponIssued) {
                String code = comp.getVoucherCode().trim().toUpperCase();
                // Vo hieu hoa ma boi thuong cu khac code cua cung khieu nai nay (tranh cap trung nhieu voucher)
                try (PreparedStatement deact = conn.prepareStatement(
                        "UPDATE [coupons] SET [is_active] = 0 WHERE [source_complaint_id] = ? AND [code] <> ?")) {
                    deact.setInt(1, complaintId);
                    deact.setString(2, code);
                    deact.executeUpdate();
                }
                Integer existingCouponId = null;
                Integer existingOwner = null;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT [coupon_id], [assigned_user_id] FROM [coupons] WHERE [code] = ?")) {
                    ps.setString(1, code);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            existingCouponId = rs.getInt("coupon_id");
                            existingOwner = getNullableInt(rs, "assigned_user_id");
                        }
                    }
                }
                if (existingCouponId == null) {
                    String insCoupon = """
                            INSERT INTO [coupons] ([code], [discount_type], [discount_value], [min_order_value],
                                                   [start_date], [end_date], [usage_limit], [assigned_user_id], [source_complaint_id], [applies_to])
                            VALUES (?, 'FIXED', ?, 0, ?, ?, 1, ?, ?, ?)
                            """;
                    try (PreparedStatement ps = conn.prepareStatement(insCoupon)) {
                        ps.setString(1, code);
                        ps.setBigDecimal(2, comp.getAmount());
                        setNullableTimestamp(ps, 3, LocalDateTime.now().minusMinutes(1));
                        setNullableTimestamp(ps, 4, LocalDateTime.now().plusDays(90));
                        setNullableInt(ps, 5, complainantId);
                        ps.setInt(6, complaintId);
                        ps.setString(7, null); // applies_to: NULL = tru vao tong hoa don
                        ps.executeUpdate();
                    }
                } else if (existingOwner != null && complainantId != null && !existingOwner.equals(complainantId)) {
                    throw new IllegalArgumentException("Mã voucher " + code + " đã được cấp cho khách hàng khác, vui lòng dùng mã khác.");
                } else {
                    // Ma da ton tai (vd. cap nhat lai boi thuong): gan ve dung khach, bat lai hieu luc va cap nhat gia tri
                    try (PreparedStatement ps = conn.prepareStatement("""
                            UPDATE [coupons]
                            SET [assigned_user_id] = COALESCE([assigned_user_id], ?),
                                [source_complaint_id] = COALESCE([source_complaint_id], ?),
                                [discount_type] = 'FIXED', [discount_value] = ?, [applies_to] = ?, [is_active] = 1
                            WHERE [coupon_id] = ?
                            """)) {
                        setNullableInt(ps, 1, complainantId);
                        ps.setInt(2, complaintId);
                        ps.setBigDecimal(3, comp.getAmount());
                        ps.setString(4, null); // applies_to: NULL = tru vao tong hoa don
                        ps.setInt(5, existingCouponId);
                        ps.executeUpdate();
                    }
                }
            } else {
                // Neu doi sang hinh thuc khong cap voucher (vd hoan tien mot phan) -> khoa voucher cu neu tung cap
                try (PreparedStatement deact = conn.prepareStatement(
                        "UPDATE [coupons] SET [is_active] = 0 WHERE [source_complaint_id] = ?")) {
                    deact.setInt(1, complaintId);
                    deact.executeUpdate();
                }
            }

            logStaffAudit(conn, actorStaffId, "COMPENSATE", "complaint_compensations", complaintId,
                    "Xử lý bồi hoàn khiếu nại #" + complaintId + " (" + comp.getCompensationType() + ")");
        });
    }

    private static BookingReview mapReview(ResultSet rs) throws SQLException {
        BookingReview rv = new BookingReview();
        rv.setReviewId(rs.getInt("review_id"));
        rv.setBookingId(rs.getInt("booking_id"));
        rv.setUserId(rs.getInt("user_id"));
        rv.setOverallRating(rs.getInt("overall_rating"));
        rv.setPrivacyRating(rs.getInt("privacy_rating"));
        rv.setFoodRating(rs.getInt("food_rating"));
        rv.setDecorRating(rs.getInt("decor_rating"));
        rv.setServiceRating(rs.getInt("service_rating"));
        rv.setComment(rs.getNString("comment"));
        rv.setCreatedAt(getLocalDateTime(rs, "created_at"));
        rv.setBookingCode(rs.getString("booking_code"));
        rv.setBookingDate(getLocalDate(rs, "booking_date"));
        rv.setRestaurantId(rs.getInt("restaurant_id"));
        rv.setCustomerName(rs.getNString("customer_name"));
        rv.setRestaurantName(rs.getNString("restaurant_name"));
        return rv;
    }
}
