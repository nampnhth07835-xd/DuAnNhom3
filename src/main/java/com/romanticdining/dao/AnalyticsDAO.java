package com.romanticdining.dao;

import com.romanticdining.config.DBContext;
import com.romanticdining.entity.DailyRestaurantAnalytics;
import com.romanticdining.entity.ThemeComboTrendAnalytics;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * ==============================================================================
 * [VŨ - TẦNG DAO THỐNG KÊ KINH DOANH & BÁO CÁO BI] Phục vụ 10 chức năng (R274–R283)
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Mục lục phương thức theo mã chức năng (tìm nhanh trong IntelliJ: [VŨ - R2xx]):
 *   - [VŨ - R274] findBookingStatusByRestaurant : Đếm số lượng & tỷ lệ hoàn tất/hủy đơn đặt bàn theo trạng thái
 *   - [VŨ - R275] findDailyAnalytics & findLiveExecutiveKpis : Doanh thu chi tiết theo ngày + KPI tổng quan thực tế
 *   - [VŨ - R276] findMonthlyTrends, findPromotionEffectiveness, findTopThemesLive, findTopCombosLive : Xu hướng & hiệu quả KM
 *   - [VŨ - R277] findSatisfactionByRestaurant : Điểm hài lòng khách hàng theo 5 tiêu chí từ bảng [booking_reviews]
 *   - [VŨ - R278] Cung cấp tập dữ liệu sạch cho xuất báo cáo Excel 5-Sheet / PDF / CSV / In ấn
 *   - [VŨ - R279] syncAnalyticsFromLiveBookings : Lệnh SQL MERGE tổng hợp dữ liệu thật vào 2 bảng thống kê (chạy tay hoặc Job ngầm)
 *   - [VŨ - R280] findAdminEmailRecipients : Lấy danh sách email tài khoản ADMIN đang ACTIVE để gửi báo cáo SMTP định kỳ
 *   - [VŨ - R281] findTopCombosAndItemsByRestaurant : Xếp hạng Top 10 Combo & Món ăn bán chạy nhất
 *   - [VŨ - R282] findTopExtraItems : Xếp hạng Top 10 Món lẻ gọi thêm (EXTRA_ITEM) phổ biến nhất
 *   - [VŨ - R283] findPeriodGrowthComparison : So sánh doanh thu & lượt đặt theo kỳ (YYYY-MM) kèm % tăng trưởng MoM
 * ==============================================================================
 */
public class AnalyticsDAO extends BaseDAO {

    /** Lan tong hop gan nhat (ms) - de bang thong ke luon khop voi don that ma khong MERGE moi request. */
    private static final long AUTO_SYNC_INTERVAL_MS = 15_000L;
    private static final Object AUTO_SYNC_LOCK = new Object();
    private static volatile long lastAutoSyncAt = 0L;

    /**
     * Bang [daily_restaurant_analytics] la ban chup; truoc day chi cap nhat 6 gio/lan nen don vua hoan thanh / huy
     * khong hien tren trang Thong ke. Goi ham nay truoc khi doc de so lieu luon moi (toi da 15 giay/lan).
     */
    public void refreshIfStale() {
        if (System.currentTimeMillis() - lastAutoSyncAt < AUTO_SYNC_INTERVAL_MS) return;
        synchronized (AUTO_SYNC_LOCK) {
            if (System.currentTimeMillis() - lastAutoSyncAt < AUTO_SYNC_INTERVAL_MS) return;
            try {
                syncAnalyticsFromLiveBookings(null);
            } catch (SQLException | RuntimeException ignored) {
                // loi tong hop -> van hien so lieu da luu
            }
            lastAutoSyncAt = System.currentTimeMillis();
        }
    }

    // [VŨ - R275] Truy vấn bảng [daily_restaurant_analytics] theo nhà hàng và khoảng ngày (từ ngày -> đến ngày)
    // ================= Bo loc Kenh dat / Trang thai don cho trang Thong ke =================

    /** Dieu kien loc tren bang bookings alias b (null = tat ca). Kenh null trong DB = ONLINE. */
    private static String bookingFilterSql(String channel, String status, List<Object> params) {
        StringBuilder sb = new StringBuilder();
        if (channel != null) {
            sb.append(" AND ISNULL(b.[booking_channel], 'ONLINE') = ? ");
            params.add(channel);
        }
        if (status != null) {
            sb.append(" AND b.[booking_status] = ? ");
            params.add(status);
        }
        return sb.toString();
    }

