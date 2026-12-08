<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Ket qua thu tien gop ca nhom ban lien ket --%>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="card" style="max-width: 620px; margin: 0 auto;">
            <div class="card-body" style="padding: 28px;">
                <div class="text-center mb-3">
                    <div style="font-size: 2.6rem; color: var(--color-success);"><i class="fa-solid fa-circle-check"></i></div>
                    <h2 class="mb-1">Đã thu tiền cả nhóm</h2>
                    <div class="text-muted">Nhóm của <c:out value="${groupTotals.rootBooker}"/> · ${groupTotals.count} bàn: <c:out value="${groupTotals.tables}"/></div>
                </div>

                <div style="display: grid; gap: 8px; font-size: 0.95rem;">
                    <c:if test="${not empty payment}">
                        <div class="flex-between"><span>Hình thức</span><strong><c:out value="${payment.paymentMethodLabel}"/></strong></div>
                    </c:if>
                    <c:if test="${not empty cashGiven}">
                        <div class="flex-between"><span>Khách đưa</span><strong><fmt:formatNumber value="${cashGiven}" type="number" groupingUsed="true"/> đ</strong></div>
                        <div class="flex-between" style="font-size: 1.3rem;"><span>Tiền thừa trả khách</span>
                            <strong style="color: var(--color-success);"><fmt:formatNumber value="${cashChange}" type="number" groupingUsed="true"/> đ</strong></div>
                    </c:if>
                    <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 4px 0;">
                    <c:forEach var="sec" items="${groupSections}">
                        <div class="flex-between">
                            <span>Bàn <strong><c:out value="${sec.booking.tableNumber}"/></strong> <span class="text-muted" style="font-size: 0.82rem;">· <c:out value="${sec.booking.bookingCode}"/></span></span>
                            <span>
                                <fmt:formatNumber value="${sec.bill.totalAmount}" type="number" groupingUsed="true"/> đ ·
                                <c:choose>
                                    <c:when test="${sec.bill.remainingAmount <= 0}"><span style="color: var(--color-success);">đã trả đủ</span></c:when>
                                    <c:otherwise><span style="color: var(--color-danger);">còn <fmt:formatNumber value="${sec.bill.remainingAmount}" type="number" groupingUsed="true"/> đ</span></c:otherwise>
                                </c:choose>
                                <c:if test="${sec.booking.bookingStatus == 'COMPLETED'}"><span class="badge badge-neutral" style="margin-left: 4px;">Đã đóng</span></c:if>
                            </span>
                        </div>
                    </c:forEach>
                    <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 4px 0;">
                    <div class="flex-between" style="font-size: 1.1rem;"><strong>Tổng cả nhóm</strong><strong><fmt:formatNumber value="${groupTotals.total}" type="number" groupingUsed="true"/> đ</strong></div>
                    <div class="flex-between"><span>Còn lại</span><strong><fmt:formatNumber value="${groupTotals.remaining}" type="number" groupingUsed="true"/> đ</strong></div>
                </div>

                <c:choose>
                    <c:when test="${completedCount == groupTotals.count}">
                        <div class="alert alert-success mt-3 mb-0"><i class="fa-solid fa-flag-checkered"></i> Tất cả dịch vụ đã hoàn tất, cả ${groupTotals.count} bàn đã đóng.</div>
                    </c:when>
                    <c:otherwise>
                        <c:forEach var="sec" items="${groupSections}">
                            <c:if test="${sec.booking.bookingStatus != 'COMPLETED' and sec.bill.remainingAmount <= 0}">
                                <div class="alert alert-warning mt-3 mb-0">
                                    <i class="fa-solid fa-bell"></i> Bàn <strong><c:out value="${sec.booking.tableNumber}"/></strong> đã thanh toán nhưng còn dịch vụ chưa hoàn tất.
                                    <a href="${opsDetailUrl}?id=${sec.booking.bookingId}"><strong>Mở bàn</strong></a>
                                </div>
                            </c:if>
                        </c:forEach>
                    </c:otherwise>
                </c:choose>

                <div class="flex-center flex-wrap gap-sm mt-3">
                    <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}&group=1" target="_blank" class="btn btn-primary">
                        <i class="fa-solid fa-print"></i> In hóa đơn gộp cả nhóm
                    </a>
                    <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}&group=1&download=pdf" target="_blank" class="btn btn-outline">
                        <i class="fa-solid fa-file-pdf"></i> PDF
                    </a>
                    <a href="${ctx}${portalBase == '/staff' ? '/staff/bookings' : '/admin/bookings'}" class="btn btn-ghost">Về danh sách</a>
                </div>
            </div>
        </div>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
