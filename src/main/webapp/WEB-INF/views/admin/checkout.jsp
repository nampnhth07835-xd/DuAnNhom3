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
                    <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portalBase == '/staff' ? 'staff' : 'admin'}" target="_blank" class="btn btn-outline btn-sm">
                        <i class="fa-solid fa-file-invoice"></i> Xem chi tiết hóa đơn
                    </a>
                </div>
                <style>
                    .inv { display: grid; gap: 0; font-size: 0.92rem; }
                    .inv-sec { font-size: 0.72rem; font-weight: 700; letter-spacing: .06em; text-transform: uppercase; color: var(--color-text-muted, #8a7f86); margin: 10px 0 2px; }
                    .inv-sec:first-child { margin-top: 0; }
                    .inv-row { display: grid; grid-template-columns: 34px minmax(0, 1fr) auto; gap: 8px; align-items: baseline; padding: 6px 0; border-bottom: 1px dotted var(--color-border, #e8ddd6); }
                    .inv-row .inv-name { grid-column: 1 / 3; }
                    .inv-row .inv-qty + .inv-name { grid-column: 2; }
                    .inv-qty { color: var(--color-text-muted, #8a7f86); font-variant-numeric: tabular-nums; }
                    .inv-amt { text-align: right; font-variant-numeric: tabular-nums; white-space: nowrap; font-weight: 600; }
                    .inv-sub { padding: 3px 0; font-size: 0.84em; color: var(--color-text-muted, #8a7f86); border-bottom: 0; }
                    .inv-sub .inv-amt { font-weight: 400; }
                    .inv-total { margin-top: 12px; padding: 10px 12px; border-radius: 12px; background: var(--color-surface-alt, #faf6f3); display: grid; gap: 4px; }
                    .inv-total .inv-row { border-bottom: 0; padding: 2px 0; }
                    .inv-due { font-size: 1.25rem; padding-top: 6px !important; margin-top: 4px; border-top: 1px dashed var(--color-border, #e8ddd6) !important; }
                    .inv-due .inv-amt { color: var(--color-primary); font-weight: 800; }
                </style>
                <div class="card-body inv">
                    <c:if test="${bill.tableSurcharge > 0 or bill.decorCost > 0 or bill.cakeCost > 0 or bill.giftCost > 0 or bill.photographyCost > 0}">
                        <div class="inv-sec">Bàn &amp; dịch vụ</div>
                    </c:if>
                    <c:if test="${bill.tableSurcharge > 0}"><div class="inv-row"><span class="inv-name">Phụ thu bàn</span><span class="inv-amt"><fmt:formatNumber value="${bill.tableSurcharge}" type="number" groupingUsed="true"/> đ</span></div></c:if>
                    <c:if test="${bill.decorCost > 0}"><div class="inv-row"><span class="inv-name">Trang trí</span><span class="inv-amt"><fmt:formatNumber value="${bill.decorCost}" type="number" groupingUsed="true"/> đ</span></div></c:if>
                    <c:if test="${bill.cakeCost > 0}"><div class="inv-row"><span class="inv-name">Bánh</span><span class="inv-amt"><fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ</span></div></c:if>
                    <c:if test="${bill.giftCost > 0}"><div class="inv-row"><span class="inv-name">Hoa &amp; quà</span><span class="inv-amt"><fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ</span></div></c:if>
                    <c:if test="${bill.photographyCost > 0}"><div class="inv-row"><span class="inv-name">Chụp ảnh / quay phim</span><span class="inv-amt"><fmt:formatNumber value="${bill.photographyCost}" type="number" groupingUsed="true"/> đ</span></div></c:if>
                    <%-- Mon trong combo da nam trong gia combo -> hien 1 dong gia combo, mon le chi ghi "trong combo" --%>
                    <c:set var="coExtraSum" value="${0}"/>
                    <c:set var="coSwapSum" value="${0}"/>
                    <c:set var="coHasCombo" value="false"/>
                    <c:forEach var="ml" items="${menuLines}">
                        <c:choose>
                            <c:when test="${ml.inCombo}"><c:set var="coHasCombo" value="true"/><c:set var="coSwapSum" value="${coSwapSum + ml.lineTotal}"/></c:when>
                            <c:otherwise><c:set var="coExtraSum" value="${coExtraSum + ml.lineTotal}"/></c:otherwise>
                        </c:choose>
                    </c:forEach>
                    <c:if test="${not empty menuLines or bill.menuCost > 0}"><div class="inv-sec">Thực đơn</div></c:if>
                    <c:if test="${coHasCombo}">
                        <div class="inv-row"><span class="inv-name">Combo</span><span class="inv-amt"><fmt:formatNumber value="${bill.menuCost - coExtraSum - coSwapSum}" type="number" groupingUsed="true"/> đ</span></div>
                        <c:forEach var="ml" items="${menuLines}">
                            <c:if test="${ml.inCombo}">
                                <div class="inv-row inv-sub"><span class="inv-qty">${ml.quantity}×</span><span class="inv-name"><c:out value="${ml.itemName}"/><c:if test="${not empty ml.swappedFrom}"> (đổi từ <c:out value="${ml.swappedFrom}"/>)</c:if></span><span class="inv-amt"><c:choose><c:when test="${ml.lineTotal > 0}">+<fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ đổi món</c:when><c:otherwise>trong combo</c:otherwise></c:choose></span></div>
                            </c:if>
                        </c:forEach>
                    </c:if>
                    <c:forEach var="ml" items="${menuLines}">
                        <c:if test="${not ml.inCombo}">
                            <div class="inv-row"><span class="inv-qty">${ml.quantity}×</span><span class="inv-name"><c:out value="${ml.itemName}"/></span><span class="inv-amt"><c:choose><c:when test="${ml.lineTotal == 0}"><span class="text-muted" style="font-weight: 400;">tính chung combo gộp</span></c:when><c:otherwise><fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ</c:otherwise></c:choose></span></div>
                        </c:if>
                    </c:forEach>
                    <c:if test="${empty menuLines and bill.menuCost > 0}"><div class="inv-row"><span class="inv-name">Thực đơn</span><span class="inv-amt"><fmt:formatNumber value="${bill.menuCost}" type="number" groupingUsed="true"/> đ</span></div></c:if>
                    <c:if test="${bill.discountAmount > 0}">
                        <div class="inv-row" style="color: var(--color-success);"><span class="inv-name">Giảm giá</span><span class="inv-amt">-<fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</span></div>
                    </c:if>
                    <div class="inv-total">
                        <div class="inv-row"><span class="inv-name">Tổng cộng</span><span class="inv-amt"><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</span></div>
                        <div class="inv-row" style="color: var(--color-success);"><span class="inv-name">Đã thanh toán</span><span class="inv-amt"><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</span></div>
                        <div class="inv-row inv-due"><strong class="inv-name">Còn phải thu</strong><span class="inv-amt"><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</span></div>
                    </div>
                </div>
            </div>

            <div style="display: grid; gap: 20px;">
                <!-- ===== VOUCHER ===== -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-ticket"></i> Voucher</h3></div>
                    <div class="card-body">
                        <c:choose>
                            <c:when test="${bill.remainingAmount <= 0}">
                                <p class="text-muted mb-0">Đơn đã thanh toán đủ.
                                    <c:if test="${bill.discountAmount > 0}">Đã giảm <fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ<c:if test="${not empty appliedCouponCode}"> (mã <c:out value="${appliedCouponCode}"/>)</c:if>.</c:if></p>
                            </c:when>
                            <c:when test="${bill.discountAmount > 0 and empty appliedCouponCode}">
                                <p class="mb-0" style="color: var(--color-success);"><i class="fa-solid fa-circle-check"></i> Đơn đã được giảm <fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ.</p>
                            </c:when>
                            <c:otherwise>
                                <p class="text-muted mb-2" style="font-size: 0.8rem;"><i class="fa-solid fa-circle-info"></i> Mã chỉ trừ vào hóa đơn cuối (không trừ tiền cọc). Mỗi đơn 1 mã; khách gọi thêm món có thể đổi sang mã tốt hơn trước khi thu tiền.</p>
                                <c:if test="${not empty appliedCouponCode}">
                                    <div style="display: flex; align-items: center; gap: 10px; padding: 10px 12px; border: 1px solid rgba(22, 128, 80, 0.3); background: var(--color-success-bg); border-radius: 10px; margin-bottom: 10px;">
                                        <span style="flex: 1;">
                                            Đang dùng mã <strong><c:out value="${appliedCouponCode}"/></strong>
                                            <c:choose>
                                                <c:when test="${bill.discountAmount > 0}"> · giảm <strong style="color: var(--color-success);"><fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</strong></c:when>
                                                <c:otherwise><div class="text-muted" style="font-size: 0.8rem;">Đơn đang dưới mức tối thiểu của mã nên chưa được giảm.</div></c:otherwise>
                                            </c:choose>
                                        </span>
                                        <form method="post" action="${ctx}${portalBase}/bookings" style="margin: 0;" data-confirm="Bỏ mã ${appliedCouponCode} khỏi đơn? Mã được trả lại lượt cho khách.">
                                            <input type="hidden" name="action" value="removeCoupon">
                                            <input type="hidden" name="returnTo" value="checkout">
                                            <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                            <button type="submit" class="btn btn-ghost btn-sm"><i class="fa-solid fa-xmark"></i> Bỏ mã</button>
                                        </form>
                                    </div>
                                    <div class="text-muted mb-1" style="font-size: 0.84rem; font-weight: 600;">Đổi sang mã khác (mã cũ được trả lại lượt):</div>
                                </c:if>
                                <form method="post" action="${ctx}${portalBase}/bookings">
                                    <input type="hidden" name="action" value="applyCoupon">
                                    <input type="hidden" name="returnTo" value="checkout">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <c:if test="${empty coupons}"><p class="text-muted" style="font-size: 0.86rem;">${couponGuest ? 'Khách vãng lai không có tài khoản web nên không dùng được mã giảm giá.' : 'Khách chưa có voucher phù hợp.'}</p></c:if>
                                    <div style="display: grid; gap: 8px; margin-bottom: 10px;">
                                        <c:set var="cpMarked" value="false"/>
                                        <c:forEach var="cp" items="${coupons}" varStatus="st">
                                            <c:if test="${cp.code ne appliedCouponCode}">
                                            <c:set var="cpTop" value="${not cpMarked and cp.estimatedDiscount > 0 and (empty appliedCouponCode or cp.estimatedDiscount > bill.discountAmount)}"/>
                                            <label class="${st.index >= 5 ? 'cp-more-row' : ''}" style="display: ${st.index >= 5 ? 'none' : 'flex'}; gap: 10px; align-items: center; padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 10px; cursor: pointer; ${cp.estimatedDiscount <= 0 ? 'opacity: 0.5;' : ''}">
                                                <input type="radio" name="couponCode" value="<c:out value='${cp.code}'/>" ${cpTop ? 'checked' : ''} ${cp.estimatedDiscount <= 0 ? 'disabled' : ''}>
                                                <span style="flex: 1;">
                                                    <strong><c:out value="${cp.code}"/></strong>
                                                    <c:if test="${cp.personal}"><span class="badge badge-gold" style="font-size: 0.68rem;">Của khách</span></c:if>
                                                    <c:if test="${cpTop}"><span class="badge badge-success" style="font-size: 0.68rem;">${empty appliedCouponCode ? 'Tốt nhất' : 'Giảm nhiều hơn mã đang dùng'}</span></c:if>
                                                    <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${cp.discountLabel}"/>
                                                        <c:if test="${cp.minOrderValue > 0}"> · đơn từ <fmt:formatNumber value="${cp.minOrderValue}" type="number" groupingUsed="true"/> đ</c:if>
                                                        <c:if test="${not empty cp.maxDiscountAmount}"> · tối đa <fmt:formatNumber value="${cp.maxDiscountAmount}" type="number" groupingUsed="true"/> đ</c:if>
                                                        · khách còn dùng được ${cp.userRemainingUses} lần
                                                    </div>
                                                </span>
                                                <strong style="color: var(--color-success);">
                                                    <c:choose>
                                                        <c:when test="${cp.estimatedDiscount > 0}">-<fmt:formatNumber value="${cp.estimatedDiscount}" type="number" groupingUsed="true"/> đ</c:when>
                                                        <c:otherwise>Chưa đủ điều kiện</c:otherwise>
                                                    </c:choose>
                                                </strong>
                                            </label>
                                            <c:if test="${cpTop}"><c:set var="cpMarked" value="true"/></c:if>
                                            </c:if>
                                        </c:forEach>
                                    </div>
                                    <c:if test="${coupons.size() > 5}">
                                        <button type="button" class="btn btn-ghost btn-sm mb-2" onclick="this.form.querySelectorAll('.cp-more-row').forEach(function (r) { r.style.display = 'flex'; }); this.remove();">Xem thêm ${coupons.size() - 5} mã khác</button>
                                    </c:if>
                                    <div style="display: flex; gap: 8px;">
                                        <input type="text" id="manualCoupon" class="form-control" placeholder="Hoặc nhập mã khác" style="text-transform: uppercase;">
                                        <button type="submit" class="btn btn-outline btn-sm" onclick="useManualCoupon(this.form)">Áp dụng</button>
                                    </div>
                                </form>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <c:if test="${bill.remainingAmount > 0 and unservedCount > 0}">
                    <div class="card" style="border: 2px solid var(--color-warning);">
                        <div class="card-body">
                            <strong style="color: var(--color-warning);"><i class="fa-solid fa-triangle-exclamation"></i> Chưa thể thanh toán</strong>
                            <p class="mb-2" style="font-size: 0.9rem;">Khách đang ngồi, còn <strong>${unservedCount}</strong> dịch vụ / món chưa lên. Lên đủ cho khách (hoặc hủy món khách không dùng) rồi mới thu tiền.</p>
                            <a href="${ctx}${portalBase == '/staff' ? '/staff/bookings/detail' : '/admin/checkin/detail'}?id=${booking.bookingId}#service-checklist" class="btn btn-primary btn-sm"><i class="fa-solid fa-bell-concierge"></i> Mở chi tiết đơn để lên dịch vụ</a>
                        </div>
                    </div>
                </c:if>
                <!-- ===== THU TIEN ===== -->
                <c:if test="${bill.remainingAmount > 0 and unservedCount == 0}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-cash-register"></i> Thu tiền</h3></div>
                        <div class="card-body">
                            <form method="post" action="${ctx}${portalBase}/bookings" id="payForm">
                                <input type="hidden" name="action" value="counterPay">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <input type="hidden" name="paymentMethod" id="payMethod" value="CASH">

                                <div class="mb-3" style="display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px;">
                                    <button type="button" class="btn btn-primary js-method" data-method="CASH"><i class="fa-solid fa-money-bill-wave"></i> Tiền mặt</button>
                                    <button type="button" class="btn btn-outline js-method" data-method="QR"><i class="fa-solid fa-qrcode"></i> Chuyển khoản QR</button>
                                    <button type="button" class="btn btn-outline js-method" data-method="MIXED" title="Khách trả một phần tiền mặt, phần còn lại chuyển khoản QR"><i class="fa-solid fa-scale-balanced"></i> Hỗn hợp</button>
                                </div>
                                <div id="mixBox" style="display: none;">
                                    <div class="form-group">
                                        <label class="form-label" for="cashPart">Phần trả tiền mặt (đ) <span class="text-muted" style="font-weight: 400;">· phải nhỏ hơn số cần thu</span></label>
                                        <input id="cashPart" name="cashPart" type="number" data-money data-no-thousand min="1000" max="${bill.remainingAmount - 1000}" step="1000" class="form-control" style="font-size: 1.2rem;">
                                    </div>
                                    <div class="flex-between" style="font-size: 1.05rem;">
                                        <span>Phần chuyển khoản QR</span>
                                        <strong id="mixQrLabel" style="color: var(--color-primary);">0 đ</strong>
                                    </div>
                                    <p class="text-muted mb-0 mt-1" style="font-size: 0.84rem;">Hệ thống ghi nhận ngay phần tiền mặt, rồi mở mã QR cho phần còn lại.</p>
                                </div>

                                <div id="cashBox">
                                    <div class="form-group">
                                        <label class="form-label" for="cashReceived">Khách đưa (đ)</label>
                                        <input id="cashReceived" name="cashReceived" type="number" data-money data-no-thousand min="${bill.remainingAmount}" max="${bill.remainingAmount + 499999}" step="1000" class="form-control" style="font-size: 1.2rem;" data-no-hint>
                                        <small class="fe-hint">Ít nhất bằng số cần thu. Tiền thừa trả khách phải dưới 500.000 đ (không cần đưa thêm tờ 500.000).</small>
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
        if (given - DUE >= 500000) {
            App.toast('Tiền thừa trả khách phải dưới 500.000 đ. Khách đưa tối đa ' + fmt(DUE + 499999) + ', vui lòng kiểm tra lại số tiền.', 'error');
            document.getElementById('cashReceived').focus();
            return;
        }
        document.getElementById('cfMethod').textContent = 'Tiền mặt';
        document.getElementById('cfCash').textContent = fmt(given);
        document.getElementById('cfChange').textContent = fmt(given - DUE);
        document.getElementById('cfCashRow').style.display = '';
        document.getElementById('cfChangeRow').style.display = '';
        document.getElementById('cfSubmit').textContent = 'Đã nhận tiền, in hóa đơn';
    } else if (method === 'MIXED') {
        const part = Number(document.getElementById('cashPart').value || 0);
        if (!(part > 0 && part < DUE)) {
            App.toast('Phần tiền mặt phải lớn hơn 0 và nhỏ hơn ' + fmt(DUE) + '.', 'error');
            document.getElementById('cashPart').focus();
            return;
        }
        document.getElementById('cfMethod').textContent = 'Hỗn hợp: tiền mặt + chuyển khoản QR';
        document.getElementById('cfCash').textContent = fmt(part);
        document.getElementById('cfChange').textContent = fmt(DUE - part) + ' (QR)';
        document.getElementById('cfCashRow').style.display = '';
        document.getElementById('cfChangeRow').style.display = '';
        document.getElementById('cfSubmit').textContent = 'Đã nhận tiền mặt, tạo mã QR';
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
        document.getElementById('mixBox').style.display = this.dataset.method === 'MIXED' ? '' : 'none';
        // Nhan dung o "Khach dua" trong tieu de xac nhan: hon hop thi la phan tien mat
        document.querySelector('#cfCashRow span').textContent = this.dataset.method === 'MIXED' ? 'Tiền mặt' : 'Khách đưa';
        document.querySelector('#cfChangeRow span').textContent = this.dataset.method === 'MIXED' ? 'Chuyển khoản QR' : 'Tiền thừa';
    }));
    const input = document.getElementById('cashReceived');
    if (input) input.addEventListener('input', updateChange);
    const part = document.getElementById('cashPart');
    if (part) part.addEventListener('input', function () {
        const v = Number(part.value || 0);
        const lbl = document.getElementById('mixQrLabel');
        lbl.textContent = v > 0 && v < DUE ? fmt(DUE - v) : (v >= DUE ? 'Phần tiền mặt phải nhỏ hơn số cần thu' : fmt(DUE));
        lbl.style.color = v >= DUE ? 'var(--color-danger)' : 'var(--color-primary)';
    });
    buildQuickCash();
});
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
