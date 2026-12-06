<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <%-- Ngay loc hien thi dd/MM/yyyy --%>
        <c:set var="dfStr"><c:out value="${bookingDateFilter}"/></c:set>
        <c:set var="dfLabel" value="${fn:length(dfStr) == 10 ? fn:substring(dfStr, 8, 10).concat('/').concat(fn:substring(dfStr, 5, 7)).concat('/').concat(fn:substring(dfStr, 0, 4)) : dfStr}"/>

        <!-- Bo loc -->
        <div class="card">
            <div class="card-body">
                <form method="get" action="${ctx}${bookingListPath}" class="filter-bar">
                    <div>
                        <label class="form-label" for="admBkKw">${activeSidebar == 'checkin' ? 'Số điện thoại khách' : 'Mã đơn, tên hoặc SĐT'}</label>
                        <input id="admBkKw" name="keyword" type="search" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="BK..., Nguyễn Văn A, 090...">
                    </div>
                    <div>
                        <label class="form-label" for="admBkStatus">Trạng thái</label>
                        <select id="admBkStatus" name="status" class="form-select">
                            <option value="">Tất cả trạng thái</option>
                            <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ duyệt / cọc</option>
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
                    <div class="filter-actions">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                        <a href="${ctx}${bookingListPath}?bookingDate=${todayDate}" class="btn btn-outline">Hôm nay</a>
                        <a href="${ctx}${bookingListPath}" class="btn btn-ghost" title="Bỏ bộ lọc"><i class="fa-solid fa-rotate-left"></i></a>
                    </div>
                </form>
            </div>
        </div>


        <%-- Quan ly dat ban = chi xem; Check-in (va Ban dang phuc vu cua nhan vien) = noi thao tac cac luong dat ban --%>
        <c:set var="canAct" value="${activeSidebar != 'bookings'}"/>
        <c:set var="detailUrl" value="${canAct ? opsDetailUrl : ctx.concat(portalBase).concat('/bookings/detail')}"/>
        <!-- Danh sach don -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-list-check"></i> Danh sách đơn đặt bàn</h3>
                <c:if test="${canAct}">
                <a href="${ctx}${portalBase}/bookings/new" class="btn btn-primary btn-sm">
                    <i class="fa-solid fa-plus"></i> ${portal == 'staff' ? 'Đặt bàn nhanh' : 'Đặt bàn cho khách'}
                </a>
                </c:if>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã đơn</th>
                            <th>Khách hàng</th>
                            <th>Bàn</th>
                            <th class="num">Hóa đơn</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">${canAct ? 'Thao tác' : ''}</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty bookings}">
                                <tr><td colspan="6" class="text-center text-muted" style="padding: 32px;">
                                    <i class="fa-regular fa-calendar-xmark" style="font-size: 1.4rem; display: block; margin-bottom: 6px;"></i>
                                    Không có đơn đặt bàn nào phù hợp bộ lọc.
                                </td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="b" items="${bookings}">
                                    <c:set var="bdStr"><c:out value="${b.bookingDate}"/></c:set>
                                    <c:set var="isCancelled" value="${b.bookingStatus == 'CANCELLED'}"/>
                                    <tr class="${isCancelled ? 'row-muted' : ''}">
                                        <td>
                                            <a href="${detailUrl}?id=${b.bookingId}" class="cell-link"><c:out value="${b.bookingCode}"/></a>
                                            <div class="cell-sub">
                                                <i class="fa-regular fa-clock"></i>
                                                <c:out value="${fn:length(bdStr) == 10 ? fn:substring(bdStr, 8, 10).concat('/').concat(fn:substring(bdStr, 5, 7)) : bdStr}"/>
                                                · <strong><c:out value="${b.displayTime}"/></strong>
                                            </div>
                                            <div class="metric-chips" style="margin-top: 4px;">
                                                <span class="badge ${b.bookingChannel == 'WALK_IN' ? 'badge-gold' : (b.bookingChannel == 'ADMIN' ? 'badge-primary' : 'badge-info')}" style="font-size: 0.68rem; padding: 2px 8px;"><c:out value="${b.bookingChannelLabel}"/></span>
                                                <c:if test="${b.awaitingDeposit}"><span class="badge badge-warning" style="font-size: 0.68rem; padding: 2px 8px;">Chờ cọc</span></c:if>
                                            </div>
                                        </td>
                                        <td>
                                            <div class="cell-title"><c:out value="${b.bookerName}"/></div>
                                            <div class="cell-sub"><i class="fa-solid fa-phone" style="font-size: 0.7rem;"></i> <c:out value="${b.bookerPhone}"/></div>
                                            <c:if test="${not empty b.partnerName}">
                                                <div class="cell-sub"><i class="fa-regular fa-heart"></i> <c:out value="${b.partnerName}"/></div>
                                            </c:if>
                                        </td>
                                        <td>
                                            <div class="cell-title">Bàn <c:out value="${b.tableNumber}"/></div>
                                            <div class="cell-sub"><c:out value="${b.areaName}"/> · ${b.guestCount} khách</div>
                                        </td>
                                        <td class="num">
                                            <div class="cell-title" style="${isCancelled ? 'text-decoration: line-through;' : ''}"><fmt:formatNumber value="${b.totalAmount}" type="number" groupingUsed="true"/> đ</div>
                                            <c:choose>
                                                <c:when test="${isCancelled}">
                                                    <div class="cell-sub">Đã trả <fmt:formatNumber value="${b.totalPaid}" type="number" groupingUsed="true"/> đ</div>
                                                </c:when>
                                                <c:when test="${b.remainingAmount > 0}">
                                                    <div class="cell-sub" style="color: var(--color-warning);">Còn <fmt:formatNumber value="${b.remainingAmount}" type="number" groupingUsed="true"/> đ</div>
                                                </c:when>
                                                <c:otherwise>
                                                    <div class="cell-sub" style="color: var(--color-success);"><i class="fa-solid fa-check"></i> Đã thanh toán đủ</div>
                                                </c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td>
                                            <c:choose>
                                                <c:when test="${b.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info">Đã xác nhận</span></c:when>
                                                <c:when test="${b.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold">Đang phục vụ</span></c:when>
                                                <c:when test="${b.bookingStatus == 'COMPLETED'}"><span class="badge badge-success">Hoàn tất</span></c:when>
                                                <c:when test="${isCancelled}"><span class="badge badge-danger">Đã hủy</span></c:when>
                                                <c:otherwise><span class="badge badge-warning">Chờ xử lý</span></c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <div style="display: inline-flex; gap: 6px; align-items: center; justify-content: flex-end;">
                                                <c:if test="${canAct}">
                                                <c:if test="${b.bookingStatus == 'PENDING' and not b.awaitingDeposit}">
                                                    <form method="post" action="${ctx}${bookingListPath}" style="display: inline;">
                                                        <input type="hidden" name="action" value="updateStatus">
                                                        <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                        <input type="hidden" name="bookingStatus" value="CONFIRMED">
                                                        <button type="submit" class="btn btn-primary btn-sm">Xác nhận</button>
                                                    </form>
                                                </c:if>
                                                <c:if test="${b.bookingStatus == 'CONFIRMED' and b.bookingDate == todayDate}">
                                                    <%-- Check-in tai quay: nhap SDT khach de doi chieu voi don dat online --%>
                                                    <form method="post" action="${ctx}${bookingListPath}" style="display: inline-flex; gap: 4px;" class="js-checkin-form">
                                                        <input type="hidden" name="action" value="updateStatus">
                                                        <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                        <input type="hidden" name="bookingStatus" value="ARRIVED">
                                                        <input type="tel" name="confirmPhone" class="form-control" required
                                                               placeholder="SĐT khách" style="width: 120px; min-height: 32px; padding: 4px 8px; font-size: 0.82rem;">
                                                        <button type="submit" class="btn btn-outline btn-sm">Check-in</button>
                                                    </form>
                                                </c:if>
                                                <c:if test="${b.bookingStatus == 'ARRIVED' and b.remainingAmount > 0}">
                                                    <a href="${ctx}${portalBase}/bookings/checkout?id=${b.bookingId}" class="btn btn-success btn-sm">
                                                        <i class="fa-solid fa-cash-register"></i> Thanh toán
                                                    </a>
                                                </c:if>
                                                <c:if test="${b.bookingStatus == 'ARRIVED' and b.remainingAmount <= 0}">
                                                    <form method="post" action="${ctx}${bookingListPath}" style="display: inline;">
                                                        <input type="hidden" name="action" value="updateStatus">
                                                        <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                        <input type="hidden" name="bookingStatus" value="COMPLETED">
                                                        <button type="submit" class="btn btn-success btn-sm">Hoàn tất</button>
                                                    </form>
                                                </c:if>
                                                </c:if>
                                                <a href="${detailUrl}?id=${b.bookingId}" class="btn btn-ghost btn-sm btn-icon" title="Xem chi tiết">
                                                    <i class="fa-solid fa-chevron-right"></i>
                                                </a>
                                            </div>
                                        </td>
                                    </tr>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>

    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
