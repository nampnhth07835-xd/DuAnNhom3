package com.romanticdining.service;

import com.romanticdining.dao.AnalyticsDAO;
import com.romanticdining.entity.DailyRestaurantAnalytics;
import com.romanticdining.entity.ThemeComboTrendAnalytics;
import com.romanticdining.util.SimplePdfExporter;
import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVPrinter;
import org.apache.poi.ss.usermodel.Cell;
import org.apache.poi.ss.usermodel.CellStyle;
import org.apache.poi.ss.usermodel.DataFormat;
import org.apache.poi.ss.usermodel.FillPatternType;
import org.apache.poi.ss.usermodel.Font;
import org.apache.poi.ss.usermodel.IndexedColors;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.ss.usermodel.Workbook;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;

import java.io.IOException;
import java.io.OutputStream;
import java.io.OutputStreamWriter;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.text.NumberFormat;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * ==============================================================================
 * [VŨ - TẦNG SERVICE THỐNG KÊ & XUẤT BÁO CÁO BI] Phục vụ 10 chức năng (R274–R283)
 * Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3)
 * Vai trò:
 *   - Cung cấp dữ liệu cho Dashboard BI (/admin/analytics): R274, R275, R276, R277, R281, R282, R283.
 *   - [VŨ - R278] Xuất báo cáo đa định dạng: Excel 5-Sheet (Apache POI), PDF nhị phân (SimplePdfExporter), CSV UTF-8 BOM.
 *   - [VŨ - R279] Gọi đồng bộ dữ liệu thực tế từ bảng bookings vào bảng thống kê (syncAnalytics).
 * ==============================================================================
 */
public class AnalyticsService {

    private final AnalyticsDAO dao = new AnalyticsDAO();

    // [VŨ - R275] Lấy dữ liệu doanh thu chi tiết từng ngày (bảng daily_restaurant_analytics)
    public List<DailyRestaurantAnalytics> getDailyAnalytics(Integer restaurantId, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        return dao.findDailyAnalytics(restaurantId, fromDate, toDate);
    }

    /** Doanh thu theo ngay co loc Kenh dat (ONLINE/WALK_IN/ADMIN) va Trang thai don; null = tat ca. */
    public List<DailyRestaurantAnalytics> getDailyAnalytics(Integer restaurantId, LocalDate fromDate, LocalDate toDate,
                                                            String channel, String status) throws SQLException {
        return dao.findDailyAnalytics(restaurantId, fromDate, toDate, channel, status);
    }

    // [VŨ - R274] Thống kê số lượng và tỷ lệ hoàn tất/hủy đơn đặt bàn theo trạng thái
    public List<Map<String, Object>> getBookingStatusByRestaurant(Integer restaurantId, LocalDate fromDate, LocalDate toDate)
            throws SQLException {
        return dao.findBookingStatusByRestaurant(restaurantId, fromDate, toDate);
    }

    public List<Map<String, Object>> getBookingStatusByRestaurant(Integer restaurantId, LocalDate fromDate, LocalDate toDate,
                                                                  String channel, String status) throws SQLException {
        return dao.findBookingStatusByRestaurant(restaurantId, fromDate, toDate, channel, status);
    }

    // [VŨ - R276] Đánh giá hiệu quả chương trình khuyến mãi & mã giảm giá (coupons + booking_bill_summaries)
    public Map<String, Object> getPromotionEffectiveness() throws SQLException {
        return dao.findPromotionEffectiveness();
    }

    // [VŨ - R277] Đánh giá mức độ hài lòng khách hàng theo 5 tiêu chí (Chung, Món ăn, Phục vụ, Trang trí, Riêng tư)
    public List<Map<String, Object>> getSatisfactionByRestaurant(Integer restaurantId) throws SQLException {
        return dao.findSatisfactionByRestaurant(restaurantId);
    }

    // [VŨ - R276] Lấy báo cáo xu hướng theo tháng (Top Chủ đề, Top Combo, số buổi Cầu hôn/Kỷ niệm)
    public List<ThemeComboTrendAnalytics> getMonthlyTrends() throws SQLException {
        return dao.findMonthlyTrends();
    }

    // [VŨ - R276] Bảng xếp hạng Top Chủ đề trang trí được chọn nhiều nhất từ dữ liệu thực tế
    public List<Map<String, Object>> getTopThemesLive(int limit) throws SQLException {
        return dao.findTopThemesLive(limit);
    }

    public List<Map<String, Object>> getTopThemesLive(Integer restaurantId, int limit) throws SQLException {
        return dao.findTopThemesLive(restaurantId, limit);
    }

    // [VŨ - R276] Bảng xếp hạng Top Combo bán chạy nhất từ dữ liệu thực tế
    public List<Map<String, Object>> getTopCombosLive(int limit) throws SQLException {
        return dao.findTopCombosLive(limit);
    }

