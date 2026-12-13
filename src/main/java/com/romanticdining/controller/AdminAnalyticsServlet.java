package com.romanticdining.controller;

import com.google.gson.Gson;
import com.romanticdining.config.AppConfig;
import com.romanticdining.config.ScheduledJobsManager;
import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.DailyRestaurantAnalytics;
import com.romanticdining.entity.ThemeComboTrendAnalytics;
import com.romanticdining.entity.User;
import com.romanticdining.service.AnalyticsService;
import com.romanticdining.service.MenuComboService;
import com.romanticdining.service.RestaurantSpaceService;
import com.romanticdining.service.ScheduledReportEmailService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * ==============================================================================
 * [VŨ - TỔNG HỢP 10 CHỨC NĂNG THỐNG KÊ & BÁO CÁO BI] Controller: /admin/analytics & /admin/reports
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Mẹo tìm nhanh trong IntelliJ: nhấn Ctrl + Shift + F, gõ "[VŨ - R274]" .. "[VŨ - R283]"
 * ------------------------------------------------------------------------------
 *  - [VŨ - R274] Thống kê lượt đặt bàn & Tỷ lệ trạng thái đơn (PENDING/CONFIRMED/COMPLETED/CANCELLED)
 *  - [VŨ - R275] Thống kê doanh thu chi tiết theo dịch vụ & Chi tiêu trung bình / cặp đôi
 *  - [VŨ - R276] Thống kê dịch vụ/chủ đề/combo ưa chuộng & Hiệu quả mã giảm giá (coupons)
 *  - [VŨ - R277] Thống kê mức độ hài lòng khách hàng 5 tiêu chí (booking_reviews)
 *  - [VŨ - R278] Xuất báo cáo thống kê (Excel 5-Sheet .xlsx / PDF .pdf / Bản in PDF / CSV)
 *  - [VŨ - R279] Tự động tổng hợp dữ liệu doanh thu & xu hướng hàng ngày (Job ngầm + nút đồng bộ)
 *  - [VŨ - R280] Tự động gửi báo cáo doanh thu định kỳ qua Email SMTP thật cho Quản lý (ADMIN)
 *  - [VŨ - R281] Thống kê & Xếp hạng Top 10 Combo & Món ăn bán chạy nhất
 *  - [VŨ - R282] Thống kê Top 10 món ăn lẻ gọi thêm (EXTRA_ITEM) phổ biến nhất
 *  - [VŨ - R283] So sánh tăng trưởng doanh thu & lượt đặt bàn theo kỳ Năm/Tháng (MoM %)
 * ==============================================================================
 */
