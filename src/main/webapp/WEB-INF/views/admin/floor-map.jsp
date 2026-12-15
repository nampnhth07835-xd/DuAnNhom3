<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}${portalBase}/floor-map" class="flex-between flex-wrap" style="gap: 12px; align-items: end;">
                    <div style="display: flex; gap: 10px; align-items: end; flex-wrap: wrap;">
                        <div>
                            <label class="form-label" for="fmDate">Ngày</label>
                            <input id="fmDate" name="date" type="date" class="form-control" value="${mapDate}">
                        </div>
                        <div>
                            <label class="form-label" for="fmTime">Giờ</label>
                            <input id="fmTime" name="time" type="time" step="300" class="form-control" value="${mapTime}">
                        </div>
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Xem</button>
                        <a href="${ctx}${portalBase}/floor-map" class="btn btn-ghost">Bây giờ</a>
                    </div>
                    <div style="display: flex; gap: 8px; flex-wrap: wrap;">
                        <span class="badge badge-info">Tổng ${countTables} bàn</span>
                        <span class="badge badge-success">Trống ${countFree}</span>
                        <span class="badge" style="background: #DBEAFE; color: #1E40AF;">Đang ngồi ${countOccupied}</span>
                        <span class="badge badge-primary">Đã đặt ${countBooked}</span>
                        <span class="badge badge-warning">Chờ cọc/duyệt ${countPending}</span>
                        <c:if test="${not empty slotName}"><span class="badge badge-gold">Ca: <c:out value="${slotName}"/></span></c:if>
                    </div>
                </form>
            </div>
        </div>

        <div class="fm-layout">
            <div class="card">
                <div class="card-body">
                    <div id="staffFloorMap"></div>
                </div>
            </div>
            <div class="card fm-panel">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chair"></i> Thông tin bàn</h3></div>
                <div class="card-body" id="fmPanel">
                    <p class="text-muted mb-0">Bấm vào một bàn trên sơ đồ để xem khách, check-in, đặt bàn hoặc gộp / tách bàn.</p>
                </div>
            </div>
        </div>
    </main>
</div>

<style>
    .fm-layout { display: grid; grid-template-columns: minmax(0, 1fr) 360px; gap: 16px; align-items: start; }
    .fm-panel { position: sticky; top: 80px; }
    .fm-row { display: flex; justify-content: space-between; gap: 8px; font-size: 0.86rem; padding: 3px 0; }
    .fm-sched { border-top: 1px dashed var(--color-border); margin-top: 10px; padding-top: 8px; font-size: 0.82rem; }
    .fm-sched div { padding: 3px 0; }
    @media (max-width: 1100px) { .fm-layout { grid-template-columns: 1fr; } .fm-panel { position: static; } }
</style>

<script src="${ctx}/assets/js/floor-map.js?v=20261215l"></script>
<script>
(function () {
    const CTX = '${ctx}';
    const BASE = CTX + '${portalBase}';
    const DETAIL = '${opsDetailUrl}';
    const MAP_DATE = '${mapDate}';
    const MAP_TIME = '${mapTime}';
    const IS_TODAY = ${isToday ? 'true' : 'false'};
    const DATA = ${floorMapJson};
    const STATUS_VI = { PENDING: 'Chờ cọc / chờ duyệt', CONFIRMED: 'Đã xác nhận', ARRIVED: 'Khách đang ngồi', COMPLETED: 'Đã hoàn tất' };

    function esc(s) {
        return String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
    }
    function vnd(n) { return Number(n || 0).toLocaleString('vi-VN') + ' đ'; }
    function row(label, value) { return '<div class="fm-row"><span class="text-muted">' + label + '</span><strong>' + value + '</strong></div>'; }
    function hidden(name, value) { return '<input type="hidden" name="' + name + '" value="' + esc(value) + '">'; }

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
                + row('Trạng thái', esc(STATUS_VI[b.status] || b.status) + (b.extra ? ' · bàn gộp' : ''))
                + row('Còn phải trả', vnd(b.remaining));
            if (b.status === 'CONFIRMED' && IS_TODAY) {
                html += '<form method="post" action="' + BASE + '/bookings" class="mt-2" style="display: grid; grid-template-columns: minmax(0, 1fr); gap: 6px;"'
                    + ' data-confirm="' + esc('Check-in khách ' + b.bookerName + ' vào Bàn ' + t.tableNumber + ' (đơn ' + b.bookingCode + ')?') + '">'
                    + hidden('action', 'updateStatus') + hidden('bookingId', b.bookingId) + hidden('bookingStatus', 'ARRIVED')
                    + hidden('returnTo', 'floormap') + hidden('mapDate', MAP_DATE) + hidden('mapTime', MAP_TIME)
                    + '<input type="tel" name="confirmPhone" class="form-control" required placeholder="Nhập SĐT khách để đối chiếu">'
                    + '<button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-user-check"></i> Check-in khách vào bàn</button>'
                    + '</form>';
            }
            html += '<div style="display: grid; grid-template-columns: minmax(0, 1fr); gap: 6px; margin-top: 8px;">';
            if (b.status === 'ARRIVED' && b.remaining > 0) {
                html += '<a class="btn btn-success btn-sm" href="' + BASE + '/bookings/checkout?id=' + b.bookingId + '"><i class="fa-solid fa-cash-register"></i> Thanh toán</a>';
            }
            if (b.status === 'CONFIRMED' || b.status === 'ARRIVED') {
                html += '<a class="btn btn-outline btn-sm" href="' + DETAIL + '?id=' + b.bookingId + '#table-ops"><i class="fa-solid fa-object-group"></i> Gộp / tách bàn</a>';
            }
            html += '<a class="btn btn-ghost btn-sm" href="' + DETAIL + '?id=' + b.bookingId + '">Xem chi tiết đơn</a></div>';
        } else if (status === 'AVAILABLE') {
            html += '<a class="btn btn-primary btn-sm w-full mt-2" href="' + BASE + '/bookings/new?tableId=' + t.tableId + '">'
                + '<i class="fa-solid fa-plus"></i> ' + ('${portal}' === 'staff' ? 'Đặt bàn nhanh tại bàn này' : 'Đặt bàn cho khách tại bàn này') + '</a>';
        }

        const sched = (t.schedule || []).filter(s => s.status !== 'CANCELLED');
        html += '<div class="fm-sched"><strong>Lịch trong ngày</strong>';
        if (!sched.length) html += '<div class="text-muted">Chưa có đơn nào.</div>';
        sched.forEach(s => {
            html += '<div><a href="' + DETAIL + '?id=' + s.bookingId + '">' + esc(s.time) + ' · ' + esc(s.bookingCode)
                + '</a> · ' + esc(s.bookerName) + ' · ' + esc(STATUS_VI[s.status] || s.status) + '</div>';
        });
        html += '</div>';
        document.getElementById('fmPanel').innerHTML = html;
    }

    LiveFloorMap.render(document.getElementById('staffFloorMap'), DATA, {
        staffMode: true,
        onTableClick: function (t, status) { showPanel(t, status); return true; }
    });
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