    public List<Map<String, Object>> getTopCombosLive(Integer restaurantId, int limit) throws SQLException {
        return dao.findTopCombosLive(restaurantId, limit);
    }

    // [VŨ - R281] Xếp hạng Top 10 Combo & Món ăn bán chạy nhất (số lượt đặt & tổng doanh thu)
    public List<Map<String, Object>> getTopCombosAndItemsByRestaurant(Integer restaurantId, int limit) throws SQLException {
        return dao.findTopCombosAndItemsByRestaurant(restaurantId, limit);
    }

    // [VŨ - R282] Xếp hạng Top 10 Món lẻ gọi thêm (EXTRA_ITEM) phổ biến nhất
    public List<Map<String, Object>> getTopExtraItems(Integer restaurantId, int limit) throws SQLException {
        return dao.findTopExtraItems(restaurantId, limit);
    }

    // [VŨ - R283] So sánh tăng trưởng doanh thu & lượt đặt giữa các kỳ (Tháng/Năm) và tính % tăng trưởng MoM
    public List<Map<String, Object>> getPeriodGrowthComparison(Integer restaurantId) throws SQLException {
        return dao.findPeriodGrowthComparison(restaurantId);
    }

    public List<Map<String, Object>> getPeriodGrowthComparison(Integer restaurantId, String channel, String status)
            throws SQLException {
        return dao.findPeriodGrowthComparison(restaurantId, channel, status);
    }

    /**
     * Bang so lieu theo ky: Hom nay, Hom qua, Tuan nay, Tuan truoc, Thang nay, Thang truoc, Nam nay, Nam truoc
     * (+ khoang ngay tu chon neu co). Moi dong: so don, doanh thu, thuc thu, tien coc, chua thanh toan, hoan tien.
     */
    public List<Map<String, Object>> getPeriodSummaries(Integer restaurantId, LocalDate customFrom, LocalDate customTo)
            throws SQLException {
        return getPeriodSummaries(restaurantId, customFrom, customTo, null, null);
    }

    public List<Map<String, Object>> getPeriodSummaries(Integer restaurantId, LocalDate customFrom, LocalDate customTo,
                                                        String channel, String status) throws SQLException {
        LocalDate today = LocalDate.now();
        LocalDate weekStart = today.with(java.time.DayOfWeek.MONDAY);
        LocalDate monthStart = today.withDayOfMonth(1);
        LocalDate yearStart = today.withDayOfYear(1);
        java.time.format.DateTimeFormatter f = java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy");
        Object[][] periods = {
                {"today", "Hôm nay", today, today.plusDays(1)},
                {"yesterday", "Hôm qua", today.minusDays(1), today},
                {"thisWeek", "Tuần này", weekStart, weekStart.plusWeeks(1)},
                {"lastWeek", "Tuần trước", weekStart.minusWeeks(1), weekStart},
                {"thisMonth", "Tháng này", monthStart, monthStart.plusMonths(1)},
                {"lastMonth", "Tháng trước", monthStart.minusMonths(1), monthStart},
                {"thisYear", "Năm nay", yearStart, yearStart.plusYears(1)},
                {"lastYear", "Năm trước", yearStart.minusYears(1), yearStart}
        };
        List<Map<String, Object>> list = new java.util.ArrayList<>();
        for (Object[] p : periods) {
            LocalDate from = (LocalDate) p[2];
            LocalDate to = (LocalDate) p[3];
            Map<String, Object> row = new java.util.LinkedHashMap<>(dao.findPeriodSummary(restaurantId, from, to, channel, status));
            row.put("key", p[0]);
            row.put("label", p[1]);
            row.put("range", from.plusDays(1).equals(to) ? from.format(f) : from.format(f) + " – " + to.minusDays(1).format(f));
            list.add(row);
        }
        if (customFrom != null || customTo != null) {
            LocalDate from = customFrom != null ? customFrom : customTo;
            LocalDate to = customTo != null ? customTo : customFrom;
            if (to.isBefore(from)) { LocalDate tmp = from; from = to; to = tmp; }
            Map<String, Object> row = new java.util.LinkedHashMap<>(dao.findPeriodSummary(restaurantId, from, to.plusDays(1), channel, status));
            row.put("key", "custom");
            row.put("label", "Khoảng đã chọn");
            row.put("range", from.format(f) + " – " + to.format(f));
            list.add(row);
        }
        return list;
    }

