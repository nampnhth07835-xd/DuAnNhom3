package com.romanticdining.config;

import com.romanticdining.service.AnalyticsService;
import com.romanticdining.service.MenuComboService;
import com.romanticdining.service.ScheduledReportEmailService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * ==============================================================================
 * [VŨ - R208, R279, R280] Bộ lập lịch chạy Job ngầm tự động (ScheduledExecutorService)
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Cách hoạt động:
 *   - Được khởi chạy tự động khi Tomcat start tại AppContextListener.contextInitialized()
 *     và dừng sạch khi tắt server tại contextDestroyed().
 *   - Chạy 3 tiến trình nền (daemon thread) định kỳ:
 *     1. [VŨ - R279] Mỗi 6 giờ: tự động MERGE dữ liệu bookings -> daily_restaurant_analytics & theme_combo_trend_analytics.
 *     2. [VŨ - R208] Mỗi 1 giờ: tự động gỡ khuyến mãi Combo quá hạn & quét các Combo có món đang tạm ngưng.
 *     3. [VŨ - R280] Mỗi 24 giờ: tự động tổng hợp báo cáo HTML doanh thu & gửi Email SMTP cho Quản trị viên (ADMIN).
 * ==============================================================================
 */
public final class ScheduledJobsManager {

    private static final Logger LOGGER = LoggerFactory.getLogger(ScheduledJobsManager.class);
    private static final DateTimeFormatter TS_FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");
    private static final AtomicBoolean RUNNING = new AtomicBoolean(false);

    private static ScheduledExecutorService executor;
    private static ScheduledExecutorService emailExecutor;

    private static volatile String analyticsLastRun = "Chưa chạy";
    private static volatile String analyticsLastStatus = "Sẵn sàng (Chu kỳ: mỗi 6 giờ)";
    private static volatile String comboJobLastRun = "Chưa chạy";
    private static volatile String comboJobLastStatus = "Sẵn sàng (Chu kỳ: mỗi 1 giờ)";
    private static volatile String emailJobLastRun = "Chưa chạy";
    private static volatile String emailJobLastStatus = "Sẵn sàng (Chu kỳ: mỗi 24 giờ)";

    private ScheduledJobsManager() {}

    public static void start() {
        if (!RUNNING.compareAndSet(false, true)) return;
        executor = Executors.newScheduledThreadPool(3, r -> {
            Thread t = new Thread(r, "romantic-dining-ops-scheduler");
            t.setDaemon(true);
            return t;
        });
        // Tach rieng pool gui email (SMTP co the cho timeout 15s/nguoi) de khong lam nghen job huy don 30s / giai phong ban
        emailExecutor = Executors.newScheduledThreadPool(2, r -> {
            Thread t = new Thread(r, "romantic-dining-mail-scheduler");
            t.setDaemon(true);
            return t;
        });

        // 1. R279: Daily analytics & trends sync (initial delay 30s, then every 6 hours)
        executor.scheduleAtFixedRate(() -> runAnalyticsSyncJob(null), 30, 6 * 3600, TimeUnit.SECONDS);

        // 2. R208: Combo promo expiry & affected stock scan (initial delay 45s, then every 1 hour)
        executor.scheduleAtFixedRate(() -> runComboMaintenanceJob(null), 45, 3600, TimeUnit.SECONDS);

        // 3. R280: Periodic email revenue report to ADMIN (initial delay 90s, then every 24 hours) - chay tren emailExecutor
        emailExecutor.scheduleAtFixedRate(() -> runPeriodicEmailReportJob(null, "SCHEDULED_AUTO"), 90, 24 * 3600, TimeUnit.SECONDS);

        // 4. Tu huy don qua han chuyen khoan tien coc (10 phut) va tra ban ve trang thai trong (moi 30 giay)
        executor.scheduleAtFixedRate(ScheduledJobsManager::runExpireUnpaidBookingsJob, 20, 30, TimeUnit.SECONDS);
        // Tu dong giai phong ban & chuyen don dep khi khach het gio quy dinh (moi 60 giay)
        executor.scheduleAtFixedRate(ScheduledJobsManager::runAutoReleaseExpiredStaysJob, 30, 60, TimeUnit.SECONDS);
        // Don khach khong den (qua gio hen) tu huy, giu coc, tra ban: moi 5 phut
        executor.scheduleAtFixedRate(ScheduledJobsManager::runNoShowJob, 75, 300, TimeUnit.SECONDS);

        // 5. Email nhac lich truoc gio hen (tham so remind_before_minutes, 0 = tat): quet moi 10 phut - chay tren emailExecutor
        emailExecutor.scheduleAtFixedRate(ScheduledJobsManager::runBookingReminderJob, 60, 600, TimeUnit.SECONDS);

        LOGGER.info("ScheduledJobsManager started with isolated ops (3 threads) and mail (2 threads) pools.");
    }

    public static void runAutoReleaseExpiredStaysJob() {
        try {
            int n = new com.romanticdining.dao.BookingDAO().autoReleaseExpiredStays();
            if (n > 0) LOGGER.info("Da tu dong giai phong va chuyen don dep {} ban het gio quy dinh.", n);
        } catch (Exception ex) {
            LOGGER.warn("Auto-release expired stays job failed: {}", ex.getMessage());
        }
    }

