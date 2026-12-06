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
                <h3 class="mb-0"><i class="fa-solid fa-qrcode" style="color: var(--color-primary);"></i> Quét mã QR để thanh toán</h3>
                <span class="badge badge-warning"><c:out value="${payment.paymentMethod}"/> · PENDING</span>
            </div>
            <div class="card-body text-center" style="padding: 32px 28px;">
                <p class="text-muted mb-2">
                    Mở <strong>Camera điện thoại</strong> quét mã QR bên dưới, sau đó bấm nút <strong>Xác nhận đã thanh toán</strong> trên điện thoại.
                </p>

                <div style="display: inline-block; padding: 14px; background: #FFF; border: 2px solid var(--color-border); border-radius: 16px; margin: 12px 0;">
                    <img src="${qrImageUrl}" alt="QR Thanh toán" width="240" height="240" style="display: block;">
                </div>

                <div class="mb-3" style="font-size: 0.88rem; line-height: 1.7;">
                    <div>Ngân hàng: <strong><c:out value="${bankName}"/></strong> · STK: <strong><c:out value="${bankAccount}"/></strong></div>
                    <div>Chủ tài khoản: <strong><c:out value="${bankOwner}"/></strong></div>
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

                <c:if test="${not empty paymentDeadlineMs}">
                    <div id="qrCountdownBox" class="alert alert-warning mb-3" style="justify-content: center;">
                        <i class="fa-regular fa-clock"></i>
                        <span>Thời gian chuyển khoản còn lại: <strong id="qrCountdown">--:--</strong>. Quá hạn đơn sẽ tự hủy và bàn được trả lại.</span>
                    </div>
                </c:if>

                <div id="qrPollStatus" class="alert alert-info mb-3" style="justify-content: center;">
                    <i class="fa-solid fa-spinner fa-spin"></i>
                    <span>Đang chờ xác nhận từ điện thoại...</span>
                </div>

                <div class="text-muted mb-3" style="font-size: 0.78rem; word-break: break-all;">
                    Link trên QR (cùng Wi-Fi): <a href="<c:out value='${confirmUrl}'/>" target="_blank"><c:out value="${confirmUrl}"/></a>
                </div>

                <div class="flex-center flex-wrap gap-sm">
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
    const deadlineMs = Number('${not empty paymentDeadlineMs ? paymentDeadlineMs : 0}');
    const statusBox = document.getElementById('qrPollStatus');
    let finished = false;

    function showStatus(cls, icon, text) {
        statusBox.className = 'alert ' + cls + ' mb-3';
        statusBox.innerHTML = '<i class="fa-solid ' + icon + '"></i> <span>' + text + '</span>';
    }

    function finish() {
        finished = true;
        clearInterval(timer);
        if (countdownTimer) clearInterval(countdownTimer);
        const cd = document.getElementById('qrCountdownBox');
        if (cd) cd.style.display = 'none';
    }

    const timer = setInterval(function () {
        if (finished) return;
        fetch(statusUrl)
            .then(r => r.json())
            .then(res => {
                if (!res || !res.success || !res.data) return;
                if (res.data.status === 'PAID') {
                    finish();
                    showStatus('alert-success', 'fa-circle-check', 'Đã nhận được tiền. Đơn đặt bàn đã được xác nhận, đang chuyển trang...');
                    setTimeout(function () { window.location.href = redirectTarget; }, 2500);
                } else if (res.data.status === 'FAILED') {
                    finish();
                    showStatus('alert-danger', 'fa-circle-xmark', 'Đã quá hạn chuyển khoản. Đơn đặt bàn đã tự hủy.');
                }
            })
            .catch(() => {});
    }, 2000);

    let countdownTimer = null;
    if (deadlineMs > 0) {
        const el = document.getElementById('qrCountdown');
        const tick = function () {
            const left = Math.max(0, Math.floor((deadlineMs - Date.now()) / 1000));
            el.textContent = String(Math.floor(left / 60)).padStart(2, '0') + ':' + String(left % 60).padStart(2, '0');
            if (left <= 0 && !finished) {
                finish();
                showStatus('alert-danger', 'fa-circle-xmark', 'Đã quá hạn chuyển khoản. Đơn đặt bàn sẽ tự hủy và bàn được trả lại.');
            }
        };
        tick();
        countdownTimer = setInterval(tick, 1000);
    }
})();
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
