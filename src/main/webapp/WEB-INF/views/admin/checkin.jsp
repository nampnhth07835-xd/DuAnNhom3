<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content" data-soft-region>
        <c:set var="mdStr"><c:out value="${mapDate}"/></c:set>
        <c:set var="mapDateLabel" value="${fn:length(mdStr) == 10 ? fn:substring(mdStr, 8, 10).concat('/').concat(fn:substring(mdStr, 5, 7)) : mdStr}"/>

        <%-- 1. Tim khach den + dat ban moi --%>
        <div class="card">
            <div class="card-body ck-toolbar">
                <form method="get" action="${ctx}${bookingListPath}" class="ck-search">
                    <label class="form-label" for="ckKeyword">Khách đến quầy: tìm theo số điện thoại hoặc mã đơn</label>
                    <div class="ck-search-row">
                        <input id="ckKeyword" name="keyword" type="search" class="form-control" autocomplete="off" autofocus
                               value="<c:out value='${keyword}'/>" placeholder="VD: 0901234567 hoặc BK2612...">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Tìm</button>
                        <c:if test="${not empty keyword}">
                            <a href="${ctx}${bookingListPath}" class="btn btn-ghost" title="Bỏ tìm"><i class="fa-solid fa-xmark"></i></a>
                        </c:if>
                    </div>
                </form>
                <a href="${ctx}${portalBase}/bookings/new" class="btn btn-primary">
                    <i class="fa-solid fa-plus"></i> ${portal == 'staff' ? 'Khách vãng lai: đặt bàn nhanh' : 'Đặt bàn cho khách'}
                </a>
            </div>
        </div>

        <%-- 2. Ket qua tim kiem --%>
        <c:if test="${not empty keyword}">
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0"><i class="fa-solid fa-magnifying-glass"></i> Kết quả cho “<c:out value="${keyword}"/>”</h3>
                    <span class="text-muted" style="font-size: 0.85rem;">Đơn hôm nay, sắp tới và bàn đang ngồi</span>
                </div>
                <div class="table-responsive">
                    <table class="data-table" data-no-paging>
                        <thead><tr><th>Giờ hẹn</th><th>Khách</th><th>Bàn</th><th>Trạng thái</th><th style="text-align: right;">Thao tác</th></tr></thead>
                        <tbody>
                        <c:if test="${empty searchResults}">
                            <tr><td colspan="5" class="text-center text-muted" style="padding: 24px;">
                                Không tìm thấy đơn còn hiệu lực. Nếu khách chưa đặt trước, bấm
                                <a href="${ctx}${portalBase}/bookings/new">${portal == 'staff' ? 'Đặt bàn nhanh' : 'Đặt bàn cho khách'}</a>.
                            </td></tr>
                        </c:if>
                        <c:forEach var="b" items="${searchResults}">
                            <c:set var="bdStr"><c:out value="${b.bookingDate}"/></c:set>
                            <tr>
                                <td>
                                    <strong><c:out value="${b.displayTime}"/></strong>
                                    <div class="cell-sub">${b.bookingDate == todayDate ? 'Hôm nay' : fn:substring(bdStr, 8, 10).concat('/').concat(fn:substring(bdStr, 5, 7))}</div>
                                </td>
                                <td>
                                    <div class="cell-title"><c:out value="${b.bookerName}"/></div>
                                    <div class="cell-sub"><c:out value="${b.bookerPhone}"/> · <c:out value="${b.bookingCode}"/></div>
                                </td>
                                <td><div class="cell-title">Bàn <c:out value="${b.tableNumber}"/></div><div class="cell-sub">${b.guestCount} khách</div></td>
                                <td><%@ include file="/WEB-INF/views/admin/checkin-status.jspf" %></td>
                                <td><%@ include file="/WEB-INF/views/admin/checkin-actions.jspf" %></td>
                            </tr>
                        </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>
        </c:if>

        <%-- 3. Tach rieng 3 man: So do ban / Khach sap den / Ban dang phuc vu (moi man rong het chieu ngang) --%>
        <div class="ck-tabs" role="tablist" aria-label="Chọn màn hình quầy">
            <button type="button" class="ck-tab" role="tab" data-ck-tab="map"><i class="fa-solid fa-map-location-dot"></i> Sơ đồ bàn <span class="ck-tab-n">${countTables}</span></button>
            <button type="button" class="ck-tab" role="tab" data-ck-tab="arrivals"><i class="fa-solid fa-door-open"></i> Khách sắp đến <span class="ck-tab-n">${fn:length(arrivals)}</span></button>
            <button type="button" class="ck-tab" role="tab" data-ck-tab="serving"><i class="fa-solid fa-utensils"></i> Bàn đang phục vụ <span class="ck-tab-n">${fn:length(serving)}</span></button>
        </div>

        <div class="ck-pane" data-ck-pane="map">
        <div class="ck-layout">
            <div class="card">
                <div class="card-header ck-map-head">
                    <h3 class="mb-0"><i class="fa-solid fa-map-location-dot"></i> Sơ đồ bàn
                        <span class="text-muted" style="font-weight: 500; font-size: 0.85rem;">${isToday ? 'lúc' : 'ngày '.concat(mapDateLabel).concat(' lúc')} <span id="ckMapClock">${mapTime}</span><c:if test="${mapLive}"> <span class="badge badge-success" style="font-size: 0.7rem; vertical-align: middle;" title="Giờ tự chạy, sơ đồ tự cập nhật mỗi phút">trực tiếp</span></c:if></span>
                    </h3>
                    <%-- Check-in chi xem hom nay, theo gio thuc. Ngay khac / Dong thoi gian / Lich thang: Quan ly dat ban. --%>
                    <span class="text-muted" style="font-size: 0.82rem;"><i class="fa-regular fa-calendar"></i> Hôm nay ${mapDateLabel}</span>
                </div>
                <div class="card-body">
                    <div class="ck-legend">
                        <span class="badge" style="background: #FBEFF3; color: #7B1E3B; border: 1px solid #E8C5D0;">
                            <i class="fa-solid fa-door-open"></i> Đơn sắp đến ${fn:length(arrivals)}
                        </span>
                        <span class="text-muted" style="font-size: 0.82rem;">Tổng ${countTables} bàn · Bấm thẻ bàn để check-in</span>
                    </div>
                    <div id="staffFloorMap"></div>
                </div>
            </div>
            <div class="card ck-panel">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chair"></i> Thông tin bàn</h3></div>
                <div class="card-body" id="fmPanel">
                    <p class="text-muted mb-0">Chọn bàn trên sơ đồ để xem thông tin và check-in khách.</p>
                </div>
            </div>
        </div>
        </div>

        <%-- 4. Khach sap den & ban dang phuc vu: moi danh sach mot man rieng --%>
            <div class="card ck-pane" data-ck-pane="arrivals">
                <div class="card-header flex-between flex-wrap gap-sm">
                    <h3 class="mb-0"><i class="fa-solid fa-door-open"></i> Khách sắp đến ${isToday ? 'hôm nay' : 'ngày '.concat(mapDateLabel)}</h3>
                    <div class="flex gap-sm" style="align-items: center;">
                        <span class="badge badge-info">${fn:length(arrivals)} đơn</span>
                        <c:if test="${fn:length(arrivals) > 6}">
                            <button type="button" class="btn btn-outline btn-sm" onclick="toggleCompactList('arrivalsBody', this, ${fn:length(arrivals)})">Xem tất cả (${fn:length(arrivals)})</button>
                        </c:if>
                        <a href="${ctx}${portalBase}/bookings" class="btn btn-ghost btn-sm">Quản lý đơn &rarr;</a>
                    </div>
                </div>
                <div class="table-responsive">
                    <table class="data-table" data-no-paging>
                        <thead><tr><th>Giờ</th><th>Khách</th><th>Bàn</th><th>Trạng thái</th><th style="text-align: right;">Thao tác</th></tr></thead>
                        <tbody id="arrivalsBody">
                        <c:if test="${empty arrivals}">
                            <tr><td colspan="5" class="text-center text-muted" style="padding: 24px;">Không còn khách nào chờ đến.</td></tr>
                        </c:if>
                        <c:forEach var="b" items="${arrivals}" varStatus="st">
                            <tr class="${st.index >= 6 ? 'ck-extra-row' : ''}" style="${st.index >= 6 ? 'display: none;' : ''}">
                                <td><strong><c:out value="${b.displayTime}"/></strong>
                                    <c:if test="${b.bookingDate.toString() != mapDate}"><div><span class="badge badge-primary" style="font-size: 0.68rem; padding: 1px 6px;" title="Đơn của ngày hôm sau">Mai</span></div></c:if>
                                </td>
                                <td>
                                    <div class="cell-title"><c:out value="${b.bookerName}"/></div>
                                    <div class="cell-sub"><c:out value="${b.bookerPhone}"/> · <c:out value="${b.bookingCode}"/></div>
                                    <c:if test="${pendingDecor[b.bookingId] > 0}">
                                        <div class="cell-sub" style="color: var(--color-warning);"><i class="fa-solid fa-triangle-exclamation"></i> Trang trí bàn chưa xong</div>
                                    </c:if>
                                </td>
                                <td><div class="cell-title">Bàn <c:out value="${b.tableNumber}"/></div><div class="cell-sub">${b.guestCount} khách</div></td>
                                <td><%@ include file="/WEB-INF/views/admin/checkin-status.jspf" %></td>
                                <td><%@ include file="/WEB-INF/views/admin/checkin-actions.jspf" %></td>
                            </tr>
                        </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>

            <div class="card ck-pane" data-ck-pane="serving">
                <div class="card-header flex-between flex-wrap gap-sm">
                    <h3 class="mb-0"><i class="fa-solid fa-utensils"></i> Bàn đang phục vụ</h3>
                    <div class="flex gap-sm" style="align-items: center;">
                        <span class="badge badge-gold">${fn:length(serving)} bàn</span>
                        <c:if test="${fn:length(serving) > 6}">
                            <button type="button" class="btn btn-outline btn-sm" onclick="toggleCompactList('servingBody', this, ${fn:length(serving)})">Xem tất cả (${fn:length(serving)})</button>
                        </c:if>
                    </div>
                </div>
                <div class="table-responsive">
                    <table class="data-table" data-no-paging>
                        <thead><tr><th>Bàn</th><th>Khách</th><th>Món / dịch vụ</th><th class="num">Còn phải thu</th><th style="text-align: right;">Thao tác</th></tr></thead>
                        <tbody id="servingBody">
                        <c:if test="${empty serving}">
                            <tr><td colspan="5" class="text-center text-muted" style="padding: 24px;">Chưa có bàn nào có khách.</td></tr>
                        </c:if>
                        <c:forEach var="b" items="${serving}" varStatus="st">
                            <tr class="${st.index >= 6 ? 'ck-extra-row' : ''}" style="${st.index >= 6 ? 'display: none;' : ''}">
                                <td>
                                    <div class="cell-title">Bàn <c:out value="${b.tableNumber}"/></div>
                                    <div class="cell-sub">Vào <c:out value="${b.displayTime}"/><c:if test="${b.bookingDate != todayDate}"> · <span style="color: var(--color-danger);">từ hôm trước</span></c:if></div>
                                    <c:if test="${not empty b.checkedOutAt}"><span class="badge badge-warning" title="Hết giờ: bàn đã được giải phóng, đơn giữ lại để thu tiền">Đã trả bàn ${b.checkOutDisplay} · chờ thu tiền</span></c:if>
                                </td>
                                <td>
                                    <div class="cell-title"><c:out value="${b.bookerName}"/></div>
                                    <div class="cell-sub">${b.guestCount} khách · <c:out value="${b.bookingCode}"/></div>
                                </td>
                                <td>
                                    <c:choose>
                                        <c:when test="${pendingServices[b.bookingId] > 0}">
                                            <span class="badge badge-warning">Còn ${pendingServices[b.bookingId]} mục chưa lên</span>
                                        </c:when>
                                        <c:otherwise><span class="badge badge-success">Đã lên đủ</span></c:otherwise>
                                    </c:choose>
                                </td>
                                <td class="num">
                                    <c:choose>
                                        <c:when test="${b.remainingAmount > 0}"><strong style="color: var(--color-warning);"><fmt:formatNumber value="${b.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></c:when>
                                        <c:otherwise><span style="color: var(--color-success);"><i class="fa-solid fa-check"></i> Đã trả đủ</span></c:otherwise>
                                    </c:choose>
                                </td>
                                <td><%@ include file="/WEB-INF/views/admin/checkin-actions.jspf" %></td>
                            </tr>
                        </c:forEach>
                        </tbody>
                    </table>
                </div>
                <c:if test="${doneCount > 0}">
                    <div class="card-body text-muted" style="font-size: 0.84rem; padding-top: 8px;">
                        <i class="fa-solid fa-flag-checkered"></i> Đã hoàn tất ${doneCount} đơn ${isToday ? 'hôm nay' : 'trong ngày'}.
                    </div>
                </c:if>
            </div>