    public static void runBookingReminderJob() {
        try {
            int n = com.romanticdining.service.CustomerEmailService.sendDueReminders();
            if (n > 0) LOGGER.info("Da gui email nhac lich cho {} don.", n);
        } catch (Exception ex) {
            LOGGER.warn("Booking reminder job failed: {}", ex.getMessage());
        }
    }

    public static void runExpireUnpaidBookingsJob() {
        try {
            int n = new com.romanticdining.service.BookingService().expireUnpaidBookings();
            if (n > 0) LOGGER.info("Da tu huy {} don qua han chuyen khoan tien coc.", n);
        } catch (Exception ex) {
            LOGGER.warn("Expire unpaid bookings job failed: {}", ex.getMessage());
        }
    }

    public static void runNoShowJob() {
        try {
            int n = new com.romanticdining.service.BookingService().markNoShowBookings();
            if (n > 0) LOGGER.info("Da tu huy {} don khach khong den (no-show).", n);
        } catch (Exception ex) {
            LOGGER.warn("No-show job failed: {}", ex.getMessage());
        }
    }

    public static void stop() {
        if (RUNNING.compareAndSet(true, false)) {
            if (executor != null) {
                executor.shutdownNow();
                executor = null;
            }
            if (emailExecutor != null) {
                emailExecutor.shutdownNow();
                emailExecutor = null;
            }
            LOGGER.info("ScheduledJobsManager shut down cleanly.");
        }
    }

    public static int runAnalyticsSyncJob(Integer actorStaffId) {
        try {
            int synced = new AnalyticsService().syncAnalytics(actorStaffId);
            analyticsLastRun = LocalDateTime.now().format(TS_FMT);
            analyticsLastStatus = "Thành công (" + synced + " bản ghi ngày đã đồng bộ)";
            return synced;
        } catch (Exception ex) {
            analyticsLastRun = LocalDateTime.now().format(TS_FMT);
            analyticsLastStatus = "Tạm lỗi kết nối DB: " + ex.getMessage();
            LOGGER.warn("Background R279 Analytics Sync skipped/failed: {}", ex.getMessage());
            return 0;
        }
    }

    public static MenuComboService.ComboMaintenanceSummary runComboMaintenanceJob(Integer actorStaffId) {
        try {
            MenuComboService.ComboMaintenanceSummary res = new MenuComboService().runComboMaintenanceJob(actorStaffId);
            comboJobLastRun = LocalDateTime.now().format(TS_FMT);
            comboJobLastStatus = "Thành công (Gỡ " + res.expiredPromosCleared()
                    + " KM quá hạn · " + res.affectedCombosCount() + " cảnh báo món hết)";
            return res;
        } catch (Exception ex) {
            comboJobLastRun = LocalDateTime.now().format(TS_FMT);
            comboJobLastStatus = "Tạm lỗi kết nối DB: " + ex.getMessage();
            LOGGER.warn("Background R208 Combo Maintenance skipped/failed: {}", ex.getMessage());
            return new MenuComboService.ComboMaintenanceSummary(0, 0);
        }
    }

    public static ScheduledReportEmailService.DispatchResult runPeriodicEmailReportJob(Integer actorStaffId, String source) {
        try {
            ScheduledReportEmailService.DispatchResult res =
                    new ScheduledReportEmailService().sendPeriodicRevenueReport(actorStaffId, source);
            emailJobLastRun = LocalDateTime.now().format(TS_FMT);
            emailJobLastStatus = res.summaryNote();
            return res;
        } catch (Exception ex) {
            emailJobLastRun = LocalDateTime.now().format(TS_FMT);
            emailJobLastStatus = "Tạm lỗi: " + ex.getMessage();
            LOGGER.warn("Background R280 Email Report skipped/failed: {}", ex.getMessage());
            return new ScheduledReportEmailService.DispatchResult(false, 0, "ERROR", "", ex.getMessage());
        }
    }

    public static List<Map<String, Object>> getJobStatuses() {
        List<Map<String, Object>> list = new ArrayList<>();

        Map<String, Object> j1 = new LinkedHashMap<>();
        j1.put("code", "R279");
        j1.put("name", "Tự động tổng hợp Doanh thu & Xu hướng hàng ngày");
        j1.put("schedule", "Mỗi 6 giờ");
        j1.put("active", RUNNING.get());
        j1.put("lastRun", analyticsLastRun);
        j1.put("lastStatus", analyticsLastStatus);
        list.add(j1);

        Map<String, Object> j2 = new LinkedHashMap<>();
        j2.put("code", "R208");
        j2.put("name", "Tự động rà soát ưu đãi Combo hết hạn & Cảnh báo món hết");
        j2.put("schedule", "Mỗi 1 giờ");
        j2.put("active", RUNNING.get());
        j2.put("lastRun", comboJobLastRun);
        j2.put("lastStatus", comboJobLastStatus);
        list.add(j2);

        Map<String, Object> j3 = new LinkedHashMap<>();
        j3.put("code", "R280");
        j3.put("name", "Tự động gửi Email Báo cáo Doanh thu định kỳ cho Quản lý");
        j3.put("schedule", "Mỗi 24 giờ");
        j3.put("active", RUNNING.get());
        j3.put("lastRun", emailJobLastRun);
        j3.put("lastStatus", emailJobLastStatus);
        list.add(j3);

        return list;
    }
}
