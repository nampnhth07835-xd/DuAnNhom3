<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <a href="${opsDetailUrl}?id=${booking.bookingId}" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Quay lại đơn
            </a>
        </div>

        <c:if test="${pendingChecklist > 0}">
            <div class="alert alert-warning mb-3">
                <i class="fa-solid fa-triangle-exclamation"></i>
                Đơn còn <strong>${pendingChecklist}</strong> hạng mục dịch vụ chưa hoàn tất. Sau khi thu tiền cần hoàn tất ngay.
            </div>
        </c:if>

        <div style="display: grid; grid-template-columns: 1.1fr 0.9fr; gap: 20px; align-items: start;" class="hero-grid">
            <!-- ===== HOA DON ===== -->
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0"><i class="fa-solid fa-receipt"></i> Hóa đơn bàn <c:out value="${booking.tableNumber}"/></h3>
                    <span class="text-muted" style="font-size: 0.85rem;"><c:out value="${booking.bookerName}"/> · <c:out value="${booking.bookerPhone}"/></span>
                </div>
                <div class="card-body" style="display: grid; gap: 8px; font-size: 0.92rem;">
                    <c:set var="stayFee" value="${not empty stayInfo and stayInfo.extraFee > 0 ? stayInfo.extraFee : 0}"/>
                    <c:if test="${bill.tableSurcharge - stayFee > 0}">
                        <div class="flex-between"><span>Phụ thu bàn &amp; giờ</span><span><fmt:formatNumber value="${bill.tableSurcharge - stayFee}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <c:if test="${stayFee > 0}">
                        <div class="flex-between" style="color: #B45309;"><span>Phụ phí ngồi quá giờ <small>(vào bàn ${stayInfo.checkInText}, ngồi ${stayInfo.stayedLabel} / đặt ${stayInfo.bookedLabel})</small></span><span><fmt:formatNumber value="${stayFee}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <c:if test="${bill.decorCost > 0}">
                        <div class="flex-between"><span>Trang trí</span><span><fmt:formatNumber value="${bill.decorCost}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <c:if test="${bill.cakeCost > 0}">
                        <div class="flex-between"><span>Bánh</span><span><fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <c:if test="${bill.giftCost > 0}">
                        <div class="flex-between"><span>Hoa &amp; quà</span><span><fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <c:forEach var="ml" items="${menuLines}">
                        <div class="flex-between"><span>${ml.quantity} × <c:out value="${ml.itemName}"/></span><span><fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:forEach>
                    <c:if test="${empty menuLines and bill.menuCost > 0}">
                        <div class="flex-between"><span>Thực đơn</span><span><fmt:formatNumber value="${bill.menuCost}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <c:if test="${bill.photographyCost > 0}">
                        <div class="flex-between"><span>Chụp ảnh / quay phim</span><span><fmt:formatNumber value="${bill.photographyCost}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <c:if test="${bill.discountAmount > 0}">
                        <div class="flex-between" style="color: var(--color-success);"><span>Giảm giá</span><span>-<fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 6px 0;">
                    <div class="flex-between"><strong>Tổng cộng</strong><strong><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                    <div class="flex-between" style="color: var(--color-success);"><span>Đã thanh toán</span><span><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</span></div>
                    <div class="flex-between" style="font-size: 1.2rem;">
                        <strong>Còn phải thu</strong>
                        <strong style="color: var(--color-primary);"><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong>
                    </div>
                </div>
            </div>

            <div style="display: grid; gap: 20px;">
                <!-- ===== VOUCHER ===== -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-ticket"></i> Voucher</h3></div>
                    <div class="card-body">
                        <c:choose>
                            <c:when test="${bill.discountAmount > 0}">
                                <p class="mb-0" style="color: var(--color-success);"><i class="fa-solid fa-circle-check"></i> Đơn đã được giảm <fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ.</p>
                            </c:when>
                            <c:when test="${bill.remainingAmount <= 0}">
                                <p class="text-muted mb-0">Đơn đã thanh toán đủ.</p>
                            </c:when>
                            <c:otherwise>
                                <form method="post" action="${ctx}${portalBase}/bookings">
                                    <input type="hidden" name="action" value="applyCoupon">
                                    <input type="hidden" name="returnTo" value="checkout">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <c:if test="${empty coupons}"><p class="text-muted" style="font-size: 0.86rem;">Khách chưa có voucher phù hợp.</p></c:if>
                                    <div style="display: grid; gap: 8px; margin-bottom: 10px;">
                                        <c:forEach var="cp" items="${coupons}" varStatus="st">
                                            <label style="display: flex; gap: 10px; align-items: center; padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 10px; cursor: pointer; ${cp.estimatedDiscount <= 0 ? 'opacity: 0.5;' : ''}">
                                                <input type="radio" name="couponCode" value="<c:out value='${cp.code}'/>" ${st.first and cp.estimatedDiscount > 0 ? 'checked' : ''} ${cp.estimatedDiscount <= 0 ? 'disabled' : ''}>
                                                <span style="flex: 1;">
                                                    <strong><c:out value="${cp.code}"/></strong>
                                                    <c:if test="${cp.personal}"><span class="badge badge-gold" style="font-size: 0.68rem;">Của khách</span></c:if>
                                                    <c:if test="${st.first and cp.estimatedDiscount > 0}"><span class="badge badge-success" style="font-size: 0.68rem;">Tốt nhất</span></c:if>
                                                    <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${cp.discountLabel}"/>
                                                        <c:if test="${cp.minOrderValue > 0}"> · đơn từ <fmt:formatNumber value="${cp.minOrderValue}" type="number" groupingUsed="true"/> đ</c:if>
                                                    </div>
                                                </span>
                                                <strong style="color: var(--color-success);">
                                                    <c:choose>
                                                        <c:when test="${cp.estimatedDiscount > 0}">-<fmt:formatNumber value="${cp.estimatedDiscount}" type="number" groupingUsed="true"/> đ</c:when>
                                                        <c:otherwise>Chưa đủ điều kiện</c:otherwise>
                                                    </c:choose>
                                                </strong>
                                            </label>
                                        </c:forEach>
                                    </div>
                                    <div style="display: flex; gap: 8px;">
                                        <input type="text" id="manualCoupon" class="form-control" placeholder="Hoặc nhập mã khác" style="text-transform: uppercase;">
                                        <button type="submit" class="btn btn-outline btn-sm" onclick="useManualCoupon(this.form)">Áp dụng</button>
                                    </div>
                                </form>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <!-- ===== THU TIEN ===== -->
                <c:if test="${bill.remainingAmount > 0}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-cash-register"></i> Thu tiền</h3></div>
                        <div class="card-body">
                            <form method="post" action="${ctx}${portalBase}/bookings" id="payForm">
                                <input type="hidden" name="action" value="counterPay">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <input type="hidden" name="paymentMethod" id="payMethod" value="CASH">

                                <div class="grid grid-2 mb-3" style="gap: 8px;">
                                    <button type="button" class="btn btn-primary js-method" data-method="CASH"><i class="fa-solid fa-money-bill-wave"></i> Tiền mặt</button>
                                    <button type="button" class="btn btn-outline js-method" data-method="QR"><i class="fa-solid fa-qrcode"></i> Chuyển khoản QR</button>
                                </div>

                                <div id="cashBox">
                                    <div class="form-group">
                                        <label class="form-label" for="cashReceived">Khách đưa (đ)</label>
                                        <input id="cashReceived" name="cashReceived" type="number" min="0" step="1000" class="form-control" style="font-size: 1.2rem;">
                                    </div>
                                    <div class="flex flex-wrap gap-sm mb-3" id="quickCash"></div>
                                    <div class="flex-between" style="font-size: 1.1rem;">
                                        <span>Tiền thừa trả khách</span>
                                        <strong id="changeLabel" style="color: var(--color-success);">0 đ</strong>
                                    </div>
                                </div>
                                <div id="qrBox" style="display: none;">
                                    <p class="text-muted mb-0" style="font-size: 0.88rem;">
                                        Khách quét mã QR của quán (<c:out value="${bankName}"/> · <c:out value="${bankAccount}"/>) và xác nhận trên điện thoại. Màn hình sẽ tự báo khi đã nhận tiền.
                                    </p>
                                </div>

                                <button type="button" class="btn btn-success w-full mt-3" style="padding: 12px;" onclick="openPayConfirm()">
                                    Tiếp tục
                                </button>
                            </form>
                        </div>
                    </div>
                </c:if>
            </div>
        </div>
    </main>
