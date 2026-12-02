<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%-- ==============================================================================
     [VŨ - R278] BẢN IN PDF BÁO CÁO THỐNG KÊ KINH DOANH & XU HƯỚNG (tiếng Việt có dấu)
     Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3) — Được gọi từ AdminAnalyticsServlet (/admin/reports?format=print)
     Hoạt động: Trình bày KPI tổng quan, doanh thu ngày, trạng thái đơn, hài lòng, top món gọi thêm & tăng trưởng kỳ theo @media print.
     ============================================================================== --%>
<c:set var="ctx" value="${pageContext.request.contextPath}"/>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <title>Báo cáo Thống kê Kinh doanh | L'Amour Dining</title>
    <style>
        body { font-family: 'Segoe UI', Arial, sans-serif; color: #261C20; margin: 24px; background: #fff; }
        .hdr { background: #7B1E3B; color: #fff; padding: 18px 24px; border-radius: 10px; display: flex; justify-content: space-between; align-items: center; }
        .hdr h1 { margin: 0; font-size: 20px; }
        .hdr small { color: #F5DFC2; }
        .kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 12px; margin: 16px 0; }
        .kpi { border: 1px solid #E6D8DC; border-radius: 8px; padding: 12px; background: #FAF7F8; }
        .kpi-lbl { font-size: 11px; color: #6B5C62; text-transform: uppercase; }
        .kpi-val { font-size: 18px; font-weight: 700; color: #7B1E3B; margin-top: 4px; }
        .actions { margin: 12px 0; display: flex; gap: 10px; }
        .btn { padding: 8px 16px; border-radius: 6px; border: 1px solid #7B1E3B; cursor: pointer; text-decoration: none; font-size: 13px; font-weight: 600; }
        .btn-primary { background: #7B1E3B; color: #fff; }
        .btn-outline { background: #fff; color: #7B1E3B; }
        h2 { color: #7B1E3B; border-bottom: 2px solid #C8A26A; padding-bottom: 4px; margin-top: 22px; font-size: 15px; }
        table { width: 100%; border-collapse: collapse; margin-top: 8px; font-size: 12px; }
        th { background: #3A222B; color: #fff; text-align: left; padding: 7px; }
        td { padding: 6px 7px; border-bottom: 1px solid #E8DFE2; }
        tr:nth-child(even) { background: #FAF7F8; }
        .num { text-align: right; white-space: nowrap; }
        @media print { .no-print { display: none !important; } body { margin: 10px; } }
    </style>
</head>
<body>
<div class="hdr">
    <div>
        <h1>BÁO CÁO THỐNG KÊ KINH DOANH &amp; XU HƯỚNG — L'AMOUR DINING</h1>
        <small>Ngày xuất báo cáo: <c:out value="${printedDate}"/> · Bản in PDF tiếng Việt đầy đủ</small>
    </div>
    <div class="no-print">
        <button type="button" class="btn btn-outline" onclick="window.print()">In / Lưu PDF</button>
    </div>
</div>

<div class="actions no-print">
    <a href="${ctx}/admin/analytics" class="btn btn-outline">&larr; Quay lại Dashboard Thống kê</a>
    <a href="${ctx}/admin/reports?format=pdf" class="btn btn-primary">Tải file PDF (.pdf)</a>
    <a href="${ctx}/admin/reports?format=xlsx" class="btn btn-outline">Tải file Excel (.xlsx)</a>
</div>

<div class="kpis">
    <div class="kpi"><div class="kpi-lbl">Tổng doanh thu đặt bàn</div><div class="kpi-val"><fmt:formatNumber value="${kpis.grossBookedRevenue}" type="number" groupingUsed="true"/> đ</div></div>
    <div class="kpi"><div class="kpi-lbl">Đã thực thu (PAID)</div><div class="kpi-val"><fmt:formatNumber value="${kpis.collectedRevenue}" type="number" groupingUsed="true"/> đ</div></div>
    <div class="kpi"><div class="kpi-lbl">Tổng đơn / Tỷ lệ hủy</div><div class="kpi-val">${kpis.totalBookings} đơn · ${kpis.cancellationRate}%</div></div>
    <div class="kpi"><div class="kpi-lbl">Hài lòng trung bình</div><div class="kpi-val"><fmt:formatNumber value="${kpis.avgRating}" maxFractionDigits="2"/> / 5 ★</div></div>
</div>

<h2>1. Tỷ lệ Trạng thái Đơn đặt bàn theo Nhà hàng</h2>
<table>
    <thead><tr><th>Nhà hàng</th><th>Tổng đơn</th><th>PENDING</th><th>CONFIRMED</th><th>ARRIVED</th><th>COMPLETED</th><th>CANCELLED</th><th>Tỷ lệ HT</th><th>Tỷ lệ hủy</th></tr></thead>
    <tbody>
        <c:forEach var="st" items="${statusByRestaurant}">
            <tr>
                <td><strong><c:out value="${st.restaurantName}"/></strong></td>
                <td>${st.totalBookings}</td><td>${st.pendingCount}</td><td>${st.confirmedCount}</td><td>${st.arrivedCount}</td>
                <td>${st.completedCount}</td><td>${st.cancelledCount}</td><td>${st.completionRate}%</td><td>${st.cancellationRate}%</td>
            </tr>
        </c:forEach>
    </tbody>
</table>

<h2>2. Doanh thu Chi tiết theo Ngày &amp; Nhà hàng</h2>
<table>
    <thead><tr><th>Ngày</th><th>Nhà hàng</th><th>Tổng/HT/Hủy</th><th class="num">DT Trang trí</th><th class="num">DT Bánh/Quà</th><th class="num">DT Combo</th><th class="num">Tổng Doanh thu</th><th class="num">TB/Cặp</th></tr></thead>
    <tbody>
        <c:forEach var="d" items="${dailyStats}">
            <tr>
                <td><c:out value="${d.statDate}"/></td>
                <td><c:out value="${d.restaurantName}"/></td>
                <td>${d.totalBookings}/${d.completedBookings}/${d.cancelledBookings}</td>
                <td class="num"><fmt:formatNumber value="${d.totalDecorRevenue}" type="number" groupingUsed="true"/></td>
                <td class="num"><fmt:formatNumber value="${d.totalCakeGiftRevenue}" type="number" groupingUsed="true"/></td>
                <td class="num"><fmt:formatNumber value="${d.totalComboRevenue}" type="number" groupingUsed="true"/></td>
                <td class="num"><strong><fmt:formatNumber value="${d.totalGrossRevenue}" type="number" groupingUsed="true"/> đ</strong></td>
                <td class="num"><fmt:formatNumber value="${d.avgSpendingPerCouple}" type="number" groupingUsed="true"/> đ</td>
            </tr>
        </c:forEach>
    </tbody>
</table>

<h2>3. Mức độ Hài lòng Khách hàng theo Nhà hàng</h2>
<table>
    <thead><tr><th>Nhà hàng</th><th>Số đánh giá</th><th>Tổng thể</th><th>Món ăn</th><th>Phục vụ</th><th>Trang trí</th><th>Riêng tư</th></tr></thead>
    <tbody>
        <c:forEach var="s" items="${satisfactionByRestaurant}">
            <tr>
                <td><strong><c:out value="${s.restaurantName}"/></strong></td>
                <td>${s.reviewCount}</td><td>${s.avgOverall}/5</td><td>${s.avgFood}/5</td><td>${s.avgService}/5</td><td>${s.avgDecor}/5</td><td>${s.avgPrivacy}/5</td>
            </tr>
        </c:forEach>
    </tbody>
</table>

<h2>4. Top 10 Món lẻ gọi thêm (EXTRA_ITEM) &amp; Tăng trưởng Doanh thu theo Kỳ</h2>
<table>
    <thead><tr><th>Nhà hàng</th><th>Kỳ (YYYY-MM)</th><th>Tổng lượt đặt</th><th class="num">Tổng doanh thu</th><th class="num">TB hóa đơn</th><th>Tăng trưởng DT MoM</th></tr></thead>
    <tbody>
        <c:forEach var="g" items="${periodGrowth}">
            <tr>
                <td><strong><c:out value="${g.restaurantName}"/></strong></td>
                <td><c:out value="${g.periodLabel}"/></td>
                <td>${g.totalBookings}</td>
                <td class="num"><fmt:formatNumber value="${g.totalRevenue}" type="number" groupingUsed="true"/> đ</td>
                <td class="num"><fmt:formatNumber value="${g.avgBill}" type="number" groupingUsed="true"/> đ</td>
                <td>${not empty g.revenueGrowthPct ? g.revenueGrowthPct : 'Kỳ gốc'}${not empty g.revenueGrowthPct ? '%' : ''}</td>
            </tr>
        </c:forEach>
    </tbody>
</table>
</body>
</html>
