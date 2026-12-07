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

        <!-- So lieu hom nay -->
        <div class="bk-stats">
            <a class="bk-stat is-total" href="${ctx}${bookingListPath}?bookingDate=${todayDate}">
                <span class="bk-stat-icon"><i class="fa-regular fa-calendar-check"></i></span>
                <span><span class="bk-stat-label">Đơn hôm nay</span><strong>${todayStats['total']}</strong></span>
            </a>
            <a class="bk-stat is-warning" href="${ctx}${bookingListPath}?bookingDate=${todayDate}&status=PENDING">
                <span class="bk-stat-label">Chờ xử lý</span><strong>${todayStats['PENDING']}</strong>
            </a>
            <a class="bk-stat is-info" href="${ctx}${bookingListPath}?bookingDate=${todayDate}&status=CONFIRMED">
                <span class="bk-stat-label">Đã xác nhận</span><strong>${todayStats['CONFIRMED']}</strong>
            </a>
            <a class="bk-stat is-gold" href="${ctx}${bookingListPath}?bookingDate=${todayDate}&status=ARRIVED">
                <span class="bk-stat-label">Đang phục vụ</span><strong>${todayStats['ARRIVED']}</strong>
            </a>
            <a class="bk-stat is-success" href="${ctx}${bookingListPath}?bookingDate=${todayDate}&status=COMPLETED">
                <span class="bk-stat-label">Hoàn tất</span><strong>${todayStats['COMPLETED']}</strong>
            </a>
            <a class="bk-stat is-danger" href="${ctx}${bookingListPath}?bookingDate=${todayDate}&status=CANCELLED">
                <span class="bk-stat-label">Đã hủy</span><strong>${todayStats['CANCELLED']}</strong>
            </a>
        </div>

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
                <span class="text-muted bk-head-note">Sắp xếp theo giờ đến</span>
            </div>
            <div class="table-responsive">
                <table class="data-table bk-table">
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
                <table class="data-table bk-table">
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
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
