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
            <div class="card-body text-center" style="padding: 28px;">
                <div class="text-muted" style="font-size: 0.9rem;"><c:choose><c:when test="${not empty groupDoneUrl}">Thanh toán <strong>cả nhóm bàn</strong></c:when><c:otherwise>Đơn <strong><c:out value="${payment.bookingCode}"/></strong></c:otherwise></c:choose> · Số tiền cần chuyển</div>
                <div style="font-size: 2rem; font-weight: 800; color: var(--color-primary);">
                    <fmt:formatNumber value="${payment.amount}" type="number" groupingUsed="true"/> đ
                </div>

                <div style="display: inline-block; padding: 14px; background: #FFF; border: 2px solid var(--color-border); border-radius: 16px; margin: 14px 0;">
                    <img src="${qrImageUrl}" alt="Mã QR thanh toán của quán" width="260" height="260" style="display: block;">
                </div>

                <div style="font-size: 0.9rem; line-height: 1.7;">
                    <div>Ngân hàng: <strong><c:out value="${bankName}"/></strong></div>
                    <div>Số tài khoản: <strong><c:out value="${bankAccount}"/></strong></div>
                    <div>Chủ tài khoản: <strong><c:out value="${bankOwner}"/></strong></div>
                    <div>Nội dung: <strong><c:out value="${payment.transactionCode}"/></strong></div>
                </div>

                <div id="qrStatus" class="alert alert-info mt-3 mb-3" style="justify-content: center;">
                    <i class="fa-solid fa-spinner fa-spin"></i> <span>Đang chờ khách xác nhận chuyển khoản...</span>
                </div>

                <div class="text-muted mb-3" style="font-size: 0.76rem; word-break: break-all;">
                    Link trên mã QR (cùng Wi-Fi): <a href="<c:out value='${confirmUrl}'/>" target="_blank"><c:out value="${confirmUrl}"/></a>
                </div>

                <a href="${ctx}${portalBase}/bookings/checkout?id=${not empty param.id ? param.id : payment.bookingId}${not empty groupDoneUrl ? '&group=1' : ''}" class="btn btn-ghost btn-sm">
                    <i class="fa-solid fa-arrow-left"></i> Đổi sang tiền mặt
                </a>
            </div>
        </div>
    </main>
</div>

<script>
(function () {
    const statusUrl = '${ctx}/api/payments/qr-status?code=' + encodeURIComponent('<c:out value="${payment.transactionCode}"/>');
    const doneUrl = '${ctx}' + ('${groupDoneUrl}' || '${portalBase}/bookings/checkout/done?id=${payment.bookingId}&paymentId=${payment.paymentId}');
    const box = document.getElementById('qrStatus');
    const timer = setInterval(function () {
        fetch(statusUrl).then(r => r.json()).then(res => {
            if (!res || !res.success || !res.data) return;
            if (res.data.status === 'PAID') {
                clearInterval(timer);
                box.className = 'alert alert-success mt-3 mb-3';
                box.innerHTML = '<i class="fa-solid fa-circle-check"></i> <span>Đã nhận được tiền chuyển khoản!</span>';
                setTimeout(function () { window.location.href = doneUrl; }, 2000);
            } else if (res.data.status === 'FAILED') {
                clearInterval(timer);
                box.className = 'alert alert-danger mt-3 mb-3';
                box.innerHTML = '<i class="fa-solid fa-circle-xmark"></i> <span>Giao dịch không thành công.</span>';
            }
        }).catch(() => {});
    }, 2000);
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
