<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%-- ==============================================================================
     [VŨ - GIAO DIỆN DASHBOARD THỐNG KÊ KINH DOANH & BÁO CÁO BI] URL: /admin/analytics (AdminAnalyticsServlet)
     Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3) — Gồm 10 chức năng (R274–R283):
       - [VŨ - R274] Bảng thống kê số lượng & tỷ lệ Hoàn tất / Hủy đơn đặt bàn theo trạng thái
       - [VŨ - R275] 4 thẻ KPI tổng quan + Biểu đồ cột xếp chồng Doanh thu ngày + Bảng chi tiết doanh thu từng ngày
       - [VŨ - R276] Biểu đồ & bảng Xu hướng tháng (Cầu hôn, Kỷ niệm, Chủ đề/Combo Hot) + Hiệu quả Coupon/Khuyến mãi
       - [VŨ - R277] Bảng đánh giá Mức độ hài lòng khách hàng theo 5 tiêu chí (Tổng thể, Món ăn, Phục vụ, Trang trí, Riêng tư)
       - [VŨ - R278] Bộ nút xuất báo cáo đa định dạng: Excel 5-Sheet (.xlsx), PDF (.pdf), Bản in PDF & CSV UTF-8
       - [VŨ - R279] Nút Đồng bộ dữ liệu thực tế (SQL MERGE) & bảng theo dõi trạng thái 3 Job ngầm tự động
       - [VŨ - R280] Form cấu hình máy chủ SMTP thật (Gmail/Outlook/Mailtrap), gửi thử Email HTML & nhật ký gửi định kỳ
       - [VŨ - R281] Bảng xếp hạng Top 10 Combo & Món ăn bán chạy nhất
       - [VŨ - R282] Bảng xếp hạng Top 10 Món ăn lẻ gọi thêm (EXTRA_ITEM) phổ biến nhất
       - [VŨ - R283] Biểu đồ & Bảng so sánh Tăng trưởng Doanh thu và Lượt đặt theo từng kỳ Năm-Tháng (% MoM)
     ============================================================================== --%>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <%-- [VŨ - R274, R275, R277] 4 thẻ KPI tổng quan thực tế (Doanh thu đặt bàn & Thực thu, Chi tiêu TB/cặp, Tỷ lệ hủy, Điểm hài lòng TB) --%>
        <div class="grid grid-4 mb-3">
            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Tổng doanh thu đặt bàn</div>
                    <div class="kpi-value" style="font-size: 1.25rem;">
                        <fmt:formatNumber value="${not empty kpis.grossBookedRevenue ? kpis.grossBookedRevenue : 0}" type="number" groupingUsed="true"/> đ
                    </div>
                    <div class="text-muted" style="font-size: 0.76rem;">
                        Thực thu: <strong><fmt:formatNumber value="${not empty kpis.collectedRevenue ? kpis.collectedRevenue : 0}" type="number" groupingUsed="true"/> đ</strong> (${not empty kpis.paidTxCount ? kpis.paidTxCount : 0} GD)
                    </div>
                </div>
                <span class="kpi-icon" style="background: var(--color-success-bg); color: var(--color-success);"><i class="fa-solid fa-sack-dollar"></i></span>
            </div>

            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Chi tiêu TB / Cặp đôi</div>
                    <div class="kpi-value" style="font-size: 1.25rem; color: var(--color-primary);">
                        <fmt:formatNumber value="${not empty kpis.avgSpendingPerCouple ? kpis.avgSpendingPerCouple : 0}" type="number" groupingUsed="true"/> đ
                    </div>
                    <div class="text-muted" style="font-size: 0.76rem;">
                        Tổng đơn: <strong>${not empty kpis.totalBookings ? kpis.totalBookings : 0}</strong> · Hoàn tất: <strong style="color: var(--color-success);">${not empty kpis.completedBookings ? kpis.completedBookings : 0}</strong>
                    </div>
                </div>
                <span class="kpi-icon" style="background: var(--color-info-bg); color: var(--color-info);"><i class="fa-solid fa-heart-circle-check"></i></span>
            </div>

            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Tỷ lệ hủy bàn</div>
                    <div class="kpi-value" style="color: var(--color-danger);">${not empty kpis.cancellationRate ? kpis.cancellationRate : 0}%</div>
                    <div class="text-muted" style="font-size: 0.76rem;">
                        Số đơn hủy: <strong>${not empty kpis.cancelledBookings ? kpis.cancelledBookings : 0}</strong>
                    </div>
                </div>
                <span class="kpi-icon" style="background: #FDECEC; color: var(--color-danger);"><i class="fa-solid fa-ban"></i></span>
            </div>

            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Điểm hài lòng TB</div>
                    <div class="kpi-value"><fmt:formatNumber value="${not empty kpis.avgRating ? kpis.avgRating : 0}" maxFractionDigits="2"/> ★</div>
                    <div class="text-muted" style="font-size: 0.76rem;">
                        ${not empty kpis.totalReviews ? kpis.totalReviews : 0} đánh giá · ${not empty kpis.openComplaints ? kpis.openComplaints : 0} khiếu nại mở
                    </div>
                </div>
                <span class="kpi-icon" style="background: var(--color-accent-soft); color: var(--color-accent-dark);"><i class="fa-solid fa-star"></i></span>
            </div>
        </div>

        <%-- [VŨ - R278, R279, R280] Thanh lọc khoảng ngày + Nút chạy Đồng bộ (R279), Gửi Email báo cáo (R280), Chạy Job & Xuất Excel/PDF/In/CSV (R278) --%>
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/analytics" class="flex flex-wrap gap-sm mb-2" style="align-items: end;">
                    <input type="hidden" name="restaurantId" value="${restaurantIdFilter}">
                    <div>
                        <label class="form-label">Nhà hàng áp dụng</label>
                        <div class="form-control" style="background: var(--color-bg); font-weight: 600;">
                            <i class="fa-solid fa-store" style="color: var(--color-primary);"></i>
                            <c:out value="${not empty primaryRestaurant ? primaryRestaurant.restaurantName : 'La Vie en Rose'}"/>
                        </div>
                    </div>
                    <div>
                        <label class="form-label">Từ ngày</label>
                        <input name="fromDate" type="date" class="form-control" value="<c:out value='${fromDate}'/>">
                    </div>
                    <div>
                        <label class="form-label">Đến ngày</label>
                        <input name="toDate" type="date" class="form-control" value="<c:out value='${toDate}'/>">
                    </div>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-filter"></i> Lọc dữ liệu</button>
                    <a href="${ctx}/admin/analytics" class="btn btn-ghost btn-sm">Đặt lại</a>
                </form>

                <div class="flex flex-wrap gap-sm" style="padding-top: 10px; border-top: 1px solid var(--color-border);">
                    <form method="post" action="${ctx}/admin/analytics" style="display: inline;">
                        <input type="hidden" name="action" value="sync">
                        <button type="submit" class="btn btn-primary btn-sm">
                            <i class="fa-solid fa-arrows-rotate"></i> Đồng bộ dữ liệu thực tế (R279)
                        </button>
                    </form>
                    <form method="post" action="${ctx}/admin/analytics" style="display: inline;">
                        <input type="hidden" name="action" value="sendEmailReport">
                        <button type="submit" class="btn btn-gold btn-sm">
                            <i class="fa-solid fa-envelope-open-text"></i> Gửi Email Báo cáo cho Quản lý (R280)
                        </button>
                    </form>
                    <form method="post" action="${ctx}/admin/analytics" style="display: inline;">
                        <input type="hidden" name="action" value="runAllJobs">
                        <button type="submit" class="btn btn-outline btn-sm">
                            <i class="fa-solid fa-robot"></i> Chạy tất cả Job ngầm
                        </button>
                    </form>
                    <a href="${ctx}/admin/reports?format=xlsx&amp;restaurantId=${restaurantIdFilter}&amp;fromDate=${fromDate}&amp;toDate=${toDate}" class="btn btn-success btn-sm">
                        <i class="fa-solid fa-file-excel"></i> Xuất Excel 5-Sheet (.xlsx)
                    </a>
                    <a href="${ctx}/admin/reports?format=pdf&amp;restaurantId=${restaurantIdFilter}&amp;fromDate=${fromDate}&amp;toDate=${toDate}" class="btn btn-outline btn-sm">
                        <i class="fa-solid fa-file-pdf"></i> Xuất PDF (.pdf)
                    </a>
                    <a href="${ctx}/admin/reports?format=print&amp;restaurantId=${restaurantIdFilter}&amp;fromDate=${fromDate}&amp;toDate=${toDate}" target="_blank" class="btn btn-ghost btn-sm">
                        <i class="fa-solid fa-print"></i> Bản in PDF
                    </a>
                    <a href="${ctx}/admin/reports?format=csv&amp;restaurantId=${restaurantIdFilter}&amp;fromDate=${fromDate}&amp;toDate=${toDate}" class="btn btn-ghost btn-sm">
                        <i class="fa-solid fa-file-csv"></i> Xuất CSV
                    </a>
                </div>
            </div>
        </div>

        <%-- [VŨ - R275 & R283] Hàng biểu đồ Chart.js 1: Doanh thu theo ngày xếp chồng dịch vụ (R275) & Tăng trưởng Doanh thu/Lượt đặt theo kỳ (R283) --%>
        <div class="grid grid-2 mb-3" style="gap: 20px;">
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chart-column"></i> Biểu đồ Doanh thu theo Dịch vụ (R275)</h3></div>
                <div class="card-body"><canvas id="dailyRevenueChart" height="210"></canvas></div>
            </div>
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-arrow-trend-up"></i> So sánh Tăng trưởng Doanh thu &amp; Lượt đặt theo Kỳ (R283)</h3></div>
                <div class="card-body"><canvas id="periodGrowthChart" height="210"></canvas></div>
            </div>
        </div>

        <%-- [VŨ - R274 & R277] Hàng 2: Tỷ lệ Trạng thái đơn đặt bàn (R274) và Điểm hài lòng khách hàng 5 tiêu chí (R277) --%>
        <div class="grid grid-2 mb-3" style="gap: 20px;">
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chart-pie"></i> Tỷ lệ Trạng thái Đơn đặt bàn theo Nhà hàng (R274)</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Nhà hàng</th>
                                <th>Tổng</th>
                                <th>Chờ / XN / Đến</th>
                                <th>Hoàn tất</th>
                                <th>Hủy</th>
                                <th>Tỷ lệ HT / Hủy</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:forEach var="st" items="${statusByRestaurant}">
                                <tr>
                                    <td><strong><c:out value="${st.restaurantName}"/></strong></td>
                                    <td><strong>${st.totalBookings}</strong></td>
                                    <td>${st.pendingCount} / ${st.confirmedCount} / ${st.arrivedCount}</td>
                                    <td><span class="badge badge-success">${st.completedCount}</span></td>
                                    <td><span class="badge badge-danger">${st.cancelledCount}</span></td>
                                    <td style="white-space: nowrap;">
                                        <span style="color: var(--color-success); font-weight: 600;">${st.completionRate}%</span> /
                                        <span style="color: var(--color-danger); font-weight: 600;">${st.cancellationRate}%</span>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-face-smile-beam" style="color: var(--color-accent-dark);"></i> Mức độ Hài lòng Khách hàng theo Nhà hàng (R277)</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Nhà hàng</th>
                                <th>Đánh giá</th>
                                <th>Tổng thể</th>
                                <th>Món ăn</th>
                                <th>Phục vụ</th>
                                <th>Trang trí</th>
                                <th>Riêng tư</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:forEach var="sat" items="${satisfactionByRestaurant}">
                                <tr>
                                    <td><strong><c:out value="${sat.restaurantName}"/></strong></td>
                                    <td><span class="badge badge-neutral">${sat.reviewCount}</span></td>
                                    <td><strong style="color: var(--color-primary);">${sat.avgOverall} ★</strong></td>
                                    <td>${sat.avgFood}</td>
                                    <td>${sat.avgService}</td>
                                    <td>${sat.avgDecor}</td>
                                    <td>${sat.avgPrivacy}</td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>

        <%-- [VŨ - R281 & R282] Hàng 3: Top 10 Combo & Món bán chạy (R281) và Top 10 Món lẻ gọi thêm EXTRA_ITEM (R282) --%>
        <div class="grid grid-2 mb-3" style="gap: 20px;">
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-trophy" style="color: var(--color-accent-dark);"></i> Top 10 Combo &amp; Món ăn Bán chạy nhất (R281)</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Nhà hàng / Combo</th>
                                <th>Món nổi bật</th>
                                <th>Lượt đặt</th>
                                <th style="text-align: right;">Doanh thu</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:choose>
                                <c:when test="${empty topCombosAndItems}">
                                    <c:forEach var="cb" items="${topCombos}">
                                        <tr>
                                            <td><strong><c:out value="${cb.comboName}"/></strong><div class="text-muted" style="font-size: 0.76rem;"><c:out value="${cb.restaurantName}"/></div></td>
                                            <td><span class="badge badge-neutral"><c:out value="${cb.comboType}"/></span></td>
                                            <td><span class="badge badge-gold">${cb.usageCount} lượt</span></td>
                                            <td style="text-align: right;"><strong><fmt:formatNumber value="${cb.revenue}" type="number" groupingUsed="true"/> đ</strong></td>
                                        </tr>
                                    </c:forEach>
                                </c:when>
                                <c:otherwise>
                                    <c:forEach var="tc" items="${topCombosAndItems}">
                                        <tr>
                                            <td>
                                                <strong><c:out value="${tc.comboName}"/></strong>
                                                <div class="text-muted" style="font-size: 0.76rem;"><c:out value="${tc.restaurantName}"/></div>
                                            </td>
                                            <td><c:out value="${tc.itemName}"/></td>
                                            <td><span class="badge badge-gold">${tc.orderCount} lượt</span></td>
                                            <td style="text-align: right;"><strong><fmt:formatNumber value="${tc.totalRevenue}" type="number" groupingUsed="true"/> đ</strong></td>
                                        </tr>
                                    </c:forEach>
                                </c:otherwise>
                            </c:choose>
                        </tbody>
                    </table>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-bowl-food" style="color: var(--color-primary);"></i> Top 10 Món ăn lẻ gọi thêm (EXTRA_ITEM) phổ biến (R282)</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Món gọi thêm</th>
                                <th>Nhóm</th>
                                <th>SL gọi thêm</th>
                                <th style="text-align: right;">Doanh thu thêm</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:choose>
                                <c:when test="${empty topExtraItems}">
                                    <tr><td colspan="4" class="text-center text-muted" style="padding: 20px;">Chưa có dữ liệu món lẻ gọi thêm (EXTRA_ITEM) từ các đơn đặt bàn.</td></tr>
                                </c:when>
                                <c:otherwise>
                                    <c:forEach var="ex" items="${topExtraItems}">
                                        <tr>
                                            <td>
                                                <strong><c:out value="${ex.itemName}"/></strong>
                                                <div class="text-muted" style="font-size: 0.76rem;"><c:out value="${ex.restaurantName}"/> · ${ex.orderCount} đơn</div>
                                            </td>
                                            <td><span class="badge badge-neutral"><c:out value="${ex.category}"/></span></td>
                                            <td><span class="badge badge-primary">${ex.extraQuantity} phần</span></td>
                                            <td style="text-align: right;"><strong><fmt:formatNumber value="${ex.extraRevenue}" type="number" groupingUsed="true"/> đ</strong></td>
                                        </tr>
                                    </c:forEach>
                                </c:otherwise>
                            </c:choose>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>

        <%-- [VŨ - R276] Hàng 4: Xu hướng Cầu hôn / Kỷ niệm / Chủ đề Hot theo tháng & Hiệu quả Mã giảm giá Coupon --%>
        <div class="grid grid-2 mb-3" style="gap: 20px;">
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chart-line"></i> Xu hướng Cầu hôn, Kỷ niệm &amp; Chủ đề Hot (R276)</h3></div>
                <div class="card-body">
                    <canvas id="monthlyTrendChart" height="175"></canvas>
                    <div class="table-responsive mt-3">
                        <table class="data-table">
                            <thead><tr><th>Tháng</th><th>Chủ đề Hot</th><th>Combo Hot</th><th>Cầu hôn</th><th>Kỷ niệm</th></tr></thead>
                            <tbody>
                                <c:forEach var="tr" items="${monthlyTrends}">
                                    <tr>
                                        <td><span class="badge badge-primary"><c:out value="${tr.statMonth}"/></span></td>
                                        <td><c:out value="${not empty tr.topThemeName ? tr.topThemeName : '—'}"/></td>
                                        <td><c:out value="${not empty tr.topComboName ? tr.topComboName : '—'}"/></td>
                                        <td>${tr.totalProposalsOrganized}</td>
                                        <td>${tr.totalAnniversariesOrganized}</td>
                                    </tr>
                                </c:forEach>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-ticket" style="color: var(--color-primary);"></i> Hiệu quả Khuyến mãi &amp; Mã giảm giá (R276)</h3></div>
                <div class="card-body">
                    <div class="grid grid-2 mb-2" style="gap: 10px;">
                        <div style="padding: 10px; border-radius: 8px; background: var(--color-bg);">
                            <div class="text-muted" style="font-size: 0.76rem;">Tổng giảm giá đã áp dụng</div>
                            <strong style="color: var(--color-primary); font-size: 1.05rem;">
                                <fmt:formatNumber value="${not empty promoStats.totalDiscountGranted ? promoStats.totalDiscountGranted : 0}" type="number" groupingUsed="true"/> đ
                            </strong>
                            <div class="text-muted" style="font-size: 0.74rem;">Trên ${not empty promoStats.discountedBookings ? promoStats.discountedBookings : 0} đơn đặt bàn</div>
                        </div>
                        <div style="padding: 10px; border-radius: 8px; background: var(--color-bg);">
                            <div class="text-muted" style="font-size: 0.76rem;">Chương trình đang hiệu lực</div>
                            <strong style="color: var(--color-success); font-size: 1.05rem;">
                                ${not empty promoStats.activeCouponsCount ? promoStats.activeCouponsCount : 0} Coupon · ${not empty promoStats.activePromoCombos ? promoStats.activePromoCombos : 0} Combo KM
                            </strong>
                            <div class="text-muted" style="font-size: 0.74rem;">Đang hoạt động trên hệ thống</div>
                        </div>
                    </div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead><tr><th>Mã Coupon</th><th>Mức giảm</th><th>Đơn tối thiểu</th><th>Còn lượt</th><th>Trạng thái</th></tr></thead>
                            <tbody>
                                <c:forEach var="cp" items="${promoStats.coupons}">
                                    <tr>
                                        <td><strong><c:out value="${cp.code}"/></strong></td>
                                        <td>
                                            <c:choose>
                                                <c:when test="${cp.discountType == 'PERCENT'}">${cp.discountValue}%</c:when>
                                                <c:otherwise><fmt:formatNumber value="${cp.discountValue}" type="number" groupingUsed="true"/> đ</c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td><fmt:formatNumber value="${cp.minOrderValue}" type="number" groupingUsed="true"/> đ</td>
                                        <td>${cp.usageLimit}</td>
                                        <td><span class="badge ${cp.promoState == 'ACTIVE' ? 'badge-success' : 'badge-neutral'}"><c:out value="${cp.promoState}"/></span></td>
                                    </tr>
                                </c:forEach>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>

        <%-- [VŨ - R283] Hàng 5: Bảng so sánh Tăng trưởng Doanh thu & Lượt đặt theo từng kỳ Năm-Tháng (% MoM) --%>
        <div class="card mb-3">
            <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-calendar-days"></i> Bảng So sánh Tăng trưởng Doanh thu &amp; Lượt đặt theo Kỳ Năm / Tháng (R283)</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Nhà hàng</th>
                            <th>Kỳ (Năm-Tháng)</th>
                            <th>Tổng lượt đặt</th>
                            <th>Hoàn tất / Hủy</th>
                            <th>Tổng doanh thu</th>
                            <th>TB hóa đơn</th>
                            <th>Tăng trưởng DT (MoM)</th>
                            <th>Tăng trưởng Đơn (MoM)</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty periodGrowth}">
                                <tr><td colspan="8" class="text-center text-muted" style="padding: 20px;">Chưa có dữ liệu kỳ. Bấm <strong>Đồng bộ dữ liệu thực tế (R279)</strong> để tổng hợp.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="pg" items="${periodGrowth}">
                                    <tr>
                                        <td><strong><c:out value="${pg.restaurantName}"/></strong></td>
                                        <td><span class="badge badge-primary"><c:out value="${pg.periodLabel}"/></span></td>
                                        <td><strong>${pg.totalBookings}</strong></td>
                                        <td><span style="color: var(--color-success);">${pg.completedBookings}</span> / <span style="color: var(--color-danger);">${pg.cancelledBookings}</span></td>
                                        <td><strong style="color: var(--color-primary);"><fmt:formatNumber value="${pg.totalRevenue}" type="number" groupingUsed="true"/> đ</strong></td>
                                        <td><fmt:formatNumber value="${pg.avgBill}" type="number" groupingUsed="true"/> đ</td>
                                        <td>
                                            <c:choose>
                                                <c:when test="${empty pg.revenueGrowthPct}"><span class="badge badge-neutral">Kỳ gốc</span></c:when>
                                                <c:when test="${pg.revenueGrowthPct >= 0}"><span class="badge badge-success">+${pg.revenueGrowthPct}%</span></c:when>
                                                <c:otherwise><span class="badge badge-danger">${pg.revenueGrowthPct}%</span></c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td>
                                            <c:choose>
                                                <c:when test="${empty pg.bookingGrowthPct}"><span class="badge badge-neutral">Kỳ gốc</span></c:when>
                                                <c:when test="${pg.bookingGrowthPct >= 0}"><span class="badge badge-success">+${pg.bookingGrowthPct}%</span></c:when>
                                                <c:otherwise><span class="badge badge-danger">${pg.bookingGrowthPct}%</span></c:otherwise>
                                            </c:choose>
                                        </td>
                                    </tr>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>

        <%-- [VŨ - R275] Hàng 6: Bảng báo cáo Doanh thu chi tiết theo Ngày (phân rã Trang trí, Bánh & Quà, Combo, TB/Cặp đôi) --%>
        <div class="card mb-3">
            <div class="card-header"><h3 class="mb-0">Báo cáo Doanh thu Chi tiết theo Ngày &amp; Nhà hàng (${dailyStats.size()})</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Ngày</th>
                            <th>Nhà hàng</th>
                            <th>Đơn (Tổng/HT/Hủy)</th>
                            <th>Tỷ lệ hủy</th>
                            <th>Phòng riêng</th>
                            <th>DT Trang trí</th>
                            <th>DT Bánh &amp; Quà</th>
                            <th>DT Combo</th>
                            <th>Tổng Doanh thu</th>
                            <th>TB / Cặp đôi</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty dailyStats}">
                                <tr><td colspan="10" class="text-center text-muted" style="padding: 24px;">Chưa có dữ liệu thống kê ngày. Hãy bấm <strong>Đồng bộ dữ liệu thực tế (R279)</strong>.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="d" items="${dailyStats}">
                                    <tr>
                                        <td><strong><c:out value="${d.statDate}"/></strong></td>
                                        <td><c:out value="${d.restaurantName}"/></td>
                                        <td>${d.totalBookings} / <span style="color: var(--color-success);">${d.completedBookings}</span> / <span style="color: var(--color-danger);">${d.cancelledBookings}</span></td>
                                        <td><span class="badge ${d.cancellationRatePercent > 20 ? 'badge-danger' : 'badge-neutral'}">${d.cancellationRatePercent}%</span></td>
                                        <td>${d.privateRoomBookings}</td>
                                        <td><fmt:formatNumber value="${d.totalDecorRevenue}" type="number" groupingUsed="true"/></td>
                                        <td><fmt:formatNumber value="${d.totalCakeGiftRevenue}" type="number" groupingUsed="true"/></td>
                                        <td><fmt:formatNumber value="${d.totalComboRevenue}" type="number" groupingUsed="true"/></td>
                                        <td><strong style="color: var(--color-primary);"><fmt:formatNumber value="${d.totalGrossRevenue}" type="number" groupingUsed="true"/> đ</strong></td>
                                        <td><fmt:formatNumber value="${d.avgSpendingPerCouple}" type="number" groupingUsed="true"/> đ</td>
                                    </tr>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>

        <%-- [VŨ - R208, R279, R280] Hàng 7: Bảng trạng thái 3 Job ngầm tự động (trái) & Form cấu hình SMTP gửi Email thật + Nhật ký gửi (phải) --%>
        <div class="grid grid-2" style="gap: 20px;">
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-gears"></i> Trạng thái Các Job Ngầm Tự động (R208, R279, R280)</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead><tr><th>Mã Job</th><th>Nhiệm vụ</th><th>Chu kỳ</th><th>Lần chạy cuối &amp; Kết quả</th></tr></thead>
                        <tbody>
                            <c:forEach var="jb" items="${scheduledJobs}">
                                <tr>
                                    <td><span class="badge badge-primary"><c:out value="${jb.code}"/></span></td>
                                    <td><strong><c:out value="${jb.name}"/></strong></td>
                                    <td style="white-space: nowrap;"><c:out value="${jb.schedule}"/></td>
                                    <td style="font-size: 0.8rem;">
                                        <div><span class="badge ${jb.active ? 'badge-success' : 'badge-neutral'}">${jb.active ? 'RUNNING' : 'STOPPED'}</span> <c:out value="${jb.lastRun}"/></div>
                                        <div class="text-muted"><c:out value="${jb.lastStatus}"/></div>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>

            <div class="card">
                <div class="card-header flex-between flex-wrap gap-sm">
                    <h3 class="mb-0"><i class="fa-solid fa-envelope"></i> Cấu hình SMTP thật &amp; Nhật ký Email Báo cáo (R280)</h3>
                    <div class="flex gap-sm">
                        <span class="badge ${mailConfig.ready ? 'badge-success' : 'badge-warning'}">
                            <c:choose>
                                <c:when test="${mailConfig.ready}">SMTP Sẵn sàng (<c:out value="${mailConfig.host}"/>:${mailConfig.port} · <c:out value="${mailConfig.security}"/>)</c:when>
                                <c:otherwise>Chưa nhập tài khoản / App Password SMTP</c:otherwise>
                            </c:choose>
                        </span>
                        <span class="badge badge-info">${adminRecipients.size()} ADMIN</span>
                    </div>
                </div>
                <div class="card-body">
                    <!-- Quick SMTP Provider Presets & Live Configuration Form -->
                    <form method="post" action="${ctx}/admin/analytics" style="padding: 12px; border-radius: 10px; background: var(--color-bg); border: 1px solid var(--color-border); margin-bottom: 14px;">
                        <input type="hidden" name="action" value="saveSmtpConfig">
                        <div class="flex-between flex-wrap gap-sm mb-2">
                            <strong style="font-size: 0.86rem;"><i class="fa-solid fa-server"></i> Thiết lập máy chủ SMTP gửi Email HTML thật:</strong>
                            <div class="flex flex-wrap gap-sm">
                                <button type="button" class="btn btn-ghost btn-sm" style="padding: 2px 8px; font-size: 0.74rem;" onclick="applySmtpPreset('smtp.gmail.com', 587, 'STARTTLS')">Gmail (587 STARTTLS)</button>
                                <button type="button" class="btn btn-ghost btn-sm" style="padding: 2px 8px; font-size: 0.74rem;" onclick="applySmtpPreset('smtp.gmail.com', 465, 'SSL')">Gmail (465 SSL)</button>
                                <button type="button" class="btn btn-ghost btn-sm" style="padding: 2px 8px; font-size: 0.74rem;" onclick="applySmtpPreset('smtp.office365.com', 587, 'STARTTLS')">Outlook (587)</button>
                                <button type="button" class="btn btn-ghost btn-sm" style="padding: 2px 8px; font-size: 0.74rem;" onclick="applySmtpPreset('sandbox.smtp.mailtrap.io', 587, 'STARTTLS')">Mailtrap</button>
                            </div>
                        </div>

                        <c:set var="smtpHostVal" value="${not empty mailConfig.host ? mailConfig.host : 'smtp.gmail.com'}"/>
                        <c:set var="smtpPortVal" value="${not empty mailConfig.port and mailConfig.port > 0 ? mailConfig.port : 587}"/>
                        <div class="grid grid-3 mb-2" style="gap: 8px;">
                            <div>
                                <label class="form-label" style="font-size: 0.76rem;">SMTP Host (VD: smtp.gmail.com)</label>
                                <input id="smtpHostInput" name="smtpHost" type="text" autocomplete="off" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${smtpHostVal}'/>" placeholder="smtp.gmail.com" required>
                            </div>
                            <div>
                                <label class="form-label" style="font-size: 0.76rem;">Port (587 hoặc 465)</label>
                                <input id="smtpPortInput" name="smtpPort" type="number" min="1" max="65535" autocomplete="off" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="${smtpPortVal}" required>
                            </div>
                            <div>
                                <label class="form-label" style="font-size: 0.76rem;">Bảo mật (TLS/SSL)</label>
                                <select id="smtpSecInput" name="smtpSecurity" class="form-select" style="padding: 5px 8px; font-size: 0.82rem;">
                                    <option value="STARTTLS" ${mailConfig.security == 'STARTTLS' ? 'selected' : ''}>STARTTLS (Khuyên dùng - 587)</option>
                                    <option value="SSL" ${mailConfig.security == 'SSL' ? 'selected' : ''}>SSL / SMTPS (465)</option>
                                    <option value="NONE" ${mailConfig.security == 'NONE' ? 'selected' : ''}>NONE (Local relay 25/1025)</option>
                                </select>
                            </div>
                        </div>

                        <div class="grid grid-2 mb-2" style="gap: 8px;">
                            <div>
                                <label class="form-label" style="font-size: 0.76rem;">Email gửi (SMTP Username)</label>
                                <input name="smtpUsername" type="email" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${mailConfig.username}'/>" placeholder="tenban@gmail.com">
                            </div>
                            <div>
                                <label class="form-label" style="font-size: 0.76rem;">App Password 16 ký tự ${mailConfig.hasPassword ? '(Đã lưu — để trống nếu giữ nguyên)' : ''}</label>
                                <input name="smtpPassword" type="password" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" placeholder="xxxx xxxx xxxx xxxx" autocomplete="new-password">
                            </div>
                        </div>

                        <div class="grid grid-2 mb-2" style="gap: 8px;">
                            <div>
                                <label class="form-label" style="font-size: 0.76rem;">Email nhận cố định (tùy chọn — thay cho danh sách ADMIN DB)</label>
                                <input name="smtpOverrideRecipient" type="text" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${mailConfig.overrideRecipient}'/>" placeholder="Để trống = gửi tới tất cả ADMIN trong DB">
                            </div>
                            <div>
                                <label class="form-label" style="font-size: 0.76rem;">Email gửi thử ngay (Test Recipient)</label>
                                <input name="testEmail" type="email" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${mailConfig.username}'/>" placeholder="email-cua-ban@gmail.com">
                            </div>
                        </div>

                        <div class="flex-between flex-wrap gap-sm">
                            <span class="text-muted" style="font-size: 0.74rem;">
                                Gmail cần bật Xác minh 2 bước &amp; tạo App Password tại <code>myaccount.google.com/apppasswords</code>.
                            </span>
                            <div class="flex gap-sm">
                                <button type="submit" class="btn btn-outline btn-sm">Lưu cấu hình</button>
                                <button type="submit" name="sendTestNow" value="1" class="btn btn-primary btn-sm">
                                    <i class="fa-solid fa-paper-plane"></i> Lưu &amp; Gửi thử Email thật
                                </button>
                            </div>
                        </div>
                    </form>

                    <div class="mb-2" style="font-size: 0.82rem;">
                        <strong>Danh sách Quản lý (role ADMIN trong DB):</strong>
                        <div class="flex flex-wrap gap-sm mt-1">
                            <c:forEach var="adm" items="${adminRecipients}">
                                <span class="badge badge-neutral"><c:out value="${adm.fullName}"/> (&lt;<c:out value="${adm.email}"/>&gt;)</span>
                            </c:forEach>
                        </div>
                    </div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead><tr><th>Thời gian</th><th>Nguồn</th><th>Chế độ &amp; Kết quả</th></tr></thead>
                            <tbody>
                                <c:choose>
                                    <c:when test="${empty emailDispatchHistory}">
                                        <tr><td colspan="3" class="text-center text-muted">Chưa có đợt gửi nào trong phiên này. Hãy nhập Gmail + App Password rồi bấm <strong>Lưu &amp; Gửi thử Email thật</strong>.</td></tr>
                                    </c:when>
                                    <c:otherwise>
                                        <c:forEach var="em" items="${emailDispatchHistory}">
                                            <tr>
                                                <td style="white-space: nowrap; font-size: 0.78rem;"><c:out value="${em.sentAt}"/></td>
                                                <td>
                                                    <span class="badge ${em.success ? 'badge-success' : 'badge-danger'}"><c:out value="${em.triggerSource}"/></span>
                                                </td>
                                                <td style="font-size: 0.78rem;">
                                                    <strong><c:out value="${em.deliveryMode}"/></strong>
                                                    <div class="text-muted"><c:out value="${em.statusNote}"/></div>
                                                </td>
                                            </tr>
                                        </c:forEach>
                                    </c:otherwise>
                                </c:choose>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    </main>