    /** Doanh thu & luot khach theo Gio / Ngay / Thu cho Bieu do Tong quan; neu chon 1 ngay -> Theo ngay & Theo thu tu lay 7 ngay ket thuc tai ngay do. */
    public Map<String, Object> getBusinessPictureCharts(Integer restaurantId, LocalDate from, LocalDate to,
                                                        String channel, String status) throws SQLException {
        LocalDate today = LocalDate.now();
        boolean allTime = (from == null && to == null);
        LocalDate hf = allTime ? today.minusDays(89) : (from != null ? from : to);
        LocalDate ht = allTime ? today : (to != null ? to : from);
        if (ht.isBefore(hf)) { LocalDate tmp = hf; hf = ht; ht = tmp; }
        boolean singleDay = !allTime && hf.equals(ht);
        LocalDate rf = allTime ? LocalDate.of(2020, 1, 1) : (singleDay ? ht.minusDays(6) : hf);
        LocalDate rt = ht;
        Map<String, List<Map<String, Object>>> series = dao.findBusinessPictureSeries(
                restaurantId, hf, ht, rf, rt, channel, status);
        Map<String, Object> out = new java.util.LinkedHashMap<>();
        out.putAll(series);
        java.time.format.DateTimeFormatter dmy = java.time.format.DateTimeFormatter.ofPattern("dd/MM");
        out.put("hourRangeLabel", allTime ? "90 ngày gần nhất" : (singleDay ? (hf.equals(today) ? "Hôm nay" : hf.format(dmy)) : hf.format(dmy) + " – " + ht.format(dmy)));
        out.put("dayRangeLabel", allTime ? "Toàn bộ thời gian" : (singleDay ? "7 ngày qua" : hf.format(dmy) + " – " + ht.format(dmy)));
        return out;
    }

    public Map<String, Object> getPeriodSummary(Integer restaurantId, LocalDate from, LocalDate toExclusive,
                                                String channel, String status) throws SQLException {
        return dao.findPeriodSummary(restaurantId, from, toExclusive, channel, status);
    }

    public Map<String, Object> getLiveFloorOccupancy(Integer restaurantId) throws SQLException {
        return dao.findLiveFloorOccupancy(restaurantId);
    }

    /** Xu huong dat theo gio (gio den) trong khoang ngay; khong chon khoang -> 90 ngay gan nhat. */
    public List<Map<String, Object>> getBookingsByHour(Integer restaurantId, LocalDate from, LocalDate to,
                                                       String channel, String status) throws SQLException {
        LocalDate today = LocalDate.now();
        LocalDate f = from != null ? from : (to != null ? to : today.minusDays(89));
        LocalDate t = to != null ? to : (from != null ? from : today);
        if (t.isBefore(f)) { LocalDate tmp = f; f = t; t = tmp; }
        return dao.findBookingsByHour(restaurantId, f, t, channel, status);
    }

    // [VŨ - R280] Lấy danh sách email tài khoản ADMIN đang ACTIVE để gửi báo cáo doanh thu định kỳ
    public List<Map<String, Object>> getAdminEmailRecipients() throws SQLException {
        return dao.findAdminEmailRecipients();
    }

    // [VŨ - R275] Truy vấn các chỉ số KPI tổng quan trực tiếp (Doanh thu đặt, Thực thu, Chi tiêu TB/cặp, Tỷ lệ hủy, Điểm hài lòng)
    public Map<String, Object> getLiveExecutiveKpis() throws SQLException {
        return dao.findLiveExecutiveKpis();
    }

    public Map<String, Object> getLiveExecutiveKpis(Integer restaurantId) throws SQLException {
        Map<String, Object> kpis = dao.findLiveExecutiveKpis(restaurantId);
        // Doanh thu & thuc thu chinh xac: tru tien da hoan, cong phi huy giu lai, khong dem don da gop
        try {
            Map<String, Object> all = dao.findPeriodSummary(restaurantId, LocalDate.of(2000, 1, 1), LocalDate.of(2100, 1, 1));
            if (!all.isEmpty()) {
                int total = (Integer) all.get("bookings");
                int cancelled = (Integer) all.get("cancelled");
                kpis.put("totalBookings", total);
                kpis.put("cancelledBookings", cancelled);
                kpis.put("cancellationRate", total > 0 ? Math.round((cancelled * 1000.0) / total) / 10.0 : 0.0);
                kpis.put("grossBookedRevenue", all.get("revenue"));
                kpis.put("collectedRevenue", all.get("netCollected"));
                kpis.put("refundedTotal", all.get("refunded"));
                kpis.put("unpaidTotal", all.get("unpaid"));
                kpis.put("paidTxCount", all.get("txCount"));
            }
        } catch (SQLException ex) {
            // cot merged_into_booking_id chua co -> giu so lieu cu
        }
        return kpis;
    }

    // [VŨ - R279] Đồng bộ/tổng hợp dữ liệu thực tế từ bảng bookings & booking_bill_summaries sang 2 bảng thống kê
    public int syncAnalytics(Integer actorStaffId) throws SQLException {
        return dao.syncAnalyticsFromLiveBookings(actorStaffId);
    }

