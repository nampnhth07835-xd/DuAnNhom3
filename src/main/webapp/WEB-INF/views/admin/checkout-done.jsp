<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="card" style="max-width: 560px; margin: 0 auto;">
            <div class="card-body" style="padding: 28px;">
                <div class="text-center mb-3">
                    <div style="font-size: 2.6rem; color: var(--color-success);"><i class="fa-solid fa-circle-check"></i></div>
                    <h2 class="mb-1">Đã thu tiền</h2>
                    <div class="text-muted">Đơn <c:out value="${booking.bookingCode}"/> · Bàn <c:out value="${booking.tableNumber}"/> · <c:out value="${booking.bookerName}"/></div>
                </div>

                <c:if test="${not empty payment}">
                    <div style="display: grid; gap: 8px; font-size: 0.95rem;">
                        <div class="flex-between"><span>Hình thức</span><strong><c:out value="${payment.paymentMethodLabel}"/></strong></div>
                        <div class="flex-between"><span>Số tiền thu</span><strong><fmt:formatNumber value="${payment.amount}" type="number" groupingUsed="true"/> đ</strong></div>
                        <c:if test="${not empty payment.cashReceived}">
                            <div class="flex-between"><span>Khách đưa</span><strong><fmt:formatNumber value="${payment.cashReceived}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="font-size: 1.3rem;"><span>Tiền thừa trả khách</span>
                                <strong style="color: var(--color-success);"><fmt:formatNumber value="${payment.changeAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                        </c:if>
                        <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 4px 0;">
                        <div class="flex-between"><span>Tổng hóa đơn</span><strong><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                        <div class="flex-between"><span>Giờ vào / giờ ra</span><strong><c:out value="${booking.checkInDisplay}"/> → <c:out value="${not empty booking.checkOutDisplay ? booking.checkOutDisplay : 'vừa ghi nhận'}"/></strong></div>
                        <div class="flex-between" style="color: var(--color-success);"><span>Khách đã trả cả đơn (gồm cọc)</span><strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                        <div class="flex-between"><span>Còn lại</span><strong><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                    </div>
                </c:if>

                <c:choose>
                    <c:when test="${servicesDone}">
                        <div class="alert alert-success mt-3 mb-0"><i class="fa-solid fa-flag-checkered"></i> Tất cả dịch vụ đã hoàn tất, đơn đã đóng.</div>
                    </c:when>
                    <c:when test="${pendingChecklist > 0}">
                        <div class="alert alert-danger mt-3 mb-0">
                            <i class="fa-solid fa-bell"></i> <strong>Ưu tiên:</strong> khách đã thanh toán nhưng còn ${pendingChecklist} hạng mục dịch vụ chưa hoàn tất.
                            <a href="${opsDetailUrl}?id=${booking.bookingId}"><strong>Lên đồ &amp; hoàn tất ngay</strong></a>
                        </div>
                    </c:when>
                </c:choose>

                <div class="flex-center flex-wrap gap-sm mt-3">
                    <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}" target="_blank" class="btn btn-primary">
                        <i class="fa-solid fa-file-invoice"></i> Xem chi tiết &amp; in hóa đơn
                    </a>
                    <a href="${opsDetailUrl}?id=${booking.bookingId}" class="btn btn-outline">Xem đơn</a>
                    <a href="${ctx}${portalBase == '/staff' ? '/staff/bookings' : '/admin/bookings'}" class="btn btn-ghost">Về danh sách</a>
                </div>
            </div>
        </div>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
