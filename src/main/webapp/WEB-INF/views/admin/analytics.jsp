<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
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
        <%-- Thanh loc khoang ngay + xuat bao cao --%>
        <div class="card mb-3" style="overflow: visible;"><%-- visible: menu Xuat bao cao khong bi cat --%>
            <div class="card-body an-toolbar">
                <form method="get" action="${ctx}/admin/analytics" class="an-filter">
                    <input type="hidden" name="restaurantId" value="${restaurantIdFilter}">
                    <span class="an-store"><i class="fa-solid fa-store"></i>
                        <c:out value="${not empty primaryRestaurant ? primaryRestaurant.restaurantName : 'Nhà hàng'}"/></span>
                    <label class="an-field">Từ <input name="fromDate" type="date" class="form-control" value="<c:out value='${fromDate}'/>"></label>
                    <label class="an-field">Đến <input name="toDate" type="date" class="form-control" value="<c:out value='${toDate}'/>"></label>
                    <label class="an-field">Kênh
                        <select name="channel" class="form-select">
                            <option value="">Tất cả</option>
                            <option value="ONLINE" ${channelFilter == 'ONLINE' ? 'selected' : ''}>Online</option>
                            <option value="WALK_IN" ${channelFilter == 'WALK_IN' ? 'selected' : ''}>Khách vãng lai</option>
                            <option value="ADMIN" ${channelFilter == 'ADMIN' ? 'selected' : ''}>Quản trị tạo</option>
                        </select>
                    </label>
                    <label class="an-field">Trạng thái
                        <select name="status" class="form-select">
                            <option value="">Tất cả</option>
                            <option value="COMPLETED" ${statusFilter == 'COMPLETED' ? 'selected' : ''}>Hoàn tất</option>
                            <option value="ARRIVED" ${statusFilter == 'ARRIVED' ? 'selected' : ''}>Đang phục vụ</option>
                            <option value="CONFIRMED" ${statusFilter == 'CONFIRMED' ? 'selected' : ''}>Đã xác nhận</option>
                            <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ xử lý</option>
                            <option value="CANCELLED" ${statusFilter == 'CANCELLED' ? 'selected' : ''}>Đã hủy</option>
                        </select>
                    </label>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-filter"></i> Lọc</button>
                    <a href="${ctx}/admin/analytics" class="btn btn-ghost btn-sm">Đặt lại</a>
                </form>
                <c:set var="anFilterQs" value="restaurantId=${restaurantIdFilter}&amp;fromDate=${fromDate}&amp;toDate=${toDate}&amp;channel=${channelFilter}&amp;status=${statusFilter}"/>
                <%-- Xuat bao cao: 1 nut tha xuong (Excel dang bang 5 sheet / PDF / ban in) --%>
                <details class="an-dd an-export-dd">
                    <summary class="btn btn-success btn-sm"><i class="fa-solid fa-file-arrow-down"></i> Xuất báo cáo <i class="fa-solid fa-chevron-down" style="font-size: .7rem;"></i></summary>
                    <div class="dropdown-panel open">
                        <a class="dropdown-item" href="${ctx}/admin/reports?format=xlsx&amp;${anFilterQs}"><i class="fa-solid fa-file-excel" style="color: #15803D;"></i> Excel (.xlsx)</a>
                        <a class="dropdown-item" href="${ctx}/admin/reports?format=pdf&amp;${anFilterQs}"><i class="fa-solid fa-file-pdf" style="color: #B91C1C;"></i> PDF (.pdf)</a>
                        <a class="dropdown-item" href="${ctx}/admin/reports?format=print&amp;${anFilterQs}" target="_blank"><i class="fa-solid fa-print"></i> Bản in</a>
                    </div>
                </details>
                <%-- Khoang thoi gian: gop "Chon nhanh" va cac tab ky cua Tong quan thanh 1 dropdown --%>
                <div class="an-quick">
                    <span class="an-filter-label" title="Bộ lọc đang áp dụng cho chỉ số, biểu đồ, bảng đơn và file xuất">
                        <i class="fa-solid fa-sliders"></i> <c:out value="${filterLabel}"/></span>
                    <label class="an-range-pick"><i class="fa-regular fa-clock"></i>
                        <select class="form-select" aria-label="Chọn nhanh khoảng thời gian" onchange="if (this.value) location.href = this.value;">
                            <option value="${ctx}/admin/analytics?channel=${channelFilter}&amp;status=${statusFilter}" ${empty fromDate and empty toDate ? 'selected' : ''}>Mặc định (tổng quan hôm nay)</option>
                            <c:set var="anyQuick" value="${false}"/>
                            <c:forEach var="qr" items="${quickRanges}">
                                <c:if test="${qr.active}"><c:set var="anyQuick" value="${true}"/></c:if>
                                <option value="${ctx}/admin/analytics?fromDate=${qr.from}&amp;toDate=${qr.to}&amp;channel=${channelFilter}&amp;status=${statusFilter}" ${qr.active ? 'selected' : ''}><c:out value="${qr.label}"/></option>
                            </c:forEach>
                            <c:if test="${(not empty fromDate or not empty toDate) and not anyQuick}"><option value="" selected>Khoảng tự chọn</option></c:if>
                        </select>
                    </label>
                </div>
                <style>
                    .an-dd { position: relative; }
                    .an-dd > summary { list-style: none; cursor: pointer; }
                    .an-dd > summary::-webkit-details-marker { display: none; }
                    .an-dd:not([open]) .dropdown-panel { display: none; }
                    .an-dd .dropdown-panel { right: 0; left: auto; top: calc(100% + 6px); min-width: 190px; }
                    .an-toolbar .an-quick { justify-content: space-between; }
                    .an-range-pick { display: inline-flex; align-items: center; gap: 6px; margin: 0 0 0 auto; color: var(--color-text-muted); }
                    .an-range-pick .form-select { min-height: 34px; padding-top: 4px; padding-bottom: 4px; font-size: .84rem; min-width: 210px; }
                    .an-view-tabs { display: flex; gap: 4px; }
                </style>
                <script>
                    document.addEventListener('click', function (e) {
                        document.querySelectorAll('details.an-dd[open]').forEach(function (d) { if (!d.contains(e.target)) d.open = false; });
                    });
                </script>
            </div>
        </div>

        <div class="flex flex-wrap gap-sm mb-3" id="anFocusBar">
            <button type="button" class="btn btn-primary btn-sm an-focus-btn" data-mode="overview" onclick="setAnalyticsFocus('overview', this)">Chế độ gọn (Tổng quan)</button>
            <button type="button" class="btn btn-outline btn-sm an-focus-btn" data-mode="all" onclick="setAnalyticsFocus('all', this)">Xem tất cả chi tiết</button>
        </div>
        <script>
        function setAnalyticsFocus(mode, btn) {
            document.querySelectorAll('.an-focus-btn').forEach(function (b) {
                b.className = 'btn ' + (b === btn ? 'btn-primary' : 'btn-outline') + ' btn-sm an-focus-btn';
            });
            var cards = Array.from(document.querySelectorAll('.admin-content > .card, .admin-content > .grid'));
            cards.forEach(function (el, idx) {
                if (idx <= 2) return; // giu bo loc + tong quan + bieu do chinh
                el.style.display = (mode === 'all') ? '' : 'none';
            });
        }
        document.addEventListener('DOMContentLoaded', function () {
            var firstBtn = document.querySelector('.an-focus-btn[data-mode="overview"]');
            if (firstBtn) setAnalyticsFocus('overview', firstBtn);
        });
        </script>

        <%-- Tong quan theo ky: chon ky -> 6 chi so chinh --%>
        <div class="card mb-3">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-chart-simple"></i> Tổng quan</h3>
                <%-- Ky thoi gian chon o o "Khoang thoi gian" tren thanh loc; Tong quan gom 2 phan: So lieu / Bieu do --%>
                <div class="an-tabs" role="tablist">
                    <button type="button" class="an-tab an-view-tab active" data-view="stats" onclick="selectOverviewView('stats')"><i class="fa-solid fa-table-cells-large"></i> Số liệu</button>
                    <button type="button" class="an-tab an-view-tab" data-view="charts" onclick="selectOverviewView('charts')"><i class="fa-solid fa-chart-column"></i> Biểu đồ</button>
                </div>
            </div>
            <div class="card-body">
                <div class="an-view" data-view="stats">
                <c:set var="anPanelKey" value="${not empty fromDate or not empty toDate ? 'custom' : 'today'}"/>
                <c:forEach var="ps" items="${periodSummaries}">
                    <c:if test="${ps.key == anPanelKey}">
                    <div class="an-panel" data-period="${ps.key}">
                        <div class="an-range"><i class="fa-regular fa-calendar"></i> <c:out value="${ps.range}"/></div>
                        <div class="stat-grid">
                            <div class="stat-tile">
                                <span class="stat-icon" style="background: var(--color-primary-soft); color: var(--color-primary);"><i class="fa-solid fa-sack-dollar"></i></span>
                                <div>
                                    <div class="stat-label">Doanh thu</div>
                                    <div class="stat-value"><fmt:formatNumber value="${ps.revenue}" type="number" groupingUsed="true"/> đ</div>
                                </div>
                            </div>
                            <div class="stat-tile">
                                <span class="stat-icon" style="background: var(--color-success-bg); color: var(--color-success);"><i class="fa-solid fa-wallet"></i></span>
                                <div>
                                    <div class="stat-label">Thực thu</div>
                                    <div class="stat-value" style="color: var(--color-success);"><fmt:formatNumber value="${ps.netCollected}" type="number" groupingUsed="true"/> đ</div>
                                    <c:if test="${ps.refunded > 0}"><div class="stat-sub">Đã hoàn <fmt:formatNumber value="${ps.refunded}" type="number" groupingUsed="true"/> đ</div></c:if>
                                </div>
                            </div>
                            <div class="stat-tile">
                                <span class="stat-icon" style="background: var(--color-warning-bg); color: var(--color-warning);"><i class="fa-solid fa-hourglass-half"></i></span>
                                <div>
                                    <div class="stat-label">Chưa thanh toán</div>
                                    <div class="stat-value" style="color: var(--color-warning);"><fmt:formatNumber value="${ps.unpaid}" type="number" groupingUsed="true"/> đ</div>
                                </div>
                            </div>
                            <div class="stat-tile">
                                <span class="stat-icon" style="background: var(--color-info-bg); color: var(--color-info);"><i class="fa-solid fa-piggy-bank"></i></span>
                                <div>
                                    <div class="stat-label">Tiền cọc đã nhận</div>
                                    <div class="stat-value"><fmt:formatNumber value="${ps.deposits}" type="number" groupingUsed="true"/> đ</div>
                                </div>
                            </div>
                            <div class="stat-tile">
                                <span class="stat-icon" style="background: var(--color-accent-soft); color: var(--color-accent-dark);"><i class="fa-solid fa-calendar-check"></i></span>
                                <div>
                                    <div class="stat-label">Số đơn</div>
                                    <div class="stat-value">${ps.bookings}</div>
                                    <div class="stat-sub"><span style="color: var(--color-success);">${ps.completed} hoàn tất</span> · <span style="color: var(--color-danger);">${ps.cancelled} hủy</span></div>
                                </div>
                            </div>
                            <div class="stat-tile">
                                <span class="stat-icon" style="background: var(--color-surface-alt); color: var(--color-text-muted);"><i class="fa-solid fa-user-group"></i></span>
                                <div>
                                    <div class="stat-label">Số khách</div>
                                    <div class="stat-value">${ps.guests}</div>
                                </div>
                            </div>
                        </div>
                    </div>
                    </c:if>
                </c:forEach>

                <div class="an-quality">
                    <div><span class="text-muted">Chi tiêu TB / cặp</span>
                        <strong><fmt:formatNumber value="${not empty kpis.avgSpendingPerCouple ? kpis.avgSpendingPerCouple : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                    <div><span class="text-muted">Tỷ lệ hủy</span>
                        <strong style="color: var(--color-danger);">${not empty kpis.cancellationRate ? kpis.cancellationRate : 0}%</strong></div>
                    <div><span class="text-muted">Điểm hài lòng</span>
                        <strong><fmt:formatNumber value="${not empty kpis.avgRating ? kpis.avgRating : 0}" maxFractionDigits="2"/> ★</strong></div>
                    <div><span class="text-muted">Khiếu nại đang mở</span>
                        <strong>${not empty kpis.openComplaints ? kpis.openComplaints : 0}</strong></div>
                </div>
                </div>

                <%-- Bieu do: doanh thu theo dich vu, tang truong theo ky, xu huong dat theo gio --%>
                <div class="an-view" data-view="charts" hidden>
                    <div class="an-charts">
                        <div class="card">
                            <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chart-column"></i> Doanh thu theo dịch vụ</h3></div>
                            <div class="card-body"><div class="an-chart-box"><canvas id="dailyRevenueChart"></canvas></div></div>
                        </div>
                        <div class="card">
                            <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-arrow-trend-up"></i> Tăng trưởng doanh thu &amp; lượt đặt</h3></div>
                            <div class="card-body"><div class="an-chart-box"><canvas id="periodGrowthChart"></canvas></div></div>
                        </div>
                        <div class="card">
                            <div class="card-header"><h3 class="mb-0"><i class="fa-regular fa-clock"></i> Xu hướng đặt theo giờ</h3>
                                <span class="text-muted" style="font-size: 0.76rem;"><c:out value="${hourChartRange}"/></span></div>
                            <div class="card-body"><div class="an-chart-box"><canvas id="hourTrendChart"></canvas></div>
                                <div id="hourTrendNote" class="text-muted" style="font-size: 0.78rem; margin-top: 6px;"></div></div>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <div class="an-stack mb-3">
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0"><i class="fa-solid fa-calendar-day"></i>
                        <c:choose>
                            <c:when test="${listIsToday}">Đơn hôm nay</c:when>
                            <c:otherwise>Đơn trong kỳ (<c:out value="${listRangeLabel}"/>)</c:otherwise>
                        </c:choose>
                        <span class="badge badge-neutral" style="margin-left: 6px;">${fn:length(todayBookings)} đơn</span>
                    </h3>
                    <a href="${ctx}/admin/bookings?bookingDate=${listIsToday ? todayDate : ''}&amp;channel=${channelFilter}&amp;status=${statusFilter}" class="btn btn-ghost btn-sm">Mở quản lý đặt bàn</a>
                </div>
                <div class="table-responsive an-period-table">
                    <table class="data-table">
                        <thead>
                            <tr><th>Mã đơn</th><th>Ngày · Giờ</th><th>Khách</th><th>Bàn</th><th>Trạng thái</th>
                                <th style="text-align: right;">Tổng</th><th style="text-align: right;">Tiền cọc</th><th style="text-align: right;">Đã trả</th><th style="text-align: right;">Chưa thanh toán</th><th></th></tr>
                        </thead>
                        <tbody>
                            <c:if test="${empty todayBookings}">
                                <tr><td colspan="10" class="text-center text-muted" style="padding: 18px;">Không có đơn nào khớp bộ lọc.</td></tr>
                            </c:if>
                            <c:forEach var="tb" items="${todayBookings}">
                                <tr style="${tb.bookingStatus == 'CANCELLED' ? 'opacity: 0.55;' : ''}">
                                    <td><a href="${ctx}/admin/bookings/detail?id=${tb.bookingId}"><c:out value="${tb.bookingCode}"/></a></td>
                                    <td><c:if test="${not listIsToday}"><c:set var="tbd" value="${tb.bookingDate}"/>${fn:substring(tbd, 8, 10)}/${fn:substring(tbd, 5, 7)} · </c:if><c:out value="${tb.displayTime}"/></td>
                                    <td><c:out value="${tb.bookerName}"/></td>
                                    <td>Bàn <c:out value="${tb.tableNumber}"/></td>
                                    <td><c:choose><c:when test="${tb.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info">Đã xác nhận</span></c:when><c:when test="${tb.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold">Đang phục vụ</span></c:when><c:when test="${tb.bookingStatus == 'COMPLETED'}"><span class="badge badge-success">Hoàn tất</span></c:when><c:when test="${tb.bookingStatus == 'CANCELLED'}"><span class="badge badge-danger">Đã hủy</span></c:when><c:otherwise><span class="badge badge-warning">Chờ cọc</span></c:otherwise></c:choose></td>
                                    <td style="text-align: right;"><fmt:formatNumber value="${tb.totalAmount}" type="number" groupingUsed="true"/></td>
                                    <td style="text-align: right;"><fmt:formatNumber value="${tb.depositAmount}" type="number" groupingUsed="true"/></td>
                                    <td style="text-align: right; color: var(--color-success);"><fmt:formatNumber value="${tb.totalPaid}" type="number" groupingUsed="true"/></td>
                                    <td style="text-align: right; color: #8A5A00;"><strong><fmt:formatNumber value="${tb.bookingStatus == 'CANCELLED' ? 0 : tb.remainingAmount}" type="number" groupingUsed="true"/></strong></td>
                                    <td><a href="${ctx}/admin/bookings/detail?id=${tb.bookingId}" class="btn btn-outline btn-sm btn-detail" title="Mở chi tiết đơn"><i class="fa-regular fa-file-lines"></i> Chi tiết</a></td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0"><i class="fa-solid fa-calendar-week"></i> So sánh các kỳ</h3>
                    <span class="text-muted" style="font-size: 0.78rem;" title="Doanh thu: hóa đơn các đơn không hủy theo ngày hẹn + phí hủy giữ lại. Thực thu: tiền nhận trong kỳ trừ tiền đã hoàn."><i class="fa-regular fa-circle-question"></i> Cách tính</span>
                </div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Kỳ</th>
                                <th style="text-align: right;">Số đơn</th>
                                <th style="text-align: right;">Hoàn tất / hủy</th>
                                <th style="text-align: right;">Doanh thu</th>
                                <th style="text-align: right;">Đã nhận</th>
                                <th style="text-align: right;">Trong đó cọc</th>
                                <th style="text-align: right;">Đã hoàn</th>
                                <th style="text-align: right;">Thực thu</th>
                                <th style="text-align: right;">Chưa thanh toán</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:forEach var="ps" items="${periodSummaries}">
                                <tr style="${ps.key == 'today' or ps.key == 'custom' ? 'background: var(--color-bg-soft);' : ''}">
                                    <td><strong><c:out value="${ps.label}"/></strong><div class="text-muted" style="font-size: 0.74rem;"><c:out value="${ps.range}"/></div></td>
                                    <td style="text-align: right;">${ps.bookings}<div class="text-muted" style="font-size: 0.72rem;">${ps.guests} khách</div></td>
                                    <td style="text-align: right;"><span style="color: var(--color-success);">${ps.completed}</span> / <span style="color: var(--color-danger);">${ps.cancelled}</span></td>
                                    <td style="text-align: right;"><strong><fmt:formatNumber value="${ps.revenue}" type="number" groupingUsed="true"/></strong></td>
                                    <td style="text-align: right;"><fmt:formatNumber value="${ps.collected}" type="number" groupingUsed="true"/><div class="text-muted" style="font-size: 0.72rem;">${ps.txCount} GD</div></td>
                                    <td style="text-align: right;"><fmt:formatNumber value="${ps.deposits}" type="number" groupingUsed="true"/></td>
                                    <td style="text-align: right; color: var(--color-danger);"><fmt:formatNumber value="${ps.refunded}" type="number" groupingUsed="true"/></td>
                                    <td style="text-align: right; color: var(--color-success);"><strong><fmt:formatNumber value="${ps.netCollected}" type="number" groupingUsed="true"/></strong></td>
                                    <td style="text-align: right; color: #8A5A00;"><fmt:formatNumber value="${ps.unpaid}" type="number" groupingUsed="true"/></td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>



        <%-- [VŨ - R274 & R277] Hàng 2: Tỷ lệ Trạng thái đơn đặt bàn (R274) và Điểm hài lòng khách hàng 5 tiêu chí (R277) --%>
        <div class="grid grid-2 mb-3" style="gap: 20px;">
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chart-pie"></i> Tỷ lệ trạng thái đơn đặt bàn theo nhà hàng</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Nhà hàng</th>
                                <th>Tổng</th>
                                <th>Chờ / XN / đến</th>
                                <th>Hoàn tất</th>
                                <th>Hủy</th>
                                <th>Tỷ lệ HT / hủy</th>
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
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-face-smile-beam" style="color: var(--color-accent-dark);"></i> Mức độ hài lòng khách hàng theo nhà hàng</h3></div>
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
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-trophy" style="color: var(--color-accent-dark);"></i> Top 10 combo &amp; món ăn bán chạy nhất</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Nhà hàng / combo</th>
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
                                            <td><span class="badge badge-neutral"><c:out value="${CodeLabels.of(cb.comboType)}"/></span></td>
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
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-bowl-food" style="color: var(--color-primary);"></i> Top 10 món ăn lẻ gọi thêm phổ biến</h3></div>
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
                                    <tr><td colspan="4" class="text-center text-muted" style="padding: 20px;">Chưa có dữ liệu món lẻ gọi thêm từ các đơn đặt bàn.</td></tr>
                                </c:when>
                                <c:otherwise>
                                    <c:forEach var="ex" items="${topExtraItems}">
                                        <tr>
                                            <td>
                                                <strong><c:out value="${ex.itemName}"/></strong>
                                                <div class="text-muted" style="font-size: 0.76rem;"><c:out value="${ex.restaurantName}"/> · ${ex.orderCount} đơn</div>
                                            </td>
                                            <td><span class="badge badge-neutral"><c:out value="${CodeLabels.of(ex.category)}"/></span></td>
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
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chart-line"></i> Xu hướng cầu hôn, kỷ niệm &amp; chủ đề hot</h3></div>
                <div class="card-body">
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead><tr><th>Tháng</th><th>Chủ đề hot</th><th>Combo hot</th><th>Cầu hôn</th><th>Kỷ niệm</th></tr></thead>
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
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-ticket" style="color: var(--color-primary);"></i> Hiệu quả khuyến mãi &amp; mã giảm giá</h3></div>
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
                                ${not empty promoStats.activeCouponsCount ? promoStats.activeCouponsCount : 0} coupon · ${not empty promoStats.activePromoCombos ? promoStats.activePromoCombos : 0} combo KM
                            </strong>
                            <div class="text-muted" style="font-size: 0.74rem;">Đang hoạt động trên hệ thống</div>
                        </div>
                    </div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead><tr><th>Mã coupon</th><th>Mức giảm</th><th>Đơn tối thiểu</th><th>Còn lượt</th><th>Trạng thái</th></tr></thead>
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
            <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-calendar-days"></i> Bảng so sánh tăng trưởng doanh thu &amp; lượt đặt theo kỳ năm / tháng</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Nhà hàng</th>
                            <th>Kỳ</th>
                            <th>Tổng lượt đặt</th>
                            <th>Hoàn tất / hủy</th>
                            <th>Tổng doanh thu</th>
                            <th>TB hóa đơn</th>
                            <th>Tăng trưởng DT</th>
                            <th>Tăng trưởng đơn</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty periodGrowth}">
                                <tr><td colspan="8" class="text-center text-muted" style="padding: 20px;">Chưa có dữ liệu kỳ. Bấm <strong>Đồng bộ dữ liệu thực tế</strong> để tổng hợp.</td></tr>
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
            <div class="card-header"><h3 class="mb-0">Báo cáo doanh thu chi tiết theo ngày &amp; nhà hàng</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Ngày</th>
                            <th>Nhà hàng</th>
                            <th>Đơn (tổng/HT/hủy)</th>
                            <th>Tỷ lệ hủy</th>
                            <th>Phòng riêng</th>
                            <th>DT trang trí</th>
                            <th>DT bánh &amp; quà</th>
                            <th>DT combo</th>
                            <th>Tổng doanh thu</th>
                            <th>TB / cặp đôi</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty dailyStats}">
                                <tr><td colspan="10" class="text-center text-muted" style="padding: 24px;">Chưa có dữ liệu thống kê ngày. Hãy bấm <strong>Đồng bộ dữ liệu thực tế</strong>.</td></tr>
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

        <%-- Cong cu he thong: dong bo, email bao cao, job ngam, SMTP --%>
        <details class="card an-tools">
            <summary class="card-header"><h3 class="mb-0"><i class="fa-solid fa-screwdriver-wrench"></i> Công cụ hệ thống</h3><i class="fa-solid fa-chevron-down"></i></summary>
            <div class="card-body">
                <div class="flex flex-wrap gap-sm mb-2">
            <form method="post" action="${ctx}/admin/analytics" style="display: inline;">
                <input type="hidden" name="action" value="sync">
                <button type="submit" class="btn btn-primary btn-sm">
                    <i class="fa-solid fa-arrows-rotate"></i> Đồng bộ dữ liệu thực tế
                </button>
            </form>
            <form method="post" action="${ctx}/admin/analytics" style="display: inline;">
                <input type="hidden" name="action" value="sendEmailReport">
                <button type="submit" class="btn btn-gold btn-sm">
                    <i class="fa-solid fa-envelope-open-text"></i> Gửi email báo cáo cho quản lý
                </button>
            </form>
            <form method="post" action="${ctx}/admin/analytics" style="display: inline;">
                <input type="hidden" name="action" value="runAllJobs">
                <button type="submit" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-robot"></i> Chạy tất cả job ngầm
                </button>
            </form>
                </div>
                <%-- [VŨ - R208, R279, R280] Hàng 7: Bảng trạng thái 3 Job ngầm tự động (trái) & Form cấu hình SMTP gửi Email thật + Nhật ký gửi (phải) --%>
                <div class="grid grid-2" style="gap: 20px;">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-gears"></i> Trạng thái các job ngầm tự động</h3></div>
                        <div class="table-responsive">
                            <table class="data-table">
                                <thead><tr><th>Mã job</th><th>Nhiệm vụ</th><th>Chu kỳ</th><th>Lần chạy cuối &amp; kết quả</th></tr></thead>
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
                            <h3 class="mb-0"><i class="fa-solid fa-envelope"></i> Cấu hình SMTP thật &amp; Nhật ký email báo cáo</h3>
                            <div class="flex gap-sm">
                                <span class="badge ${mailConfig.ready ? 'badge-success' : 'badge-warning'}">
                                    <c:choose>
                                        <c:when test="${mailConfig.ready}">SMTP sẵn sàng (<c:out value="${mailConfig.host}"/>:${mailConfig.port} · <c:out value="${mailConfig.security}"/>)</c:when>
                                        <c:otherwise>Chưa nhập tài khoản / app password SMTP</c:otherwise>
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
                                    <strong style="font-size: 0.86rem;"><i class="fa-solid fa-server"></i> Thiết lập máy chủ SMTP gửi email HTML thật:</strong>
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
                                        <label class="form-label" style="font-size: 0.76rem;">SMTP host (VD: smtp.gmail.com)</label>
                                        <input id="smtpHostInput" name="smtpHost" type="text" autocomplete="off" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${smtpHostVal}'/>" placeholder="smtp.gmail.com" required>
                                    </div>
                                    <div>
                                        <label class="form-label" style="font-size: 0.76rem;">Port (587 hoặc 465)</label>
                                        <input id="smtpPortInput" name="smtpPort" type="number" min="1" max="65535" autocomplete="off" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="${smtpPortVal}" required>
                                    </div>
                                    <div>
                                        <label class="form-label" style="font-size: 0.76rem;">Bảo mật (TLS/SSL)</label>
                                        <select id="smtpSecInput" name="smtpSecurity" class="form-select" style="padding: 5px 8px; font-size: 0.82rem;">
                                            <option value="STARTTLS" ${mailConfig.security == 'STARTTLS' ? 'selected' : ''}>STARTTLS (khuyên dùng - 587)</option>
                                            <option value="SSL" ${mailConfig.security == 'SSL' ? 'selected' : ''}>SSL / SMTPS (465)</option>
                                            <option value="NONE" ${mailConfig.security == 'NONE' ? 'selected' : ''}>Không mã hóa (relay nội bộ 25/1025)</option>
                                        </select>
                                    </div>
                                </div>
        
                                <div class="grid grid-2 mb-2" style="gap: 8px;">
                                    <div>
                                        <label class="form-label" style="font-size: 0.76rem;">Email gửi</label>
                                        <input name="smtpUsername" type="email" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${mailConfig.username}'/>" placeholder="tenban@gmail.com">
                                    </div>
                                    <div>
                                        <label class="form-label" style="font-size: 0.76rem;">App password 16 ký tự ${mailConfig.hasPassword ? '(Đã lưu — để trống nếu giữ nguyên)' : ''}</label>
                                        <input name="smtpPassword" type="password" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" placeholder="xxxx xxxx xxxx xxxx" autocomplete="new-password">
                                    </div>
                                </div>
        
                                <div class="grid grid-2 mb-2" style="gap: 8px;">
                                    <div>
                                        <label class="form-label" style="font-size: 0.76rem;">Email nhận cố định (tùy chọn)</label>
                                        <input name="smtpOverrideRecipient" type="text" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${mailConfig.overrideRecipient}'/>" placeholder="Để trống = gửi tới tất cả Quản lý">
                                    </div>
                                    <div>
                                        <label class="form-label" style="font-size: 0.76rem;">Email gửi thử ngay</label>
                                        <input name="testEmail" type="email" class="form-control" style="padding: 5px 8px; font-size: 0.82rem;" value="<c:out value='${mailConfig.username}'/>" placeholder="email-cua-ban@gmail.com">
                                    </div>
                                </div>
        
                                <div class="flex-between flex-wrap gap-sm">
                                    <span class="text-muted" style="font-size: 0.74rem;">
                                        Gmail cần bật xác minh 2 bước &amp; tạo app password tại <code>myaccount.google.com/apppasswords</code>.
                                    </span>
                                    <div class="flex gap-sm">
                                        <button type="submit" class="btn btn-outline btn-sm">Lưu cấu hình</button>
                                        <button type="submit" name="sendTestNow" value="1" class="btn btn-primary btn-sm">
                                            <i class="fa-solid fa-paper-plane"></i> Lưu &amp; gửi thử email thật
                                        </button>
                                    </div>
                                </div>
                            </form>
        
                            <div class="mb-2" style="font-size: 0.82rem;">
                                <strong>Danh sách quản lý nhận báo cáo:</strong>
                                <div class="flex flex-wrap gap-sm mt-1">
                                    <c:forEach var="adm" items="${adminRecipients}">
                                        <span class="badge badge-neutral"><c:out value="${adm.fullName}"/> (&lt;<c:out value="${adm.email}"/>&gt;)</span>
                                    </c:forEach>
                                </div>
                            </div>
                            <div class="table-responsive">
                                <table class="data-table">
                                    <thead><tr><th>Thời gian</th><th>Nguồn</th><th>Chế độ &amp; kết quả</th></tr></thead>
                                    <tbody>
                                        <c:choose>
                                            <c:when test="${empty emailDispatchHistory}">
                                                <tr><td colspan="3" class="text-center text-muted">Chưa có đợt gửi nào trong phiên này. Hãy nhập Gmail + app password rồi bấm <strong>Lưu &amp; gửi thử email thật</strong>.</td></tr>
                                            </c:when>
                                            <c:otherwise>
                                                <c:forEach var="em" items="${emailDispatchHistory}">
                                                    <tr>
                                                        <td style="white-space: nowrap; font-size: 0.78rem;"><c:out value="${em.sentAt}"/></td>
                                                        <td>
                                                            <span class="badge ${em.success ? 'badge-success' : 'badge-danger'}"><c:out value="${CodeLabels.of(em.triggerSource)}"/></span>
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
                            <div id="customer-email-log" style="margin-top: 16px;">
                                <h4 style="font-size: 0.95rem; margin-bottom: 4px;"><i class="fa-solid fa-paper-plane"></i> Nhật ký email gửi khách (xác nhận đặt bàn, nhắc lịch, hủy đơn, OTP...)</h4>
                                <div class="text-muted" style="font-size: 0.78rem; margin-bottom: 6px;">100 email gần nhất từ lúc khởi động máy chủ. Dòng đỏ là lỗi: đọc cột lý do (lời từ máy chủ Gmail) để biết vì sao khách không nhận được.
                                    Dòng xanh nghĩa là Gmail đã nhận thư - nếu khách vẫn không thấy, nhờ khách xem mục <strong>Thư rác (Spam)</strong> / <strong>Quảng cáo</strong>.</div>
                                <div class="table-responsive">
                                    <table class="data-table">
                                        <thead><tr><th>Thời gian</th><th>Người nhận</th><th>Tiêu đề</th><th>Kết quả</th></tr></thead>
                                        <tbody>
                                            <c:choose>
                                                <c:when test="${empty customerEmailLog}">
                                                    <tr><td colspan="4" class="text-center text-muted">Chưa có email nào được gửi cho khách kể từ lần khởi động này.</td></tr>
                                                </c:when>
                                                <c:otherwise>
                                                    <c:forEach var="ml" items="${customerEmailLog}">
                                                        <tr>
                                                            <td style="white-space: nowrap; font-size: 0.78rem;"><c:out value="${ml.sentAt}"/></td>
                                                            <td style="font-size: 0.8rem;"><c:out value="${ml.to}"/></td>
                                                            <td style="font-size: 0.8rem;"><c:out value="${ml.subject}"/></td>
                                                            <td style="font-size: 0.78rem;">
                                                                <span class="badge ${ml.success ? 'badge-success' : 'badge-danger'}">${ml.success ? 'Đã gửi' : 'Không gửi được'}</span>
                                                                <c:if test="${not empty ml.error}"><div class="text-muted"><c:out value="${ml.error}"/></div></c:if>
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
                </div>
            </div>
        </details>
    </main>