    /**
     * [VŨ - R278] Xuất báo cáo thống kê kinh doanh 5 Sheet Excel (.xlsx) bằng Apache POI:
     *   Sheet 1: Doanh thu ngày | Sheet 2: Trạng thái đơn & Hài lòng | Sheet 3: Xu hướng tháng |
     *   Sheet 4: Top 10 Combo & Món gọi thêm | Sheet 5: So sánh tăng trưởng theo kỳ (MoM).
     */
    public void exportExcelReport(Integer restaurantId, LocalDate fromDate, LocalDate toDate, OutputStream out)
            throws SQLException, IOException {
        exportExcelReport(restaurantId, fromDate, toDate, null, null, out);
    }

    public void exportExcelReport(Integer restaurantId, LocalDate fromDate, LocalDate toDate, String channel, String status,
                   OutputStream out) throws SQLException, IOException {
        List<DailyRestaurantAnalytics> daily = dao.findDailyAnalytics(restaurantId, fromDate, toDate, channel, status);
        List<ThemeComboTrendAnalytics> trends = dao.findMonthlyTrends();
        List<Map<String, Object>> statusRows = dao.findBookingStatusByRestaurant(restaurantId, fromDate, toDate, channel, status);
        List<Map<String, Object>> satisfaction = dao.findSatisfactionByRestaurant(restaurantId);
        List<Map<String, Object>> topCombosItems = dao.findTopCombosAndItemsByRestaurant(restaurantId, 10);
        List<Map<String, Object>> topExtras = dao.findTopExtraItems(restaurantId, 10);
        List<Map<String, Object>> periodGrowth = dao.findPeriodGrowthComparison(restaurantId, channel, status);

        try (Workbook wb = new XSSFWorkbook()) {
            CellStyle headerStyle = wb.createCellStyle();
            Font headerFont = wb.createFont();
            headerFont.setBold(true);
            headerFont.setColor(IndexedColors.WHITE.getIndex());
            headerStyle.setFont(headerFont);
            headerStyle.setFillForegroundColor(IndexedColors.DARK_RED.getIndex());
            headerStyle.setFillPattern(FillPatternType.SOLID_FOREGROUND);

            CellStyle moneyStyle = wb.createCellStyle();
            DataFormat df = wb.createDataFormat();
            moneyStyle.setDataFormat(df.getFormat("#,##0"));

            // Sheet 1: Daily Restaurant Revenue & Cancellation
            Sheet s1 = wb.createSheet("1_Doanh_Thu_Ngay");
            String[] h1 = {
                    "Ngày", "Nhà hàng", "Tổng đơn", "Hoàn tất", "Đã hủy", "Tỷ lệ hủy (%)",
                    "Phòng riêng", "DT Trang trí", "DT Bánh & Quà", "DT Combo/Menu", "Tổng Doanh thu", "Chi tiêu TB/Cặp"
            };
            writeHeaderRow(s1, h1, headerStyle);
            int rowIdx = 1;
            for (DailyRestaurantAnalytics d : daily) {
                Row r = s1.createRow(rowIdx++);
                r.createCell(0).setCellValue(d.getStatDate() != null ? d.getStatDate().toString() : "");
                r.createCell(1).setCellValue(d.getRestaurantName() != null ? d.getRestaurantName() : "");
                r.createCell(2).setCellValue(d.getTotalBookings());
                r.createCell(3).setCellValue(d.getCompletedBookings());
                r.createCell(4).setCellValue(d.getCancelledBookings());
                r.createCell(5).setCellValue(d.getCancellationRatePercent());
                r.createCell(6).setCellValue(d.getPrivateRoomBookings());
                setMoneyCell(r, 7, d.getTotalDecorRevenue().doubleValue(), moneyStyle);
                setMoneyCell(r, 8, d.getTotalCakeGiftRevenue().doubleValue(), moneyStyle);
                setMoneyCell(r, 9, d.getTotalComboRevenue().doubleValue(), moneyStyle);
                setMoneyCell(r, 10, d.getTotalGrossRevenue().doubleValue(), moneyStyle);
                setMoneyCell(r, 11, d.getAvgSpendingPerCouple().doubleValue(), moneyStyle);
            }
            finishSheet(s1, h1.length);

            // Sheet 2: Booking Status Ratios & Satisfaction (R274 + R277)
            Sheet s2 = wb.createSheet("2_Trang_Thai_Hai_Long");
            String[] h2 = {"Nhà hàng", "Tổng đơn", "PENDING", "CONFIRMED", "ARRIVED", "COMPLETED", "CANCELLED", "Tỷ lệ HT (%)", "Tỷ lệ hủy (%)"};
            writeHeaderRow(s2, h2, headerStyle);
            rowIdx = 1;
            for (Map<String, Object> row : statusRows) {
                Row r = s2.createRow(rowIdx++);
                r.createCell(0).setCellValue(String.valueOf(row.get("restaurantName")));
                r.createCell(1).setCellValue(((Number) row.get("totalBookings")).intValue());
                r.createCell(2).setCellValue(((Number) row.get("pendingCount")).intValue());
                r.createCell(3).setCellValue(((Number) row.get("confirmedCount")).intValue());
                r.createCell(4).setCellValue(((Number) row.get("arrivedCount")).intValue());
                r.createCell(5).setCellValue(((Number) row.get("completedCount")).intValue());
                r.createCell(6).setCellValue(((Number) row.get("cancelledCount")).intValue());
                r.createCell(7).setCellValue(((Number) row.get("completionRate")).doubleValue());
                r.createCell(8).setCellValue(((Number) row.get("cancellationRate")).doubleValue());
            }
            rowIdx += 2;
            String[] hSat = {"Nhà hàng", "Số đánh giá", "Điểm chung", "Món ăn", "Phục vụ", "Trang trí", "Riêng tư"};
            Row rSatH = s2.createRow(rowIdx++);
            for (int i = 0; i < hSat.length; i++) {
                Cell c = rSatH.createCell(i);
                c.setCellValue(hSat[i]);
                c.setCellStyle(headerStyle);
            }
            for (Map<String, Object> row : satisfaction) {
                Row r = s2.createRow(rowIdx++);
                r.createCell(0).setCellValue(String.valueOf(row.get("restaurantName")));
                r.createCell(1).setCellValue(((Number) row.get("reviewCount")).intValue());
                r.createCell(2).setCellValue(((Number) row.get("avgOverall")).doubleValue());
                r.createCell(3).setCellValue(((Number) row.get("avgFood")).doubleValue());
                r.createCell(4).setCellValue(((Number) row.get("avgService")).doubleValue());
                r.createCell(5).setCellValue(((Number) row.get("avgDecor")).doubleValue());
                r.createCell(6).setCellValue(((Number) row.get("avgPrivacy")).doubleValue());
            }
            finishSheet(s2, h2.length);

            // Sheet 3: Monthly Trends (R276)
            Sheet s3 = wb.createSheet("3_Xu_Huong_Thang");
            String[] h3 = {"Tháng (YYYY-MM)", "Chủ đề Hot nhất", "Combo Hot nhất", "Số buổi Cầu hôn", "Số buổi Kỷ niệm"};
            writeHeaderRow(s3, h3, headerStyle);
            rowIdx = 1;
            for (ThemeComboTrendAnalytics t : trends) {
                Row r = s3.createRow(rowIdx++);
                r.createCell(0).setCellValue(t.getStatMonth() != null ? t.getStatMonth() : "");
                r.createCell(1).setCellValue(t.getTopThemeName() != null ? t.getTopThemeName() : "-");
                r.createCell(2).setCellValue(t.getTopComboName() != null ? t.getTopComboName() : "-");
                r.createCell(3).setCellValue(t.getTotalProposalsOrganized());
                r.createCell(4).setCellValue(t.getTotalAnniversariesOrganized());
            }
            finishSheet(s3, h3.length);

            // Sheet 4: Top 10 Combos/Items & Top 10 Extra Items (R281 + R282)
            Sheet s4 = wb.createSheet("4_Top_Combo_Extra");
            String[] h4 = {"Nhà hàng", "Combo", "Món ăn", "Số lượt đặt", "Tổng doanh thu (VND)"};
            writeHeaderRow(s4, h4, headerStyle);
            rowIdx = 1;
            for (Map<String, Object> row : topCombosItems) {
                Row r = s4.createRow(rowIdx++);
                r.createCell(0).setCellValue(String.valueOf(row.get("restaurantName")));
                r.createCell(1).setCellValue(String.valueOf(row.get("comboName")));
                r.createCell(2).setCellValue(String.valueOf(row.get("itemName")));
                r.createCell(3).setCellValue(((Number) row.get("orderCount")).intValue());
                setMoneyCell(r, 4, ((BigDecimal) row.get("totalRevenue")).doubleValue(), moneyStyle);
            }
            rowIdx += 2;
            String[] hEx = {"Món gọi thêm", "Nhóm món", "Nhà hàng", "Tổng SL gọi thêm", "Doanh thu gọi thêm (VND)"};
            Row rExH = s4.createRow(rowIdx++);
            for (int i = 0; i < hEx.length; i++) {
                Cell c = rExH.createCell(i);
                c.setCellValue(hEx[i]);
                c.setCellStyle(headerStyle);
            }
            for (Map<String, Object> row : topExtras) {
                Row r = s4.createRow(rowIdx++);
                r.createCell(0).setCellValue(String.valueOf(row.get("itemName")));
                r.createCell(1).setCellValue(String.valueOf(row.get("category")));
                r.createCell(2).setCellValue(String.valueOf(row.get("restaurantName")));
                r.createCell(3).setCellValue(((Number) row.get("extraQuantity")).intValue());
                setMoneyCell(r, 4, ((BigDecimal) row.get("extraRevenue")).doubleValue(), moneyStyle);
            }
            finishSheet(s4, h4.length);

            // Sheet 5: Period-over-Period Growth (R283)
            Sheet s5 = wb.createSheet("5_Tang_Truong_Ky");
            String[] h5 = {"Nhà hàng", "Kỳ (YYYY-MM)", "Tổng lượt đặt", "Hoàn tất", "Đã hủy", "Tổng doanh thu (VND)", "TB hóa đơn (VND)", "Tăng trưởng DT MoM (%)"};
            writeHeaderRow(s5, h5, headerStyle);
            rowIdx = 1;
            for (Map<String, Object> row : periodGrowth) {
                Row r = s5.createRow(rowIdx++);
                r.createCell(0).setCellValue(String.valueOf(row.get("restaurantName")));
                r.createCell(1).setCellValue(String.valueOf(row.get("periodLabel")));
                r.createCell(2).setCellValue(((Number) row.get("totalBookings")).intValue());
                r.createCell(3).setCellValue(((Number) row.get("completedBookings")).intValue());
                r.createCell(4).setCellValue(((Number) row.get("cancelledBookings")).intValue());
                setMoneyCell(r, 5, ((BigDecimal) row.get("totalRevenue")).doubleValue(), moneyStyle);
                setMoneyCell(r, 6, ((BigDecimal) row.get("avgBill")).doubleValue(), moneyStyle);
                Double g = (Double) row.get("revenueGrowthPct");
                r.createCell(7).setCellValue(g != null ? (g + "%") : "Kỳ gốc");
            }
            finishSheet(s5, h5.length);

            wb.write(out);
        }
    }