</div>

<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.3/dist/chart.umd.min.js"></script>
<script>
// [VŨ - R275, R276, R283] Dữ liệu JSON do AdminAnalyticsServlet truyền sang để vẽ 3 biểu đồ Chart.js
const DAILY_DATA = <c:out value="${not empty dailyChartJson ? dailyChartJson : '[]'}" escapeXml="false"/>;
const TREND_DATA = <c:out value="${not empty trendChartJson ? trendChartJson : '[]'}" escapeXml="false"/>;
const GROWTH_DATA = <c:out value="${not empty growthChartJson ? growthChartJson : '[]'}" escapeXml="false"/>;

// [VŨ - R280] Điền nhanh cấu hình mẫu SMTP (Gmail 587 STARTTLS, Gmail 465 SSL, Outlook, Mailtrap)
function applySmtpPreset(host, port, security) {
    document.getElementById('smtpHostInput').value = host;
    document.getElementById('smtpPortInput').value = port;
    document.getElementById('smtpSecInput').value = security;
}

document.addEventListener('DOMContentLoaded', function() {
    if (typeof Chart === 'undefined') return;

    var revCanvas = document.getElementById('dailyRevenueChart');
    if (revCanvas && DAILY_DATA.length > 0) {
        new Chart(revCanvas, {
            type: 'bar',
            data: {
                labels: DAILY_DATA.map(function(x) { return x.label; }),
                datasets: [
                    { label: 'Trang trí', data: DAILY_DATA.map(function(x) { return Number(x.decor || 0); }), backgroundColor: '#7B1E3B' },
                    { label: 'Bánh & Quà', data: DAILY_DATA.map(function(x) { return Number(x.cakeGift || 0); }), backgroundColor: '#C8A26A' },
                    { label: 'Combo / Menu', data: DAILY_DATA.map(function(x) { return Number(x.combo || 0); }), backgroundColor: '#4E79A7' }
                ]
            },
            options: {
                responsive: true,
                plugins: { legend: { position: 'bottom' } },
                scales: { x: { stacked: true }, y: { stacked: true, beginAtZero: true } }
            }
        });
    }

    var growthCanvas = document.getElementById('periodGrowthChart');
    if (growthCanvas && GROWTH_DATA.length > 0) {
        new Chart(growthCanvas, {
            type: 'bar',
            data: {
                labels: GROWTH_DATA.map(function(x) { return x.period; }),
                datasets: [
                    {
                        type: 'bar',
                        label: 'Tổng doanh thu (VNĐ)',
                        data: GROWTH_DATA.map(function(x) { return Number(x.revenue || 0); }),
                        backgroundColor: 'rgba(123, 30, 59, 0.78)',
                        yAxisID: 'y'
                    },
                    {
                        type: 'line',
                        label: 'Tổng lượt đặt bàn',
                        data: GROWTH_DATA.map(function(x) { return Number(x.bookings || 0); }),
                        borderColor: '#C8A26A',
                        backgroundColor: '#C8A26A',
                        tension: 0.3,
                        yAxisID: 'y1'
                    }
                ]
            },
            options: {
                responsive: true,
                plugins: { legend: { position: 'bottom' } },
                scales: {
                    y: { type: 'linear', position: 'left', beginAtZero: true },
                    y1: { type: 'linear', position: 'right', beginAtZero: true, grid: { drawOnChartArea: false } }
                }
            }
        });
    }

    var trendCanvas = document.getElementById('monthlyTrendChart');
    if (trendCanvas && TREND_DATA.length > 0) {
        new Chart(trendCanvas, {
            type: 'line',
            data: {
                labels: TREND_DATA.map(function(x) { return x.month; }),
                datasets: [
                    {
                        label: 'Cầu hôn (Proposals)',
                        data: TREND_DATA.map(function(x) { return Number(x.proposals || 0); }),
                        borderColor: '#7B1E3B',
                        backgroundColor: 'rgba(123, 30, 59, 0.14)',
                        tension: 0.35,
                        fill: true
                    },
                    {
                        label: 'Kỷ niệm (Anniversaries)',
                        data: TREND_DATA.map(function(x) { return Number(x.anniversaries || 0); }),
                        borderColor: '#C8A26A',
                        backgroundColor: 'rgba(200, 162, 106, 0.18)',
                        tension: 0.35,
                        fill: true
                    }
                ]
            },
            options: {
                responsive: true,
                plugins: { legend: { position: 'bottom' } },
                scales: { y: { beginAtZero: true } }
            }
        });
    }
});
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
