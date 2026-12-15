<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Status Filter Tabs -->
        <div class="card mb-3">
            <div class="card-body flex flex-wrap gap-sm">
                <a href="${ctx}/admin/refunds" class="btn btn-sm ${empty statusFilter ? 'btn-primary' : 'btn-outline'}">Tất cả phiếu hoàn</a>
                <a href="${ctx}/admin/refunds?status=PENDING" class="btn btn-sm ${statusFilter == 'PENDING' ? 'btn-primary' : 'btn-outline'}">Chờ duyệt</a>
                <a href="${ctx}/admin/refunds?status=PROCESSED" class="btn btn-sm ${statusFilter == 'PROCESSED' ? 'btn-primary' : 'btn-outline'}">Đã hoàn tiền</a>
                <a href="${ctx}/admin/refunds?status=REJECTED" class="btn btn-sm ${statusFilter == 'REJECTED' ? 'btn-primary' : 'btn-outline'}">Từ chối</a>
            </div>
        </div>

        <div class="card">
            <div class="card-header"><h3 class="mb-0">Danh sách yêu cầu hủy bàn &amp; hoàn cọc</h3></div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Phiếu # / đơn đặt bàn</th>
                            <th>Khách hàng &amp; nhà hàng</th>
                            <th>Lý do hủy</th>
                            <th>Phí hủy / tiền hoàn</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Xử lý hoàn cọc</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty refunds}">
                                <tr><td colspan="6" class="text-center text-muted" style="padding: 28px;">Không có yêu cầu hoàn cọc nào.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="rf" items="${refunds}">
                                    <tr>
                                        <td>
                                            <strong>#${rf.refundId}</strong>
                                            <div>
                                                <a href="${ctx}/admin/bookings/detail?id=${rf.bookingId}" style="color: var(--color-primary); font-weight: 600;">
                                                    <c:out value="${rf.bookingCode}"/>
                                                </a>
                                            </div>
                                        </td>
                                        <td>
                                            <strong data-cust-bid="${rf.bookingId}"><c:out value="${rf.bookerName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${rf.bookerPhone}"/> · <c:out value="${rf.restaurantName}"/></div>
                                        </td>
                                        <td style="font-size: 0.85rem; max-width: 260px;"><c:out value="${rf.cancellationReason}"/></td>
                                        <td style="font-size: 0.86rem;">
                                            <div class="text-muted">Phí hủy: <fmt:formatNumber value="${rf.cancellationFee}" type="number" groupingUsed="true"/> đ</div>
                                            <div style="color: var(--color-success); font-weight: 700;">Hoàn lại: <fmt:formatNumber value="${rf.refundAmount}" type="number" groupingUsed="true"/> đ</div>
                                        </td>
                                        <td>
                                            <span class="badge ${rf.refundStatus == 'PROCESSED' ? 'badge-success' : (rf.refundStatus == 'REJECTED' ? 'badge-danger' : 'badge-warning')}">
                                                ${rf.refundStatus == 'PROCESSED' ? 'Đã xử lý' : (rf.refundStatus == 'REJECTED' ? 'Từ chối' : 'Chờ duyệt')}
                                            </span>
                                            <c:if test="${not empty rf.processedAt}">
                                                <div class="text-muted" style="font-size: 0.74rem;"><c:out value="${rf.processedAtLabel}"/></div>
                                            </c:if>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <c:choose>
                                                <c:when test="${rf.refundStatus == 'PENDING'}">
                                                    <form method="post" action="${ctx}/admin/refunds" style="display: inline;">
                                                        <input type="hidden" name="refundId" value="${rf.refundId}">
                                                        <input type="hidden" name="refundStatus" value="PROCESSED">
                                                        <button type="submit" class="btn btn-success btn-sm">Duyệt hoàn tiền</button>
                                                    </form>
                                                    <form method="post" action="${ctx}/admin/refunds" style="display: inline;" data-confirm="Từ chối yêu cầu hoàn cọc này?">
                                                        <input type="hidden" name="refundId" value="${rf.refundId}">
                                                        <input type="hidden" name="refundStatus" value="REJECTED">
                                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Từ chối</button>
                                                    </form>
                                                </c:when>
                                                <c:otherwise>
                                                    <span class="text-muted" style="font-size: 0.8rem;">Đã xử lý</span>
                                                </c:otherwise>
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
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