    /**
     * [VŨ - R278] Xuất báo cáo thống kê kinh doanh ra file PDF nhị phân nhiều trang (.pdf) qua SimplePdfExporter.
     */
    public void exportPdfReport(Integer restaurantId, LocalDate fromDate, LocalDate toDate, OutputStream out)
            throws SQLException, IOException {
        exportPdfReport(restaurantId, fromDate, toDate, null, null, out);
    }

    public void exportPdfReport(Integer restaurantId, LocalDate fromDate, LocalDate toDate, String channel, String status,
                   OutputStream out) throws SQLException, IOException {
        Map<String, Object> kpis = dao.findLiveExecutiveKpis(restaurantId);
        List<DailyRestaurantAnalytics> daily = dao.findDailyAnalytics(restaurantId, fromDate, toDate, channel, status);
        List<Map<String, Object>> statusRows = dao.findBookingStatusByRestaurant(restaurantId, fromDate, toDate, channel, status);
        List<Map<String, Object>> satisfaction = dao.findSatisfactionByRestaurant(restaurantId);
        List<Map<String, Object>> topExtras = dao.findTopExtraItems(restaurantId, 10);
        List<Map<String, Object>> growth = dao.findPeriodGrowthComparison(restaurantId, channel, status);
        NumberFormat nf = NumberFormat.getIntegerInstance(Locale.US);

        BigDecimal gross = (BigDecimal) kpis.getOrDefault("grossBookedRevenue", BigDecimal.ZERO);
        BigDecimal collected = (BigDecimal) kpis.getOrDefault("collectedRevenue", BigDecimal.ZERO);
        BigDecimal avgSpend = (BigDecimal) kpis.getOrDefault("avgSpendingPerCouple", BigDecimal.ZERO);

        List<String> summary = List.of(
                "Tổng doanh thu đặt bàn: " + nf.format(gross) + " đ | Đã thực thu: " + nf.format(collected) + " đ | TB/cặp: " + nf.format(avgSpend) + " đ",
                "Tổng đơn: " + kpis.getOrDefault("totalBookings", 0)
                        + " | Hoàn tất: " + kpis.getOrDefault("completedBookings", 0)
                        + " | Tỷ lệ hủy: " + kpis.getOrDefault("cancellationRate", 0) + "%"
                        + " | Hài lòng TB: " + kpis.getOrDefault("avgRating", 0) + "/5 (" + kpis.getOrDefault("totalReviews", 0) + " đánh giá)"
        );

        List<List<String>> dailyRows = new ArrayList<>();
        for (DailyRestaurantAnalytics d : daily) {
            dailyRows.add(List.of(
                    d.getStatDate() != null ? d.getStatDate().toString() : "",
                    d.getRestaurantName() != null ? d.getRestaurantName() : "",
                    d.getTotalBookings() + "/" + d.getCompletedBookings() + "/" + d.getCancelledBookings(),
                    d.getCancellationRatePercent() + "%",
                    nf.format(d.getTotalDecorRevenue()),
                    nf.format(d.getTotalComboRevenue()),
                    nf.format(d.getTotalGrossRevenue()) + " đ",
                    nf.format(d.getAvgSpendingPerCouple()) + " đ"
            ));
        }

        List<List<String>> stRows = new ArrayList<>();
        for (Map<String, Object> r : statusRows) {
            stRows.add(List.of(
                    String.valueOf(r.get("restaurantName")),
                    String.valueOf(r.get("totalBookings")),
                    String.valueOf(r.get("pendingCount")),
                    String.valueOf(r.get("confirmedCount")),
                    String.valueOf(r.get("completedCount")),
                    String.valueOf(r.get("cancelledCount")),
                    r.get("completionRate") + "%",
                    r.get("cancellationRate") + "%"
            ));
        }

        List<List<String>> satRows = new ArrayList<>();
        for (Map<String, Object> r : satisfaction) {
            satRows.add(List.of(
                    String.valueOf(r.get("restaurantName")),
                    String.valueOf(r.get("reviewCount")),
                    r.get("avgOverall") + "/5",
                    r.get("avgFood") + "/5",
                    r.get("avgService") + "/5",
                    r.get("avgDecor") + "/5",
                    r.get("avgPrivacy") + "/5"
            ));
        }

        List<List<String>> exRows = new ArrayList<>();
        for (Map<String, Object> r : topExtras) {
            exRows.add(List.of(
                    String.valueOf(r.get("itemName")),
                    String.valueOf(r.get("category")),
                    String.valueOf(r.get("restaurantName")),
                    String.valueOf(r.get("extraQuantity")),
                    nf.format(r.get("extraRevenue")) + " đ"
            ));
        }

        List<List<String>> grRows = new ArrayList<>();
        for (Map<String, Object> r : growth) {
            Double g = (Double) r.get("revenueGrowthPct");
            grRows.add(List.of(
                    String.valueOf(r.get("restaurantName")),
                    String.valueOf(r.get("periodLabel")),
                    String.valueOf(r.get("totalBookings")),
                    nf.format(r.get("totalRevenue")) + " đ",
                    nf.format(r.get("avgBill")) + " đ",
                    g != null ? ((g >= 0 ? "+" : "") + g + "%") : "Kỳ gốc"
            ));
        }

        List<SimplePdfExporter.Section> sections = List.of(
                new SimplePdfExporter.Section(
                        "1. DOANH THU CHI TIẾT THEO NGÀY & NHÀ HÀNG",
                        List.of("Ngày", "Nhà hàng", "Đơn (T/HT/H)", "Hủy %", "DT trang trí", "DT combo", "Tổng DT", "TB/cặp"),
                        new float[]{72f, 145f, 82f, 52f, 95f, 95f, 115f, 114f},
                        dailyRows
                ),
                new SimplePdfExporter.Section(
                        "2. TỶ LỆ TRẠNG THÁI ĐƠN ĐẶT BÀN THEO NHÀ HÀNG",
                        List.of("Nhà hàng", "Tổng", "Chờ", "Xác nhận", "Hoàn tất", "Đã hủy", "Tỷ lệ HT", "Tỷ lệ hủy"),
                        new float[]{200f, 70f, 70f, 85f, 85f, 80f, 90f, 90f},
                        stRows
                ),
                new SimplePdfExporter.Section(
                        "3. MỨC ĐỘ HÀI LÒNG KHÁCH HÀNG (ĐÁNH GIÁ)",
                        List.of("Nhà hàng", "Lượt ĐG", "Tổng thể", "Món ăn", "Phục vụ", "Trang trí", "Riêng tư"),
                        new float[]{230f, 80f, 92f, 92f, 92f, 92f, 92f},
                        satRows
                ),
                new SimplePdfExporter.Section(
                        "4. TOP MÓN LẺ GỌI THÊM PHỔ BIẾN NHẤT",
                        List.of("Tên món gọi thêm", "Nhóm", "Nhà hàng", "SL gọi thêm", "Doanh thu"),
                        new float[]{220f, 100f, 190f, 100f, 160f},
                        exRows
                ),
                new SimplePdfExporter.Section(
                        "5. SO SÁNH TĂNG TRƯỞNG DOANH THU & LƯỢT ĐẶT THEO KỲ",
                        List.of("Nhà hàng", "Kỳ (YYYY-MM)", "Lượt đặt", "Tổng doanh thu", "TB hóa đơn", "Tăng trưởng MoM"),
                        new float[]{190f, 95f, 85f, 145f, 135f, 120f},
                        grRows
                )
        );

        String scope = "Phạm vi: "
                + (restaurantId != null ? ("Nhà hàng #" + restaurantId) : "Toàn chuỗi nhà hàng")
                + (fromDate != null ? (" | Từ " + fromDate) : "")
                + (toDate != null ? (" | Đến " + toDate) : "");

        SimplePdfExporter.writeReport(
                out,
                "BÁO CÁO THỐNG KÊ KINH DOANH & XU HƯỚNG - L'AMOUR DINING",
                scope,
                summary,
                sections
        );
    }