    /**
     * Doanh thu theo ngay co loc Kenh / Trang thai: bang tong hop [daily_restaurant_analytics] khong co 2 chieu nay
     * nen khi co loc se tinh truc tiep tu [bookings] + [booking_bill_summaries] (cung cong thuc voi job dong bo).
     */
    public List<DailyRestaurantAnalytics> findDailyAnalytics(Integer restaurantId, LocalDate fromDate, LocalDate toDate,
                                                             String channel, String status) throws SQLException {
        if (channel == null && status == null) return findDailyAnalytics(restaurantId, fromDate, toDate);
        List<Object> params = new ArrayList<>();
        StringBuilder sql = new StringBuilder("""
                SELECT b.[restaurant_id], r.[restaurant_name], b.[booking_date] AS stat_date,
                       COUNT(*) AS total_bookings,
                       SUM(CASE WHEN b.[booking_status] = 'COMPLETED' THEN 1 ELSE 0 END) AS completed_bookings,
                       SUM(CASE WHEN b.[booking_status] = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled_bookings,
                       SUM(CASE WHEN b.[booking_status] = 'CANCELLED' AND b.[cancel_type] = 'NO_SHOW' THEN 1 ELSE 0 END) AS no_show_bookings,
                       SUM(CASE WHEN ra.[privacy_level] = 'EXCLUSIVE_PRIVATE' THEN 1 ELSE 0 END) AS private_room_bookings,
                       ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN bs.[decor_cost] ELSE 0 END), 0) AS total_decor_revenue,
                       ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN (bs.[cake_cost] + bs.[gift_cost]) ELSE 0 END), 0) AS total_cake_gift_revenue,
                       ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN bs.[menu_cost] ELSE 0 END), 0) AS total_combo_revenue,
                       ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN bs.[total_amount] ELSE 0 END), 0) AS total_gross_revenue,
                       SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN 1 ELSE 0 END) AS paid_couples
                FROM [bookings] b
                INNER JOIN [restaurants] r ON r.[restaurant_id] = b.[restaurant_id]
                INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                WHERE b.[merged_into_booking_id] IS NULL
                """);
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND b.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        if (fromDate != null) {
            sql.append(" AND b.[booking_date] >= ? ");
            params.add(Date.valueOf(fromDate));
        }
        if (toDate != null) {
            sql.append(" AND b.[booking_date] <= ? ");
            params.add(Date.valueOf(toDate));
        }
        sql.append(bookingFilterSql(channel, status, params));
        sql.append(" GROUP BY b.[restaurant_id], r.[restaurant_name], b.[booking_date] ORDER BY b.[booking_date] DESC, b.[restaurant_id] ASC");
        List<DailyRestaurantAnalytics> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    DailyRestaurantAnalytics d = new DailyRestaurantAnalytics();
                    d.setRestaurantId(rs.getInt("restaurant_id"));
                    d.setRestaurantName(rs.getNString("restaurant_name"));
                    d.setStatDate(getLocalDate(rs, "stat_date"));
                    d.setTotalBookings(rs.getInt("total_bookings"));
                    d.setCompletedBookings(rs.getInt("completed_bookings"));
                    d.setCancelledBookings(rs.getInt("cancelled_bookings"));
                    d.setNoShowBookings(rs.getInt("no_show_bookings"));
                    d.setPrivateRoomBookings(rs.getInt("private_room_bookings"));
                    d.setTotalDecorRevenue(getBigDecimalOrZero(rs, "total_decor_revenue"));
                    d.setTotalCakeGiftRevenue(getBigDecimalOrZero(rs, "total_cake_gift_revenue"));
                    d.setTotalComboRevenue(getBigDecimalOrZero(rs, "total_combo_revenue"));
                    BigDecimal gross = getBigDecimalOrZero(rs, "total_gross_revenue");
                    int couples = rs.getInt("paid_couples");
                    d.setTotalGrossRevenue(gross);
                    d.setAvgSpendingPerCouple(couples > 0 ? gross.divide(BigDecimal.valueOf(couples), 0, RoundingMode.HALF_UP) : BigDecimal.ZERO);
                    list.add(d);
                }
            }
        }
        return list;
    }

    /** Ty le trang thai don co loc Kenh / Trang thai. */
    public List<Map<String, Object>> findBookingStatusByRestaurant(Integer restaurantId, LocalDate fromDate, LocalDate toDate,
                                                                   String channel, String status) throws SQLException {
        if (channel == null && status == null) return findBookingStatusByRestaurant(restaurantId, fromDate, toDate);
        // Tai su dung cong thuc cu tren tap don da loc (gop dieu kien vao menh de JOIN)
        List<Map<String, Object>> all = new ArrayList<>();
        List<DailyRestaurantAnalytics> daily = findDailyAnalytics(restaurantId, fromDate, toDate, channel, status);
        Map<Integer, Map<String, Object>> byRest = new LinkedHashMap<>();
        for (DailyRestaurantAnalytics d : daily) {
            Map<String, Object> row = byRest.computeIfAbsent(d.getRestaurantId(), k -> {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("restaurantId", d.getRestaurantId());
                m.put("restaurantName", d.getRestaurantName());
                m.put("totalBookings", 0);
                m.put("completedCount", 0);
                m.put("cancelledCount", 0);
                return m;
            });
            row.put("totalBookings", (Integer) row.get("totalBookings") + d.getTotalBookings());
            row.put("completedCount", (Integer) row.get("completedCount") + d.getCompletedBookings());
            row.put("cancelledCount", (Integer) row.get("cancelledCount") + d.getCancelledBookings());
        }
        // So don tung trang thai mo (cho / xac nhan / dang phuc vu)
        List<Object> params = new ArrayList<>();
        StringBuilder sql = new StringBuilder("""
                SELECT b.[restaurant_id],
                       SUM(CASE WHEN b.[booking_status] = 'PENDING' THEN 1 ELSE 0 END) AS pending_count,
                       SUM(CASE WHEN b.[booking_status] = 'CONFIRMED' THEN 1 ELSE 0 END) AS confirmed_count,
                       SUM(CASE WHEN b.[booking_status] = 'ARRIVED' THEN 1 ELSE 0 END) AS arrived_count
                FROM [bookings] b WHERE b.[merged_into_booking_id] IS NULL
                """);
        if (restaurantId != null && restaurantId > 0) { sql.append(" AND b.[restaurant_id] = ? "); params.add(restaurantId); }
        if (fromDate != null) { sql.append(" AND b.[booking_date] >= ? "); params.add(Date.valueOf(fromDate)); }
        if (toDate != null) { sql.append(" AND b.[booking_date] <= ? "); params.add(Date.valueOf(toDate)); }
        sql.append(bookingFilterSql(channel, status, params)).append(" GROUP BY b.[restaurant_id]");
        Map<Integer, int[]> open = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    open.put(rs.getInt("restaurant_id"), new int[]{rs.getInt("pending_count"), rs.getInt("confirmed_count"), rs.getInt("arrived_count")});
                }
            }
        }
        for (Map<String, Object> row : byRest.values()) {
            int total = (Integer) row.get("totalBookings");
            int completed = (Integer) row.get("completedCount");
            int cancelled = (Integer) row.get("cancelledCount");
            int[] o = open.getOrDefault((Integer) row.get("restaurantId"), new int[3]);
            row.put("pendingCount", o[0]);
            row.put("confirmedCount", o[1]);
            row.put("arrivedCount", o[2]);
            row.put("completionRate", total > 0 ? Math.round((completed * 1000.0) / total) / 10.0 : 0.0);
            row.put("cancellationRate", total > 0 ? Math.round((cancelled * 1000.0) / total) / 10.0 : 0.0);
            all.add(row);
        }
        return all;
    }

    /** Tang truong theo thang co loc Kenh / Trang thai (gom tu doanh thu ngay da loc). */
    public List<Map<String, Object>> findPeriodGrowthComparison(Integer restaurantId, String channel, String status)
            throws SQLException {
        if (channel == null && status == null) return findPeriodGrowthComparison(restaurantId);
        List<DailyRestaurantAnalytics> daily = new ArrayList<>(findDailyAnalytics(restaurantId, null, null, channel, status));
        daily.sort(java.util.Comparator.comparing(DailyRestaurantAnalytics::getRestaurantId)
                .thenComparing(DailyRestaurantAnalytics::getStatDate));
        Map<String, Map<String, Object>> months = new LinkedHashMap<>();
        for (DailyRestaurantAnalytics d : daily) {
            String key = d.getRestaurantId() + "|" + d.getStatDate().getYear() + "|" + d.getStatDate().getMonthValue();
            Map<String, Object> row = months.computeIfAbsent(key, k -> {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("restaurantId", d.getRestaurantId());
                m.put("restaurantName", d.getRestaurantName());
                m.put("year", d.getStatDate().getYear());
                m.put("month", d.getStatDate().getMonthValue());
                m.put("periodLabel", String.format("%04d-%02d", d.getStatDate().getYear(), d.getStatDate().getMonthValue()));
                m.put("totalBookings", 0);
                m.put("completedBookings", 0);
                m.put("cancelledBookings", 0);
                m.put("totalRevenue", BigDecimal.ZERO);
                m.put("_couples", 0);
                return m;
            });
            row.put("totalBookings", (Integer) row.get("totalBookings") + d.getTotalBookings());
            row.put("completedBookings", (Integer) row.get("completedBookings") + d.getCompletedBookings());
            row.put("cancelledBookings", (Integer) row.get("cancelledBookings") + d.getCancelledBookings());
            row.put("totalRevenue", ((BigDecimal) row.get("totalRevenue")).add(d.getTotalGrossRevenue()));
            row.put("_couples", (Integer) row.get("_couples") + (d.getTotalBookings() - d.getCancelledBookings()));
        }
        List<Map<String, Object>> list = new ArrayList<>();
        Map<Integer, BigDecimal> prevRev = new LinkedHashMap<>();
        Map<Integer, Integer> prevBook = new LinkedHashMap<>();
        for (Map<String, Object> row : months.values()) {
            int restId = (Integer) row.get("restaurantId");
            BigDecimal revenue = (BigDecimal) row.get("totalRevenue");
            int bookings = (Integer) row.get("totalBookings");
            int couples = (Integer) row.remove("_couples");
            row.put("avgBill", couples > 0 ? revenue.divide(BigDecimal.valueOf(couples), 0, RoundingMode.HALF_UP) : BigDecimal.ZERO);
            BigDecimal pr = prevRev.get(restId);
            row.put("revenueGrowthPct", pr != null && pr.signum() > 0
                    ? revenue.subtract(pr).multiply(BigDecimal.valueOf(100)).divide(pr, 1, RoundingMode.HALF_UP).doubleValue() : null);
            Integer pb = prevBook.get(restId);
            row.put("bookingGrowthPct", pb != null && pb > 0 ? Math.round(((bookings - pb) * 1000.0) / pb) / 10.0 : null);
            prevRev.put(restId, revenue);
            prevBook.put(restId, bookings);
            list.add(row);
        }
        return list;
    }

    /** Chi so tong quan theo ky co loc Kenh / Trang thai (ap vao moi truy van con tren bang bookings). */
    public Map<String, Object> findPeriodSummary(Integer restaurantId, LocalDate from, LocalDate toExclusive,
                                                 String channel, String status) throws SQLException {
        return findPeriodSummaryInternal(restaurantId, from, toExclusive, channel, status);
    }

    public List<DailyRestaurantAnalytics> findDailyAnalytics(Integer restaurantId, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        refreshIfStale();
        StringBuilder sql = new StringBuilder("""
                SELECT a.*, r.[restaurant_name]
                FROM [daily_restaurant_analytics] a
                INNER JOIN [restaurants] r ON a.[restaurant_id] = r.[restaurant_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND a.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        if (fromDate != null) {
            sql.append(" AND a.[stat_date] >= ? ");
            params.add(Date.valueOf(fromDate));
        }
        if (toDate != null) {
            sql.append(" AND a.[stat_date] <= ? ");
            params.add(Date.valueOf(toDate));
        }
        sql.append(" ORDER BY a.[stat_date] DESC, a.[restaurant_id] ASC");

        List<DailyRestaurantAnalytics> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    DailyRestaurantAnalytics d = new DailyRestaurantAnalytics();
                    d.setStatId(rs.getInt("stat_id"));
                    d.setRestaurantId(rs.getInt("restaurant_id"));
                    d.setStatDate(getLocalDate(rs, "stat_date"));
                    d.setTotalBookings(rs.getInt("total_bookings"));
                    d.setCompletedBookings(rs.getInt("completed_bookings"));
                    d.setCancelledBookings(rs.getInt("cancelled_bookings"));
                    d.setNoShowBookings(rs.getInt("no_show_bookings"));
                    d.setPrivateRoomBookings(rs.getInt("private_room_bookings"));
                    d.setTotalDecorRevenue(getBigDecimalOrZero(rs, "total_decor_revenue"));
                    d.setTotalCakeGiftRevenue(getBigDecimalOrZero(rs, "total_cake_gift_revenue"));
                    d.setTotalComboRevenue(getBigDecimalOrZero(rs, "total_combo_revenue"));
                    d.setTotalGrossRevenue(getBigDecimalOrZero(rs, "total_gross_revenue"));
                    d.setAvgSpendingPerCouple(getBigDecimalOrZero(rs, "avg_spending_per_couple"));
                    d.setRestaurantName(rs.getNString("restaurant_name"));
                    list.add(d);
                }
            }
        }
        return list;
    }

    /**
     * [VŨ - R274] Đếm tổng đơn và tỷ lệ % hoàn tất / hủy đơn theo từng trạng thái (PENDING / CONFIRMED / ARRIVED / COMPLETED / CANCELLED).
     */
    public List<Map<String, Object>> findBookingStatusByRestaurant(Integer restaurantId, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT r.[restaurant_id], r.[restaurant_name],
                       COUNT(b.[booking_id]) AS total_bookings,
                       SUM(CASE WHEN b.[booking_status] = 'PENDING' THEN 1 ELSE 0 END) AS pending_count,
                       SUM(CASE WHEN b.[booking_status] = 'CONFIRMED' THEN 1 ELSE 0 END) AS confirmed_count,
                       SUM(CASE WHEN b.[booking_status] = 'ARRIVED' THEN 1 ELSE 0 END) AS arrived_count,
                       SUM(CASE WHEN b.[booking_status] = 'COMPLETED' THEN 1 ELSE 0 END) AS completed_count,
                       SUM(CASE WHEN b.[booking_status] = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled_count
                FROM [restaurants] r
                LEFT JOIN [bookings] b ON r.[restaurant_id] = b.[restaurant_id] AND b.[merged_into_booking_id] IS NULL
                """);
        List<Object> params = new ArrayList<>();
        if (fromDate != null) {
            sql.append(" AND b.[booking_date] >= ? ");
            params.add(Date.valueOf(fromDate));
        }
        if (toDate != null) {
            sql.append(" AND b.[booking_date] <= ? ");
            params.add(Date.valueOf(toDate));
        }
        sql.append(" WHERE 1=1 ");
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND r.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        sql.append(" GROUP BY r.[restaurant_id], r.[restaurant_name] ORDER BY total_bookings DESC, r.[restaurant_id] ASC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int total = rs.getInt("total_bookings");
                    int completed = rs.getInt("completed_count");
                    int cancelled = rs.getInt("cancelled_count");
                    double completeRate = total > 0 ? Math.round((completed * 1000.0) / total) / 10.0 : 0.0;
                    double cancelRate = total > 0 ? Math.round((cancelled * 1000.0) / total) / 10.0 : 0.0;
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("restaurantId", rs.getInt("restaurant_id"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("totalBookings", total);
                    row.put("pendingCount", rs.getInt("pending_count"));
                    row.put("confirmedCount", rs.getInt("confirmed_count"));
                    row.put("arrivedCount", rs.getInt("arrived_count"));
                    row.put("completedCount", completed);
                    row.put("cancelledCount", cancelled);
                    row.put("completionRate", completeRate);
                    row.put("cancellationRate", cancelRate);
                    list.add(row);
                }
            }
        }
        return list;
    }

    /**
     * [VŨ - R276] Đánh giá hiệu quả khuyến mãi & mã giảm giá từ 3 bảng [coupons], [booking_bill_summaries] và [couple_combos].
     */
    public Map<String, Object> findPromotionEffectiveness() throws SQLException {
        Map<String, Object> result = new LinkedHashMap<>();
        List<Map<String, Object>> coupons = new ArrayList<>();

        String couponSql = """
                SELECT [coupon_id], [code], [discount_type], [discount_value], [min_order_value],
                       [start_date], [end_date], [usage_limit],
                       CASE
                           WHEN [is_active] = 0 THEN 'DISABLED'
                           WHEN [usage_limit] <= 0 THEN 'EXHAUSTED'
                           WHEN [end_date] < GETDATE() THEN 'EXPIRED'
                           WHEN [start_date] > GETDATE() THEN 'UPCOMING'
                           ELSE 'ACTIVE'
                       END AS promo_state
                FROM [coupons]
                ORDER BY [coupon_id] DESC
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(couponSql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("couponId", rs.getInt("coupon_id"));
                row.put("code", rs.getString("code"));
                row.put("discountType", rs.getString("discount_type"));
                row.put("discountValue", getBigDecimalOrZero(rs, "discount_value"));
                row.put("minOrderValue", getBigDecimalOrZero(rs, "min_order_value"));
                row.put("startDate", getLocalDateTime(rs, "start_date"));
                row.put("endDate", getLocalDateTime(rs, "end_date"));
                row.put("usageLimit", rs.getInt("usage_limit"));
                row.put("promoState", rs.getString("promo_state"));
                coupons.add(row);
            }
        }

        String summarySql = """
                SELECT
                    (SELECT COUNT(*) FROM [booking_bill_summaries] WHERE [discount_amount] > 0) AS discounted_bookings,
                    (SELECT ISNULL(SUM([discount_amount]), 0) FROM [booking_bill_summaries]) AS total_discount_granted,
                    (SELECT COUNT(*) FROM [coupons] WHERE [usage_limit] > 0 AND [is_active] = 1 AND [start_date] <= GETDATE() AND [end_date] >= GETDATE()) AS active_coupons_count,
                    (SELECT COUNT(*) FROM [couple_combos] WHERE [status] = 'ACTIVE' AND [promotional_price] IS NOT NULL
                        AND ([promo_start_date] IS NULL OR [promo_start_date] <= CAST(GETDATE() AS DATE))
                        AND ([promo_end_date] IS NULL OR [promo_end_date] >= CAST(GETDATE() AS DATE))) AS active_promo_combos
                """;
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(summarySql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                result.put("discountedBookings", rs.getInt("discounted_bookings"));
                result.put("totalDiscountGranted", getBigDecimalOrZero(rs, "total_discount_granted"));
                result.put("activeCouponsCount", rs.getInt("active_coupons_count"));
                result.put("activePromoCombos", rs.getInt("active_promo_combos"));
            }
        }
        result.put("coupons", coupons);
        return result;
    }

    /**
     * [VŨ - R277] Thống kê điểm hài lòng trung bình của khách hàng (Tổng thể, Món ăn, Phục vụ, Trang trí, Riêng tư) từ [booking_reviews].
     */
    public List<Map<String, Object>> findSatisfactionByRestaurant(Integer restaurantId) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT r.[restaurant_id], r.[restaurant_name],
                       COUNT(br.[review_id]) AS review_count,
                       ISNULL(AVG(CAST(br.[overall_rating] AS FLOAT)), 0) AS avg_overall,
                       ISNULL(AVG(CAST(br.[food_rating] AS FLOAT)), 0) AS avg_food,
                       ISNULL(AVG(CAST(br.[service_rating] AS FLOAT)), 0) AS avg_service,
                       ISNULL(AVG(CAST(br.[decor_rating] AS FLOAT)), 0) AS avg_decor,
                       ISNULL(AVG(CAST(br.[privacy_rating] AS FLOAT)), 0) AS avg_privacy
                FROM [restaurants] r
                LEFT JOIN [bookings] b ON r.[restaurant_id] = b.[restaurant_id] AND b.[merged_into_booking_id] IS NULL
                LEFT JOIN [booking_reviews] br ON b.[booking_id] = br.[booking_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND r.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        sql.append(" GROUP BY r.[restaurant_id], r.[restaurant_name] ORDER BY avg_overall DESC, review_count DESC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("restaurantId", rs.getInt("restaurant_id"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("reviewCount", rs.getInt("review_count"));
                    row.put("avgOverall", round2(rs.getDouble("avg_overall")));
                    row.put("avgFood", round2(rs.getDouble("avg_food")));
                    row.put("avgService", round2(rs.getDouble("avg_service")));
                    row.put("avgDecor", round2(rs.getDouble("avg_decor")));
                    row.put("avgPrivacy", round2(rs.getDouble("avg_privacy")));
                    list.add(row);
                }
            }
        }
        return list;
    }

    /**
     * [VŨ - R281] Xếp hạng Top 10 Combo & Món ăn bán chạy nhất (GROUP BY combo + món ăn, sắp xếp theo số lượt đặt & tổng doanh thu).
     */
    public List<Map<String, Object>> findTopCombosAndItemsByRestaurant(Integer restaurantId, int limit) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT TOP (?)
                       r.[restaurant_name], c.[combo_name], m.[item_name],
                       COUNT(DISTINCT o.[menu_order_id]) AS so_luot_dat,
                       ISNULL(SUM(
                           CASE WHEN d.[item_source] = 'EXTRA_ITEM'
                                THEN CAST(d.[quantity] * d.[unit_price] AS DECIMAL(18,2))
                                ELSE CAST(o.[total_menu_price] AS DECIMAL(18,2)) /
                                     NULLIF((SELECT COUNT(*) FROM [booking_menu_item_details] d2 WHERE d2.[menu_order_id] = o.[menu_order_id]), 0)
                           END
                       ), 0) AS tong_doanh_thu
                FROM [booking_menu_orders] o
                INNER JOIN [couple_combos] c ON o.[combo_id] = c.[combo_id]
                INNER JOIN [restaurants] r ON c.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [booking_service_links] bsl ON o.[menu_order_id] = bsl.[menu_order_id]
                INNER JOIN [bookings] b ON bsl.[booking_id] = b.[booking_id]
                INNER JOIN [booking_menu_item_details] d ON o.[menu_order_id] = d.[menu_order_id]
                INNER JOIN [menu_items] m ON d.[item_id] = m.[item_id]
                WHERE b.[booking_status] <> 'CANCELLED'
                  AND b.[merged_into_booking_id] IS NULL
                """);
        List<Object> params = new ArrayList<>();
        params.add(limit);
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND c.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        sql.append(" GROUP BY r.[restaurant_name], c.[combo_name], m.[item_name] ORDER BY so_luot_dat DESC, tong_doanh_thu DESC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("comboName", rs.getNString("combo_name"));
                    row.put("itemName", rs.getNString("item_name"));
                    row.put("orderCount", rs.getInt("so_luot_dat"));
                    row.put("totalRevenue", getBigDecimalOrZero(rs, "tong_doanh_thu"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    /**
     * [VŨ - R282] Xếp hạng Top 10 Món lẻ gọi thêm phổ biến nhất (lọc bảng [booking_menu_item_details] với item_source = 'EXTRA_ITEM').
     */
    public List<Map<String, Object>> findTopExtraItems(Integer restaurantId, int limit) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT TOP (?)
                       m.[item_id], m.[item_name], m.[category], r.[restaurant_name],
                       SUM(d.[quantity]) AS so_luong_goi_them,
                       ISNULL(SUM(d.[quantity] * d.[unit_price]), 0) AS doanh_thu_goi_them,
                       COUNT(DISTINCT d.[menu_order_id]) AS so_don
                FROM [booking_menu_item_details] d
                INNER JOIN [menu_items] m ON d.[item_id] = m.[item_id]
                INNER JOIN [restaurants] r ON m.[restaurant_id] = r.[restaurant_id]
                INNER JOIN [booking_menu_orders] o ON d.[menu_order_id] = o.[menu_order_id]
                INNER JOIN [booking_service_links] bsl ON o.[menu_order_id] = bsl.[menu_order_id]
                INNER JOIN [bookings] b ON bsl.[booking_id] = b.[booking_id]
                WHERE d.[item_source] = 'EXTRA_ITEM'
                  AND b.[booking_status] <> 'CANCELLED'
                  AND b.[merged_into_booking_id] IS NULL
                """);
        List<Object> params = new ArrayList<>();
        params.add(limit);
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND m.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        sql.append(" GROUP BY m.[item_id], m.[item_name], m.[category], r.[restaurant_name] ORDER BY so_luong_goi_them DESC, doanh_thu_goi_them DESC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("itemId", rs.getInt("item_id"));
                    row.put("itemName", rs.getNString("item_name"));
                    row.put("category", rs.getNString("category"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("extraQuantity", rs.getInt("so_luong_goi_them"));
                    row.put("extraRevenue", getBigDecimalOrZero(rs, "doanh_thu_goi_them"));
                    row.put("orderCount", rs.getInt("so_don"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    /**
     * [VŨ - R283] Gom nhóm doanh thu & lượt đặt theo từng kỳ Năm-Tháng (YYYY-MM) và tính % tăng trưởng MoM so với tháng liền trước.
     */
    public List<Map<String, Object>> findPeriodGrowthComparison(Integer restaurantId) throws SQLException {
        refreshIfStale();
        StringBuilder sql = new StringBuilder("""
                SELECT r.[restaurant_id], r.[restaurant_name],
                       YEAR(a.[stat_date]) AS nam,
                       MONTH(a.[stat_date]) AS thang,
                       SUM(a.[total_bookings]) AS tong_luot_dat,
                       SUM(a.[completed_bookings]) AS tong_hoan_tat,
                       SUM(a.[cancelled_bookings]) AS tong_huy,
                       ISNULL(SUM(a.[total_gross_revenue]), 0) AS tong_doanh_thu,
                       ISNULL(AVG(NULLIF(a.[avg_spending_per_couple], 0)), 0) AS trung_binh_hoa_don
                FROM [daily_restaurant_analytics] a
                INNER JOIN [restaurants] r ON a.[restaurant_id] = r.[restaurant_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND a.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        sql.append(" GROUP BY r.[restaurant_id], r.[restaurant_name], YEAR(a.[stat_date]), MONTH(a.[stat_date]) ");
        sql.append(" ORDER BY r.[restaurant_id] ASC, nam ASC, thang ASC");

        List<Map<String, Object>> list = new ArrayList<>();
        Map<Integer, BigDecimal> prevRevByRest = new LinkedHashMap<>();
        Map<Integer, Integer> prevBookByRest = new LinkedHashMap<>();

        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int restId = rs.getInt("restaurant_id");
                    int year = rs.getInt("nam");
                    int month = rs.getInt("thang");
                    int bookings = rs.getInt("tong_luot_dat");
                    BigDecimal revenue = getBigDecimalOrZero(rs, "tong_doanh_thu");
                    BigDecimal avgBill = getBigDecimalOrZero(rs, "trung_binh_hoa_don").setScale(0, RoundingMode.HALF_UP);

                    Double revGrowthPct = null;
                    BigDecimal prevRev = prevRevByRest.get(restId);
                    if (prevRev != null && prevRev.compareTo(BigDecimal.ZERO) > 0) {
                        revGrowthPct = revenue.subtract(prevRev)
                                .multiply(BigDecimal.valueOf(100))
                                .divide(prevRev, 1, RoundingMode.HALF_UP)
                                .doubleValue();
                    }
                    prevRevByRest.put(restId, revenue);

                    Double bookGrowthPct = null;
                    Integer prevBook = prevBookByRest.get(restId);
                    if (prevBook != null && prevBook > 0) {
                        bookGrowthPct = Math.round(((bookings - prevBook) * 1000.0) / prevBook) / 10.0;
                    }
                    prevBookByRest.put(restId, bookings);

                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("restaurantId", restId);
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("year", year);
                    row.put("month", month);
                    row.put("periodLabel", String.format("%04d-%02d", year, month));
                    row.put("totalBookings", bookings);
                    row.put("completedBookings", rs.getInt("tong_hoan_tat"));
                    row.put("cancelledBookings", rs.getInt("tong_huy"));
                    row.put("totalRevenue", revenue);
                    row.put("avgBill", avgBill);
                    row.put("revenueGrowthPct", revGrowthPct);
                    row.put("bookingGrowthPct", bookGrowthPct);
                    list.add(row);
                }
            }
        }
        return list;
    }

    /**
     * [VŨ - R280] Lấy danh sách email của các tài khoản quản trị (role_code = 'ADMIN', status = 'ACTIVE')
     * để hệ thống gửi báo cáo doanh thu định kỳ qua SMTP.
     */
    public List<Map<String, Object>> findAdminEmailRecipients() throws SQLException {
        String sql = """
                SELECT DISTINCT u.[user_id], u.[full_name], u.[email], ro.[role_name], ro.[role_code]
                FROM [users] u
                INNER JOIN [user_roles] ur ON u.[user_id] = ur.[user_id]
                INNER JOIN [roles] ro ON ur.[role_id] = ro.[role_id]
                WHERE ro.[role_code] = 'ADMIN' AND u.[status] = 'ACTIVE'
                ORDER BY u.[full_name] ASC
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new LinkedHashMap<>();
                row.put("userId", rs.getInt("user_id"));
                row.put("fullName", rs.getNString("full_name"));
                row.put("email", rs.getString("email"));
                row.put("roleName", rs.getNString("role_name"));
                row.put("roleCode", rs.getString("role_code"));
                list.add(row);
            }
        }
        return list;
    }

    // [VŨ - R276] Truy vấn bảng [theme_combo_trend_analytics] (xu hướng Chủ đề hot, Combo hot, số buổi Cầu hôn/Kỷ niệm theo tháng)
    public List<ThemeComboTrendAnalytics> findMonthlyTrends() throws SQLException {
        String sql = """
                SELECT tr.*, rt.[theme_name] AS top_theme_name, cc.[combo_name] AS top_combo_name
                FROM [theme_combo_trend_analytics] tr
                LEFT JOIN [romantic_themes] rt ON tr.[top_theme_id] = rt.[theme_id]
                LEFT JOIN [couple_combos] cc ON tr.[top_combo_id] = cc.[combo_id]
                ORDER BY tr.[stat_month] DESC
                """;
        List<ThemeComboTrendAnalytics> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                ThemeComboTrendAnalytics t = new ThemeComboTrendAnalytics();
                t.setTrendId(rs.getInt("trend_id"));
                t.setStatMonth(rs.getString("stat_month"));
                t.setTopThemeId(getNullableInt(rs, "top_theme_id"));
                t.setTopComboId(getNullableInt(rs, "top_combo_id"));
                t.setTotalProposalsOrganized(rs.getInt("total_proposals_organized"));
                t.setTotalAnniversariesOrganized(rs.getInt("total_anniversaries_organized"));
                t.setTopThemeName(rs.getNString("top_theme_name"));
                t.setTopComboName(rs.getNString("top_combo_name"));
                list.add(t);
            }
        }
        return list;
    }

    public List<Map<String, Object>> findTopThemesLive(int limit) throws SQLException {
        return findTopThemesLive(null, limit);
    }

    public List<Map<String, Object>> findTopThemesLive(Integer restaurantId, int limit) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT TOP (?) rt.[theme_name], rt.[theme_code],
                       COUNT(DISTINCT CASE WHEN b.[booking_status] <> 'CANCELLED' AND b.[merged_into_booking_id] IS NULL THEN b.[booking_id] END) AS usage_count,
                       ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' AND b.[merged_into_booking_id] IS NULL THEN bs.[decor_cost] ELSE 0 END), 0) AS revenue
                FROM [romantic_themes] rt
                LEFT JOIN [booking_decor_requests] bdr ON rt.[theme_id] = bdr.[theme_id]
                LEFT JOIN [booking_service_links] bsl ON bdr.[decor_request_id] = bsl.[decor_request_id]
                LEFT JOIN [bookings] b ON bsl.[booking_id] = b.[booking_id]
                LEFT JOIN [booking_bill_summaries] bs ON bsl.[booking_id] = bs.[booking_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        params.add(limit);
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND (b.[restaurant_id] = ? OR b.[booking_id] IS NULL) ");
            params.add(restaurantId);
        }
        sql.append(" GROUP BY rt.[theme_id], rt.[theme_name], rt.[theme_code] ORDER BY usage_count DESC, revenue DESC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("themeName", rs.getNString("theme_name"));
                    row.put("themeCode", rs.getString("theme_code"));
                    row.put("usageCount", rs.getInt("usage_count"));
                    row.put("revenue", getBigDecimalOrZero(rs, "revenue"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    public List<Map<String, Object>> findTopCombosLive(int limit) throws SQLException {
        return findTopCombosLive(null, limit);
    }

    public List<Map<String, Object>> findTopCombosLive(Integer restaurantId, int limit) throws SQLException {
        StringBuilder sql = new StringBuilder("""
                SELECT TOP (?) cc.[combo_name], cc.[combo_type], r.[restaurant_name],
                       COUNT(DISTINCT CASE WHEN b.[booking_status] <> 'CANCELLED' AND b.[merged_into_booking_id] IS NULL THEN bmo.[menu_order_id] END) AS usage_count,
                       ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' AND b.[merged_into_booking_id] IS NULL THEN bmo.[total_menu_price] ELSE 0 END), 0) AS revenue
                FROM [couple_combos] cc
                INNER JOIN [restaurants] r ON cc.[restaurant_id] = r.[restaurant_id]
                LEFT JOIN [booking_menu_orders] bmo ON cc.[combo_id] = bmo.[combo_id]
                LEFT JOIN [booking_service_links] bsl ON bmo.[menu_order_id] = bsl.[menu_order_id]
                LEFT JOIN [bookings] b ON bsl.[booking_id] = b.[booking_id]
                WHERE 1=1
                """);
        List<Object> params = new ArrayList<>();
        params.add(limit);
        if (restaurantId != null && restaurantId > 0) {
            sql.append(" AND cc.[restaurant_id] = ? ");
            params.add(restaurantId);
        }
        sql.append(" GROUP BY cc.[combo_id], cc.[combo_name], cc.[combo_type], r.[restaurant_name] ORDER BY usage_count DESC, revenue DESC");

        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new LinkedHashMap<>();
                    row.put("comboName", rs.getNString("combo_name"));
                    row.put("comboType", rs.getNString("combo_type"));
                    row.put("restaurantName", rs.getNString("restaurant_name"));
                    row.put("usageCount", rs.getInt("usage_count"));
                    row.put("revenue", getBigDecimalOrZero(rs, "revenue"));
                    list.add(row);
                }
            }
        }
        return list;
    }

    /**
     * So lieu 1 ky [from, toExclusive):
     *  - Doanh thu ghi nhan = tong hoa don cac don khong huy (theo ngay hen) + phi huy giu lai cua don huy (da tra - da hoan).
     *  - Thuc thu = tien khach da tra trong ky (theo thoi diem thanh toan) - tien da hoan trong ky.
     *  - Tien coc = cac khoan coc da thanh toan trong ky; Chua thanh toan = phan con lai cua cac don khong huy trong ky.
     * Don da gop vao don khac (merged_into_booking_id) khong tinh rieng.
     */
    /**
     * Xu huong dat theo gio: so don (khong tinh don huy / don da gop) va so khach theo gio den (start_time) trong khoang ngay.
     * Tra ve [{hour, bookings, guests}] chi cac gio co don, sap theo gio.
     */
    public List<Map<String, Object>> findBookingsByHour(Integer restaurantId, LocalDate from, LocalDate toInclusive,
                                                       String channel, String status) throws SQLException {
        String sql = """
                SELECT DATEPART(HOUR, b.[start_time]) AS hr, COUNT(*) AS bookings, ISNULL(SUM(b.[guest_count]), 0) AS guests
                FROM [bookings] b
                WHERE b.[start_time] IS NOT NULL AND b.[booking_date] >= ? AND b.[booking_date] <= ?
                  AND b.[merged_into_booking_id] IS NULL
                  AND (? IS NULL OR b.[restaurant_id] = ?)
                  AND (? IS NULL OR ISNULL(b.[booking_channel], 'ONLINE') = ?)
                  AND ((? IS NULL AND b.[booking_status] <> 'CANCELLED') OR b.[booking_status] = ?)
                GROUP BY DATEPART(HOUR, b.[start_time])
                ORDER BY hr
                """;
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setDate(1, java.sql.Date.valueOf(from));
            ps.setDate(2, java.sql.Date.valueOf(toInclusive));
            Integer rid = restaurantId != null && restaurantId > 0 ? restaurantId : null;
            for (int i : new int[]{3, 4}) { if (rid != null) ps.setInt(i, rid); else ps.setNull(i, java.sql.Types.INTEGER); }
            for (int i : new int[]{5, 6}) { if (channel != null) ps.setNString(i, channel); else ps.setNull(i, java.sql.Types.NVARCHAR); }
            for (int i : new int[]{7, 8}) { if (status != null) ps.setNString(i, status); else ps.setNull(i, java.sql.Types.NVARCHAR); }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    m.put("hour", rs.getInt("hr"));
                    m.put("bookings", rs.getInt("bookings"));
                    m.put("guests", rs.getInt("guests"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    public Map<String, Object> findPeriodSummary(Integer restaurantId, LocalDate from, LocalDate toExclusive) throws SQLException {
        return findPeriodSummaryInternal(restaurantId, from, toExclusive, null, null);
    }

    private Map<String, Object> findPeriodSummaryInternal(Integer restaurantId, LocalDate from, LocalDate toExclusive,
                                                         String channel, String status) throws SQLException {
        String sql = """
                DECLARE @rid INT = ?; DECLARE @d1 DATE = ?; DECLARE @d2 DATE = ?;
                DECLARE @ch NVARCHAR(20) = ?; DECLARE @st NVARCHAR(20) = ?;
                SELECT
                    (SELECT COUNT(*) FROM [bookings] b WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[merged_into_booking_id] IS NULL) AS bookings,
                    (SELECT COUNT(*) FROM [bookings] b WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] = 'COMPLETED') AS completed,
                    (SELECT COUNT(*) FROM [bookings] b WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] = 'CANCELLED'
                        AND b.[merged_into_booking_id] IS NULL) AS cancelled,
                    (SELECT COUNT(*) FROM [bookings] b WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] IN ('PENDING', 'CONFIRMED', 'ARRIVED')) AS open_bookings,
                    (SELECT ISNULL(SUM(b.[guest_count]), 0) FROM [bookings] b WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS guests,
                    (SELECT ISNULL(SUM(bs.[total_amount]), 0) FROM [bookings] b
                        INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS booked_revenue,
                    (SELECT ISNULL(SUM(CASE WHEN x.paid - x.refunded > 0 THEN x.paid - x.refunded ELSE 0 END), 0)
                        FROM (SELECT
                                (SELECT ISNULL(SUM(p.[amount]), 0) FROM [booking_payments] p WHERE p.[booking_id] = b.[booking_id] AND p.[payment_status] = 'PAID') AS paid,
                                (SELECT ISNULL(SUM(r.[refund_amount]), 0) FROM [booking_refunds] r WHERE r.[booking_id] = b.[booking_id] AND r.[refund_status] = 'PROCESSED') AS refunded
                              FROM [bookings] b
                              WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2 AND (@rid IS NULL OR b.[restaurant_id] = @rid)
                                AND b.[booking_status] = 'CANCELLED' AND b.[merged_into_booking_id] IS NULL) x) AS retained_fees,
                    (SELECT ISNULL(SUM(bs.[remaining_amount]), 0) FROM [bookings] b
                        INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS unpaid,
                    (SELECT ISNULL(SUM(bp.[amount]), 0) FROM [booking_payments] bp
                        INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                        WHERE bp.[payment_status] = 'PAID' AND bp.[paid_at] >= @d1 AND bp.[paid_at] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid)) AS collected,
                    (SELECT ISNULL(SUM(bp.[amount]), 0) FROM [booking_payments] bp
                        INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                        WHERE bp.[payment_status] = 'PAID' AND bp.[payment_type] = 'DEPOSIT'
                        AND bp.[paid_at] >= @d1 AND bp.[paid_at] < @d2 AND (@rid IS NULL OR b.[restaurant_id] = @rid)) AS deposits,
                    (SELECT COUNT(*) FROM [booking_payments] bp
                        INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                        WHERE bp.[payment_status] = 'PAID' AND bp.[paid_at] >= @d1 AND bp.[paid_at] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid)) AS tx_count,
                    (SELECT ISNULL(SUM(rf.[refund_amount]), 0) FROM [booking_refunds] rf
                        INNER JOIN [bookings] b ON rf.[booking_id] = b.[booking_id]
                        WHERE rf.[refund_status] = 'PROCESSED' AND rf.[processed_at] >= @d1 AND rf.[processed_at] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid)) AS refunded,
                    (SELECT ISNULL(SUM(bs.[discount_amount]), 0) FROM [bookings] b
                        INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS discount_total,
                    (SELECT ISNULL(SUM(bs.[decor_cost]), 0) FROM [bookings] b
                        INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS decor_revenue,
                    (SELECT ISNULL(SUM(bs.[cake_cost] + bs.[gift_cost]), 0) FROM [bookings] b
                        INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS cake_gift_revenue,
                    (SELECT ISNULL(SUM(bs.[menu_cost]), 0) FROM [bookings] b
                        INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS menu_revenue,
                    (SELECT ISNULL(SUM(d.[quantity]), 0) FROM [bookings] b
                        INNER JOIN [booking_service_links] l ON l.[booking_id] = b.[booking_id]
                        INNER JOIN [booking_menu_item_details] d ON d.[menu_order_id] = l.[menu_order_id]
                        WHERE b.[booking_date] >= @d1 AND b.[booking_date] < @d2
                        AND (@rid IS NULL OR b.[restaurant_id] = @rid) AND b.[booking_status] <> 'CANCELLED') AS dishes_sold
                """.replace("(@rid IS NULL OR b.[restaurant_id] = @rid)",
                "(@rid IS NULL OR b.[restaurant_id] = @rid) AND (@ch IS NULL OR ISNULL(b.[booking_channel], 'ONLINE') = @ch)"
                        + " AND (@st IS NULL OR b.[booking_status] = @st)");
        Map<String, Object> m = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            if (restaurantId != null && restaurantId > 0) ps.setInt(1, restaurantId);
            else ps.setNull(1, java.sql.Types.INTEGER);
            ps.setDate(2, java.sql.Date.valueOf(from));
            ps.setDate(3, java.sql.Date.valueOf(toExclusive));
            if (channel != null) ps.setNString(4, channel); else ps.setNull(4, java.sql.Types.NVARCHAR);
            if (status != null) ps.setNString(5, status); else ps.setNull(5, java.sql.Types.NVARCHAR);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    BigDecimal booked = getBigDecimalOrZero(rs, "booked_revenue");
                    BigDecimal retained = getBigDecimalOrZero(rs, "retained_fees");
                    BigDecimal collected = getBigDecimalOrZero(rs, "collected");
                    BigDecimal refunded = getBigDecimalOrZero(rs, "refunded");
                    m.put("bookings", rs.getInt("bookings"));
                    m.put("completed", rs.getInt("completed"));
                    m.put("cancelled", rs.getInt("cancelled"));
                    m.put("openBookings", rs.getInt("open_bookings"));
                    m.put("guests", rs.getInt("guests"));
                    m.put("revenue", booked.add(retained));
                    m.put("retainedFees", retained);
                    m.put("unpaid", getBigDecimalOrZero(rs, "unpaid"));
                    m.put("collected", collected);
                    m.put("deposits", getBigDecimalOrZero(rs, "deposits"));
                    m.put("refunded", refunded);
                    m.put("netCollected", collected.subtract(refunded));
                    m.put("txCount", rs.getInt("tx_count"));
                    m.put("discountTotal", getBigDecimalOrZero(rs, "discount_total"));
                    m.put("decorRevenue", getBigDecimalOrZero(rs, "decor_revenue"));
                    m.put("cakeGiftRevenue", getBigDecimalOrZero(rs, "cake_gift_revenue"));
                    m.put("menuRevenue", getBigDecimalOrZero(rs, "menu_revenue"));
                    m.put("dishesSold", rs.getInt("dishes_sold"));
                }
            }
        }
        return m;
    }

    /** Ty le phu ban & don/khach dang phuc vu truc tiep hien tai. */
    public Map<String, Object> findLiveFloorOccupancy(Integer restaurantId) throws SQLException {
        Integer rid = restaurantId != null && restaurantId > 0 ? restaurantId : null;
        String sql = """
                DECLARE @rid INT = ?;
                SELECT
                    (SELECT COUNT(*) FROM [tables] t
                        INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                        WHERE t.[status] <> 'MAINTENANCE' AND (@rid IS NULL OR ra.[restaurant_id] = @rid)) AS total_tables,
                    (SELECT COUNT(DISTINCT tid) FROM (
                        SELECT b.[table_id] AS tid FROM [bookings] b
                            WHERE b.[booking_status] = 'ARRIVED' AND (@rid IS NULL OR b.[restaurant_id] = @rid)
                        UNION
                        SELECT et.[table_id] AS tid FROM [booking_extra_tables] et
                            INNER JOIN [bookings] b ON b.[booking_id] = et.[booking_id]
                            WHERE b.[booking_status] = 'ARRIVED' AND (@rid IS NULL OR b.[restaurant_id] = @rid)
                    ) occ) AS occupied_tables,
                    (SELECT COUNT(*) FROM [bookings] b
                        WHERE b.[booking_status] = 'ARRIVED' AND b.[merged_into_booking_id] IS NULL
                          AND (@rid IS NULL OR b.[restaurant_id] = @rid)) AS active_bookings,
                    (SELECT ISNULL(SUM(b.[guest_count]), 0) FROM [bookings] b
                        WHERE b.[booking_status] = 'ARRIVED' AND b.[merged_into_booking_id] IS NULL
                          AND (@rid IS NULL OR b.[restaurant_id] = @rid)) AS active_guests,
                    (SELECT ISNULL(SUM(bs.[total_amount]), 0) FROM [bookings] b
                        INNER JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                        WHERE b.[booking_status] = 'ARRIVED' AND b.[merged_into_booking_id] IS NULL
                          AND (@rid IS NULL OR b.[restaurant_id] = @rid)) AS active_revenue
                """;
        Map<String, Object> m = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            if (rid != null) ps.setInt(1, rid); else ps.setNull(1, java.sql.Types.INTEGER);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int total = rs.getInt("total_tables");
                    int occ = rs.getInt("occupied_tables");
                    int pct = total > 0 ? Math.round((occ * 100f) / total) : 0;
                    m.put("totalTables", total);
                    m.put("occupiedTables", occ);
                    m.put("occupancyPct", Math.min(100, pct));
                    m.put("activeBookings", rs.getInt("active_bookings"));
                    m.put("activeGuests", rs.getInt("active_guests"));
                    m.put("activeRevenue", getBigDecimalOrZero(rs, "active_revenue"));
                }
            }
        }
        return m;
    }

    /** Du lieu doanh thu & luot khach theo Gio / Ngay / Thu trong tuan cho Bieu do Bức tranh kinh doanh. */
    public Map<String, List<Map<String, Object>>> findBusinessPictureSeries(
            Integer restaurantId, LocalDate hourFrom, LocalDate hourTo,
            LocalDate rangeFrom, LocalDate rangeTo, String channel, String status) throws SQLException {
        Integer rid = restaurantId != null && restaurantId > 0 ? restaurantId : null;
        Map<String, List<Map<String, Object>>> out = new LinkedHashMap<>();
        out.put("byHour", querySeries("""
                SELECT DATEPART(HOUR, COALESCE(b.[start_time], CAST(b.[checked_in_at] AS TIME), ts.[start_time])) AS k,
                       COUNT(*) AS bookings, ISNULL(SUM(b.[guest_count]), 0) AS guests,
                       ISNULL(SUM(ISNULL(bs.[total_amount], 0)), 0) AS revenue
                FROM [bookings] b
                LEFT JOIN [time_slots] ts ON ts.[slot_id] = b.[slot_id]
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                WHERE b.[merged_into_booking_id] IS NULL
                  AND COALESCE(b.[start_time], CAST(b.[checked_in_at] AS TIME), ts.[start_time]) IS NOT NULL
                  AND b.[booking_date] >= ? AND b.[booking_date] <= ?
                  AND (? IS NULL OR b.[restaurant_id] = ?)
                  AND (? IS NULL OR ISNULL(b.[booking_channel], 'ONLINE') = ?)
                  AND ((? IS NULL AND b.[booking_status] <> 'CANCELLED') OR b.[booking_status] = ?)
                GROUP BY DATEPART(HOUR, COALESCE(b.[start_time], CAST(b.[checked_in_at] AS TIME), ts.[start_time]))
                ORDER BY k
                """, rid, hourFrom, hourTo, channel, status, "hour"));
        out.put("byDay", querySeries("""
                SELECT CONVERT(VARCHAR(10), b.[booking_date], 23) AS k,
                       COUNT(*) AS bookings, ISNULL(SUM(b.[guest_count]), 0) AS guests,
                       ISNULL(SUM(ISNULL(bs.[total_amount], 0)), 0) AS revenue
                FROM [bookings] b
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                WHERE b.[merged_into_booking_id] IS NULL
                  AND b.[booking_date] >= ? AND b.[booking_date] <= ?
                  AND (? IS NULL OR b.[restaurant_id] = ?)
                  AND (? IS NULL OR ISNULL(b.[booking_channel], 'ONLINE') = ?)
                  AND ((? IS NULL AND b.[booking_status] <> 'CANCELLED') OR b.[booking_status] = ?)
                GROUP BY b.[booking_date]
                ORDER BY b.[booking_date]
                """, rid, rangeFrom, rangeTo, channel, status, "day"));
        out.put("byWeekday", querySeries("""
                SELECT ((DATEDIFF(DAY, '1900-01-01', b.[booking_date]) % 7) + 7) % 7 AS k,
                       COUNT(*) AS bookings, ISNULL(SUM(b.[guest_count]), 0) AS guests,
                       ISNULL(SUM(ISNULL(bs.[total_amount], 0)), 0) AS revenue
                FROM [bookings] b
                LEFT JOIN [booking_bill_summaries] bs ON bs.[booking_id] = b.[booking_id]
                WHERE b.[merged_into_booking_id] IS NULL
                  AND b.[booking_date] >= ? AND b.[booking_date] <= ?
                  AND (? IS NULL OR b.[restaurant_id] = ?)
                  AND (? IS NULL OR ISNULL(b.[booking_channel], 'ONLINE') = ?)
                  AND ((? IS NULL AND b.[booking_status] <> 'CANCELLED') OR b.[booking_status] = ?)
                GROUP BY ((DATEDIFF(DAY, '1900-01-01', b.[booking_date]) % 7) + 7) % 7
                ORDER BY k
                """, rid, rangeFrom, rangeTo, channel, status, "weekday"));
        return out;
    }

    private List<Map<String, Object>> querySeries(String sql, Integer rid, LocalDate from, LocalDate to,
                                                  String channel, String status, String kind) throws SQLException {
        List<Map<String, Object>> list = new ArrayList<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setDate(1, Date.valueOf(from));
            ps.setDate(2, Date.valueOf(to));
            for (int i : new int[]{3, 4}) { if (rid != null) ps.setInt(i, rid); else ps.setNull(i, java.sql.Types.INTEGER); }
            for (int i : new int[]{5, 6}) { if (channel != null) ps.setNString(i, channel); else ps.setNull(i, java.sql.Types.NVARCHAR); }
            for (int i : new int[]{7, 8}) { if (status != null) ps.setNString(i, status); else ps.setNull(i, java.sql.Types.NVARCHAR); }
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> m = new LinkedHashMap<>();
                    if ("hour".equals(kind)) {
                        int h = rs.getInt("k");
                        m.put("key", h);
                        m.put("label", String.format("%02d:00", h));
                    } else if ("day".equals(kind)) {
                        String d = rs.getString("k");
                        m.put("key", d);
                        m.put("label", d.length() == 10 ? d.substring(8, 10) + "/" + d.substring(5, 7) : d);
                    } else {
                        int wd = rs.getInt("k");
                        String[] names = {"Thứ 2", "Thứ 3", "Thứ 4", "Thứ 5", "Thứ 6", "Thứ 7", "CN"};
                        m.put("key", wd);
                        m.put("label", wd >= 0 && wd < 7 ? names[wd] : String.valueOf(wd));
                    }
                    m.put("bookings", rs.getInt("bookings"));
                    m.put("guests", rs.getInt("guests"));
                    m.put("revenue", getBigDecimalOrZero(rs, "revenue"));
                    list.add(m);
                }
            }
        }
        return list;
    }

    public Map<String, Object> findLiveExecutiveKpis() throws SQLException {
        return findLiveExecutiveKpis(null);
    }

    // [VŨ - R275] Truy vấn trực tiếp các chỉ số KPI tổng quan từ dữ liệu giao dịch thực tế (bookings, booking_bill_summaries, booking_payments, booking_reviews)
    public Map<String, Object> findLiveExecutiveKpis(Integer restaurantId) throws SQLException {
        boolean scoped = restaurantId != null && restaurantId > 0;
        String sql = scoped ? """
                SELECT
                    (SELECT COUNT(*) FROM [bookings] WHERE [restaurant_id] = ? AND [merged_into_booking_id] IS NULL) AS total_bookings,
                    (SELECT COUNT(*) FROM [bookings] WHERE [restaurant_id] = ? AND [merged_into_booking_id] IS NULL AND [booking_status] = 'COMPLETED') AS completed_bookings,
                    (SELECT COUNT(*) FROM [bookings] WHERE [restaurant_id] = ? AND [merged_into_booking_id] IS NULL AND [booking_status] = 'CANCELLED') AS cancelled_bookings,
                    (SELECT ISNULL(SUM([total_amount]), 0) FROM [booking_bill_summaries] bs
                     INNER JOIN [bookings] b ON bs.[booking_id] = b.[booking_id]
                     WHERE b.[restaurant_id] = ? AND b.[merged_into_booking_id] IS NULL AND b.[booking_status] <> 'CANCELLED') AS gross_booked_revenue,
                    (SELECT ISNULL(AVG(bs.[total_amount]), 0) FROM [booking_bill_summaries] bs
                     INNER JOIN [bookings] b ON bs.[booking_id] = b.[booking_id]
                     WHERE b.[restaurant_id] = ? AND b.[merged_into_booking_id] IS NULL AND b.[booking_status] <> 'CANCELLED') AS avg_spending_per_couple,
                    (SELECT ISNULL(SUM(bp.[amount]), 0) FROM [booking_payments] bp
                     INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                     WHERE b.[restaurant_id] = ? AND bp.[payment_status] = 'PAID') AS collected_revenue,
                    (SELECT COUNT(*) FROM [booking_payments] bp
                     INNER JOIN [bookings] b ON bp.[booking_id] = b.[booking_id]
                     WHERE b.[restaurant_id] = ? AND bp.[payment_status] = 'PAID') AS paid_tx_count,
                    (SELECT ISNULL(AVG(CAST(br.[overall_rating] AS DECIMAL(10,2))), 0) FROM [booking_reviews] br
                     INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                     WHERE b.[restaurant_id] = ?) AS avg_rating,
                    (SELECT COUNT(*) FROM [booking_reviews] br
                     INNER JOIN [bookings] b ON br.[booking_id] = b.[booking_id]
                     WHERE b.[restaurant_id] = ?) AS total_reviews,
                    (SELECT COUNT(*) FROM [customer_complaints] cc
                     INNER JOIN [bookings] b ON cc.[booking_id] = b.[booking_id]
                     WHERE b.[restaurant_id] = ? AND cc.[status] IN ('OPEN', 'INVESTIGATING')) AS open_complaints
                """ : """
                SELECT
                    (SELECT COUNT(*) FROM [bookings] WHERE [merged_into_booking_id] IS NULL) AS total_bookings,
                    (SELECT COUNT(*) FROM [bookings] WHERE [merged_into_booking_id] IS NULL AND [booking_status] = 'COMPLETED') AS completed_bookings,
                    (SELECT COUNT(*) FROM [bookings] WHERE [merged_into_booking_id] IS NULL AND [booking_status] = 'CANCELLED') AS cancelled_bookings,
                    (SELECT ISNULL(SUM([total_amount]), 0) FROM [booking_bill_summaries] bs
                     INNER JOIN [bookings] b ON bs.[booking_id] = b.[booking_id]
                     WHERE b.[merged_into_booking_id] IS NULL AND b.[booking_status] <> 'CANCELLED') AS gross_booked_revenue,
                    (SELECT ISNULL(AVG(bs.[total_amount]), 0) FROM [booking_bill_summaries] bs
                     INNER JOIN [bookings] b ON bs.[booking_id] = b.[booking_id]
                     WHERE b.[merged_into_booking_id] IS NULL AND b.[booking_status] <> 'CANCELLED') AS avg_spending_per_couple,
                    (SELECT ISNULL(SUM([amount]), 0) FROM [booking_payments] WHERE [payment_status] = 'PAID') AS collected_revenue,
                    (SELECT COUNT(*) FROM [booking_payments] WHERE [payment_status] = 'PAID') AS paid_tx_count,
                    (SELECT ISNULL(AVG(CAST([overall_rating] AS DECIMAL(10,2))), 0) FROM [booking_reviews]) AS avg_rating,
                    (SELECT COUNT(*) FROM [booking_reviews]) AS total_reviews,
                    (SELECT COUNT(*) FROM [customer_complaints] WHERE [status] IN ('OPEN', 'INVESTIGATING')) AS open_complaints
                """;
        Map<String, Object> kpis = new LinkedHashMap<>();
        try (Connection conn = DBContext.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            if (scoped) {
                for (int i = 1; i <= 10; i++) ps.setInt(i, restaurantId);
            }
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int total = rs.getInt("total_bookings");
                    int cancelled = rs.getInt("cancelled_bookings");
                    int completed = rs.getInt("completed_bookings");
                    double cancelRate = total > 0 ? Math.round((cancelled * 1000.0) / total) / 10.0 : 0.0;
                    kpis.put("totalBookings", total);
                    kpis.put("completedBookings", completed);
                    kpis.put("cancelledBookings", cancelled);
                    kpis.put("cancellationRate", cancelRate);
                    kpis.put("grossBookedRevenue", getBigDecimalOrZero(rs, "gross_booked_revenue"));
                    kpis.put("avgSpendingPerCouple", getBigDecimalOrZero(rs, "avg_spending_per_couple").setScale(0, RoundingMode.HALF_UP));
                    kpis.put("collectedRevenue", getBigDecimalOrZero(rs, "collected_revenue"));
                    kpis.put("paidTxCount", rs.getInt("paid_tx_count"));
                    kpis.put("avgRating", getBigDecimalOrZero(rs, "avg_rating"));
                    kpis.put("totalReviews", rs.getInt("total_reviews"));
                    kpis.put("openComplaints", rs.getInt("open_complaints"));
                }
            }
        }
        return kpis;
    }

    /**
     * [VŨ - R279] Động cơ đồng bộ dữ liệu thống kê (chạy trong 1 SQL Transaction):
     *   - Dùng câu lệnh SQL MERGE gom toàn bộ đơn thực tế từ [bookings] + [booking_bill_summaries] vào [daily_restaurant_analytics].
     *   - Tổng hợp Top Chủ đề, Top Combo, số buổi Cầu hôn/Kỷ niệm từng tháng vào [theme_combo_trend_analytics].
     *   - Hỗ trợ gọi thủ công từ nút "Tổng hợp ngay" của Admin hoặc chạy tự động định kỳ bởi ScheduledJobsManager.
     */
    public int syncAnalyticsFromLiveBookings(Integer actorStaffId) throws SQLException {
        return DBContext.executeInTransaction(conn -> {
            String mergeDaily = """
                    MERGE INTO [daily_restaurant_analytics] AS tgt
                    USING (
                        SELECT
                            b.[restaurant_id],
                            b.[booking_date] AS stat_date,
                            COUNT(*) AS total_bookings,
                            SUM(CASE WHEN b.[booking_status] = 'COMPLETED' THEN 1 ELSE 0 END) AS completed_bookings,
                            SUM(CASE WHEN b.[booking_status] = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled_bookings,
                            SUM(CASE WHEN b.[booking_status] = 'CANCELLED' AND b.[cancel_type] = 'NO_SHOW' THEN 1 ELSE 0 END) AS no_show_bookings,
                            SUM(CASE WHEN ra.[privacy_level] = 'EXCLUSIVE_PRIVATE' THEN 1 ELSE 0 END) AS private_room_bookings,
                            ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN bs.[decor_cost] ELSE 0 END), 0) AS total_decor_revenue,
                            ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN (bs.[cake_cost] + bs.[gift_cost]) ELSE 0 END), 0) AS total_cake_gift_revenue,
                            ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN bs.[menu_cost] ELSE 0 END), 0) AS total_combo_revenue,
                            ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN bs.[total_amount] ELSE 0 END), 0) AS total_gross_revenue,
                            CASE
                                WHEN SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN 1 ELSE 0 END) > 0
                                THEN ISNULL(SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN bs.[total_amount] ELSE 0 END), 0)
                                     / SUM(CASE WHEN b.[booking_status] <> 'CANCELLED' THEN 1 ELSE 0 END)
                                ELSE 0
                            END AS avg_spending_per_couple
                        FROM [bookings] b
                        INNER JOIN [tables] t ON b.[table_id] = t.[table_id]
                        INNER JOIN [restaurant_areas] ra ON t.[area_id] = ra.[area_id]
                        LEFT JOIN [booking_bill_summaries] bs ON b.[booking_id] = bs.[booking_id]
                        WHERE b.[merged_into_booking_id] IS NULL
                        GROUP BY b.[restaurant_id], b.[booking_date]
                    ) AS src
                    ON tgt.[restaurant_id] = src.[restaurant_id] AND tgt.[stat_date] = src.[stat_date]
                    WHEN MATCHED THEN UPDATE SET
                        tgt.[total_bookings] = src.[total_bookings],
                        tgt.[completed_bookings] = src.[completed_bookings],
                        tgt.[cancelled_bookings] = src.[cancelled_bookings],
                        tgt.[no_show_bookings] = src.[no_show_bookings],
                        tgt.[private_room_bookings] = src.[private_room_bookings],
                        tgt.[total_decor_revenue] = src.[total_decor_revenue],
                        tgt.[total_cake_gift_revenue] = src.[total_cake_gift_revenue],
                        tgt.[total_combo_revenue] = src.[total_combo_revenue],
                        tgt.[total_gross_revenue] = src.[total_gross_revenue],
                        tgt.[avg_spending_per_couple] = src.[avg_spending_per_couple]
                    WHEN NOT MATCHED THEN INSERT (
                        [restaurant_id], [stat_date], [total_bookings], [completed_bookings], [cancelled_bookings],
                        [no_show_bookings], [private_room_bookings], [total_decor_revenue], [total_cake_gift_revenue],
                        [total_combo_revenue], [total_gross_revenue], [avg_spending_per_couple]
                    ) VALUES (
                        src.[restaurant_id], src.[stat_date], src.[total_bookings], src.[completed_bookings], src.[cancelled_bookings],
                        src.[no_show_bookings], src.[private_room_bookings], src.[total_decor_revenue], src.[total_cake_gift_revenue],
                        src.[total_combo_revenue], src.[total_gross_revenue], src.[avg_spending_per_couple]
                    );
                    """;
            int affectedDaily;
            try (PreparedStatement ps = conn.prepareStatement(mergeDaily)) {
                affectedDaily = ps.executeUpdate();
            }

            String monthsSql = "SELECT DISTINCT FORMAT([booking_date], 'yyyy-MM') AS ym FROM [bookings]";
            List<String> months = new ArrayList<>();
            try (PreparedStatement ps = conn.prepareStatement(monthsSql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String ym = rs.getString("ym");
                    if (ym != null) months.add(ym);
                }
            }

            for (String ym : months) {
                Integer topThemeId = findTopThemeForMonth(conn, ym);
                Integer topComboId = findTopComboForMonth(conn, ym);
                int proposals = countScriptTypeForMonth(conn, ym, "PROPOSAL");
                int anniversaries = countAnniversariesForMonth(conn, ym);

                Integer trendId = null;
                try (PreparedStatement ps = conn.prepareStatement(
                        "SELECT [trend_id] FROM [theme_combo_trend_analytics] WHERE [stat_month] = ?")) {
                    ps.setString(1, ym);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) trendId = rs.getInt(1);
                    }
                }
                if (trendId != null) {
                    String upd = """
                            UPDATE [theme_combo_trend_analytics]
                            SET [top_theme_id] = ?, [top_combo_id] = ?,
                                [total_proposals_organized] = ?, [total_anniversaries_organized] = ?
                            WHERE [trend_id] = ?
                            """;
                    try (PreparedStatement ps = conn.prepareStatement(upd)) {
                        setNullableInt(ps, 1, topThemeId);
                        setNullableInt(ps, 2, topComboId);
                        ps.setInt(3, proposals);
                        ps.setInt(4, anniversaries);
                        ps.setInt(5, trendId);
                        ps.executeUpdate();
                    }
                } else {
                    String ins = """
                            INSERT INTO [theme_combo_trend_analytics]
                                ([stat_month], [top_theme_id], [top_combo_id], [total_proposals_organized], [total_anniversaries_organized])
                            VALUES (?, ?, ?, ?, ?)
                            """;
                    try (PreparedStatement ps = conn.prepareStatement(ins)) {
                        ps.setString(1, ym);
                        setNullableInt(ps, 2, topThemeId);
                        setNullableInt(ps, 3, topComboId);
                        ps.setInt(4, proposals);
                        ps.setInt(5, anniversaries);
                        ps.executeUpdate();
                    }
                }
            }

            if (actorStaffId != null) {
                logStaffAudit(conn, actorStaffId, "SYNC_ANALYTICS", "daily_restaurant_analytics", null,
                        "Đồng bộ số liệu thống kê thực tế từ bookings (" + affectedDaily + " dòng ngày, " + months.size() + " tháng)");
            }
            return affectedDaily;
        });
    }

    public void logEmailReportAudit(int actorStaffId, String summary) throws SQLException {
        DBContext.executeInTransactionVoid(conn ->
                logStaffAudit(conn, actorStaffId, "SEND_EMAIL_REPORT", "daily_restaurant_analytics", null, summary));
    }

    private void bindParams(PreparedStatement ps, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) {
            Object p = params.get(i);
            if (p instanceof Integer iv) ps.setInt(i + 1, iv);
            else if (p instanceof Date d) ps.setDate(i + 1, d);
            else ps.setNString(i + 1, String.valueOf(p));
        }
    }

    private double round2(double v) {
        return Math.round(v * 100.0) / 100.0;
    }

    private Integer findTopThemeForMonth(Connection conn, String ym) throws SQLException {
        String sql = """
                SELECT TOP 1 bdr.[theme_id]
                FROM [bookings] b
                INNER JOIN [booking_service_links] bsl ON b.[booking_id] = bsl.[booking_id]
                INNER JOIN [booking_decor_requests] bdr ON bsl.[decor_request_id] = bdr.[decor_request_id]
                WHERE FORMAT(b.[booking_date], 'yyyy-MM') = ?
                  AND b.[booking_status] <> 'CANCELLED'
                  AND b.[merged_into_booking_id] IS NULL
                  AND bdr.[theme_id] IS NOT NULL
                GROUP BY bdr.[theme_id]
                ORDER BY COUNT(*) DESC
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, ym);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getInt(1) : null; }
        }
    }

    private Integer findTopComboForMonth(Connection conn, String ym) throws SQLException {
        String sql = """
                SELECT TOP 1 bmo.[combo_id]
                FROM [bookings] b
                INNER JOIN [booking_service_links] bsl ON b.[booking_id] = bsl.[booking_id]
                INNER JOIN [booking_menu_orders] bmo ON bsl.[menu_order_id] = bmo.[menu_order_id]
                WHERE FORMAT(b.[booking_date], 'yyyy-MM') = ?
                  AND b.[booking_status] <> 'CANCELLED'
                  AND b.[merged_into_booking_id] IS NULL
                  AND bmo.[combo_id] IS NOT NULL
                GROUP BY bmo.[combo_id]
                ORDER BY COUNT(*) DESC
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, ym);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getInt(1) : null; }
        }
    }

    private int countScriptTypeForMonth(Connection conn, String ym, String scriptType) throws SQLException {
        String sql = """
                SELECT COUNT(*)
                FROM [bookings] b
                INNER JOIN [booking_service_links] bsl ON b.[booking_id] = bsl.[booking_id]
                INNER JOIN [booking_surprise_executions] bse ON bsl.[surprise_execution_id] = bse.[execution_id]
                INNER JOIN [surprise_scripts] sc ON bse.[script_id] = sc.[script_id]
                WHERE FORMAT(b.[booking_date], 'yyyy-MM') = ?
                  AND b.[booking_status] <> 'CANCELLED'
                  AND b.[merged_into_booking_id] IS NULL
                  AND sc.[script_type] = ?
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, ym);
            ps.setNString(2, scriptType);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getInt(1) : 0; }
        }
    }

    private int countAnniversariesForMonth(Connection conn, String ym) throws SQLException {
        String sql = """
                SELECT COUNT(*)
                FROM [bookings] b
                LEFT JOIN [booking_service_links] bsl ON b.[booking_id] = bsl.[booking_id]
                LEFT JOIN [booking_decor_requests] bdr ON bsl.[decor_request_id] = bdr.[decor_request_id]
                LEFT JOIN [romantic_themes] rt ON bdr.[theme_id] = rt.[theme_id]
                WHERE FORMAT(b.[booking_date], 'yyyy-MM') = ?
                  AND b.[booking_status] <> 'CANCELLED'
                  AND b.[merged_into_booking_id] IS NULL
                  AND (rt.[theme_code] LIKE '%ANNIVERSARY%' OR rt.[theme_category] = 'ANNIVERSARY')
                """;
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, ym);
            try (ResultSet rs = ps.executeQuery()) { return rs.next() ? rs.getInt(1) : 0; }
        }
    }
}
