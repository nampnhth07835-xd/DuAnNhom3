package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.Coupon;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;

/**
 * DAO for [coupons] with concurrency-safe validation & usage decrement inside booking transactions.
 */
public class CouponDAO extends BaseDAO {

    public List<Coupon> findAll() throws SQLException {
        String sql = "SELECT * FROM [coupons] ORDER BY [coupon_id] DESC";
        List<Coupon> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) list.add(mapCoupon(rs));
        }
        return list;
    }

    public List<Coupon> findActiveCoupons() throws SQLException {
        String sql = """
                SELECT * FROM [coupons]
                WHERE [start_date] <= GETDATE() AND [end_date] >= GETDATE() AND [usage_limit] > 0
                  AND ISNULL([is_active], 1) = 1
                  AND [assigned_user_id] IS NULL
                ORDER BY [discount_value] DESC
                """;
        List<Coupon> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) list.add(mapCoupon(rs));
        }
        return list;
    }

    /**
     * Voucher khach dung duoc: ma chung con han + voucher rieng cua chinh khach (vd: boi thuong khieu nai).
     * Sap xep theo so tien giam uoc tinh cho don {@code subtotal} giam dan (ma "ngon nhat" len dau).
     */
    public List<Coupon> findAvailableForUser(Integer userId, BigDecimal subtotal) throws SQLException {
        String sql = """
                SELECT * FROM [coupons]
                WHERE [start_date] <= GETDATE() AND [end_date] >= GETDATE() AND [usage_limit] > 0
                  AND ISNULL([is_active], 1) = 1
                  AND ([assigned_user_id] IS NULL OR [assigned_user_id] = ?)
                """;
        List<Coupon> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId != null ? userId : -1);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapCoupon(rs));
            }
        }
        BigDecimal base = subtotal != null && subtotal.signum() > 0 ? subtotal : new BigDecimal("1000000");
        for (Coupon c : list) {
            boolean eligible = base.compareTo(c.getMinOrderValue()) >= 0;
            c.setEstimatedDiscount(eligible ? calculateDiscountAmount(c, base) : BigDecimal.ZERO);
        }
        list.sort((a, b) -> {
            int cmp = b.getEstimatedDiscount().compareTo(a.getEstimatedDiscount());
            if (cmp != 0) return cmp;
            return Boolean.compare(b.isPersonal(), a.isPersonal());
        });
        return list;
    }

    public Coupon findValidByCode(String code) throws SQLException {
        String sql = """
                SELECT * FROM [coupons]
                WHERE [code] = ?
                  AND [start_date] <= GETDATE()
                  AND [end_date] >= GETDATE()
                  AND [usage_limit] > 0
                  AND ISNULL([is_active], 1) = 1
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, code.trim().toUpperCase());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapCoupon(rs) : null;
            }
        }
    }

    /**
     * Locks, validates, calculates discount, and decrements usage_limit atomically inside a booking transaction.
     */
    public BigDecimal consumeCouponInTransaction(Connection conn, String code, BigDecimal subtotal) throws SQLException {
        return consumeCouponInTransaction(conn, code, subtotal, null);
    }

    /**
     * Nhu tren nhung kiem tra them: voucher rieng (assigned_user_id) chi chu so huu duoc dung.
     */
    public BigDecimal consumeCouponInTransaction(Connection conn, String code, BigDecimal subtotal, Integer userId)
            throws SQLException {
        if (code == null || code.isBlank()) return BigDecimal.ZERO;
        String lockSql = """
                SELECT * FROM [coupons] WITH (UPDLOCK, HOLDLOCK)
                WHERE [code] = ?
                  AND [start_date] <= GETDATE()
                  AND [end_date] >= GETDATE()
                  AND [usage_limit] > 0
                  AND ISNULL([is_active], 1) = 1
                """;
        Coupon coupon = null;
        try (PreparedStatement ps = conn.prepareStatement(lockSql)) {
            ps.setString(1, code.trim().toUpperCase());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) coupon = mapCoupon(rs);
            }
        }
        if (coupon == null) {
            throw new IllegalArgumentException("Mã giảm giá '" + code + "' không tồn tại, đã hết hạn hoặc hết lượt sử dụng.");
        }
        if (coupon.getAssignedUserId() != null && (userId == null || !coupon.getAssignedUserId().equals(userId))) {
            throw new IllegalArgumentException("Mã " + coupon.getCode() + " là voucher riêng của khách hàng khác.");
        }
        if (subtotal.compareTo(coupon.getMinOrderValue()) < 0) {
            throw new IllegalArgumentException("Đơn đặt bàn chưa đạt giá trị tối thiểu để áp dụng mã " + coupon.getCode() + ".");
        }

        BigDecimal discount = calculateDiscountAmount(coupon, subtotal);

        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [coupons] SET [usage_limit] = [usage_limit] - 1 WHERE [coupon_id] = ?")) {
            ps.setInt(1, coupon.getCouponId());
            ps.executeUpdate();
        }
        return discount;
    }

    /**
     * Hoan lai luot dung cua ma giam gia da ap cho don khi don bi huy / tu huy (cung giao dich voi viec huy).
     * Xoa ma khoi don de khong hoan 2 lan.
     */
    public void restoreCouponForBookingInTransaction(Connection conn, int bookingId) throws SQLException {
        String code = null;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [applied_coupon_code] FROM [bookings] WITH (UPDLOCK) WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) code = rs.getString(1);
            }
        }
        if (code == null || code.isBlank()) return;
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [coupons] SET [usage_limit] = [usage_limit] + 1 WHERE [code] = ?")) {
            ps.setString(1, code.trim().toUpperCase());
            ps.executeUpdate();
        }
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [bookings] SET [applied_coupon_code] = NULL WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        }
    }

    /** Ghi nhan ma giam gia da ap cho don (de hoan luot khi huy). */
    public void markCouponAppliedInTransaction(Connection conn, int bookingId, String code) throws SQLException {
        if (code == null || code.isBlank()) return;
        try (PreparedStatement ps = conn.prepareStatement(
                "UPDATE [bookings] SET [applied_coupon_code] = ? WHERE [booking_id] = ?")) {
            ps.setString(1, code.trim().toUpperCase());
            ps.setInt(2, bookingId);
            ps.executeUpdate();
        }
    }

    public static BigDecimal calculateDiscountAmount(Coupon coupon, BigDecimal subtotal) {
        if (coupon == null || subtotal == null || subtotal.compareTo(BigDecimal.ZERO) <= 0) {
            return BigDecimal.ZERO;
        }
        BigDecimal discount;
        if ("PERCENT".equalsIgnoreCase(coupon.getDiscountType())) {
            discount = subtotal.multiply(coupon.getDiscountValue())
                    .divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP);
        } else {
            discount = coupon.getDiscountValue();
        }
        if (discount.compareTo(subtotal) > 0) {
            discount = subtotal;
        }
        return discount.max(BigDecimal.ZERO);
    }

    public void saveCoupon(Coupon c, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            if (c.getCouponId() > 0) {
                String sql = """
                        UPDATE [coupons]
                        SET [code] = ?, [discount_type] = ?, [discount_value] = ?, [min_order_value] = ?,
                            [start_date] = ?, [end_date] = ?, [usage_limit] = ?
                        WHERE [coupon_id] = ?
                        """;
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, c.getCode());
                    ps.setString(2, c.getDiscountType());
                    ps.setBigDecimal(3, c.getDiscountValue());
                    ps.setBigDecimal(4, c.getMinOrderValue());
                    setNullableTimestamp(ps, 5, c.getStartDate());
                    setNullableTimestamp(ps, 6, c.getEndDate());
                    ps.setInt(7, c.getUsageLimit());
                    ps.setInt(8, c.getCouponId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "coupons", c.getCouponId(),
                        "Cập nhật mã giảm giá " + c.getCode());
            } else {
                String sql = """
                        INSERT INTO [coupons]
                            ([code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit])
                        VALUES (?, ?, ?, ?, ?, ?, ?)
                        """;
                int newId;
                try (PreparedStatement ps = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
                    ps.setString(1, c.getCode());
                    ps.setString(2, c.getDiscountType());
                    ps.setBigDecimal(3, c.getDiscountValue());
                    ps.setBigDecimal(4, c.getMinOrderValue());
                    setNullableTimestamp(ps, 5, c.getStartDate());
                    setNullableTimestamp(ps, 6, c.getEndDate());
                    ps.setInt(7, c.getUsageLimit());
                    ps.executeUpdate();
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        newId = keys.next() ? keys.getInt(1) : 0;
                    }
                }
                logStaffAudit(conn, actorStaffId, "CREATE", "coupons", newId,
                        "Tạo mã giảm giá mới: " + c.getCode());
            }
        });
    }

    /** Bat / tat hieu luc ma giam gia (thay cho xoa han - giu lich su don da ap ma). */
    public void setCouponActive(int couponId, boolean active, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("UPDATE [coupons] SET [is_active] = ? WHERE [coupon_id] = ?")) {
                ps.setBoolean(1, active);
                ps.setInt(2, couponId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "UPDATE", "coupons", couponId,
                    (active ? "Bật hiệu lực mã giảm giá #" : "Tắt hiệu lực mã giảm giá #") + couponId);
        });
    }

    public void deleteCoupon(int couponId, int actorStaffId) throws SQLException {
        DBContext.executeInTransactionVoid(conn -> {
            try (PreparedStatement ps = conn.prepareStatement("DELETE FROM [coupons] WHERE [coupon_id] = ?")) {
                ps.setInt(1, couponId);
                ps.executeUpdate();
            }
            logStaffAudit(conn, actorStaffId, "DELETE", "coupons", couponId, "Xóa mã giảm giá #" + couponId);
        });
    }

    private static Coupon mapCoupon(ResultSet rs) throws SQLException {
        Coupon c = new Coupon();
        c.setCouponId(rs.getInt("coupon_id"));
        c.setCode(rs.getString("code"));
        c.setDiscountType(rs.getString("discount_type"));
        c.setDiscountValue(getBigDecimalOrZero(rs, "discount_value"));
        c.setMinOrderValue(getBigDecimalOrZero(rs, "min_order_value"));
        c.setStartDate(getLocalDateTime(rs, "start_date"));
        c.setEndDate(getLocalDateTime(rs, "end_date"));
        c.setUsageLimit(rs.getInt("usage_limit"));
        try {
            c.setAssignedUserId(getNullableInt(rs, "assigned_user_id"));
        } catch (SQLException ignored) {
            // CSDL cu chua co cot assigned_user_id
        }
        try {
            boolean on = rs.getBoolean("is_active");
            c.setEnabled(on || rs.wasNull());
        } catch (SQLException ignored) {
            c.setEnabled(true);
        }
        return c;
    }
}