    // [VŨ - R278] Xuất báo cáo doanh thu ngày ra file CSV chuẩn UTF-8 BOM (mở Excel không lỗi font tiếng Việt)
    public void exportCsvReport(Integer restaurantId, LocalDate fromDate, LocalDate toDate, OutputStream out)
            throws SQLException, IOException {
        exportCsvReport(restaurantId, fromDate, toDate, null, null, out);
    }

    public void exportCsvReport(Integer restaurantId, LocalDate fromDate, LocalDate toDate, String channel, String status,
                   OutputStream out) throws SQLException, IOException {
        List<DailyRestaurantAnalytics> daily = dao.findDailyAnalytics(restaurantId, fromDate, toDate, channel, status);
        out.write(0xEF);
        out.write(0xBB);
        out.write(0xBF);
        try (OutputStreamWriter writer = new OutputStreamWriter(out, StandardCharsets.UTF_8);
             CSVPrinter printer = new CSVPrinter(writer, CSVFormat.DEFAULT.builder()
                     .setHeader("Ngày", "Nhà hàng", "Tổng đơn", "Hoàn tất", "Đã hủy", "Tỷ lệ hủy (%)",
                             "Phòng riêng", "DT trang trí", "DT bánh & quà", "DT combo/thực đơn",
                             "Tổng doanh thu", "Chi tiêu TB/cặp")
                     .build())) {
            for (DailyRestaurantAnalytics d : daily) {
                printer.printRecord(
                        d.getStatDate(),
                        d.getRestaurantName(),
                        d.getTotalBookings(),
                        d.getCompletedBookings(),
                        d.getCancelledBookings(),
                        d.getCancellationRatePercent(),
                        d.getPrivateRoomBookings(),
                        d.getTotalDecorRevenue(),
                        d.getTotalCakeGiftRevenue(),
                        d.getTotalComboRevenue(),
                        d.getTotalGrossRevenue(),
                        d.getAvgSpendingPerCouple()
                );
            }
            printer.flush();
        }
    }

