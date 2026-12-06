<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Search & Date Filter -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}${portalBase}/payments" class="grid grid-4" style="gap: 12px; align-items: end;">
                    <c:if test="${portal == 'staff'}"><input type="hidden" name="history" value="1"></c:if>
                    <div>
                        <label class="form-label" for="payKw">Mã GD / mã đơn / khách hàng</label>
                        <input id="payKw" name="keyword" type="text" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="TXN..., BK..., Tên khách...">
                    </div>
                    <div>
                        <label class="form-label" for="payStatus">Trạng thái GD</label>
                        <select id="payStatus" name="status" class="form-select">
                            <option value="">Tất cả</option>
                            <option value="PAID" ${statusFilter == 'PAID' ? 'selected' : ''}>Đã thanh toán</option>
                            <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ xác nhận</option>
                            <option value="FAILED" ${statusFilter == 'FAILED' ? 'selected' : ''}>Thất bại</option>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="payFrom">Từ ngày</label>
                        <input id="payFrom" name="fromDate" type="date" class="form-control" value="<c:out value='${fromDate}'/>">
                    </div>
                    <div>
                        <label class="form-label" for="payTo">Đến ngày</label>
                        <div style="display: flex; gap: 6px;">
                            <input id="payTo" name="toDate" type="date" class="form-control" value="<c:out value='${toDate}'/>">
                            <button type="submit" class="btn btn-primary"><i class="fa-solid fa-filter"></i></button>
                            <a href="${ctx}${portalBase}/payments${portal == 'staff' ? '?history=1' : ''}" class="btn btn-ghost">Reset</a>
                        </div>
                    </div>
                </form>
            </div>
        </div>

        <!-- Payments Ledger Table -->
        <div class="card">
            <div class="card-header"><h3 class="mb-0">Lịch sử giao dịch thanh toán</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã giao dịch</th>
                            <th>Đơn đặt bàn</th>
                            <th>Khách hàng &amp; nhà hàng</th>
                            <th>Loại &amp; phương thức</th>
                            <th>Số tiền</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Đối soát</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty payments}">
                                <tr><td colspan="7" class="text-center text-muted" style="padding: 28px;">Chưa có giao dịch thanh toán nào.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="p" items="${payments}">
                                    <tr>
                                        <td>
                                            <code><c:out value="${p.transactionCode}"/></code>
                                            <div class="text-muted" style="font-size: 0.76rem;"><c:out value="${p.paidAt}"/></div>
                                        </td>
                                        <td>
                                            <a href="${ctx}${portalBase}/bookings/detail?id=${p.bookingId}" style="font-weight: 700; color: var(--color-primary);">
                                                <c:out value="${p.bookingCode}"/>
                                            </a>
                                        </td>
                                        <td>
                                            <strong><c:out value="${p.customerName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${p.restaurantName}"/></div>
                                        </td>
                                        <td style="font-size: 0.84rem;">
                                            <span class="badge badge-neutral"><c:out value="${p.paymentMethod}"/></span>
                                            <div class="text-muted mt-1"><c:out value="${p.paymentType}"/></div>
                                        </td>
                                        <td><strong style="color: var(--color-primary);"><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/> đ</strong></td>
                                        <td>
                                            <span class="badge ${p.paymentStatus == 'PAID' ? 'badge-success' : (p.paymentStatus == 'FAILED' ? 'badge-danger' : 'badge-warning')}">
                                                <c:out value="${p.paymentStatus}"/>
                                            </span>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <c:if test="${p.paymentStatus != 'PAID'}">
                                                <form method="post" action="${ctx}${portalBase}/payments" style="display: inline;">
                                                    <input type="hidden" name="paymentId" value="${p.paymentId}">
                                                    <input type="hidden" name="paymentStatus" value="PAID">
                                                    <button type="submit" class="btn btn-success btn-sm">Xác nhận PAID</button>
                                                </form>
                                            </c:if>
                                            <c:if test="${p.paymentStatus == 'PENDING'}">
                                                <form method="post" action="${ctx}${portalBase}/payments" style="display: inline;">
                                                    <input type="hidden" name="paymentId" value="${p.paymentId}">
                                                    <input type="hidden" name="paymentStatus" value="FAILED">
                                                    <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Thất bại</button>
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