</div>

<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.3/dist/chart.umd.min.js"></script>
<script>
// [VŨ - R275, R276, R283] Dữ liệu JSON do AdminAnalyticsServlet truyền sang để vẽ 3 biểu đồ Chart.js
const DAILY_DATA = <c:out value="${not empty dailyChartJson ? dailyChartJson : '[]'}" escapeXml="false"/>;
const TREND_DATA = <c:out value="${not empty trendChartJson ? trendChartJson : '[]'}" escapeXml="false"/>;
const GROWTH_DATA = <c:out value="${not empty growthChartJson ? growthChartJson : '[]'}" escapeXml="false"/>;

// Tong quan: chuyen giua So lieu va Bieu do (nho lua chon trong phien)
function selectOverviewView(view) {
    document.querySelectorAll('.an-view-tab').forEach(function (b) { b.classList.toggle('active', b.dataset.view === view); });
    document.querySelectorAll('.an-view').forEach(function (p) { p.hidden = p.dataset.view !== view; });
    try { sessionStorage.setItem('anOverviewView', view); } catch (e) { /* bo qua */ }
    // Bieu do ve luc dang an co kich thuoc 0 -> ve lai theo khung that khi hien
    if (view === 'charts' && window.Chart && Chart.instances) Object.values(Chart.instances).forEach(function (c) { c.resize(); });
}
const HOUR_DATA = <c:out value="${not empty hourChartJson ? hourChartJson : '[]'}" escapeXml="false"/>;
document.addEventListener('DOMContentLoaded', function () {
    var v = null;
    try { v = sessionStorage.getItem('anOverviewView'); } catch (e) { /* bo qua */ }
    if (v === 'charts') selectOverviewView('charts');
});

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
                responsive: true, maintainAspectRatio: false,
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
                responsive: true, maintainAspectRatio: false,
                plugins: { legend: { position: 'bottom' } },
                scales: {
                    y: { type: 'linear', position: 'left', beginAtZero: true },
                    y1: { type: 'linear', position: 'right', beginAtZero: true, grid: { drawOnChartArea: false } }
                }
            }
        });
    }

    // Xu huong dat theo gio den: cot = so don, duong = so khach; to dam gio cao diem
    var hourCanvas = document.getElementById('hourTrendChart');
    if (hourCanvas) {
        var byHour = {};
        HOUR_DATA.forEach(function (x) { byHour[Number(x.hour)] = x; });
        var hours = HOUR_DATA.map(function (x) { return Number(x.hour); });
        var hFrom = hours.length ? Math.min.apply(null, hours) : 10, hTo = hours.length ? Math.max.apply(null, hours) : 22;
        var labels = [], bookings = [], guests = [];
        for (var hh = hFrom; hh <= hTo; hh++) {
            labels.push((hh < 10 ? '0' : '') + hh + 'h');
            bookings.push(byHour[hh] ? Number(byHour[hh].bookings) : 0);
            guests.push(byHour[hh] ? Number(byHour[hh].guests) : 0);
        }
        var peak = Math.max.apply(null, bookings.concat([0]));
        var note = document.getElementById('hourTrendNote');
        if (!HOUR_DATA.length) {
            if (note) note.textContent = 'Chưa có đơn đặt bàn trong khoảng này.';
        } else {
            var peakHours = labels.filter(function (l, i) { return bookings[i] === peak && peak > 0; });
            if (note) note.textContent = 'Giờ cao điểm: ' + peakHours.join(', ') + ' (' + peak + ' đơn). Không tính đơn đã hủy.';
            new Chart(hourCanvas, {
                type: 'bar',
                data: {
                    labels: labels,
                    datasets: [
                        {
                            type: 'bar', label: 'Số đơn', data: bookings, yAxisID: 'y',
                            backgroundColor: bookings.map(function (v) { return v === peak ? '#7B1E3B' : 'rgba(123, 30, 59, 0.35)'; }),
                            borderRadius: 4
                        },
                        {
                            type: 'line', label: 'Số khách', data: guests, yAxisID: 'y1',
                            borderColor: '#C8A26A', backgroundColor: '#C8A26A', tension: 0.35, pointRadius: 3
                        }
                    ]
                },
                options: {
                    responsive: true, maintainAspectRatio: false,
                    plugins: { legend: { position: 'bottom' } },
                    scales: {
                        y: { beginAtZero: true, ticks: { precision: 0 }, title: { display: true, text: 'Đơn' } },
                        y1: { beginAtZero: true, position: 'right', grid: { drawOnChartArea: false }, ticks: { precision: 0 }, title: { display: true, text: 'Khách' } }
                    }
                }
            });
        }
    }
});
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