    private void writeHeaderRow(Sheet sheet, String[] headers, CellStyle style) {
        Row r = sheet.createRow(0);
        for (int i = 0; i < headers.length; i++) {
            Cell c = r.createCell(i);
            c.setCellValue(headers[i]);
            c.setCellStyle(style);
        }
    }

    private void autoSize(Sheet sheet, int cols) {
        for (int i = 0; i < cols; i++) sheet.autoSizeColumn(i);
    }

    /**
     * Dinh dang sheet thanh bang that khi mo bang Excel: ke vien moi o co du lieu, co dinh dong tieu de,
     * bat loc (AutoFilter) cho bang dau tien, do rong cot vua noi dung.
     */
    private void finishSheet(Sheet sheet, int cols) {
        Workbook wb = sheet.getWorkbook();
        Map<Short, CellStyle> bordered = new java.util.HashMap<>();
        int maxCol = cols;
        int firstBlockEnd = 0;
        boolean inFirst = true;
        for (int r = 0; r <= sheet.getLastRowNum(); r++) {
            Row row = sheet.getRow(r);
            if (row == null || row.getLastCellNum() <= 0) { inFirst = false; continue; }
            if (inFirst) firstBlockEnd = r;
            maxCol = Math.max(maxCol, row.getLastCellNum());
            int last = Math.max(row.getLastCellNum(), cols);
            for (int c = 0; c < last; c++) {
                Cell cell = row.getCell(c);
                if (cell == null) {
                    if (c >= row.getLastCellNum()) continue;
                    cell = row.createCell(c);
                }
                CellStyle base = cell.getCellStyle();
                CellStyle st = bordered.computeIfAbsent(base.getIndex(), k -> {
                    CellStyle s = wb.createCellStyle();
                    s.cloneStyleFrom(base);
                    s.setBorderTop(org.apache.poi.ss.usermodel.BorderStyle.THIN);
                    s.setBorderBottom(org.apache.poi.ss.usermodel.BorderStyle.THIN);
                    s.setBorderLeft(org.apache.poi.ss.usermodel.BorderStyle.THIN);
                    s.setBorderRight(org.apache.poi.ss.usermodel.BorderStyle.THIN);
                    s.setVerticalAlignment(org.apache.poi.ss.usermodel.VerticalAlignment.CENTER);
                    return s;
                });
                cell.setCellStyle(st);
            }
        }
        sheet.createFreezePane(0, 1);
        if (firstBlockEnd >= 1) {
            sheet.setAutoFilter(new org.apache.poi.ss.util.CellRangeAddress(0, firstBlockEnd, 0, cols - 1));
        }
        for (int i = 0; i < maxCol; i++) {
            sheet.autoSizeColumn(i);
            // chua cho nut loc o dong tieu de + khoang dem
            sheet.setColumnWidth(i, Math.min(255 * 256, sheet.getColumnWidth(i) + 3 * 256));
        }
    }

    private void setMoneyCell(Row row, int col, double val, CellStyle style) {
        Cell cell = row.createCell(col);
        cell.setCellValue(val);
        cell.setCellStyle(style);
    }
}