@WebServlet(name = "AdminAnalyticsServlet", urlPatterns = {"/admin/analytics", "/admin/reports"})
public class AdminAnalyticsServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminAnalyticsServlet.class);
    private final AnalyticsService analyticsService = new AnalyticsService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final Gson gson = new Gson();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        Integer restaurantId = AppConfig.getPrimaryRestaurantId();
        LocalDate fromDate = ValidationUtil.parseDateOrNull(req.getParameter("fromDate"));
        LocalDate toDate = ValidationUtil.parseDateOrNull(req.getParameter("toDate"));
        if (fromDate != null && toDate != null && toDate.isBefore(fromDate)) {
            LocalDate tmp = fromDate; fromDate = toDate; toDate = tmp;
        }
        // Bo loc Kenh dat / Trang thai don (chi nhan gia tri hop le; con lai = Tat ca)
        String channel = pickAllowed(req.getParameter("channel"), CHANNELS);
        String status = pickAllowed(req.getParameter("status"), STATUSES);

        // [VŨ - R278] Endpoint xuất báo cáo thống kê (/admin/reports?format=xlsx|csv|pdf|print)
        // Cách hoạt động: đọc tham số format -> gọi AnalyticsService xuất thẳng ra OutputStream (hoặc forward bản in HTML).
        if ("/admin/reports".equals(req.getServletPath())) {
            String format = ValidationUtil.trimOrNull(req.getParameter("format"));
            String dateTag = LocalDate.now().toString();
            try {
                // CSV mo bang Excel bi don het vao 1 cot -> format=csv cung tra ve file Excel (.xlsx) dang bang
                if ("pdf".equalsIgnoreCase(format)) {
                    resp.setContentType("application/pdf");
                    resp.setHeader("Content-Disposition",
                            "attachment; filename=\"RomanticDining_Analytics_" + dateTag + ".pdf\"");
                    analyticsService.exportPdfReport(restaurantId, fromDate, toDate, channel, status, resp.getOutputStream());
                } else if ("print".equalsIgnoreCase(format)) {
                    req.setAttribute("kpis", analyticsService.getLiveExecutiveKpis(restaurantId));
                    req.setAttribute("dailyStats", analyticsService.getDailyAnalytics(restaurantId, fromDate, toDate, channel, status));
                    req.setAttribute("statusByRestaurant", analyticsService.getBookingStatusByRestaurant(restaurantId, fromDate, toDate, channel, status));
                    req.setAttribute("satisfactionByRestaurant", analyticsService.getSatisfactionByRestaurant(restaurantId));
                    req.setAttribute("topCombosAndItems", analyticsService.getTopCombosAndItemsByRestaurant(restaurantId, 10));
                    req.setAttribute("topExtraItems", analyticsService.getTopExtraItems(restaurantId, 10));
                    req.setAttribute("periodGrowth", analyticsService.getPeriodGrowthComparison(restaurantId, channel, status));
                    req.setAttribute("printedDate", dateTag);
                    req.setAttribute("filterLabel", filterLabel(fromDate, toDate, channel, status));
                    req.getRequestDispatcher("/WEB-INF/views/admin/analytics-print.jsp").forward(req, resp);
                } else {
                    resp.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                    resp.setHeader("Content-Disposition",
                            "attachment; filename=\"RomanticDining_Report_" + dateTag + ".xlsx\"");
                    analyticsService.exportExcelReport(restaurantId, fromDate, toDate, channel, status, resp.getOutputStream());
                }
            } catch (SQLException ex) {
                LOGGER.error("Error exporting analytics report", ex);
                resp.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể xuất báo cáo lúc này.");
            }
            return;
        }

        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("emailDispatchHistory", ScheduledReportEmailService.getDispatchHistory());
        req.setAttribute("customerEmailLog", ScheduledReportEmailService.getDeliveryLog());
        req.setAttribute("mailConfig", AppConfig.getMailConfigSnapshot());
        req.setAttribute("scheduledJobs", ScheduledJobsManager.getJobStatuses());
        try {
            // [VŨ - R275] Doanh thu chi tiết theo ngày (daily_restaurant_analytics)
            List<DailyRestaurantAnalytics> daily = analyticsService.getDailyAnalytics(restaurantId, fromDate, toDate, channel, status);
            // [VŨ - R276] Xu hướng chủ đề & combo theo tháng (theme_combo_trend_analytics)
            List<ThemeComboTrendAnalytics> trends = analyticsService.getMonthlyTrends();
            // [VŨ - R274] Thống kê số lượng & tỷ lệ trạng thái đơn đặt bàn
            List<Map<String, Object>> statusByRest = analyticsService.getBookingStatusByRestaurant(restaurantId, fromDate, toDate, channel, status);
            // [VŨ - R283] So sánh tăng trưởng doanh thu & lượt đặt theo Năm/Tháng (tính % MoM)
            List<Map<String, Object>> periodGrowth = analyticsService.getPeriodGrowthComparison(restaurantId, channel, status);

            com.romanticdining.entity.Restaurant primaryRest = spaceService.getRestaurantById(restaurantId, null);
            req.setAttribute("primaryRestaurant", primaryRest);
            req.setAttribute("restaurants", List.of(primaryRest));
            // [VŨ - R275] Các chỉ số KPI tổng quan thời gian thực (doanh thu đặt, thực thu, TB/cặp, tỷ lệ hủy, điểm sao)
            req.setAttribute("kpis", analyticsService.getLiveExecutiveKpis(restaurantId));
            // Thong ke theo ky (hom nay, hom qua, tuan, thang, nam...) + don hom nay (coc / chua thanh toan)
            req.setAttribute("periodSummaries", analyticsService.getPeriodSummaries(restaurantId, fromDate, toDate, channel, status));
            req.setAttribute("todayDate", LocalDate.now());
            // Bang "don trong ky": mac dinh hom nay; co chon khoang ngay -> cac don co ngay hen trong khoang; ap dung Kenh / Trang thai
            LocalDate listFrom = fromDate != null ? fromDate : (toDate != null ? toDate : LocalDate.now());
            LocalDate listTo = toDate != null ? toDate : (fromDate != null ? fromDate : LocalDate.now());
            req.setAttribute("todayBookings", new com.romanticdining.service.BookingService()
                    .findAdminBookingsInRange(listFrom, listTo, channel, status));
            req.setAttribute("listFrom", listFrom);
            req.setAttribute("listTo", listTo);
            req.setAttribute("listIsToday", listFrom.equals(LocalDate.now()) && listTo.equals(LocalDate.now()));
            java.time.format.DateTimeFormatter dmy = java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy");
            req.setAttribute("listRangeLabel", listFrom.equals(listTo) ? listFrom.format(dmy) : listFrom.format(dmy) + " – " + listTo.format(dmy));
            req.setAttribute("dailyStats", daily);
            req.setAttribute("monthlyTrends", trends);
            req.setAttribute("statusByRestaurant", statusByRest);
            // [VŨ - R276] Hiệu quả mã giảm giá (coupons) & tổng tiền giảm giá đã áp dụng
            req.setAttribute("promoStats", analyticsService.getPromotionEffectiveness());
            // [VŨ - R277] Điểm hài lòng trung bình 5 tiêu chí (tổng thể, món ăn, phục vụ, trang trí, riêng tư)
            req.setAttribute("satisfactionByRestaurant", analyticsService.getSatisfactionByRestaurant(restaurantId));
            req.setAttribute("topThemes", analyticsService.getTopThemesLive(restaurantId, 10));
            req.setAttribute("topCombos", analyticsService.getTopCombosLive(restaurantId, 10));
            // [VŨ - R281] Xếp hạng Top 10 Combo & Món bán chạy nhất
            req.setAttribute("topCombosAndItems", analyticsService.getTopCombosAndItemsByRestaurant(restaurantId, 10));
            // [VŨ - R282] Xếp hạng Top 10 món lẻ gọi thêm (EXTRA_ITEM) phổ biến nhất
            req.setAttribute("topExtraItems", analyticsService.getTopExtraItems(restaurantId, 10));
            req.setAttribute("periodGrowth", periodGrowth);
            // [VŨ - R280] Danh sách tài khoản quản trị (ADMIN) nhận email báo cáo định kỳ
            req.setAttribute("adminRecipients", analyticsService.getAdminEmailRecipients());

            // 1. Daily Revenue Breakdown Chart JSON (R275)
            List<DailyRestaurantAnalytics> dailyChrono = new ArrayList<>(daily);
            Collections.reverse(dailyChrono);
            List<Map<String, Object>> dailyChart = new ArrayList<>();
            for (DailyRestaurantAnalytics d : dailyChrono) {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("label", (d.getStatDate() != null ? d.getStatDate().toString() : "") + " · " + d.getRestaurantName());
                m.put("gross", d.getTotalGrossRevenue());
                m.put("decor", d.getTotalDecorRevenue());
                m.put("cakeGift", d.getTotalCakeGiftRevenue());
                m.put("combo", d.getTotalComboRevenue());
                dailyChart.add(m);
            }

            // 2. Monthly Proposal & Anniversary Trend Chart JSON (R276)
            List<ThemeComboTrendAnalytics> trendChrono = new ArrayList<>(trends);
            Collections.reverse(trendChrono);
            List<Map<String, Object>> trendChart = new ArrayList<>();
            for (ThemeComboTrendAnalytics t : trendChrono) {
                Map<String, Object> m = new LinkedHashMap<>();
                m.put("month", t.getStatMonth());
                m.put("proposals", t.getTotalProposalsOrganized());
                m.put("anniversaries", t.getTotalAnniversariesOrganized());
                trendChart.add(m);
            }

            // 3. Period-over-Period Growth Chart JSON (aggregated by YYYY-MM across selected scope, R283)
            Map<String, BigDecimal> revByPeriod = new LinkedHashMap<>();
            Map<String, Integer> bookByPeriod = new LinkedHashMap<>();
            for (Map<String, Object> row : periodGrowth) {
                String p = String.valueOf(row.get("periodLabel"));
                BigDecimal rev = (BigDecimal) row.get("totalRevenue");
                int bk = ((Number) row.get("totalBookings")).intValue();
                revByPeriod.put(p, revByPeriod.getOrDefault(p, BigDecimal.ZERO).add(rev));
                bookByPeriod.put(p, bookByPeriod.getOrDefault(p, 0) + bk);
            }
            List<Map<String, Object>> growthChart = new ArrayList<>();
            for (String period : revByPeriod.keySet()) {
                Map<String, Object> gm = new LinkedHashMap<>();
                gm.put("period", period);
                gm.put("revenue", revByPeriod.get(period));
                gm.put("bookings", bookByPeriod.get(period));
                growthChart.add(gm);
            }

            req.setAttribute("dailyChartJson", gson.toJson(dailyChart));
            req.setAttribute("trendChartJson", gson.toJson(trendChart));
            req.setAttribute("statusChartJson", gson.toJson(statusByRest));
            req.setAttribute("growthChartJson", gson.toJson(growthChart));
            // Xu huong dat theo gio (thay bieu do cau hon / ky niem o Tong quan): gio nao nhieu don nhat
            req.setAttribute("hourChartJson", gson.toJson(analyticsService.getBookingsByHour(restaurantId, fromDate, toDate, channel, status)));
            req.setAttribute("hourChartRange", (fromDate == null && toDate == null) ? "90 ngày gần nhất" : filterLabel(fromDate, toDate, null, null).split(" · ")[0]);
        } catch (SQLException ex) {
            LOGGER.error("Error loading analytics dashboard", ex);
            FlashMessageUtil.setError(req, "Không thể tải dữ liệu thống kê kinh doanh.");
        }

        req.setAttribute("restaurantIdFilter", restaurantId);
        req.setAttribute("toDate", toDate != null ? toDate.toString() : null);
        req.setAttribute("fromDate", fromDate != null ? fromDate.toString() : null);
        req.setAttribute("channelFilter", channel);
        req.setAttribute("statusFilter", status);
        req.setAttribute("filterLabel", filterLabel(fromDate, toDate, channel, status));
        req.setAttribute("quickRanges", quickRanges(fromDate, toDate));
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "analytics");
        req.setAttribute("pageTitle", "Thống kê & báo cáo BI | L'Amour Ops");
        req.setAttribute("pageHeading", "Trung tâm thống kê kinh doanh, xu hướng & báo cáo tự động");
        req.setAttribute("pageSubtitle", "Đủ 10 nghiệp vụ BI (R274–R283): Tỷ lệ đơn, doanh thu, khuyến mãi, hài lòng, top 10 combo/extra, tăng trưởng kỳ, job ngầm, email & xuất PDF/Excel");
        req.getRequestDispatcher("/WEB-INF/views/admin/analytics.jsp").forward(req, resp);
    }

    private static final List<String> CHANNELS = List.of("ONLINE", "WALK_IN", "ADMIN");
    private static final List<String> STATUSES = List.of("COMPLETED", "ARRIVED", "CONFIRMED", "PENDING", "CANCELLED");

    private static String pickAllowed(String raw, List<String> allowed) {
        if (raw == null) return null;
        String v = raw.trim().toUpperCase();
        return allowed.contains(v) ? v : null;
    }

    /** Mo ta bo loc dang ap dung (hien tren trang + ban in). */
    private static String filterLabel(LocalDate from, LocalDate to, String channel, String status) {
        java.time.format.DateTimeFormatter f = java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy");
        StringBuilder sb = new StringBuilder();
        if (from != null || to != null) {
            LocalDate a = from != null ? from : to, b = to != null ? to : from;
            sb.append(a.equals(b) ? a.format(f) : a.format(f) + " – " + b.format(f));
        } else {
            sb.append("Toàn bộ thời gian");
        }
        sb.append(" · Kênh: ").append(channel == null ? "Tất cả" : switch (channel) {
            case "WALK_IN" -> "Khách vãng lai"; case "ADMIN" -> "Quản trị tạo"; default -> "Online";
        });
        sb.append(" · Trạng thái: ").append(status == null ? "Tất cả" : switch (status) {
            case "COMPLETED" -> "Hoàn tất"; case "ARRIVED" -> "Đang phục vụ"; case "CONFIRMED" -> "Đã xác nhận";
            case "PENDING" -> "Chờ xử lý"; default -> "Đã hủy";
        });
        return sb.toString();
    }

    /** Cac nut chon nhanh khoang ngay: Hom nay, Hom qua, 7 ngay qua, Thang nay, Quy nay, Nam nay. */
    private static List<Map<String, Object>> quickRanges(LocalDate curFrom, LocalDate curTo) {
        LocalDate today = LocalDate.now();
        LocalDate monthStart = today.withDayOfMonth(1);
        LocalDate quarterStart = today.withMonth(((today.getMonthValue() - 1) / 3) * 3 + 1).withDayOfMonth(1);
        // Gop "Chon nhanh" + cac tab ky cua Tong quan thanh 1 danh sach (1 dropdown tren thanh loc)
        LocalDate weekStart = today.minusDays(today.getDayOfWeek().getValue() - 1L);
        LocalDate yearStart = today.withDayOfYear(1);
        Object[][] defs = {
                {"Hôm nay", today, today},
                {"Hôm qua", today.minusDays(1), today.minusDays(1)},
                {"7 ngày qua", today.minusDays(6), today},
                {"Tuần này", weekStart, weekStart.plusDays(6)},
                {"Tuần trước", weekStart.minusDays(7), weekStart.minusDays(1)},
                {"Tháng này", monthStart, monthStart.plusMonths(1).minusDays(1)},
                {"Tháng trước", monthStart.minusMonths(1), monthStart.minusDays(1)},
                {"Quý này", quarterStart, quarterStart.plusMonths(3).minusDays(1)},
                {"Năm nay", yearStart, yearStart.plusYears(1).minusDays(1)},
                {"Năm trước", yearStart.minusYears(1), yearStart.minusDays(1)}
        };
        List<Map<String, Object>> list = new ArrayList<>();
        for (Object[] d : defs) {
            Map<String, Object> m = new LinkedHashMap<>();
            m.put("label", d[0]);
            m.put("from", d[1].toString());
            m.put("to", d[2].toString());
            m.put("active", d[1].equals(curFrom) && d[2].equals(curTo));
            list.add(m);
        }
        return list;
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = SessionKeys.getAdminUser(req);
        String action = req.getParameter("action");

        // [VŨ - R279] Chạy đồng bộ dữ liệu thống kê thực tế từ bookings -> daily_restaurant_analytics & theme_combo_trend_analytics
        if ("sync".equals(action)) {
            int synced = ScheduledJobsManager.runAnalyticsSyncJob(actor.getUserId());
            FlashMessageUtil.setSuccess(req, "Đã chạy Job tổng hợp dữ liệu thực tế (R279): " + synced + " bản ghi ngày đã được đồng bộ.");
        // [VŨ - R280] Lưu cấu hình máy chủ SMTP thật (Gmail STARTTLS/SSL) & gửi thử Email HTML báo cáo doanh thu
        } else if ("saveSmtpConfig".equals(action)) {
            try {
                String host = ValidationUtil.trimOrNull(req.getParameter("smtpHost"));
                int port = ValidationUtil.parseIntOrDefault(req.getParameter("smtpPort"), 587);
                String security = ValidationUtil.isBlank(req.getParameter("smtpSecurity")) ? "STARTTLS" : req.getParameter("smtpSecurity").trim();
                String username = req.getParameter("smtpUsername");
                String password = req.getParameter("smtpPassword");
                String fromEmail = ValidationUtil.isBlank(req.getParameter("smtpFromEmail")) ? username : req.getParameter("smtpFromEmail");
                String fromName = ValidationUtil.isBlank(req.getParameter("smtpFromName")) ? "L'Amour Dining Reports" : req.getParameter("smtpFromName");
                String overrideRecipient = req.getParameter("smtpOverrideRecipient");

                if (ValidationUtil.isBlank(host)) {
                    FlashMessageUtil.setError(req, "Vui lòng nhập SMTP Host (VD: smtp.gmail.com).");
                } else if (host.contains("@")) {
                    FlashMessageUtil.setError(req, "Ô SMTP Host phải là tên máy chủ (VD: smtp.gmail.com), KHÔNG nhập địa chỉ email cá nhân!");
                } else {
                    if (port <= 0 || port > 65535) {
                        port = "SSL".equalsIgnoreCase(security) ? 465 : 587;
                    }
                    AppConfig.saveRuntimeMailConfig(host, port, security, username, password, fromEmail, fromName, overrideRecipient);
                    if ("1".equals(req.getParameter("sendTestNow"))) {
                        String testEmail = ValidationUtil.trimOrNull(req.getParameter("testEmail"));
                        ScheduledReportEmailService.DispatchResult res =
                                new ScheduledReportEmailService().sendRevenueReport(actor.getUserId(), "SMTP_TEST", testEmail);
                        if (res.success()) {
                            FlashMessageUtil.setSuccess(req, "Đã lưu cấu hình SMTP & " + res.summaryNote());
                        } else {
                            FlashMessageUtil.setError(req, "Đã lưu cấu hình SMTP nhưng gửi thử thất bại: " + res.summaryNote());
                        }
                    } else {
                        FlashMessageUtil.setSuccess(req, "Đã lưu cấu hình SMTP thực tế (" + host + ":" + port + " · " + security + ")!");
                    }
                }
            } catch (Exception ex) {
                LOGGER.error("Failed saving/testing SMTP configuration", ex);
                FlashMessageUtil.setError(req, "Lỗi lưu cấu hình SMTP: " + ex.getMessage());
            }
        // [VŨ - R280] Kích hoạt gửi ngay Email báo cáo doanh thu định kỳ tới ADMIN / email nhận cố định
        } else if ("sendEmailReport".equals(action)) {
            ScheduledReportEmailService.DispatchResult res =
                    ScheduledJobsManager.runPeriodicEmailReportJob(actor.getUserId(), "MANUAL_ADMIN");
            if (res.success()) {
                FlashMessageUtil.setSuccess(req, "Job gửi Email báo cáo (R280): " + res.summaryNote());
            } else {
                FlashMessageUtil.setError(req, "Job gửi Email báo cáo (R280): " + res.summaryNote());
            }
        // [VŨ - R208, R279, R280] Chạy đồng thời cả 3 Job ngầm của hệ thống để kiểm thử nhanh
        } else if ("runAllJobs".equals(action)) {
            int synced = ScheduledJobsManager.runAnalyticsSyncJob(actor.getUserId());
            MenuComboService.ComboMaintenanceSummary comboRes = ScheduledJobsManager.runComboMaintenanceJob(actor.getUserId());
            ScheduledReportEmailService.DispatchResult emailRes =
                    ScheduledJobsManager.runPeriodicEmailReportJob(actor.getUserId(), "MANUAL_BATCH");
            FlashMessageUtil.setSuccess(req, "Đã chạy toàn bộ 3 Job ngầm! Đồng bộ " + synced + " ngày · Gỡ "
                    + comboRes.expiredPromosCleared() + " KM quá hạn · Email tới " + emailRes.recipientCount() + " ADMIN.");
        }
        resp.sendRedirect(req.getContextPath() + "/admin/analytics");
    }
}