</div>

<!-- Buoc xac nhan trung gian truoc khi thu tien -->
<div id="payConfirmModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 440px;">
        <div class="modal-header">
            <h3 class="mb-0">Xác nhận thu tiền</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body" style="display: grid; gap: 8px; font-size: 0.95rem;">
            <div class="flex-between"><span>Đơn</span><strong><c:out value="${booking.bookingCode}"/> · Bàn <c:out value="${booking.tableNumber}"/></strong></div>
            <div class="flex-between"><span>Hình thức</span><strong id="cfMethod"></strong></div>
            <div class="flex-between"><span>Số tiền cần thu</span><strong id="cfDue"></strong></div>
            <div class="flex-between" id="cfCashRow"><span>Khách đưa</span><strong id="cfCash"></strong></div>
            <div class="flex-between" id="cfChangeRow" style="font-size: 1.1rem;"><span>Tiền thừa</span><strong id="cfChange" style="color: var(--color-success);"></strong></div>
        </div>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Quay lại</button>
            <button type="button" class="btn btn-success" id="cfSubmit" onclick="submitPay()"></button>
        </div>
    </div>
</div>

<script>
const DUE = Number('${bill.remainingAmount}');
const fmt = (n) => Math.round(n).toLocaleString('vi-VN') + ' đ';

