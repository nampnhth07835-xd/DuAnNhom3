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
        String sql = "SELECT c.*, (SELECT COUNT(*) FROM [bookings] b WHERE b.[applied_coupon_code] = c.[code]"
                + " AND b.[booking_status] <> 'CANCELLED') AS used_count FROM [coupons] c ORDER BY c.[coupon_id] DESC";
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
        return findAvailableForUser(userId, subtotal, null);
    }

    public List<Coupon> findAvailableForUser(Integer userId, BigDecimal subtotal, BigDecimal decorCost) throws SQLException {
        String sql = """
                SELECT * FROM (
                    SELECT c.*, (SELECT COUNT(*) FROM [bookings] ub WHERE ub.[user_id] = ? AND ub.[applied_coupon_code] = c.[code]
                                 AND ub.[booking_status] <> 'CANCELLED') AS user_used_count
                    FROM [coupons] c
                    WHERE c.[start_date] <= GETDATE() AND c.[end_date] >= GETDATE() AND c.[usage_limit] > 0
                      AND ISNULL(c.[is_active], 1) = 1
                      AND (c.[assigned_user_id] IS NULL OR c.[assigned_user_id] = ?)
                ) x
                -- Moi tai khoan dung moi ma toi da per_user_limit lan (don da huy duoc hoan luot nen khong tinh)
                WHERE x.[user_used_count] < ISNULL(x.[per_user_limit], 1)
                """;
        List<Coupon> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId != null ? userId : -1);
            ps.setInt(2, userId != null ? userId : -1);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapCoupon(rs));
            }
        }
        BigDecimal base = subtotal != null && subtotal.signum() > 0 ? subtotal : new BigDecimal("1000000");
        for (Coupon c : list) {
            boolean eligible = base.compareTo(c.getMinOrderValue()) >= 0;
            c.setEstimatedDiscount(eligible ? calculateDiscountAmount(c, base, decorCost) : BigDecimal.ZERO);
        }
        list.sort((a, b) -> {
            int cmp = b.getEstimatedDiscount().compareTo(a.getEstimatedDiscount());
            if (cmp != 0) return cmp;
            return Boolean.compare(b.isPersonal(), a.isPersonal());
        });
        return list;
    }

    /** Kho voucher cua khach: chi gom voucher rieng (boi thuong) hoac ma khach da nhap code luu ve. */
    public List<Coupon> findWalletForUser(int userId) throws SQLException {
        return findWalletForUser(userId, null);
    }

    public List<Coupon> findWalletForUser(int userId, BigDecimal subtotal) throws SQLException {
        return findWalletForUser(userId, subtotal, null);
    }

    /** decorCost: tien trang tri cua don dang xet (uoc tinh dung muc giam cua voucher "chi tru tien trang tri"). */
    public List<Coupon> findWalletForUser(int userId, BigDecimal subtotal, BigDecimal decorCost) throws SQLException {
        String sql = """
                SELECT * FROM (
                    SELECT c.*, (SELECT COUNT(*) FROM [bookings] ub WHERE ub.[user_id] = ? AND ub.[applied_coupon_code] = c.[code]
                                 AND ub.[booking_status] <> 'CANCELLED') AS user_used_count
                    FROM [coupons] c
                    WHERE c.[start_date] <= GETDATE() AND c.[end_date] >= GETDATE() AND c.[usage_limit] > 0
                      AND ISNULL(c.[is_active], 1) = 1
                      AND (c.[assigned_user_id] = ? OR EXISTS (
                            SELECT 1 FROM [user_claimed_vouchers] ucv
                            WHERE ucv.[user_id] = ? AND ucv.[coupon_id] = c.[coupon_id]
                      ))
                ) x
                -- Moi tai khoan dung moi ma toi da per_user_limit lan (don da huy duoc hoan luot nen khong tinh)
                WHERE x.[user_used_count] < ISNULL(x.[per_user_limit], 1)
                ORDER BY x.[end_date] ASC
                """;
        List<Coupon> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, userId);
            ps.setInt(2, userId);
            ps.setInt(3, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapCoupon(rs));
            }
        }
        BigDecimal base = subtotal != null && subtotal.signum() > 0 ? subtotal : new BigDecimal("1000000");
        for (Coupon c : list) {
            boolean eligible = base.compareTo(c.getMinOrderValue()) >= 0;
            c.setEstimatedDiscount(eligible ? calculateDiscountAmount(c, base, decorCost) : BigDecimal.ZERO);
        }
        list.sort((a, b) -> {
            int cmp = b.getEstimatedDiscount().compareTo(a.getEstimatedDiscount());
            if (cmp != 0) return cmp;
            return Boolean.compare(b.isPersonal(), a.isPersonal());
        });
        return list;
    }

    public String claimCouponForUser(int userId, String rawCode) throws SQLException {
        if (rawCode == null || rawCode.isBlank()) {
            throw new IllegalArgumentException("Vui lòng nhập mã giảm giá.");
        }
        String code = rawCode.trim().toUpperCase();
        Coupon c = findValidByCode(code);
        if (c == null) {
            throw new IllegalArgumentException("Mã '" + code + "' không tồn tại, chưa đến ngày áp dụng hoặc đã hết hạn.");
        }
        if (c.getAssignedUserId() != null && !c.getAssignedUserId().equals(userId)) {
            throw new IllegalArgumentException("Mã '" + code + "' là voucher riêng của tài khoản khác.");
        }
        if (hasUserUsedCoupon(code, userId, null)) {
            throw new IllegalArgumentException(perUserLimitMessage(c));
        }
        String checkSql = "SELECT 1 FROM [user_claimed_vouchers] WHERE [user_id] = ? AND [coupon_id] = ?";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(checkSql)) {
            ps.setInt(1, userId);
            ps.setInt(2, c.getCouponId());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    throw new IllegalArgumentException("Mã '" + code + "' đã có trong kho voucher của bạn.");
                }
            }
        }
        String insSql = "INSERT INTO [user_claimed_vouchers] ([user_id], [coupon_id]) VALUES (?, ?)";
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(insSql)) {
            ps.setInt(1, userId);
            ps.setInt(2, c.getCouponId());
            ps.executeUpdate();
        }
        return c.getCode();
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
        return consumeCouponInTransaction(conn, code, subtotal, userId, null);
    }

    /** decorCost: tien trang tri cua don - ma "chi tru tien trang tri" chi giam trong khoan nay. */
    public BigDecimal consumeCouponInTransaction(Connection conn, String code, BigDecimal subtotal, Integer userId,
                                                 BigDecimal decorCost) throws SQLException {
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
        if (userId != null && hasUserUsedCoupon(conn, coupon.getCode(), userId, null)) {
            throw new IllegalArgumentException(perUserLimitMessage(coupon));
        }
        if (subtotal.compareTo(coupon.getMinOrderValue()) < 0) {
            throw new IllegalArgumentException("Đơn đặt bàn chưa đạt giá trị tối thiểu để áp dụng mã " + coupon.getCode() + ".");
        }

        if (coupon.isDecorOnly() && (decorCost == null || decorCost.signum() <= 0)) {
            throw new IllegalArgumentException("Mã " + coupon.getCode() + " là voucher miễn phí trang trí, chỉ trừ vào tiền trang trí. "
                    + "Đơn này chưa chọn chủ đề / gói trang trí nên chưa dùng được mã.");
        }
        BigDecimal discount = calculateDiscountAmount(coupon, subtotal, decorCost);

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

    /** Ma giam gia dang gan voi don (null neu chua ap). */
    public String findAppliedCode(int bookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT [applied_coupon_code] FROM [bookings] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getString(1) : null;
            }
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

    /** Khach da dung ma nay cho 1 don chua huy khac chua (moi tai khoan dung moi ma 1 lan). */
    public boolean hasUserUsedCoupon(String code, int userId, Integer excludeBookingId) throws SQLException {
        try (Connection conn = DBContext.getConnection()) {
            return hasUserUsedCoupon(conn, code, userId, excludeBookingId);
        }
    }

    /**
     * Khach da dung ma du so lan cho phep chua (cot per_user_limit, mac dinh 1).
     * Dem cac don chua huy cua khach dang gan ma (don huy duoc hoan luot).
     */
    public boolean hasUserUsedCoupon(Connection conn, String code, int userId, Integer excludeBookingId) throws SQLException {
        if (code == null || code.isBlank()) return false;
        return userUsageCount(conn, code, userId, excludeBookingId) >= perUserLimitOf(conn, code);
    }

    /** So don chua huy cua khach dang / da dung ma. */
    public int userUsageCount(Connection conn, String code, int userId, Integer excludeBookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT COUNT(*) FROM [bookings]
                WHERE [user_id] = ? AND [applied_coupon_code] = ? AND [booking_status] <> 'CANCELLED' AND [booking_id] <> ?
                """)) {
            ps.setInt(1, userId);
            ps.setString(2, code.trim().toUpperCase());
            ps.setInt(3, excludeBookingId != null ? excludeBookingId : -1);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    /** So lan toi da moi tai khoan duoc dung ma (CSDL cu chua co cot -> 1). */
    public int perUserLimitOf(Connection conn, String code) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [coupons] WHERE [code] = ?")) {
            ps.setString(1, code.trim().toUpperCase());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapCoupon(rs).getPerUserLimit() : 1;
            }
        }
    }

    /** Cau bao loi khi khach da dung ma du so lan. */
    public static String perUserLimitMessage(Coupon c) {
        int lim = Math.max(1, c.getPerUserLimit());
        return "Tài khoản đã dùng mã " + c.getCode() + " đủ " + lim + " lần. Mỗi tài khoản chỉ được dùng mã này tối đa "
                + lim + " lần (đơn đã hủy được trả lại lượt).";
    }

    /**
     * Tinh lai so tien giam cua ma da ap cho don khi gia tri don thay doi (them / bot mon, doi bang, doi ban...).
     * Truoc day so tien giam bi "dong bang" luc ap ma: khach them mon cho du dieu kien roi xoa bot mon van giu nguyen
     * muc giam. Nay: duoi muc don toi thieu -> giam 0 (ma van gan voi don, them lai mon du dieu kien thi giam lai);
     * ma % tinh theo gia tri moi (co tran muc giam toi da). Don da nhan don khac gop vao (giam gia cong don) giu nguyen.
     * Cap nhat discount_amount, total_amount, remaining_amount. Dung trong transaction dang mo.
     */
    /**
     * Tinh lai tien coc quy dinh sau khi tong hoa don doi vi ap / doi / bo ma giam gia.
     * Truoc day coc giu nguyen muc tinh tren gia truoc giam (vd tong 1.660.000 sau giam ma coc van 948.000 = 30% x 3.160.000).
     * - Chua thanh toan dong nao: coc = tong moi x % coc cua nha hang (chi khi don co coc).
     * - Da thanh toan: giu nguyen coc da thu, chi khong de coc vuot tong moi.
     */
    public void refreshDepositInTransaction(Connection conn, int bookingId) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE s
                SET s.[deposit_amount] = CASE
                        WHEN x.paid = 0 THEN ROUND(s.[total_amount] * x.pct / 100.0, 0)
                        WHEN s.[deposit_amount] > s.[total_amount] THEN s.[total_amount]
                        ELSE s.[deposit_amount] END
                FROM [booking_bill_summaries] s
                INNER JOIN [bookings] b ON b.[booking_id] = s.[booking_id]
                CROSS APPLY (SELECT ISNULL((SELECT TOP 1 rp.[deposit_requirement_percent] FROM [restaurant_policies] rp
                                            WHERE rp.[restaurant_id] = b.[restaurant_id]), 30.00) AS pct,
                                    ISNULL((SELECT SUM(p.[amount]) FROM [booking_payments] p
                                            WHERE p.[booking_id] = s.[booking_id] AND p.[payment_status] = 'PAID'), 0) AS paid) x
                WHERE s.[booking_id] = ? AND (s.[deposit_amount] > 0 OR b.[booking_status] = 'PENDING')
                """)) {
            ps.setInt(1, bookingId);
            ps.executeUpdate();
        }
    }

    public void resyncDiscountInTransaction(Connection conn, int bookingId) throws SQLException {
        String code = null;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT [applied_coupon_code] FROM [bookings] WHERE [booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) code = rs.getString(1);
            }
        }
        if (code == null || code.isBlank()) return;
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT TOP 1 1 FROM [bookings] WHERE [merged_into_booking_id] = ?")) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) return;
            }
        }
        Coupon coupon = null;
        try (PreparedStatement ps = conn.prepareStatement("SELECT * FROM [coupons] WHERE [code] = ?")) {
            ps.setString(1, code.trim().toUpperCase());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) coupon = mapCoupon(rs);
            }
        }
        if (coupon == null) return; // ma da bi xoa: giu nguyen muc giam cu
        BigDecimal subtotal;
        BigDecimal current;
        BigDecimal decor;
        try (PreparedStatement ps = conn.prepareStatement("""
                SELECT ([table_surcharge] + [decor_cost] + [cake_cost] + [gift_cost] + [menu_cost] + [photography_cost]) AS subtotal,
                       [discount_amount], [decor_cost]
                FROM [booking_bill_summaries] WITH (UPDLOCK) WHERE [booking_id] = ?
                """)) {
            ps.setInt(1, bookingId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return;
                subtotal = getBigDecimalOrZero(rs, "subtotal");
                current = getBigDecimalOrZero(rs, "discount_amount");
                decor = getBigDecimalOrZero(rs, "decor_cost");
            }
        }
        BigDecimal discount = subtotal.compareTo(coupon.getMinOrderValue()) < 0
                ? BigDecimal.ZERO : calculateDiscountAmount(coupon, subtotal, decor);
        if (discount.compareTo(current) == 0) return;
        try (PreparedStatement ps = conn.prepareStatement("""
                UPDATE s
                SET s.[discount_amount] = ?,
                    s.[total_amount] = x.total,
                    s.[remaining_amount] = CASE WHEN x.total - x.paid > 0 THEN x.total - x.paid ELSE 0 END
                FROM [booking_bill_summaries] s
                CROSS APPLY (SELECT CASE WHEN ? - ? > 0 THEN ? - ? ELSE 0 END AS total,
                                    ISNULL((SELECT SUM(p.[amount]) FROM [booking_payments] p
                                            WHERE p.[booking_id] = s.[booking_id] AND p.[payment_status] = 'PAID'), 0) AS paid) x
                WHERE s.[booking_id] = ?
                """)) {
            ps.setBigDecimal(1, discount);
            ps.setBigDecimal(2, subtotal);
            ps.setBigDecimal(3, discount);
            ps.setBigDecimal(4, subtotal);
            ps.setBigDecimal(5, discount);
            ps.setInt(6, bookingId);
            ps.executeUpdate();
        }
        refreshDepositInTransaction(conn, bookingId);
    }

    public static BigDecimal calculateDiscountAmount(Coupon coupon, BigDecimal subtotal) {
        return calculateDiscountAmount(coupon, subtotal, null);
    }

    /**
     * @param decorCost tien trang tri cua don. Ma "chi tru tien trang tri" (applies_to = DECOR) giam toi da bang khoan nay,
     *                  khong tru tien ban / mon / banh / qua. null = chua biet (chi uoc tinh): tinh tren tam tinh.
     */
    public static BigDecimal calculateDiscountAmount(Coupon coupon, BigDecimal subtotal, BigDecimal decorCost) {
        if (coupon == null || subtotal == null || subtotal.compareTo(BigDecimal.ZERO) <= 0) {
            return BigDecimal.ZERO;
        }
        if (coupon.isDecorOnly() && decorCost != null) {
            subtotal = decorCost.min(subtotal);
            if (subtotal.signum() <= 0) return BigDecimal.ZERO;
        }
        BigDecimal discount;
        if ("PERCENT".equalsIgnoreCase(coupon.getDiscountType())) {
            discount = subtotal.multiply(coupon.getDiscountValue())
                    .divide(new BigDecimal("100"), 0, RoundingMode.HALF_UP);
        } else {
            discount = coupon.getDiscountValue();
        }
        // Ma giam theo % co muc giam toi da (admin dat) -> khong giam qua muc nay du don lon
        if (coupon.getMaxDiscountAmount() != null && coupon.getMaxDiscountAmount().signum() > 0
                && discount.compareTo(coupon.getMaxDiscountAmount()) > 0) {
            discount = coupon.getMaxDiscountAmount();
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
                            [start_date] = ?, [end_date] = ?, [usage_limit] = ?, [max_discount_amount] = ?, [per_user_limit] = ?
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
                    ps.setBigDecimal(8, c.getMaxDiscountAmount());
                    ps.setInt(9, Math.max(1, c.getPerUserLimit()));
                    ps.setInt(10, c.getCouponId());
                    ps.executeUpdate();
                }
                logStaffAudit(conn, actorStaffId, "UPDATE", "coupons", c.getCouponId(),
                        "Cập nhật mã giảm giá " + c.getCode());
            } else {
                String sql = """
                        INSERT INTO [coupons]
                            ([code], [discount_type], [discount_value], [min_order_value], [start_date], [end_date], [usage_limit], [max_discount_amount], [per_user_limit])
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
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
                    ps.setBigDecimal(8, c.getMaxDiscountAmount());
                    ps.setInt(9, Math.max(1, c.getPerUserLimit()));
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
            c.setMaxDiscountAmount(rs.getBigDecimal("max_discount_amount"));
        } catch (SQLException ignored) {
            // CSDL cu chua co cot max_discount_amount
        }
        try {
            boolean on = rs.getBoolean("is_active");
            c.setEnabled(on || rs.wasNull());
        } catch (SQLException ignored) {
            c.setEnabled(true);
        }
        // Cot moi / cot tinh them (co the khong co trong cau truy van)
        try { c.setPerUserLimit(Math.max(1, rs.getInt("per_user_limit"))); } catch (SQLException ignored) { c.setPerUserLimit(1); }
        try { c.setUsedCount(rs.getInt("used_count")); } catch (SQLException ignored) { }
        try { c.setUserUsedCount(rs.getInt("user_used_count")); } catch (SQLException ignored) { }
        try { c.setAppliesTo(rs.getString("applies_to")); } catch (SQLException ignored) { }
        return c;
    }
}