<style>
    .ck-toolbar { display: flex; gap: 16px; align-items: flex-end; justify-content: space-between; flex-wrap: wrap; }
    .ck-search { flex: 1 1 420px; max-width: 640px; }
    .ck-search-row { display: flex; gap: 8px; }
    .ck-search-row .form-control { flex: 1; font-size: 1rem; }
    .ck-layout { display: grid; grid-template-columns: minmax(0, 1fr) 360px; gap: 16px; align-items: start; }
    .ck-panel { position: sticky; top: 80px; }
    .ck-map-head { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; }
    .ck-map-form { display: flex; gap: 6px; align-items: center; flex-wrap: wrap; }
    .ck-map-form .form-control { width: auto; min-height: 34px; padding: 4px 8px; }
    .ck-legend { display: flex; gap: 8px; flex-wrap: wrap; align-items: center; margin-bottom: 10px; }
    .ck-tabs { display: flex; gap: 6px; flex-wrap: wrap; margin: 4px 0 14px; padding: 6px; background: #FFF; border: 1px solid var(--color-border); border-radius: 14px; }
    .ck-tab { flex: 1 1 200px; display: inline-flex; align-items: center; justify-content: center; gap: 8px; padding: 10px 14px; border: 0; border-radius: 10px; background: transparent; color: var(--color-text-muted); font-weight: 700; font-size: 0.95rem; cursor: pointer; }
    .ck-tab:hover { background: var(--color-primary-soft, #FBEFF3); color: var(--color-primary); }
    .ck-tab.active { background: var(--color-primary); color: #FFF; box-shadow: 0 4px 12px rgba(123, 30, 59, .22); }
    .ck-tab-n { min-width: 24px; padding: 1px 8px; border-radius: 999px; background: rgba(0, 0, 0, .07); font-size: 0.8rem; }
    .ck-tab.active .ck-tab-n { background: rgba(255, 255, 255, .22); }
    .ck-pane[hidden] { display: none !important; }
    .ck-pane .data-table td { vertical-align: middle; }
    .ck-pane .ck-checkin .form-control { width: 150px; }
    .ck-actions { display: flex; gap: 6px; align-items: center; justify-content: flex-end; flex-wrap: wrap; }
    .ck-actions form { display: inline-flex; gap: 4px; margin: 0; }
    .ck-checkin .form-control { width: 118px; min-height: 32px; padding: 4px 8px; font-size: 0.82rem; }
    .fm-row { display: flex; justify-content: space-between; gap: 8px; font-size: 0.86rem; padding: 3px 0; }
    .fm-sched { border-top: 1px dashed var(--color-border); margin-top: 10px; padding-top: 8px; font-size: 0.82rem; }
    .fm-sched div { padding: 3px 0; }
    @media (max-width: 1100px) { .ck-layout { grid-template-columns: 1fr; } .ck-panel { position: static; } }
</style>

<script src="${ctx}/assets/js/floor-map.js?v=20261215l"></script>
<script>
(function () {
    const CTX = '${ctx}';
    const BASE = CTX + '${portalBase}';
    const LIST = CTX + '${bookingListPath}';
    const DETAIL = '${opsDetailUrl}';
    const MAP_DATE = '${mapDate}';
    const MAP_TIME = '${mapTime}';
    const IS_TODAY = ${isToday ? 'true' : 'false'};
    // Che do truc tiep: khong gui kem gio khi thao tac, de trang quay ve van chay theo gio thuc (khong bi ghim gio cu)
    const MAP_LIVE = ${mapLive ? 'true' : 'false'};
    const POST_TIME = MAP_LIVE ? '' : MAP_TIME;
    const DATA = ${floorMapJson};
    const STATUS_VI = { PENDING: 'Chờ cọc / chờ xác nhận', CONFIRMED: 'Đã xác nhận', ARRIVED: 'Khách đang ngồi', COMPLETED: 'Đã hoàn tất' };

    function esc(s) {
        return String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
    }
    function vnd(n) { return Number(n || 0).toLocaleString('vi-VN') + ' đ'; }
    function row(label, value) { return '<div class="fm-row"><span class="text-muted">' + label + '</span><strong>' + value + '</strong></div>'; }
    function hidden(name, value) { return '<input type="hidden" name="' + name + '" value="' + esc(value) + '">'; }
    // Ban trong hop le de doi khi check-in (theo tung don): mac dinh ban da dat, kem tang / so cho / phu phi
    const CHECKIN_TABLES = ${empty checkinTablesJson ? '{}' : checkinTablesJson};
    const QR_WAITING = ${empty qrWaitingJson ? '{}' : qrWaitingJson};
    function checkinTableSelect(b, tableId, tableNumber) {
        const list = CHECKIN_TABLES[b.bookingId] || [];
        const others = list.filter(x => !x.current);
        if (!b.extra && list.some(x => x.decorLocked)) return '<div class="text-muted" style="font-size: 0.78rem;"><i class="fa-solid fa-wand-magic-sparkles"></i> Có trang trí chủ đề tại bàn đã đặt: không đổi bàn được (trang trí không chuyển sang bàn khác).</div>';
        if (b.extra || others.length === 0) return '';
        let s = '<select name="targetTableId" class="form-select ck-table-select" title="Bấm để chọn bàn trên sơ đồ" data-booking-id="' + esc(b.bookingId) + '" data-guests="' + esc(b.guestCount) + '">'
            + '<option value="' + esc((list.find(x => x.current) || {}).tableId || tableId) + '" data-table="' + esc(tableNumber) + '" data-current="1" selected>Bàn ' + esc(tableNumber) + ' (bàn đã đặt)</option>'
            + '<optgroup label="Đổi sang bàn trống khác">';
        others.forEach(x => {
            s += '<option value="' + esc(x.tableId) + '" data-table="' + esc(x.tableNumber) + '">Bàn ' + esc(x.tableNumber)
                + ' · ' + esc(x.floorName) + ' · ' + x.capacity + ' chỗ · +' + Number(x.surcharge || 0).toLocaleString('vi-VN') + 'đ</option>';
        });
        return s + '</optgroup></select>';
    }

    function showPanel(t, status) {
        const st = LiveFloorMap.STATUS[status] || {};
        let html = '<div style="font-size: 1.15rem; font-weight: 800; color: var(--color-primary);">Bàn ' + esc(t.tableNumber) + '</div>'
            + '<div class="mb-2"><span class="badge" style="background:' + st.fill + '; color:#fff;">' + esc(st.label || status) + '</span></div>'
            + row('Tầng / khu vực', esc(t.floorName) + ' · ' + esc(t.areaName))
            + row('Loại bàn', esc(t.tableTypeLabel) + ' (' + t.capacity + ' chỗ)')
            + row('Phụ phí bàn', vnd(t.surcharge));

        const b = t.booking;
        if (b) {
            html += '<hr style="margin: 10px 0;">'
                + row('Đơn', '<a href="' + DETAIL + '?id=' + b.bookingId + '">' + esc(b.bookingCode) + '</a>')
                + row('Khách', esc(b.bookerName))
                + row('SĐT', esc(b.bookerPhone))
                + row('Số khách', b.guestCount + ' người')
                + row('Giờ', esc(b.time))
                + (b.status === 'ARRIVED' ? row('Đang dùng bữa', b.checkedInAt ? (function () { const m = Math.max(0, Math.floor((Date.now() - Number(b.checkedInAt)) / 60000)); return '<strong>' + (m >= 60 ? Math.floor(m / 60) + ' giờ ' + (m % 60) + ' phút' : m + ' phút') + '</strong> (vào bàn lúc ' + new Date(Number(b.checkedInAt)).toTimeString().slice(0, 5) + ')'; })() : 'Đang ngồi') : '')
                + row('Trạng thái', esc(b.awaitingDeposit ? 'Đang chờ chuyển khoản cọc' : (STATUS_VI[b.status] || b.status)) + (b.extra ? ' · bàn gộp' : ''))
                + (b.linkLabel ? row('Bàn liên kết', '<a href="' + DETAIL + '?id=' + b.bookingId + '#linked-tables">🔗 ' + esc(b.linkLabel) + '</a>') : '')
                + row('Còn phải trả', vnd(b.remaining));
            const canCheckin = IS_TODAY && !b.awaitingDeposit && (b.status === 'CONFIRMED' || b.status === 'PENDING');
            if (canCheckin) {
                html += '<form method="post" action="' + LIST + '" class="mt-2" style="display: grid; grid-template-columns: minmax(0, 1fr); gap: 6px;"'
                    + ' data-checkin-guest="' + esc(b.bookerName) + '" data-checkin-code="' + esc(b.bookingCode) + '" data-checkin-table="' + esc(t.tableNumber) + '"'
                    + ' data-confirm="' + esc('Check-in khách ' + b.bookerName + ' vào Bàn ' + t.tableNumber + ' (đơn ' + b.bookingCode + ')?') + '">'
                    + hidden('action', 'updateStatus') + hidden('bookingId', b.bookingId) + hidden('bookingStatus', 'ARRIVED')
                    + hidden('returnTo', 'floormap') + hidden('mapDate', MAP_DATE) + hidden('mapTime', POST_TIME)
                    + checkinTableSelect(b, t.tableId, t.tableNumber)
                    + (b.channel === 'WALK_IN' ? '' : '<input type="tel" name="confirmPhone" class="form-control" required placeholder="Nhập SĐT khách để đối chiếu">')
                    + '<button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-user-check"></i> Check-in khách vào bàn</button>'
                    + '</form>';
            }
            html += '<div style="display: grid; grid-template-columns: minmax(0, 1fr); gap: 6px; margin-top: 8px;">';
            if (b.status === 'ARRIVED' && !b.extra) {
                // Doi ban nhanh cho khach dang ngoi (ban cu chuyen sang "Dang don")
                const free = (DATA.tables || []).filter(x => (x.mapStatus === 'AVAILABLE') && String(x.tableId) !== String(t.tableId));
                if (b.hasDecor) {
                    html += '<div class="text-muted" style="font-size: 0.8rem; padding: 6px 8px; border: 1px dashed var(--color-border); border-radius: 8px;"><i class="fa-solid fa-wand-magic-sparkles"></i> Có trang trí chủ đề tại bàn đã đặt: không đổi bàn được (trang trí không chuyển sang bàn khác).</div>';
                } else if (free.length) {
                    html += '<form method="post" action="' + LIST + '" class="fm-inline-row" style="display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 6px;"'
                        + ' data-confirm="' + esc('Chuyển khách ' + b.bookerName + ' (đơn ' + b.bookingCode + ') từ Bàn ' + t.tableNumber + ' sang bàn đã chọn? Bàn ' + t.tableNumber + ' sẽ chuyển sang Đang dọn.') + '">'
                        + hidden('action', 'moveTable') + hidden('bookingId', b.bookingId)
                        + hidden('returnTo', 'floormap') + hidden('mapDate', MAP_DATE) + hidden('mapTime', POST_TIME)
                        + '<select name="targetTableId" class="form-select" required><option value="">Đổi sang bàn trống...</option>'
                        + free.map(x => '<option value="' + esc(x.tableId) + '"' + (x.capacity < b.guestCount ? ' disabled' : '') + '>Bàn ' + esc(x.tableNumber) + ' · ' + esc(x.areaName) + ' · ' + x.capacity + ' chỗ · +' + Number(x.surcharge || 0).toLocaleString('vi-VN') + 'đ</option>').join('')
                        + '</select><button type="submit" class="btn btn-outline btn-sm"><i class="fa-solid fa-right-left"></i> Đổi bàn</button></form>';
                }
            }
            if (b.status === 'ARRIVED' && b.remaining > 0) {
                html += '<a class="btn btn-success btn-sm" href="' + BASE + '/bookings/checkout?id=' + b.bookingId + '"><i class="fa-solid fa-cash-register"></i> Thanh toán</a>';
            }
            if (b.status === 'ARRIVED') {
                html += '<a class="btn btn-outline btn-sm" href="' + DETAIL + '?id=' + b.bookingId + '#service-checklist"><i class="fa-solid fa-bell-concierge"></i> Gọi thêm món / lên đồ</a>';
                // QR tai ban: in ma cho khach tu goi mon / goi nhan vien; so yeu cau khach dang cho xu ly
                const qrWait = QR_WAITING[b.bookingId] || 0;
                if (qrWait > 0) {
                    html += '<a class="btn btn-primary btn-sm" href="' + DETAIL + '?id=' + b.bookingId + '#qr-requests"><i class="fa-solid fa-bell"></i> ' + qrWait + ' yêu cầu từ QR tại bàn</a>';
                }
                html += '<a class="btn btn-outline btn-sm" target="_blank" href="' + BASE + '/table-qr/print?id=' + b.bookingId + '"><i class="fa-solid fa-qrcode"></i> Mở / in mã QR tại bàn</a>';
            }
            if (b.status === 'CONFIRMED' || b.status === 'ARRIVED') {
                html += '<a class="btn btn-outline btn-sm" href="' + DETAIL + '?id=' + b.bookingId + '#table-ops"><i class="fa-solid fa-object-group"></i> Gộp / tách bàn</a>';
                html += '<a class="btn btn-outline btn-sm" href="' + DETAIL + '?id=' + b.bookingId + '&companion=1#companion-guests"><i class="fa-solid fa-user-plus"></i> Khách đến thêm</a>';
            }
            html += '<a class="btn btn-ghost btn-sm" href="' + DETAIL + '?id=' + b.bookingId + '">Xem chi tiết đơn</a></div>';
        } else if (status === 'CLEANING') {
            const left = Math.max(0, Math.ceil((Number(t.cleaningUntilMs || 0) - Date.now()) / 60000));
            html += '<div class="mt-2" style="border: 1px dashed #CA8A04; border-radius: 10px; padding: 8px 10px; background: #FEF9C3; font-size: 0.85rem;">'
                + '<strong style="color: #854D0E;"><i class="fa-solid fa-broom"></i> Bàn đang dọn</strong>'
                + '<div>Còn khoảng ' + left + ' phút (thời gian dọn bàn giữa 2 lượt khách).</div></div>'
                + '<form method="post" action="' + LIST + '" class="mt-2" data-confirm="' + esc('Xác nhận Bàn ' + t.tableNumber + ' đã dọn xong?') + '">'
                + hidden('action', 'finishCleaning') + hidden('tableId', t.tableId) + hidden('mapDate', MAP_DATE) + hidden('mapTime', POST_TIME)
                + '<button type="submit" class="btn btn-primary btn-sm w-full"><i class="fa-solid fa-check"></i> Dọn bàn xong sớm</button></form>';
        } else if (status === 'AVAILABLE') {
            const up = t.upcoming;
            if (up) {
                // Ban dang trong nhung da giu cho don sap toi -> nhac nhan vien chi xep khach ngoi truoc gio do
                html += '<div class="mt-2" style="border: 1px dashed #7B1E3B; border-radius: 10px; padding: 8px 10px; background: #FBEFF3; font-size: 0.85rem;">'
                    + '<strong style="color: #7B1E3B;"><i class="fa-solid fa-bookmark"></i> Đã giữ cho đơn sắp tới</strong>'
                    + row('Đơn', '<a href="' + DETAIL + '?id=' + up.bookingId + '">' + esc(up.bookingCode) + '</a>')
                    + row('Khách', esc(up.bookerName) + ' · ' + up.guestCount + ' người')
                    + row('Giờ', esc(up.time) + (up.nextDay ? ' (ngày mai)' : ''))
                    + row('Trạng thái', esc(up.awaitingDeposit ? 'Đang chờ chuyển khoản cọc' : (STATUS_VI[up.status] || up.status)))
                    + '<div class="text-muted" style="font-size: 0.78rem;">Chỉ xếp khách khác nếu họ dùng xong trước giờ này.</div></div>';
            }
            html += '<a class="btn btn-primary btn-sm w-full mt-2" href="' + BASE + '/bookings/new?tableId=' + t.tableId
                + (IS_TODAY ? '' : '&date=' + MAP_DATE) + '">'
                + '<i class="fa-solid fa-plus"></i> ' + ('${portal}' === 'staff' ? 'Xếp khách vãng lai vào bàn này' : 'Đặt bàn cho khách tại bàn này') + '</a>';
        }

        // Khach den quan muon ngoi dung ban nay nhung ban dang ban -> cap so cho dung ban, ban trong se bao nhan vien
        if (IS_TODAY && status !== 'AVAILABLE' && status !== 'BLOCKED') {
            html += '<details class="mt-2" style="border: 1px dashed var(--color-border); border-radius: 10px; padding: 8px 10px;">'
                + '<summary style="cursor: pointer; font-weight: 600; font-size: 0.86rem;"><i class="fa-solid fa-hourglass-half"></i> Khách muốn chờ đúng bàn này</summary>'
                + '<form method="post" action="' + BASE + '/waitlist" class="mt-2" style="display: grid; gap: 6px;"'
                + ' data-confirm="' + esc('Cấp số chờ cho khách muốn ngồi đúng Bàn ' + t.tableNumber + '? Bàn trống sẽ có thông báo cho nhân viên.') + '">'
                + hidden('action', 'create') + hidden('wantedTableId', t.tableId)
                + '<input type="text" name="customerName" class="form-control" required minlength="2" maxlength="150" placeholder="Tên khách">'
                + '<input type="tel" name="phone" class="form-control" required placeholder="Số điện thoại">'
                + '<input type="number" name="guestCount" class="form-control" min="1" max="' + Math.max(1, Number(t.capacity) || 1) + '" value="' + Math.min(2, Math.max(1, Number(t.capacity) || 1)) + '" required title="Số khách (tối đa ' + t.capacity + ' chỗ)">'
                + '<input type="text" name="note" class="form-control" maxlength="300" placeholder="Ghi chú (tùy chọn)">'
                + '<button type="submit" class="btn btn-outline btn-sm"><i class="fa-solid fa-ticket"></i> Cấp số chờ Bàn ' + esc(t.tableNumber) + '</button>'
                + '<div class="text-muted" style="font-size: 0.76rem;">Khi bàn trống và dọn xong, hệ thống báo cho nhân viên; vào trang Hàng chờ để mời khách vào bàn.</div>'
                + '</form></details>';
        }

        const sched = (t.schedule || []).filter(s => s.status !== 'CANCELLED');
        html += '<div class="fm-sched"><strong>Lịch trong ngày &amp; 24 giờ tới</strong>';
        if (!sched.length) html += '<div class="text-muted">Chưa có đơn nào.</div>';
        sched.forEach(s => {
            html += '<div><a href="' + DETAIL + '?id=' + s.bookingId + '">' + (s.nextDay ? '<strong>Mai</strong> ' : '') + esc(s.time) + ' · ' + esc(s.bookingCode)
                + '</a> · ' + esc(s.bookerName) + ' · ' + esc(STATUS_VI[s.status] || s.status) + '</div>';
        });
        html += '</div>';
        document.getElementById('fmPanel').innerHTML = html;
    }

    const SEL_KEY = 'ckLiveSelTable';
    let selectedId = null;
    const fm = LiveFloorMap.render(document.getElementById('staffFloorMap'), DATA, {
        staffMode: true,
        checkinMode: true, // chi luoi ban hom nay, khong o tim rieng; dat ban theo luoi / dong thoi gian: trang Dat ban cho khach
        ctx: CTX,
        postUrl: LIST,
        newBookingUrl: BASE + '/bookings/new',
        mapDate: MAP_DATE,
        mapTime: POST_TIME,
        isToday: IS_TODAY,
        onTableClick: function (t, status) { selectedId = String(t.tableId); window.__ckSelTable = selectedId; showPanel(t, status); return true; }
    });

    // Sau khi trang tu cap nhat / vua thao tac xong (khong tai lai trang): mo lai dung ban dang xem
    try {
        let keep = sessionStorage.getItem(SEL_KEY);
        if (keep === null && window.__ckSelTable) keep = window.__ckSelTable;
        if (keep !== null) {
            sessionStorage.removeItem(SEL_KEY);
            const t = (DATA.tables || []).filter(function (x) { return String(x.tableId) === keep; })[0];
            if (t && fm) { fm.select(keep); selectedId = keep; showPanel(t, LiveFloorMap.tableStatus(t)); }
        }
    } catch (e) { /* bo qua */ }

    // Gio chay theo thoi gian thuc: dong ho tang tung phut theo gio may chu, het phut thi tai lai so do de cap nhat trang thai ban
    if (MAP_LIVE) {
        const clock = document.getElementById('ckMapClock');
        const parts = MAP_TIME.split(':');
        const baseMin = Number(parts[0]) * 60 + Number(parts[1]);
        const t0 = Date.now() - ${empty serverSec ? 0 : serverSec} * 1000;
        let shown = baseMin;
        // Trang co the duoc thay noi dung ma khong tai lai: chi gan 1 lan cac su kien cua document
        window.__ckDirty = false;
        if (!window.__ckInputBound) {
            window.__ckInputBound = true;
            document.addEventListener('input', function (e) {
                if (e.target && e.target.closest && e.target.closest('form')) window.__ckDirty = true;
            }, true);
        }

        function hm(m) { m = ((m % 1440) + 1440) % 1440; return String(Math.floor(m / 60)).padStart(2, '0') + ':' + String(m % 60).padStart(2, '0'); }
        function busy() {
            const a = document.activeElement;
            // O tim khach tu focus khi mo trang: con trong thi khong tinh la dang nhap lieu
            const idleSearch = a && a.id === 'ckKeyword' && !a.value;
            if (a && !idleSearch && (a.tagName === 'TEXTAREA' || a.tagName === 'SELECT'
                || (a.tagName === 'INPUT' && !/^(button|submit|checkbox|radio|reset)$/i.test(a.type)))) return true;
            if (window.__ckDirty) return true;
            if (document.querySelector('.modal-backdrop.open, .ux-pop, .dropdown-menu.open, [data-live-busy], .live-update-pill')) return true;
            const sel = window.getSelection && String(window.getSelection());
            return !!(sel && sel.length);
        }
        function reloadLive() {
            try {
                sessionStorage.setItem('liveScrollY:' + location.href, String(window.scrollY));
                if (selectedId !== null) sessionStorage.setItem(SEL_KEY, selectedId);
            } catch (e) { /* bo qua */ }
            // Cap nhat so do theo gio ma khong tai lai ca trang (giu nguyen vi tri dang xem)
            if (typeof App !== 'undefined' && App.softReload) App.softReload(); else location.reload();
        }
        let stale = false;
        function tickClock() {
            const m = baseMin + Math.floor((Date.now() - t0) / 60000);
            if (m !== shown) {
                shown = m;
                stale = true;
                if (m < 1440 && clock) clock.textContent = hm(m);
            }
            // Dang nhap lieu / mo hop thoai -> cho xong roi moi tai lai
            if (!stale || document.hidden || busy()) return;
            if (m >= 1440) location.href = LIST; // qua nua dem: sang so do ngay moi
            else reloadLive();
        }
        if (window.__ckClockTimer) clearInterval(window.__ckClockTimer);
        window.__ckClockTimer = setInterval(tickClock, 1000);
        window.__ckTick = tickClock;
        if (!window.__ckVisBound) {
            window.__ckVisBound = true;
            document.addEventListener('visibilitychange', function () { if (!document.hidden && window.__ckTick) window.__ckTick(); });
        }
    } else if (window.__ckClockTimer) {
        clearInterval(window.__ckClockTimer);
        window.__ckClockTimer = null;
        window.__ckTick = null;
    }
})();
/* Chuyen man: So do ban / Khach sap den / Ban dang phuc vu (nho man dang xem khi thao tac xong) */
(function () {
    var KEY = 'ckActiveTab';
    var tabs = document.querySelectorAll('.ck-tab');
    var panes = document.querySelectorAll('.ck-pane');
    function show(name) {
        var found = false;
        tabs.forEach(function (t) { if (t.getAttribute('data-ck-tab') === name) found = true; });
        if (!found) name = 'map';
        tabs.forEach(function (t) {
            var on = t.getAttribute('data-ck-tab') === name;
            t.classList.toggle('active', on);
            t.setAttribute('aria-selected', on ? 'true' : 'false');
        });
        panes.forEach(function (p) { p.hidden = p.getAttribute('data-ck-pane') !== name; });
        try { sessionStorage.setItem(KEY, name); } catch (e) { /* bo qua */ }
    }
    tabs.forEach(function (t) {
        t.addEventListener('click', function () {
            show(t.getAttribute('data-ck-tab'));
            if (history.replaceState) history.replaceState(null, '', location.pathname + location.search + '#' + t.getAttribute('data-ck-tab'));
        });
    });
    var start = (location.hash || '').replace('#', '');
    if (!start) { try { start = sessionStorage.getItem(KEY) || 'map'; } catch (e) { start = 'map'; } }
    show(start);
})();
function toggleCompactList(tbodyId, btn, total) {
    var body = document.getElementById(tbodyId);
    if (!body) return;
    var extras = body.querySelectorAll('.ck-extra-row');
    var showing = extras.length && extras[0].style.display !== 'none';
    extras.forEach(function (tr) { tr.style.display = showing ? 'none' : ''; });
    btn.textContent = showing ? ('Xem tất cả (' + total + ')') : 'Thu gọn';
}
</script>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