function useManualCoupon(form) {
    const v = (document.getElementById('manualCoupon').value || '').trim().toUpperCase();
    if (!v) return;
    form.querySelectorAll('input[name="couponCode"]').forEach(r => r.checked = false);
    const hidden = document.createElement('input');
    hidden.type = 'hidden'; hidden.name = 'couponCode'; hidden.value = v;
    form.appendChild(hidden);
}

function currentMethod() { return document.getElementById('payMethod') ? document.getElementById('payMethod').value : 'CASH'; }

function updateChange() {
    const input = document.getElementById('cashReceived');
    if (!input) return;
    const given = Number(input.value || 0);
    const label = document.getElementById('changeLabel');
    if (given < DUE) {
        label.textContent = given > 0 ? 'Còn thiếu ' + fmt(DUE - given) : '0 đ';
        label.style.color = given > 0 ? 'var(--color-danger)' : 'var(--color-success)';
    } else {
        label.textContent = fmt(given - DUE);
        label.style.color = 'var(--color-success)';
    }
}

function buildQuickCash() {
    const box = document.getElementById('quickCash');
    if (!box) return;
    const options = [DUE];
    [50000, 100000, 200000, 500000].forEach(step => {
        const v = Math.ceil(DUE / step) * step;
        if (v > DUE && !options.includes(v)) options.push(v);
    });
    options.slice(0, 5).forEach(v => {
        const b = document.createElement('button');
        b.type = 'button';
        b.className = 'btn btn-ghost btn-sm';
        b.style.border = '1px solid var(--color-border)';
        b.textContent = v === DUE ? 'Đủ tiền' : fmt(v);
        b.onclick = () => { document.getElementById('cashReceived').value = v; updateChange(); };
        box.appendChild(b);
    });
}

function openPayConfirm() {
    const method = currentMethod();
    document.getElementById('cfDue').textContent = fmt(DUE);
    if (method === 'CASH') {
        const given = Number(document.getElementById('cashReceived').value || 0);
        if (given < DUE) {
            App.toast('Số tiền khách đưa phải từ ' + fmt(DUE) + ' trở lên.', 'error');
            document.getElementById('cashReceived').focus();
            return;
        }
        document.getElementById('cfMethod').textContent = 'Tiền mặt';
        document.getElementById('cfCash').textContent = fmt(given);
        document.getElementById('cfChange').textContent = fmt(given - DUE);
        document.getElementById('cfCashRow').style.display = '';
        document.getElementById('cfChangeRow').style.display = '';
        document.getElementById('cfSubmit').textContent = 'Đã nhận tiền, in hóa đơn';
    } else {
        document.getElementById('cfMethod').textContent = 'Chuyển khoản QR';
        document.getElementById('cfCashRow').style.display = 'none';
        document.getElementById('cfChangeRow').style.display = 'none';
        document.getElementById('cfSubmit').textContent = 'Tạo mã QR';
    }
    App.openModal('payConfirmModal');
}

function submitPay() {
    document.getElementById('cfSubmit').disabled = true;
    document.getElementById('payForm').submit();
}

document.addEventListener('DOMContentLoaded', function () {
    document.querySelectorAll('.js-method').forEach(btn => btn.addEventListener('click', function () {
        document.getElementById('payMethod').value = this.dataset.method;
        document.querySelectorAll('.js-method').forEach(b => b.className = 'btn ' + (b === this ? 'btn-primary' : 'btn-outline') + ' js-method');
        document.getElementById('cashBox').style.display = this.dataset.method === 'CASH' ? '' : 'none';
        document.getElementById('qrBox').style.display = this.dataset.method === 'QR' ? '' : 'none';
    }));
    const input = document.getElementById('cashReceived');
    if (input) input.addEventListener('input', updateChange);
    buildQuickCash();
});
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
