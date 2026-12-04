<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section">
    <div class="container" style="max-width: 620px;">
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-qrcode" style="color: var(--color-primary);"></i> Quét mã QR để Thanh toán</h3>
                <span class="badge badge-warning"><c:out value="${payment.paymentMethod}"/> · PENDING</span>
            </div>
            <div class="card-body text-center" style="padding: 32px 28px;">
                <p class="text-muted mb-2">
                    Mở <strong>Camera điện thoại</strong> quét mã QR bên dưới, sau đó bấm nút <strong>Xác nhận đã thanh toán</strong> trên điện thoại.
                </p>

                <div style="display: inline-block; padding: 14px; background: #FFF; border: 2px solid var(--color-border); border-radius: 16px; margin: 12px 0;">
                    <img src="${qrImageUrl}" alt="QR Thanh toán" width="240" height="240" style="display: block;">
                </div>

                <div class="mb-3">
                    <div class="text-muted" style="font-size: 0.84rem;">Số tiền thanh toán</div>
                    <div style="font-size: 1.8rem; font-weight: 800; color: var(--color-primary);">
                        <fmt:formatNumber value="${payment.amount}" type="number" groupingUsed="true"/> đ
                    </div>
                    <div class="text-muted" style="font-size: 0.82rem;">
                        Mã GD: <strong><c:out value="${payment.transactionCode}"/></strong> · Đơn: <strong><c:out value="${payment.bookingCode}"/></strong>
                    </div>
                </div>

                <div id="qrPollStatus" class="alert alert-info mb-3" style="justify-content: center;">
                    <i class="fa-solid fa-spinner fa-spin"></i>
                    <span>Đang chờ xác nhận từ điện thoại...</span>
                </div>

                <div class="text-muted mb-3" style="font-size: 0.78rem; word-break: break-all;">
                    Link trên QR (cùng Wi-Fi): <a href="<c:out value='${confirmUrl}'/>" target="_blank"><c:out value="${confirmUrl}"/></a>
                </div>

                <div class="flex-center flex-wrap gap-sm">
                    <form method="post" action="${ctx}/payments/qr-confirm" style="display: inline;">
                        <input type="hidden" name="code" value="<c:out value='${payment.transactionCode}'/>">
                        <input type="hidden" name="source" value="desktop">
                        <button type="submit" class="btn btn-primary">
                            <i class="fa-solid fa-check-circle"></i> Xác nhận ngay trên máy tính
                        </button>
                    </form>
                    <a href="${ctx}/booking/detail?id=${payment.bookingId}" class="btn btn-outline">
                        Xem chi tiết đơn
                    </a>
                </div>
            </div>
        </div>
    </div>
</main>

<script>
(function () {
    const code = "<c:out value='${payment.transactionCode}'/>";
    const statusUrl = "${ctx}/api/payments/qr-status?code=" + encodeURIComponent(code);
    const redirectTarget = "${ctx}/booking/detail?id=${payment.bookingId}";
    const timer = setInterval(function () {
        fetch(statusUrl)
            .then(r => r.json())
            .then(res => {
                if (res && res.success && res.data && res.data.status === 'PAID') {
                    clearInterval(timer);
                    window.location.href = redirectTarget;
                }
            })
            .catch(() => {});
    }, 2000);
})();
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
