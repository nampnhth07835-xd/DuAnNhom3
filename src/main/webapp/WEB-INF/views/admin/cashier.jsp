<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <%-- Ban dang cho thanh toan --%>
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-receipt"></i> Bàn chờ thanh toán</h3>
                <span class="badge badge-warning">${fn:length(waitingBills)} hóa đơn</span>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-no-paging>
                    <thead><tr><th>Bàn</th><th>Khách</th><th class="num">Tổng hóa đơn</th><th class="num">Đã trả</th><th class="num">Còn phải thu</th><th style="text-align: right;"></th></tr></thead>
                    <tbody>
                    <c:if test="${empty waitingBills}">
                        <tr><td colspan="6" class="text-center text-muted" style="padding: 28px;">Không có bàn nào đang chờ thanh toán.</td></tr>
                    </c:if>
                    <c:forEach var="b" items="${waitingBills}">
                        <tr>
                            <td>
                                <div class="cell-title">Bàn <c:out value="${b.tableNumber}"/></div>
                                <div class="cell-sub">Vào <c:out value="${b.displayTime}"/><c:if test="${b.bookingDate != todayDate}"> · <span style="color: var(--color-danger);">từ hôm trước</span></c:if></div>
                            </td>
                            <td>
                                <div class="cell-title"><c:out value="${b.bookerName}"/></div>
                                <div class="cell-sub"><c:out value="${b.bookingCode}"/> · ${b.guestCount} khách</div>
                            </td>
                            <td class="num"><fmt:formatNumber value="${b.totalAmount}" type="number" groupingUsed="true"/> đ</td>
                            <td class="num"><fmt:formatNumber value="${b.totalPaid}" type="number" groupingUsed="true"/> đ</td>
                            <td class="num"><strong style="color: var(--color-warning);"><fmt:formatNumber value="${b.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></td>
                            <td style="text-align: right; white-space: nowrap;">
                                <a href="${ctx}${portalBase}/bookings/checkout?id=${b.bookingId}" class="btn btn-success btn-sm"><i class="fa-solid fa-cash-register"></i> Thu tiền</a>
                            </td>
                        </tr>
                    </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>

        <%-- Giao dich trong ngay --%>
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-money-bill-transfer"></i> Đã thu hôm nay</h3>
                <div style="display: flex; gap: 8px; flex-wrap: wrap; align-items: center;">
                    <span class="badge badge-success">Tổng <fmt:formatNumber value="${collected}" type="number" groupingUsed="true"/> đ</span>
                    <span class="badge badge-neutral">Tiền mặt <fmt:formatNumber value="${collectedCash}" type="number" groupingUsed="true"/> đ</span>
                    <span class="badge badge-info">Chuyển khoản <fmt:formatNumber value="${collectedTransfer}" type="number" groupingUsed="true"/> đ</span>
                    <a href="${ctx}${portalBase}/payments?history=1" class="btn btn-ghost btn-sm">Tra cứu giao dịch cũ</a>
                </div>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead><tr><th>Giờ</th><th>Đơn</th><th>Khách</th><th>Khoản</th><th>Hình thức</th><th class="num">Số tiền</th><th>Trạng thái</th></tr></thead>
                    <tbody>
                    <c:if test="${empty dayPayments}">
                        <tr><td colspan="7" class="text-center text-muted" style="padding: 24px;">Chưa có giao dịch nào hôm nay.</td></tr>
                    </c:if>
                    <c:forEach var="p" items="${dayPayments}">
                        <c:set var="paidTimeStr"><c:out value="${not empty p.paidAt ? p.paidAt.toLocalTime() : ''}"/></c:set>
                        <tr>
                            <td><strong><c:out value="${fn:length(paidTimeStr) >= 5 ? fn:substring(paidTimeStr, 0, 5) : '—'}"/></strong></td>
                            <td>
                                <a href="${opsDetailUrl}?id=${p.bookingId}" class="cell-link"><c:out value="${p.bookingCode}"/></a>
                                <div class="cell-sub"><c:out value="${p.transactionCode}"/></div>
                            </td>
                            <td><c:out value="${p.customerName}"/></td>
                            <td><c:out value="${p.paymentTypeLabel}"/></td>
                            <td><span class="badge badge-neutral"><c:out value="${p.paymentMethod}"/></span></td>
                            <td class="num"><strong><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/> đ</strong></td>
                            <td><span class="badge"><c:out value="${p.paymentStatus}"/></span></td>
                        </tr>
                    </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
