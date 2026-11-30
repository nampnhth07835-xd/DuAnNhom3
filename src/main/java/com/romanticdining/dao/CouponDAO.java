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

    public Coupon findValidByCode(String code) throws SQLException {
        String sql = """
                SELECT * FROM [coupons]
                WHERE [code] = ?
                  AND [start_date] <= GETDATE()
                  AND [end_date] >= GETDATE()
                  AND [usage_limit] > 0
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
        if (code == null || code.isBlank()) return BigDecimal.ZERO;
        String lockSql = """
                SELECT * FROM [coupons] WITH (UPDLOCK, HOLDLOCK)
                WHERE [code] = ?
                  AND [start_date] <= GETDATE()
                  AND [end_date] >= GETDATE()
                  AND [usage_limit] > 0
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
        return c;
    }
}
