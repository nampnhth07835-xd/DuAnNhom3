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
 * Executive BI Analytics Dashboard, Automated Jobs Console & Report Export Controller (/admin/analytics, /admin/reports).
 *   - Covers ALL 10 Analytics & Reporting UCs: R274–R283.
 */
@WebServlet(name = "AdminAnalyticsServlet", urlPatterns = {"/admin/analytics", "/admin/reports"})
public class AdminAnalyticsServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminAnalyticsServlet.class);
    private final AnalyticsService analyticsService = new AnalyticsService();
    private final RestaurantSpaceService spaceService = new RestaurantSpaceService();
    private final Gson gson = new Gson();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        Integer restaurantId = ValidationUtil.parseIntOrNull(req.getParameter("restaurantId"));
        LocalDate fromDate = ValidationUtil.parseDateOrNull(req.getParameter("fromDate"));
        LocalDate toDate = ValidationUtil.parseDateOrNull(req.getParameter("toDate"));

        // R278: Report Download / Print Endpoint (/admin/reports?format=xlsx|csv|pdf|print)
        if ("/admin/reports".equals(req.getServletPath())) {
            String format = ValidationUtil.trimOrNull(req.getParameter("format"));
            String dateTag = LocalDate.now().toString();
            try {
                if ("csv".equalsIgnoreCase(format)) {
                    resp.setContentType("text/csv; charset=UTF-8");
                    resp.setHeader("Content-Disposition",
                            "attachment; filename=\"RomanticDining_Report_" + dateTag + ".csv\"");
                    analyticsService.exportCsvReport(restaurantId, fromDate, toDate, resp.getOutputStream());
                } else if ("pdf".equalsIgnoreCase(format)) {
                    resp.setContentType("application/pdf");
                    resp.setHeader("Content-Disposition",
                            "attachment; filename=\"RomanticDining_Analytics_" + dateTag + ".pdf\"");
                    analyticsService.exportPdfReport(restaurantId, fromDate, toDate, resp.getOutputStream());
                } else if ("print".equalsIgnoreCase(format)) {
                    req.setAttribute("kpis", analyticsService.getLiveExecutiveKpis());
                    req.setAttribute("dailyStats", analyticsService.getDailyAnalytics(restaurantId, fromDate, toDate));
                    req.setAttribute("statusByRestaurant", analyticsService.getBookingStatusByRestaurant(restaurantId, fromDate, toDate));
                    req.setAttribute("satisfactionByRestaurant", analyticsService.getSatisfactionByRestaurant(restaurantId));
                    req.setAttribute("topCombosAndItems", analyticsService.getTopCombosAndItemsByRestaurant(restaurantId, 10));
                    req.setAttribute("topExtraItems", analyticsService.getTopExtraItems(restaurantId, 10));
                    req.setAttribute("periodGrowth", analyticsService.getPeriodGrowthComparison(restaurantId));
                    req.setAttribute("printedDate", dateTag);
                    req.getRequestDispatcher("/WEB-INF/views/admin/analytics-print.jsp").forward(req, resp);
                } else {
                    resp.setContentType("application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
                    resp.setHeader("Content-Disposition",
                            "attachment; filename=\"RomanticDining_Report_" + dateTag + ".xlsx\"");
                    analyticsService.exportExcelReport(restaurantId, fromDate, toDate, resp.getOutputStream());
                }
            } catch (SQLException ex) {
                LOGGER.error("Error exporting analytics report", ex);
                resp.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Không thể xuất báo cáo lúc này.");
            }
            return;
        }

        FlashMessageUtil.consumeToRequest(req);
        try {
            List<DailyRestaurantAnalytics> daily = analyticsService.getDailyAnalytics(restaurantId, fromDate, toDate);
            List<ThemeComboTrendAnalytics> trends = analyticsService.getMonthlyTrends();
            List<Map<String, Object>> statusByRest = analyticsService.getBookingStatusByRestaurant(restaurantId, fromDate, toDate);
            List<Map<String, Object>> periodGrowth = analyticsService.getPeriodGrowthComparison(restaurantId);

            req.setAttribute("restaurants", spaceService.findAllAdminRestaurants(null));
            req.setAttribute("kpis", analyticsService.getLiveExecutiveKpis());
            req.setAttribute("dailyStats", daily);
            req.setAttribute("monthlyTrends", trends);
            req.setAttribute("statusByRestaurant", statusByRest);
            req.setAttribute("promoStats", analyticsService.getPromotionEffectiveness());
            req.setAttribute("satisfactionByRestaurant", analyticsService.getSatisfactionByRestaurant(restaurantId));
            req.setAttribute("topThemes", analyticsService.getTopThemesLive(10));
            req.setAttribute("topCombos", analyticsService.getTopCombosLive(10));
            req.setAttribute("topCombosAndItems", analyticsService.getTopCombosAndItemsByRestaurant(restaurantId, 10));
            req.setAttribute("topExtraItems", analyticsService.getTopExtraItems(restaurantId, 10));
            req.setAttribute("periodGrowth", periodGrowth);
            req.setAttribute("adminRecipients", analyticsService.getAdminEmailRecipients());
            req.setAttribute("emailDispatchHistory", ScheduledReportEmailService.getDispatchHistory());
            req.setAttribute("mailConfig", AppConfig.getMailConfigSnapshot());
            req.setAttribute("scheduledJobs", ScheduledJobsManager.getJobStatuses());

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
        } catch (SQLException ex) {
            LOGGER.error("Error loading analytics dashboard", ex);
            FlashMessageUtil.setError(req, "Không thể tải dữ liệu thống kê kinh doanh.");
        }

        req.setAttribute("restaurantIdFilter", restaurantId);
        req.setAttribute("fromDate", req.getParameter("fromDate"));
        req.setAttribute("toDate", req.getParameter("toDate"));
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "analytics");
        req.setAttribute("pageTitle", "Thống kê & Báo cáo BI | L'Amour Ops");
        req.setAttribute("pageHeading", "Trung tâm Thống kê Kinh doanh, Xu hướng & Báo cáo Tự động");
        req.setAttribute("pageSubtitle", "Đủ 10 nghiệp vụ BI (R274–R283): Tỷ lệ đơn, Doanh thu, Khuyến mãi, Hài lòng, Top 10 Combo/Extra, Tăng trưởng kỳ, Job ngầm, Email & Xuất PDF/Excel");
        req.getRequestDispatcher("/WEB-INF/views/admin/analytics.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");

        if ("sync".equals(action)) {
            int synced = ScheduledJobsManager.runAnalyticsSyncJob(actor.getUserId());
            FlashMessageUtil.setSuccess(req, "Đã chạy Job tổng hợp dữ liệu thực tế (R279): " + synced + " bản ghi ngày đã được đồng bộ.");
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
                } else {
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
        } else if ("sendEmailReport".equals(action)) {
            ScheduledReportEmailService.DispatchResult res =
                    ScheduledJobsManager.runPeriodicEmailReportJob(actor.getUserId(), "MANUAL_ADMIN");
            if (res.success()) {
                FlashMessageUtil.setSuccess(req, "Job gửi Email báo cáo (R280): " + res.summaryNote());
            } else {
                FlashMessageUtil.setError(req, "Job gửi Email báo cáo (R280): " + res.summaryNote());
            }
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
