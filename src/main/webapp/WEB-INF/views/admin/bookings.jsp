<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <c:set var="detailUrl" value="${ctx.concat(portalBase).concat('/bookings/detail')}"/>
        <c:set var="dfStr"><c:out value="${bookingDateFilter}"/></c:set>
        <c:set var="dfLabel" value="${fn:length(dfStr) == 10 ? fn:substring(dfStr, 8, 10).concat('/').concat(fn:substring(dfStr, 5, 7)).concat('/').concat(fn:substring(dfStr, 0, 4)) : dfStr}"/>
        <c:set var="hasFilter" value="${not empty keyword or not empty statusFilter or not empty channelFilter or not empty bookingDateFilter}"/>

        <%-- 3 cach xem don: danh sach | dong thoi gian theo ban | lich thang --%>
        <div class="bk-view-tabs" role="tablist">
            <a href="${ctx}${bookingListPath}" class="bk-view-tab ${bkView == 'list' ? 'active' : ''}" role="tab"><i class="fa-solid fa-list"></i> ${portal == 'staff' ? 'Bàn đang phục vụ' : 'Danh sách'}</a>
            <a href="${ctx}${bookingListPath}?view=timeline" class="bk-view-tab ${bkView == 'timeline' ? 'active' : ''}" role="tab"><i class="fa-solid fa-chart-gantt"></i> Dòng thời gian</a>
            <a href="${ctx}${bookingListPath}?view=calendar" class="bk-view-tab ${bkView == 'calendar' ? 'active' : ''}" role="tab"><i class="fa-regular fa-calendar"></i> Lịch tháng</a>
        </div>
        <style>
            .bk-view-tabs { display: inline-flex; gap: 4px; background: #F4ECE7; padding: 4px; border-radius: 12px; margin-bottom: 14px; flex-wrap: wrap; }
            .bk-view-tab { padding: 8px 16px; border-radius: 9px; color: #6B5B57; font-weight: 600; text-decoration: none; font-size: .9rem; }
            .bk-view-tab:hover { color: #7B1E3B; }
            .bk-view-tab.active { background: #fff; color: #7B1E3B; box-shadow: 0 2px 6px rgba(58,13,29,.1); }
        </style>
        <c:choose>
        <c:when test="${bkView == 'timeline'}">
            <%@ include file="/WEB-INF/views/admin/_bookings-timeline.jspf" %>
        </c:when>
        <c:when test="${bkView == 'calendar'}">
            <%@ include file="/WEB-INF/views/admin/_bookings-calendar.jspf" %>
        </c:when>
        <c:otherwise>

        <!-- So lieu theo ngay dang xem: hom nay / ngay toi -> du cac trang thai; ngay da qua -> gon (Hoan tat, Da huy) -->
        <c:choose>
        <c:when test="${statsPast}">
        <div class="bk-stats-past">
            <a class="bk-past-total" href="${ctx}${bookingListPath}?bookingDate=${statsDate}">
                <i class="fa-regular fa-calendar-check"></i> Đơn ngày ${statsDateLabel}: <strong>${todayStats['total']}</strong>
            </a>
            <a class="bk-past-chip is-success" href="${ctx}${bookingListPath}?bookingDate=${statsDate}&status=COMPLETED"><i class="fa-solid fa-check"></i> Hoàn tất <strong>${todayStats['COMPLETED']}</strong></a>
            <a class="bk-past-chip is-danger" href="${ctx}${bookingListPath}?bookingDate=${statsDate}&status=CANCELLED"><i class="fa-solid fa-xmark"></i> Đã hủy <strong>${todayStats['CANCELLED']}</strong></a>
            <c:set var="pastOpen" value="${todayStats['PENDING'] + todayStats['CONFIRMED'] + todayStats['ARRIVED']}"/>
            <c:if test="${pastOpen > 0}">
                <span class="bk-past-chip is-warning" title="Đơn của ngày đã qua nhưng chưa đóng (chưa hoàn tất / hủy)"><i class="fa-solid fa-triangle-exclamation"></i> Chưa đóng <strong>${pastOpen}</strong></span>
            </c:if>
            <a class="bk-past-today" href="${ctx}${bookingListPath}"><i class="fa-solid fa-rotate-left"></i> Về hôm nay</a>
        </div>
        <style>
            .bk-stats-past { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; margin-bottom: 18px; }
            .bk-past-total { padding: 8px 14px; border-radius: 10px; background: #7B1E3B; color: #fff; text-decoration: none; font-size: .88rem; }
            .bk-past-total strong { font-size: 1rem; margin-left: 2px; }
            .bk-past-chip { padding: 5px 11px; border-radius: 999px; font-size: .8rem; text-decoration: none; border: 1px solid; background: #fff; }
            .bk-past-chip strong { margin-left: 3px; }
            .bk-past-chip.is-success { color: #15803D; border-color: #BBF7D0; background: #F0FDF4; }
            .bk-past-chip.is-danger { color: #B91C1C; border-color: #FECACA; background: #FEF2F2; }
            .bk-past-chip.is-warning { color: #B45309; border-color: #FDE68A; background: #FFFBEB; }
            .bk-past-today { margin-left: auto; font-size: .82rem; color: #7B1E3B; text-decoration: none; }
        </style>
        </c:when>
        <c:otherwise>
        <c:set var="dayLabel" value="${statsIsToday ? 'Đơn hôm nay' : 'Đơn ngày '.concat(statsDateLabel)}"/>
        <div class="bk-stats">
            <a class="bk-stat is-total" href="${ctx}${bookingListPath}?bookingDate=${statsDate}">
                <span class="bk-stat-icon"><i class="fa-regular fa-calendar-check"></i></span>
                <span><span class="bk-stat-label">${dayLabel}</span><strong>${todayStats['total']}</strong></span>
            </a>
            <a class="bk-stat is-warning" href="${ctx}${bookingListPath}?bookingDate=${statsDate}&status=PENDING">
                <span class="bk-stat-label">Chờ xử lý</span><strong>${todayStats['PENDING']}</strong>
            </a>
            <a class="bk-stat is-info" href="${ctx}${bookingListPath}?bookingDate=${statsDate}&status=CONFIRMED">
                <span class="bk-stat-label">Đã xác nhận</span><strong>${todayStats['CONFIRMED']}</strong>
            </a>
            <a class="bk-stat is-gold" href="${ctx}${bookingListPath}?bookingDate=${statsDate}&status=ARRIVED">
                <span class="bk-stat-label">Đang phục vụ</span><strong>${todayStats['ARRIVED']}</strong>
            </a>
            <a class="bk-stat is-success" href="${ctx}${bookingListPath}?bookingDate=${statsDate}&status=COMPLETED">
                <span class="bk-stat-label">Hoàn tất</span><strong>${todayStats['COMPLETED']}</strong>
            </a>
            <a class="bk-stat is-danger" href="${ctx}${bookingListPath}?bookingDate=${statsDate}&status=CANCELLED">
                <span class="bk-stat-label">Đã hủy</span><strong>${todayStats['CANCELLED']}</strong>
            </a>
        </div>
        </c:otherwise>
        </c:choose>

        <!-- Bo loc: chon la loc ngay -->
        <div class="card bk-filter-card">
            <form method="get" action="${ctx}${bookingListPath}" class="bk-filter">
                <div class="bk-filter-search">
                    <label class="form-label" for="admBkKw">Tìm kiếm</label>
                    <div class="bk-search">
                        <i class="fa-solid fa-magnifying-glass"></i>
                        <input id="admBkKw" name="keyword" type="search" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="Mã đơn, tên khách, SĐT, email, bàn, khu vực, ngày hẹn...">
                    </div>
                </div>
                <div>
                    <label class="form-label" for="admBkChannel">Kênh đặt</label>
                    <select id="admBkChannel" name="channel" class="form-select">
                        <option value="">Tất cả kênh</option>
                        <option value="ONLINE" ${channelFilter == 'ONLINE' ? 'selected' : ''}>Khách đặt online</option>
                        <option value="WALK_IN" ${channelFilter == 'WALK_IN' ? 'selected' : ''}>Đặt trực tiếp tại quầy</option>
                        <option value="ADMIN" ${channelFilter == 'ADMIN' ? 'selected' : ''}>Quản lý đặt hộ</option>
                    </select>
                </div>
                <div>
                    <label class="form-label" for="admBkStatus">Trạng thái</label>
                    <select id="admBkStatus" name="status" class="form-select">
                        <option value="">Tất cả trạng thái</option>
                        <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ xử lý</option>
                        <option value="CONFIRMED" ${statusFilter == 'CONFIRMED' ? 'selected' : ''}>Đã xác nhận</option>
                        <option value="ARRIVED" ${statusFilter == 'ARRIVED' ? 'selected' : ''}>Đang phục vụ</option>
                        <option value="COMPLETED" ${statusFilter == 'COMPLETED' ? 'selected' : ''}>Hoàn tất</option>
                        <option value="CANCELLED" ${statusFilter == 'CANCELLED' ? 'selected' : ''}>Đã hủy</option>
                    </select>
                </div>
                <div>
                    <label class="form-label" for="admBkDate">Ngày hẹn</label>
                    <input id="admBkDate" name="bookingDate" type="date" class="form-control" value="<c:out value='${bookingDateFilter}'/>">
                </div>
                <div class="bk-filter-actions">
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Tìm</button>
                    <c:if test="${hasFilter}">
                        <a href="${ctx}${bookingListPath}" class="btn btn-ghost" title="Bỏ bộ lọc"><i class="fa-solid fa-rotate-left"></i> Bỏ lọc</a>
                    </c:if>
                </div>
            </form>
        </div>

        <!-- Muc 1: Don hom nay -->
        <c:if test="${empty bookingDateFilter or bookingDateFilter == todayDate.toString()}">
        <div class="card">
            <div class="card-header bk-head">
                <h3 class="mb-0"><i class="fa-solid fa-sun"></i> Đơn đặt bàn hôm nay
                    <span class="bk-count">${fn:length(todayBookings)} đơn</span></h3>
                <span class="text-muted bk-head-note">Đơn mới đặt nhất lên đầu</span>
            </div>
            <div class="table-responsive">
                <table class="data-table bk-table" data-pager="page2">
                    <thead><tr><th>Giờ đến</th><th>Mã đơn</th><th>Khách hàng</th><th>Bàn</th><th class="num">Tổng tiền</th><th>Trạng thái</th><th></th></tr></thead>
                    <tbody>
                        <c:set var="showDate" value="${false}"/>
                        <c:choose>
                            <c:when test="${empty todayBookings}">
                                <tr><td colspan="7" class="bk-empty"><i class="fa-regular fa-calendar"></i> Hôm nay chưa có đơn đặt bàn nào${hasFilter ? ' phù hợp bộ lọc' : ''}.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="b" items="${todayBookings}">
                                    <%@ include file="/WEB-INF/views/admin/_booking-row.jspf" %>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>
        </c:if>

        <!-- Muc 2: Tat ca don -->
        <c:if test="${bookingDateFilter != todayDate.toString()}">
        <div class="card">
            <div class="card-header bk-head">
                <h3 class="mb-0"><i class="fa-solid fa-list-check"></i>
                    ${empty bookingDateFilter ? 'Tất cả đơn đặt bàn' : 'Đơn đặt bàn ngày '.concat(dfLabel)}
                    <span class="bk-count">${fn:length(bookings)} đơn</span></h3>
                <span class="text-muted bk-head-note">${empty bookingDateFilter ? 'Các ngày khác, đơn mới tạo lên trước' : 'Theo ngày đã chọn'}</span>
            </div>
            <div class="table-responsive">
                <table class="data-table bk-table" data-pager="page">
                    <thead><tr><th>Ngày, giờ đến</th><th>Mã đơn</th><th>Khách hàng</th><th>Bàn</th><th class="num">Tổng tiền</th><th>Trạng thái</th><th></th></tr></thead>
                    <tbody>
                        <c:set var="showDate" value="${true}"/>
                        <c:choose>
                            <c:when test="${empty bookings}">
                                <tr><td colspan="7" class="bk-empty"><i class="fa-regular fa-calendar-xmark"></i> Không có đơn đặt bàn nào phù hợp bộ lọc.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="b" items="${bookings}">
                                    <%@ include file="/WEB-INF/views/admin/_booking-row.jspf" %>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>
        </c:if>
        </c:otherwise>
        </c:choose>
    </main>
</div>

<c:if test="${portalBase == '/admin'}">
<div id="listCancelModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0" style="color: var(--color-danger);" id="listCancelTitle">Hủy đơn đặt bàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}${portalBase}/bookings"
              data-confirm="Hủy đơn này, giải phóng bàn, tạo phiếu hoàn cọc (nếu có) và gửi email báo hủy cho khách?">
            <input type="hidden" name="action" value="cancelWithRefund">
            <input type="hidden" name="returnTo" value="list">
            <input type="hidden" name="bookingId" id="listCancelId">
            <div class="modal-body">
                <p class="text-muted" style="font-size: 0.88rem;">Chỉ hủy được đơn khách chưa check-in (chờ xử lý / đã xác nhận), kể cả đơn admin hay nhân viên đặt hộ.
                    Hệ thống tự hoàn cọc theo chính sách và gửi email báo hủy cho khách.</p>
                <div class="form-group">
                    <label class="form-label">Bên hủy đơn <span class="required">*</span></label>
                    <label style="display: flex; gap: 6px; align-items: flex-start; font-size: 0.88rem; margin-bottom: 4px;">
                        <input type="radio" name="cancelSide" value="CUSTOMER" checked> <span>Khách yêu cầu hủy: hoàn cọc theo chính sách (hủy muộn có thể mất cọc)</span></label>
                    <label style="display: flex; gap: 6px; align-items: flex-start; font-size: 0.88rem;">
                        <input type="radio" name="cancelSide" value="RESTAURANT"> <span>Nhà hàng hủy (sự cố, hết bàn, sai sót...): <strong>hoàn 100%</strong> số khách đã trả</span></label>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Lý do hủy đơn <span class="required">*</span></label>
                    <textarea name="cancellationReason" rows="3" class="form-textarea" required placeholder="VD: Khách gọi điện báo bận, xin hủy bàn..."></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                <button type="submit" class="btn btn-danger">Xác nhận hủy đơn</button>
            </div>
        </form>
    </div>
</div>
<script>
function openListCancel(btn) {
    document.getElementById('listCancelId').value = btn.dataset.id;
    document.getElementById('listCancelTitle').textContent = 'Hủy đơn ' + btn.dataset.code;
    App.openModal('listCancelModal');
}
</script>
</c:if>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
