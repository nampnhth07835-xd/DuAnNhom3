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
                <c:set var="anFilterQs" value="restaurantId=${restaurantIdFilter}&amp;fromDate=${fromDate}&amp;toDate=${toDate}&amp;channel=${channelFilter}&amp;status=${statusFilter}&amp;range=${isAllTime ? 'all' : ''}"/>
                <%-- Xuat bao cao: nut bam truc tiep gon gang (khong dropdown trong dropdown) --%>
                <div class="an-export-row">
                    <a class="btn btn-outline btn-sm" href="${ctx}/admin/reports?format=xlsx&amp;${anFilterQs}"><i class="fa-solid fa-file-excel" style="color: #15803D;"></i> Excel</a>
                    <a class="btn btn-outline btn-sm" href="${ctx}/admin/reports?format=pdf&amp;${anFilterQs}"><i class="fa-solid fa-file-pdf" style="color: #B91C1C;"></i> PDF</a>
                    <a class="btn btn-outline btn-sm" href="${ctx}/admin/reports?format=print&amp;${anFilterQs}" target="_blank"><i class="fa-solid fa-print"></i> In</a>
                </div>
                <%-- Khoang thoi gian: mac dinh la Hom nay (da bo dong "Mac dinh" trung lap) --%>
                <div class="an-quick">
                    <span class="an-filter-label" title="Bộ lọc đang áp dụng cho chỉ số, biểu đồ, bảng đơn và file xuất">
                        <i class="fa-solid fa-sliders"></i> <c:out value="${filterLabel}"/></span>
                    <span class="an-range-pick"><i class="fa-regular fa-clock"></i>
                        <select class="form-select" aria-label="Chọn nhanh khoảng thời gian" onchange="if (this.value) location.href = this.value;">
                            <c:set var="anyQuick" value="${false}"/>
                            <c:forEach var="qr" items="${quickRanges}">
                                <c:if test="${qr.active}"><c:set var="anyQuick" value="${true}"/></c:if>
                                <c:choose>
                                    <c:when test="${qr.rangeParam == 'all'}">
                                        <option value="${ctx}/admin/analytics?range=all&amp;channel=${channelFilter}&amp;status=${statusFilter}" ${qr.active ? 'selected' : ''}><c:out value="${qr.label}"/></option>
                                    </c:when>
                                    <c:otherwise>
                                        <option value="${ctx}/admin/analytics?fromDate=${qr.from}&amp;toDate=${qr.to}&amp;channel=${channelFilter}&amp;status=${statusFilter}" ${qr.active ? 'selected' : ''}><c:out value="${qr.label}"/></option>
                                    </c:otherwise>
                                </c:choose>
                            </c:forEach>
                            <c:if test="${not isAllTime and (not empty fromDate or not empty toDate) and not anyQuick}"><option value="" selected>Khoảng tự chọn</option></c:if>
                        </select>
                    </span>
                </div>
                <style>
                    .an-export-row { display: inline-flex; gap: 6px; flex-wrap: wrap; align-items: center; }
                    .an-toolbar .an-quick { justify-content: space-between; }
                    .an-range-pick { display: inline-flex; align-items: center; gap: 6px; margin: 0 0 0 auto; color: var(--color-text-muted); }
                    .an-range-pick .form-select { min-height: 34px; padding-top: 4px; padding-bottom: 4px; font-size: .84rem; min-width: 195px; }
                    .an-view-tabs { display: flex; gap: 4px; }
                </style>
            </div>
        </div>

        <div class="flex flex-wrap gap-sm mb-2" id="anFocusBar">
            <button type="button" class="btn btn-primary btn-sm an-focus-btn" data-mode="overview" onclick="setAnalyticsFocus('overview', this)">Bức tranh kinh doanh</button>
            <button type="button" class="btn btn-outline btn-sm an-focus-btn" data-mode="all" onclick="setAnalyticsFocus('all', this)">Xem tất cả chi tiết</button>
        </div>
        <div class="an-detail-tabs mb-3" id="anDetailTabs" style="display: none;">
            <button type="button" class="btn btn-primary btn-sm an-dtab-btn" data-tab="orders" onclick="setAnalyticsDetailTab('orders', this)"><i class="fa-solid fa-receipt"></i> Đơn &amp; so sánh kỳ</button>
            <button type="button" class="btn btn-outline btn-sm an-dtab-btn" data-tab="top" onclick="setAnalyticsDetailTab('top', this)"><i class="fa-solid fa-trophy"></i> Top món &amp; combo</button>
            <button type="button" class="btn btn-outline btn-sm an-dtab-btn" data-tab="trends" onclick="setAnalyticsDetailTab('trends', this)"><i class="fa-solid fa-arrow-trend-up"></i> Xu hướng &amp; KM</button>
            <button type="button" class="btn btn-outline btn-sm an-dtab-btn" data-tab="daily" onclick="setAnalyticsDetailTab('daily', this)"><i class="fa-solid fa-screwdriver-wrench"></i> Theo ngày &amp; công cụ</button>
        </div>
        <style>
            .an-detail-tabs { display: flex; flex-wrap: wrap; gap: 6px; padding: 8px 10px; background: #FFF; border: 1px solid var(--color-border); border-radius: 12px; }
        </style>
        <script>
        var AN_DETAIL_TAB = 'orders';
        function setAnalyticsDetailTab(tab, btn) {
            AN_DETAIL_TAB = tab || 'orders';
            document.querySelectorAll('.an-dtab-btn').forEach(function (b) {
                var active = btn ? (b === btn) : (b.getAttribute('data-tab') === AN_DETAIL_TAB);
                b.className = 'btn ' + (active ? 'btn-primary' : 'btn-outline') + ' btn-sm an-dtab-btn';
            });
            document.querySelectorAll('[data-an-group="detail"]').forEach(function (el) {
                var t = el.getAttribute('data-an-tab') || 'orders';
                el.style.display = (t === AN_DETAIL_TAB) ? '' : 'none';
            });
        }
        function setAnalyticsFocus(mode, btn) {
            document.querySelectorAll('.an-focus-btn').forEach(function (b) {
                b.className = 'btn ' + (b === btn ? 'btn-primary' : 'btn-outline') + ' btn-sm an-focus-btn';
            });
            var showAll = (mode === 'all');
            var dtabs = document.getElementById('anDetailTabs');
            if (dtabs) dtabs.style.display = showAll ? 'flex' : 'none';
            document.querySelectorAll('[data-an-group="overview"]').forEach(function (el) {
                el.style.display = showAll ? 'none' : '';
            });
            document.querySelectorAll('[data-an-group="detail"]').forEach(function (el) {
                if (!showAll) { el.style.display = 'none'; return; }
                var t = el.getAttribute('data-an-tab') || 'orders';
                el.style.display = (t === AN_DETAIL_TAB) ? '' : 'none';
            });
            if (showAll) setAnalyticsDetailTab(AN_DETAIL_TAB);
            if (window.Chart && Chart.instances) {
                setTimeout(function () { Object.values(Chart.instances).forEach(function (c) { c.resize(); }); }, 30);
            }
        }
        document.addEventListener('DOMContentLoaded', function () {
            var firstBtn = document.querySelector('.an-focus-btn[data-mode="overview"]');
            if (firstBtn) setAnalyticsFocus('overview', firstBtn);
        });
        </script>

        <%-- ==================== BUC TRANH KINH DOANH (L'Amour Dining Style) ==================== --%>
        <div class="card mb-3 an-biz-shell" data-an-group="overview">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-chart-line"></i> Bức tranh kinh doanh <small class="text-muted" style="font-weight: 500; font-size: .82rem;">(<c:out value="${activePeriodLabel}"/>)</small></h3>
                <span class="text-muted" style="font-size: 0.78rem;"><i class="fa-regular fa-calendar"></i> <c:out value="${not empty activeSummary.range ? activeSummary.range : listRangeLabel}"/></span>
            </div>
            <div class="card-body" style="display: grid; gap: 18px;">
                <%-- Hang 1: 3 the KPI pastel (Doanh thu · So luong don · Ty le phu ban) --%>
                <div class="an-biz-kpis">
                    <div class="an-kpi-card is-rose">
                        <div class="an-kpi-top">
                            <span>Doanh thu <c:out value="${activePeriodLabel}"/></span>
                            <span class="an-kpi-chip" title="Doanh thu các đơn không hủy (kèm phụ thu &amp; giữ cọc hủy nếu có)">Tổng hóa đơn</span>
                        </div>
                        <div class="an-kpi-main"><fmt:formatNumber value="${activeSummary.revenue}" type="number" groupingUsed="true"/> đ</div>
                        <div class="an-kpi-delta">
                            <c:choose>
                                <c:when test="${empty overviewDelta.revChangePct}"><span class="is-flat">— <c:out value="${not empty overviewDelta.compareLabel ? overviewDelta.compareLabel : 'Chưa có dữ liệu kỳ trước'}"/></span></c:when>
                                <c:when test="${overviewDelta.revChangePct >= 0}"><span class="is-up">▲ ${overviewDelta.revChangePct}%</span> <span><c:out value="${overviewDelta.compareLabel}"/></span></c:when>
                                <c:otherwise><span class="is-down">▼ ${-overviewDelta.revChangePct}%</span> <span><c:out value="${overviewDelta.compareLabel}"/></span></c:otherwise>
                            </c:choose>
                        </div>
                        <div class="an-kpi-rows">
                            <div><span>Thực thu (đã nhận - hoàn)</span><strong><fmt:formatNumber value="${activeSummary.netCollected}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div><span>Giảm giá coupon</span><strong><fmt:formatNumber value="${not empty activeSummary.discountTotal ? activeSummary.discountTotal : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                        </div>
                    </div>

                    <div class="an-kpi-card is-sage">
                        <div class="an-kpi-top">
                            <span>Số lượng đơn <c:out value="${activePeriodLabel}"/></span>
                            <span class="an-kpi-chip">${activeSummary.completed} hoàn tất · ${activeSummary.cancelled} hủy</span>
                        </div>
                        <div class="an-kpi-main">${activeSummary.bookings}</div>
                        <div class="an-kpi-delta">
                            <c:choose>
                                <c:when test="${empty overviewDelta.bkChangePct}"><span class="is-flat">— <c:out value="${not empty overviewDelta.compareLabel ? overviewDelta.compareLabel : 'Chưa có dữ liệu kỳ trước'}"/></span></c:when>
                                <c:when test="${overviewDelta.bkChangePct >= 0}"><span class="is-up">▲ ${overviewDelta.bkChangePct}%</span> <span><c:out value="${overviewDelta.compareLabel}"/></span></c:when>
                                <c:otherwise><span class="is-down">▼ ${-overviewDelta.bkChangePct}%</span> <span><c:out value="${overviewDelta.compareLabel}"/></span></c:otherwise>
                            </c:choose>
                        </div>
                        <div class="an-kpi-rows">
                            <div><span>Trung bình đơn</span><strong><fmt:formatNumber value="${not empty overviewDelta.avgPerBooking ? overviewDelta.avgPerBooking : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div><span>Số khách / đơn (${activeSummary.guests} khách)</span><strong>${not empty overviewDelta.guestsPerBooking ? overviewDelta.guestsPerBooking : 0}</strong></div>
                        </div>
                    </div>

                    <div class="an-kpi-card is-gold">
                        <div class="an-kpi-top">
                            <span>Tỷ lệ phủ bàn</span>
                            <span class="an-kpi-chip is-live"><i class="fa-solid fa-circle"></i> Trực tiếp</span>
                        </div>
                        <div class="an-kpi-main">${floorOccupancy.occupancyPct}%</div>
                        <div class="an-kpi-delta"><span><strong>${floorOccupancy.occupiedTables}/${floorOccupancy.totalTables}</strong> bàn đang sử dụng</span></div>
                        <div class="an-kpi-rows">
                            <div><span>Đơn đang phục vụ (${floorOccupancy.activeBookings})</span><strong><fmt:formatNumber value="${floorOccupancy.activeRevenue}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div><span>Khách đang phục vụ</span><strong>${floorOccupancy.activeGuests}</strong></div>
                        </div>
                    </div>
                </div>

                <%-- Hang 2: 2 bieu do chinh song song (Doanh thu thuan & Luong khach hang) co tab Theo gio / Theo ngay / Theo thu --%>
                <div class="an-biz-charts">
                    <div class="an-subcard">
                        <div class="an-subhead">
                            <div>
                                <div class="an-subtitle">Doanh thu thuần</div>
                                <div class="an-subval" id="bizRevHeading">—</div>
                            </div>
                            <span class="badge badge-neutral" id="bizRevRange"></span>
                        </div>
                        <div class="an-subtabs" data-biz-tabs="rev">
                            <button type="button" class="is-active" data-gran="byHour">Theo giờ</button>
                            <button type="button" data-gran="byDay">Theo ngày</button>
                            <button type="button" data-gran="byWeekday">Theo thứ</button>
                        </div>
                        <div class="an-chart-box"><canvas id="bizRevenueChart"></canvas></div>
                    </div>

                    <div class="an-subcard">
                        <div class="an-subhead">
                            <div>
                                <div class="an-subtitle">Lượng khách hàng</div>
                                <div class="an-subval" id="bizGuestHeading">—</div>
                            </div>
                            <span class="badge badge-neutral" id="bizGuestRange"></span>
                        </div>
                        <div class="an-subtabs" data-biz-tabs="guest">
                            <button type="button" class="is-active" data-gran="byHour">Theo giờ</button>
                            <button type="button" data-gran="byDay">Theo ngày</button>
                            <button type="button" data-gran="byWeekday">Theo thứ</button>
                        </div>
                        <div class="an-chart-box"><canvas id="bizGuestChart"></canvas></div>
                    </div>
                </div>

                <%-- Hang 3: Hieu qua thuc don & dich vu --%>
                <div class="an-biz-menu">
                    <div class="an-menu-head">
                        <strong><i class="fa-solid fa-utensils" style="color: var(--color-primary);"></i> Hiệu quả thực đơn &amp; dịch vụ</strong>
                        <span class="text-muted" style="font-size: 0.78rem;">Tổng hợp theo kỳ đang lọc · Chưa thanh toán: <strong style="color: #8A5A00;"><fmt:formatNumber value="${activeSummary.unpaid}" type="number" groupingUsed="true"/> đ</strong></span>
                    </div>
                    <div class="an-menu-grid">
                        <div class="an-menu-tile">
                            <span class="an-mt-icon" style="background: #F8E8EE; color: #7B1E3B;"><i class="fa-solid fa-bowl-food"></i></span>
                            <div><div class="an-mt-lbl">Combo &amp; Món ăn (${activeSummary.dishesSold} phần)</div><strong><fmt:formatNumber value="${not empty activeSummary.menuRevenue ? activeSummary.menuRevenue : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                        </div>
                        <div class="an-menu-tile">
                            <span class="an-mt-icon" style="background: #FFF6E6; color: #A66E17;"><i class="fa-solid fa-wand-magic-sparkles"></i></span>
                            <div><div class="an-mt-lbl">Trang trí không gian</div><strong><fmt:formatNumber value="${not empty activeSummary.decorRevenue ? activeSummary.decorRevenue : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                        </div>
                        <div class="an-menu-tile">
                            <span class="an-mt-icon" style="background: #EAF4EE; color: #1F6E4A;"><i class="fa-solid fa-cake-candles"></i></span>
                            <div><div class="an-mt-lbl">Bánh sự kiện &amp; Hoa quà</div><strong><fmt:formatNumber value="${not empty activeSummary.cakeGiftRevenue ? activeSummary.cakeGiftRevenue : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                        </div>
                        <div class="an-menu-tile">
                            <span class="an-mt-icon" style="background: #F4EFEA; color: #5C4950;"><i class="fa-solid fa-coins"></i></span>
                            <div><div class="an-mt-lbl">Giá trị TB / món · Tiền cọc</div><strong><fmt:formatNumber value="${not empty overviewDelta.avgPerDish ? overviewDelta.avgPerDish : 0}" type="number" groupingUsed="true"/> đ · <fmt:formatNumber value="${activeSummary.deposits}" type="number" groupingUsed="true"/> đ</strong></div>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <style>
            .an-biz-kpis { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 14px; }
            .an-kpi-card { border-radius: 16px; padding: 16px 18px; border: 1px solid #EDE2DB; display: grid; gap: 6px; }
            .an-kpi-card.is-rose { background: linear-gradient(155deg, #FFF7F9 0%, #FFFFFF 100%); border-color: #F0D9E0; }
            .an-kpi-card.is-sage { background: linear-gradient(155deg, #F3FAF6 0%, #FFFFFF 100%); border-color: #D5EADF; }
            .an-kpi-card.is-gold { background: linear-gradient(155deg, #FFF9EE 0%, #FFFFFF 100%); border-color: #F0E0BE; }
            .an-kpi-top { display: flex; justify-content: space-between; align-items: center; gap: 8px; font-size: .82rem; font-weight: 600; color: #5E4E54; }
            .an-kpi-chip { font-size: .72rem; padding: 2px 8px; border-radius: 999px; background: rgba(123,30,59,.08); color: #7B1E3B; }
            .an-kpi-chip.is-live { background: #E3F5EC; color: #16794B; display: inline-flex; align-items: center; gap: 5px; }
            .an-kpi-chip.is-live i { font-size: .45rem; }
            .an-kpi-main { font-size: 1.65rem; font-weight: 800; color: #24161B; line-height: 1.15; font-variant-numeric: tabular-nums; }
            .an-kpi-card.is-rose .an-kpi-main { color: #7B1E3B; }
            .an-kpi-card.is-sage .an-kpi-main { color: #166B43; }
            .an-kpi-card.is-gold .an-kpi-main { color: #A66E17; }
            .an-kpi-delta { font-size: .78rem; color: #7C6E74; display: flex; gap: 6px; align-items: center; }
            .an-kpi-delta .is-up { color: #166B43; font-weight: 700; }
            .an-kpi-delta .is-down { color: #B42318; font-weight: 700; }
            .an-kpi-rows { margin-top: 6px; padding-top: 8px; border-top: 1px dashed rgba(0,0,0,.08); display: grid; gap: 4px; font-size: .8rem; }
            .an-kpi-rows > div { display: flex; justify-content: space-between; gap: 8px; color: #6E6066; }
            .an-kpi-rows strong { color: #24161B; font-variant-numeric: tabular-nums; }

            .an-biz-charts { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; }
            .an-subcard { border: 1px solid #EDE2DB; border-radius: 16px; padding: 14px 16px; background: #FFF; }
            .an-subhead { display: flex; justify-content: space-between; align-items: flex-start; gap: 10px; margin-bottom: 6px; }
            .an-subtitle { font-size: .82rem; font-weight: 600; color: #7C6E74; }
            .an-subval { font-size: 1.25rem; font-weight: 800; color: #24161B; font-variant-numeric: tabular-nums; }
            .an-subval small { font-weight: 500; font-size: .82rem; color: #7C6E74; }
            .an-subtabs { display: flex; gap: 14px; border-bottom: 1px solid #F1E7E0; margin-bottom: 10px; }
            .an-subtabs button { background: none; border: 0; border-bottom: 2px solid transparent; padding: 6px 2px; font: inherit; font-size: .8rem; font-weight: 600; color: #8A7A80; cursor: pointer; margin-bottom: -1px; }
            .an-subtabs button:hover { color: #7B1E3B; }
            .an-subtabs button.is-active { color: #7B1E3B; border-bottom-color: #7B1E3B; }

            .an-biz-menu { border: 1px solid #EDE2DB; border-radius: 14px; padding: 12px 16px; background: #FCF9F7; }
            .an-menu-head { display: flex; justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap; margin-bottom: 10px; font-size: .88rem; }
            .an-menu-grid { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 12px; }
            .an-menu-tile { display: flex; align-items: center; gap: 10px; background: #FFF; border: 1px solid #EFE5DF; border-radius: 12px; padding: 10px 12px; }
            .an-mt-icon { width: 36px; height: 36px; border-radius: 10px; display: inline-flex; align-items: center; justify-content: center; flex: none; font-size: .92rem; }
            .an-mt-lbl { font-size: .74rem; color: #7C6E74; }
            .an-menu-tile strong { font-size: .9rem; color: #24161B; font-variant-numeric: tabular-nums; }
            @media (max-width: 1080px) { .an-biz-kpis, .an-biz-charts { grid-template-columns: 1fr; } .an-menu-grid { grid-template-columns: repeat(2, minmax(0, 1fr)); } }
            @media (max-width: 560px) { .an-menu-grid { grid-template-columns: 1fr; } }
        </style>

        <%-- ==================== BIEU DO CHUYEN SAU (Doanh thu dich vu & Tang truong) ==================== --%>
        <div class="card mb-3" data-an-group="overview">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-chart-column"></i> Biểu đồ chi tiết dịch vụ &amp; tăng trưởng</h3>
                <span class="text-muted" style="font-size: 0.78rem;">Số liệu thực tế từ hóa đơn (đơn vị trục tung: N = nghìn, Tr = triệu, Tỷ)</span>
            </div>
            <div class="card-body">
                <div class="an-charts" style="grid-template-columns: repeat(2, minmax(0, 1fr));">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-layer-group"></i> Doanh thu theo dịch vụ</h3>
                            <span class="text-muted" style="font-size: .75rem;">Theo kỳ lọc</span></div>
                        <div class="card-body"><div class="an-chart-box"><canvas id="dailyRevenueChart"></canvas></div></div>
                    </div>
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-arrow-trend-up"></i> Tăng trưởng doanh thu &amp; lượt đặt</h3>
                            <span class="text-muted" style="font-size: .75rem;">So sánh giữa các tháng</span></div>
                        <div class="card-body"><div class="an-chart-box"><canvas id="periodGrowthChart"></canvas></div>
                            <div class="text-muted" style="font-size: .75rem; margin-top: 6px;">Cột: Tổng doanh thu từng tháng · Đường: Tổng lượt đặt trong tháng (rê chuột để xem chi tiết).</div></div>
                    </div>
                </div>
            </div>
        </div>

        <div class="an-stack mb-3" data-an-group="detail" data-an-tab="orders">
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0"><i class="fa-solid fa-calendar-day"></i>
                        <c:out value="${not empty ordersHeading ? ordersHeading : 'Đơn hôm nay'}"/>
                        <span class="badge badge-neutral" style="margin-left: 6px;">${fn:length(todayBookings)} đơn</span>
                    </h3>
                    <a href="${ctx}/admin/bookings?bookingDate=${listIsToday ? todayDate : ''}&amp;channel=${channelFilter}&amp;status=${statusFilter}" class="btn btn-ghost btn-sm">Mở quản lý đặt bàn</a>
                </div>
                <div class="table-responsive an-period-table">
                    <table class="data-table">
                        <thead>
                            <tr><th>Mã đơn</th><th>Ngày · Giờ</th><th>Khách</th><th>Bàn</th><th>Trạng thái</th>
                                <th style="text-align: right;">Tổng hóa đơn</th><th style="text-align: right;">Tiền cọc</th><th style="text-align: right;">Đã trả</th><th style="text-align: right;">Chưa thanh toán</th><th></th></tr>
                        </thead>
                        <tbody>
                            <c:if test="${empty todayBookings}">
                                <tr><td colspan="10" class="text-center text-muted" style="padding: 18px;">Không có đơn nào khớp bộ lọc.</td></tr>
                            </c:if>
                            <c:forEach var="tb" items="${todayBookings}">
                                <tr style="${tb.bookingStatus == 'CANCELLED' ? 'opacity: 0.65;' : ''}">
                                    <td><a href="${ctx}/admin/bookings/detail?id=${tb.bookingId}"><c:out value="${tb.bookingCode}"/></a></td>
                                    <td><c:if test="${not listIsToday}"><c:set var="tbd" value="${tb.bookingDate}"/>${fn:substring(tbd, 8, 10)}/${fn:substring(tbd, 5, 7)} · </c:if><c:out value="${tb.displayTime}"/></td>
                                    <td><c:out value="${tb.bookerName}"/></td>
                                    <td>Bàn <c:out value="${tb.tableNumber}"/></td>
                                    <td><c:choose><c:when test="${tb.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info">Đã xác nhận</span></c:when><c:when test="${tb.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold">Đang phục vụ</span></c:when><c:when test="${tb.bookingStatus == 'COMPLETED'}"><span class="badge badge-success">Hoàn tất</span></c:when><c:when test="${tb.bookingStatus == 'CANCELLED'}"><span class="badge badge-danger">Đã hủy</span></c:when><c:otherwise><span class="badge badge-warning">Chờ cọc</span></c:otherwise></c:choose></td>
                                    <td style="text-align: right;">
                                        <c:choose>
                                            <c:when test="${tb.bookingStatus == 'CANCELLED'}">
                                                <s class="text-muted"><fmt:formatNumber value="${tb.totalAmount}" type="number" groupingUsed="true"/></s>
                                                <div class="text-muted" style="font-size: 0.7rem;">không tính doanh thu</div>
                                            </c:when>
                                            <c:otherwise><fmt:formatNumber value="${tb.totalAmount}" type="number" groupingUsed="true"/></c:otherwise>
                                        </c:choose>
                                    </td>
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
        <div class="grid grid-2 mb-3" style="gap: 20px;" data-an-group="detail" data-an-tab="orders">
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
        <div class="grid grid-2 mb-3" style="gap: 20px;" data-an-group="detail" data-an-tab="top">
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
        <div class="grid grid-2 mb-3" style="gap: 20px;" data-an-group="detail" data-an-tab="trends">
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
        <div class="card mb-3" data-an-group="detail" data-an-tab="trends">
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
        <div class="card mb-3" data-an-group="detail" data-an-tab="daily">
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
        <details class="card an-tools" data-an-group="detail" data-an-tab="daily" open>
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
const DAILY_DATA = <c:out value="${not empty dailyChartJson ? dailyChartJson : '[]'}" escapeXml="false"/>;
const GROWTH_DATA = <c:out value="${not empty growthChartJson ? growthChartJson : '[]'}" escapeXml="false"/>;
const PIC_DATA = <c:out value="${not empty pictureChartsJson ? pictureChartsJson : '{}'}" escapeXml="false"/>;

function fmtCompactVnd(v) {
    v = Number(v || 0);
    if (v === 0) return '0';
    if (Math.abs(v) >= 1e9) return (v / 1e9).toFixed(1).replace(/\.0$/, '') + ' Tỷ';
    if (Math.abs(v) >= 1e6) return (v / 1e6).toFixed(1).replace(/\.0$/, '') + ' Tr';
    if (Math.abs(v) >= 1e3) return Math.round(v / 1e3) + ' N';
    return String(Math.round(v));
}
function fmtFullVnd(v) {
    return Math.round(Number(v || 0)).toLocaleString('vi-VN') + ' đ';
}

// [VŨ - R280] Điền nhanh cấu hình mẫu SMTP (Gmail 587 STARTTLS, Gmail 465 SSL, Outlook, Mailtrap)
function applySmtpPreset(host, port, security) {
    document.getElementById('smtpHostInput').value = host;
    document.getElementById('smtpPortInput').value = port;
    document.getElementById('smtpSecInput').value = security;
}

document.addEventListener('DOMContentLoaded', function() {
    if (typeof Chart === 'undefined') return;
    Chart.defaults.font.family = "'Be Vietnam Pro', system-ui, sans-serif";
    Chart.defaults.color = '#7A6C72';

    // 1. Bieu do Tong quan: Doanh thu thuan (Theo gio / Theo ngay / Theo thu)
    var bizRevChart = null, bizGuestChart = null;
    function getGranData(gran) {
        var rows = PIC_DATA[gran] || [];
        var revSum = rows.reduce(function (s, r) { return s + Number(r.revenue || 0); }, 0);
        var bkSum = rows.reduce(function (s, r) { return s + Number(r.bookings || 0); }, 0);
        var gSum = rows.reduce(function (s, r) { return s + Number(r.guests || 0); }, 0);
        return {
            labels: rows.map(function (r) { return r.label; }),
            rev: rows.map(function (r) { return Number(r.revenue || 0); }),
            guests: rows.map(function (r) { return Number(r.guests || 0); }),
            revSum: revSum, bkSum: bkSum, gSum: gSum,
            rangeText: gran === 'byHour' ? (PIC_DATA.hourRangeLabel || '') : (PIC_DATA.dayRangeLabel || '')
        };
    }

    function renderBizRevenue(gran) {
        var c = document.getElementById('bizRevenueChart');
        if (!c) return;
        var d = getGranData(gran);
        var hd = document.getElementById('bizRevHeading'), rg = document.getElementById('bizRevRange');
        if (hd) hd.innerHTML = fmtFullVnd(d.revSum) + ' <small>(' + d.bkSum + ' đơn)</small>';
        if (rg) rg.textContent = d.rangeText;
        if (bizRevChart) bizRevChart.destroy();
        bizRevChart = new Chart(c, {
            type: 'bar',
            data: {
                labels: d.labels.length ? d.labels : ['Chưa có đơn'],
                datasets: [{
                    label: 'Doanh thu thuần',
                    data: d.labels.length ? d.rev : [0],
                    backgroundColor: '#7B1E3B',
                    hoverBackgroundColor: '#9E3B5C',
                    borderRadius: 6,
                    maxBarThickness: 28
                }]
            },
            options: {
                responsive: true, maintainAspectRatio: false,
                plugins: {
                    legend: { display: false },
                    tooltip: { callbacks: { label: function (ctx) { return 'Doanh thu: ' + fmtFullVnd(ctx.parsed.y); } } }
                },
                scales: {
                    x: { grid: { display: false } },
                    y: { beginAtZero: true, ticks: { callback: fmtCompactVnd }, grid: { color: '#F3EAE4' } }
                }
            }
        });
    }

    function renderBizGuests(gran) {
        var c = document.getElementById('bizGuestChart');
        if (!c) return;
        var d = getGranData(gran);
        var hd = document.getElementById('bizGuestHeading'), rg = document.getElementById('bizGuestRange');
        if (hd) hd.textContent = d.gSum + ' lượt khách';
        if (rg) rg.textContent = d.rangeText;
        if (bizGuestChart) bizGuestChart.destroy();
        var ctx2d = c.getContext('2d');
        var grad = ctx2d.createLinearGradient(0, 0, 0, 220);
        grad.addColorStop(0, 'rgba(123, 30, 59, 0.25)');
        grad.addColorStop(1, 'rgba(201, 154, 73, 0.02)');
        bizGuestChart = new Chart(c, {
            type: 'line',
            data: {
                labels: d.labels.length ? d.labels : ['Chưa có khách'],
                datasets: [{
                    label: 'Lượt khách',
                    data: d.labels.length ? d.guests : [0],
                    borderColor: '#7B1E3B',
                    backgroundColor: grad,
                    fill: true,
                    tension: 0.4,
                    pointRadius: 3.5,
                    pointBackgroundColor: '#C99A49',
                    pointBorderColor: '#7B1E3B'
                }]
            },
            options: {
                responsive: true, maintainAspectRatio: false,
                plugins: {
                    legend: { display: false },
                    tooltip: { callbacks: { label: function (ctx) { return ctx.parsed.y + ' khách'; } } }
                },
                scales: {
                    x: { grid: { display: false } },
                    y: { beginAtZero: true, ticks: { precision: 0 }, grid: { color: '#F3EAE4' } }
                }
            }
        });
    }

    document.querySelectorAll('[data-biz-tabs="rev"] button[data-gran]').forEach(function (btn) {
        btn.addEventListener('click', function () {
            document.querySelectorAll('[data-biz-tabs="rev"] button').forEach(function (b) { b.classList.toggle('is-active', b === btn); });
            renderBizRevenue(btn.dataset.gran);
        });
    });
    document.querySelectorAll('[data-biz-tabs="guest"] button[data-gran]').forEach(function (btn) {
        btn.addEventListener('click', function () {
            document.querySelectorAll('[data-biz-tabs="guest"] button').forEach(function (b) { b.classList.toggle('is-active', b === btn); });
            renderBizGuests(btn.dataset.gran);
        });
    });
    renderBizRevenue('byHour');
    renderBizGuests('byHour');

    // 2. Doanh thu theo dich vu (chi hien ngay dd/MM/yyyy, bo ten nha hang)
    var revCanvas = document.getElementById('dailyRevenueChart');
    if (revCanvas) {
        if (!DAILY_DATA.length) {
            revCanvas.parentNode.innerHTML = '<div class="text-muted text-center" style="padding: 84px 12px; font-size: .85rem;">Chưa có doanh thu phát sinh trong khoảng thời gian đang chọn.</div>';
        } else {
            new Chart(revCanvas, {
                type: 'bar',
                data: {
                    labels: DAILY_DATA.map(function(x) { return x.label; }),
                    datasets: [
                        { label: 'Trang trí', data: DAILY_DATA.map(function(x) { return Number(x.decor || 0); }), backgroundColor: '#7B1E3B', borderRadius: 4 },
                        { label: 'Bánh & Quà', data: DAILY_DATA.map(function(x) { return Number(x.cakeGift || 0); }), backgroundColor: '#C99A49', borderRadius: 4 },
                        { label: 'Combo / Menu', data: DAILY_DATA.map(function(x) { return Number(x.combo || 0); }), backgroundColor: '#B5637A', borderRadius: 4 }
                    ]
                },
                options: {
                    responsive: true, maintainAspectRatio: false,
                    plugins: {
                        legend: { position: 'bottom' },
                        tooltip: { callbacks: { label: function (ctx) { return ctx.dataset.label + ': ' + fmtFullVnd(ctx.parsed.y); } } }
                    },
                    scales: {
                        x: { stacked: true, grid: { display: false } },
                        y: { stacked: true, beginAtZero: true, ticks: { callback: fmtCompactVnd }, grid: { color: '#F3EAE4' } }
                    }
                }
            });
        }
    }

    // 3. Tang truong doanh thu & luot dat theo thang (rut gon N/Tr/Ty de khong cat chu so 00.000.000.000)
    var growthCanvas = document.getElementById('periodGrowthChart');
    if (growthCanvas && GROWTH_DATA.length > 0) {
        new Chart(growthCanvas, {
            type: 'bar',
            data: {
                labels: GROWTH_DATA.map(function(x) { return x.period; }),
                datasets: [
                    {
                        type: 'bar',
                        label: 'Tổng doanh thu',
                        data: GROWTH_DATA.map(function(x) { return Number(x.revenue || 0); }),
                        backgroundColor: 'rgba(123, 30, 59, 0.82)',
                        borderRadius: 6,
                        maxBarThickness: 44,
                        yAxisID: 'y'
                    },
                    {
                        type: 'line',
                        label: 'Tổng lượt đặt bàn',
                        data: GROWTH_DATA.map(function(x) { return Number(x.bookings || 0); }),
                        borderColor: '#C99A49',
                        backgroundColor: '#C99A49',
                        tension: 0.3,
                        pointRadius: 4,
                        yAxisID: 'y1'
                    }
                ]
            },
            options: {
                responsive: true, maintainAspectRatio: false,
                layout: { padding: { left: 4, right: 4 } },
                plugins: {
                    legend: { position: 'bottom' },
                    tooltip: {
                        callbacks: {
                            label: function (ctx) {
                                return ctx.dataset.yAxisID === 'y'
                                    ? 'Doanh thu: ' + fmtFullVnd(ctx.parsed.y)
                                    : 'Lượt đặt: ' + ctx.parsed.y + ' đơn';
                            }
                        }
                    }
                },
                scales: {
                    x: { grid: { display: false } },
                    y: { type: 'linear', position: 'left', beginAtZero: true, ticks: { callback: fmtCompactVnd }, grid: { color: '#F3EAE4' } },
                    y1: { type: 'linear', position: 'right', beginAtZero: true, ticks: { precision: 0 }, grid: { drawOnChartArea: false } }
                }
            }
        });
    }
});
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
