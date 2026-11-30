<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Filter Bar -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/bookings" class="grid grid-4" style="gap: 12px; align-items: end;">
                    <div>
                        <label class="form-label" for="admBkKw">Tìm mã đơn / Khách / SĐT / Nhà hàng</label>
                        <input id="admBkKw" name="keyword" type="text" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="BK..., Nguyễn Văn A, 090...">
                    </div>
                    <div>
                        <label class="form-label" for="admBkStatus">Trạng thái</label>
                        <select id="admBkStatus" name="status" class="form-select">
                            <option value="">Tất cả trạng thái</option>
                            <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>PENDING (Chờ duyệt/cọc)</option>
                            <option value="CONFIRMED" ${statusFilter == 'CONFIRMED' ? 'selected' : ''}>CONFIRMED (Đã xác nhận)</option>
                            <option value="ARRIVED" ${statusFilter == 'ARRIVED' ? 'selected' : ''}>ARRIVED (Đã check-in)</option>
                            <option value="COMPLETED" ${statusFilter == 'COMPLETED' ? 'selected' : ''}>COMPLETED (Hoàn tất)</option>
                            <option value="CANCELLED" ${statusFilter == 'CANCELLED' ? 'selected' : ''}>CANCELLED (Đã hủy)</option>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="admBkDate">Ngày hẹn hò</label>
                        <input id="admBkDate" name="bookingDate" type="date" class="form-control" value="<c:out value='${bookingDateFilter}'/>">
                    </div>
                    <div style="display: flex; gap: 8px;">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                        <a href="${ctx}/admin/bookings" class="btn btn-ghost">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- Master Bookings Table -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Danh sách Đơn Đặt bàn (${bookings.size()})</h3>
                <a href="${ctx}/booking/create" class="btn btn-outline btn-sm" target="_blank">
                    <i class="fa-solid fa-plus"></i> Đặt bàn hộ khách
                </a>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã đơn &amp; Ngày giờ</th>
                            <th>Khách hàng</th>
                            <th>Nhà hàng &amp; Bàn</th>
                            <th>Hóa đơn / Đã trả</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Xử lý nhanh</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty bookings}">
                                <tr><td colspan="6" class="text-center text-muted" style="padding: 28px;">Không có đơn đặt bàn nào phù hợp bộ lọc.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="b" items="${bookings}">
                                    <tr>
                                        <td>
                                            <a href="${ctx}/admin/bookings/detail?id=${b.bookingId}" style="font-weight: 700; color: var(--color-primary);">
                                                <c:out value="${b.bookingCode}"/>
                                            </a>
                                            <div class="text-muted" style="font-size: 0.78rem;">
                                                <c:out value="${b.bookingDate}"/> · <c:out value="${b.slotName}"/>
                                            </div>
                                        </td>
                                        <td>
                                            <strong><c:out value="${b.bookerName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${b.bookerPhone}"/></div>
                                            <c:if test="${not empty b.partnerName}">
                                                <div class="text-muted" style="font-size: 0.76rem;"><i class="fa-regular fa-heart"></i> <c:out value="${b.partnerName}"/></div>
                                            </c:if>
                                        </td>
                                        <td>
                                            <strong><c:out value="${b.restaurantName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;">Bàn <c:out value="${b.tableNumber}"/> · <c:out value="${b.areaName}"/> (${b.guestCount} khách)</div>
                                        </td>
                                        <td style="font-size: 0.84rem;">
                                            <div><strong><fmt:formatNumber value="${b.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                                            <div style="color: var(--color-success);">Trả: <fmt:formatNumber value="${b.totalPaid}" type="number" groupingUsed="true"/> đ</div>
                                            <c:if test="${b.remainingAmount > 0}">
                                                <div style="color: #8A5A00;">Còn: <fmt:formatNumber value="${b.remainingAmount}" type="number" groupingUsed="true"/> đ</div>
                                            </c:if>
                                        </td>
                                        <td>
                                            <c:choose>
                                                <c:when test="${b.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info">CONFIRMED</span></c:when>
                                                <c:when test="${b.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold">ARRIVED</span></c:when>
                                                <c:when test="${b.bookingStatus == 'COMPLETED'}"><span class="badge badge-success">COMPLETED</span></c:when>
                                                <c:when test="${b.bookingStatus == 'CANCELLED'}"><span class="badge badge-danger">CANCELLED</span></c:when>
                                                <c:otherwise><span class="badge badge-warning">PENDING</span></c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <a href="${ctx}/admin/bookings/detail?id=${b.bookingId}" class="btn btn-ghost btn-sm" title="Chi tiết">
                                                <i class="fa-solid fa-eye"></i>
                                            </a>
                                            <c:if test="${b.bookingStatus == 'PENDING'}">
                                                <form method="post" action="${ctx}/admin/bookings" style="display: inline;">
                                                    <input type="hidden" name="action" value="updateStatus">
                                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                    <input type="hidden" name="bookingStatus" value="CONFIRMED">
                                                    <button type="submit" class="btn btn-primary btn-sm">Xác nhận</button>
                                                </form>
                                            </c:if>
                                            <c:if test="${b.bookingStatus == 'CONFIRMED'}">
                                                <form method="post" action="${ctx}/admin/bookings" style="display: inline;">
                                                    <input type="hidden" name="action" value="updateStatus">
                                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                    <input type="hidden" name="bookingStatus" value="ARRIVED">
                                                    <button type="submit" class="btn btn-outline btn-sm">Check-in</button>
                                                </form>
                                            </c:if>
                                            <c:if test="${b.bookingStatus == 'ARRIVED'}">
                                                <form method="post" action="${ctx}/admin/bookings" style="display: inline;">
                                                    <input type="hidden" name="action" value="updateStatus">
                                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                    <input type="hidden" name="bookingStatus" value="COMPLETED">
                                                    <button type="submit" class="btn btn-success btn-sm">Hoàn tất</button>
                                                </form>
                                            </c:if>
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
