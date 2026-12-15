<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Thanh toan gop ca nhom ban lien ket: hoa don chi tiet tung ban + thu tien 1 lan cho ca nhom --%>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<style>
    .cg-layout { display: grid; grid-template-columns: minmax(0, 1.35fr) minmax(320px, 0.85fr); gap: 20px; align-items: start; }
    .cg-sticky { position: sticky; top: 16px; display: grid; gap: 16px; }
    .cg-table-card { overflow: hidden; }
    .cg-table-card + .cg-table-card { margin-top: 16px; }
    .cg-head { display: flex; justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap; padding: 12px 16px; background: rgba(123, 30, 59, 0.05); border-bottom: 1px solid var(--color-border); }
    .cg-name { font-size: 1.08rem; font-weight: 800; color: var(--color-primary-dark, #3A0D1D); }
    .cg-info { font-size: 0.82rem; color: var(--color-text-muted); }
    .gb-table { width: 100%; border-collapse: collapse; font-size: 0.88rem; table-layout: fixed; }
    .gb-table th { text-align: left; font-size: 0.72rem; text-transform: uppercase; letter-spacing: .4px; color: var(--color-text-muted); padding: 8px 14px; border-bottom: 1px solid var(--color-border); background: transparent; }
    .gb-table td { padding: 8px 14px; border-bottom: 1px solid rgba(0,0,0,0.05); vertical-align: top; overflow-wrap: anywhere; }
    .gb-table .num { text-align: right; white-space: nowrap; }
    .gb-note { font-size: 0.78rem; color: var(--color-text-muted); margin-top: 2px; }
    .gb-muted { color: var(--color-text-muted); }
    .gb-sub td { font-size: 0.82rem; color: var(--color-text-muted); padding-top: 5px; padding-bottom: 5px; }
    .gb-sub td:first-child { padding-left: 28px; }
    .gb-sub2 td:first-child { padding-left: 44px; }
    .cg-foot { display: flex; justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap; padding: 10px 16px; background: rgba(0,0,0,0.02); font-size: 0.86rem; }
    .cg-foot .cg-sums { display: flex; gap: 16px; flex-wrap: wrap; }
    .cg-recap { width: 100%; border-collapse: collapse; font-size: 0.86rem; }
    .cg-recap td { padding: 6px 0; border-bottom: 1px dashed var(--color-border); }
    .cg-recap td.num { text-align: right; white-space: nowrap; }
    .cg-warn { border: 2px solid var(--color-warning); }
    @media (max-width: 1100px) { .cg-layout { grid-template-columns: 1fr; } .cg-sticky { position: static; } }
</style>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <a href="${opsDetailUrl}?id=${booking.bookingId}" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Quay lại đơn
            </a>
            <div style="display: flex; gap: 8px; flex-wrap: wrap;">
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portalBase == '/staff' ? 'staff' : 'admin'}" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-file-invoice"></i> Xem chi tiết hóa đơn
                </a>
            </div>
        </div>

        <div class="cg-layout">
            <!-- ===== HOA DON CHI TIET TUNG BAN ===== -->
            <div>
                <c:forEach var="sec" items="${groupSections}" varStatus="st">
                    <c:set var="bk" value="${sec.booking}"/>
                    <c:set var="bl" value="${sec.bill}"/>
                    <c:set var="sv" value="${sec.linkedServices}"/>
                    <div class="card cg-table-card">
                        <div class="cg-head">
                            <div>
                                <div class="cg-name">
                                    ${st.index + 1}. Bàn <c:out value="${bk.tableNumber}"/><c:forEach var="et" items="${sec.extraTables}"> + <c:out value="${et.tableNumber}"/></c:forEach>
                                    <c:choose>
                                        <c:when test="${empty sec.parentId}"><span class="badge badge-success" style="margin-left: 6px;">Đơn gốc</span></c:when>
                                        <c:when test="${sec.linkType == 'COMPANION'}"><span class="badge badge-info" style="margin-left: 6px;">Khách đến thêm</span></c:when>
                                        <c:otherwise><span class="badge badge-warning" style="margin-left: 6px;">Bàn tách</span></c:otherwise>
                                    </c:choose>
                                </div>
                                <div class="cg-info">
                                    <c:out value="${bk.bookingCode}"/>
                                    <c:if test="${not empty sec.floorName}"> · <c:out value="${sec.floorName}"/></c:if>
                                    <c:if test="${not empty bk.areaName}"> · <c:out value="${bk.areaName}"/></c:if>
                                    · ${bk.guestCount} khách
                                    <c:if test="${not empty sec.parentCode}"> · từ <c:out value="${sec.parentCode}"/></c:if>
                                </div>
                            </div>
                            <a href="${opsDetailUrl}?id=${bk.bookingId}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-arrow-up-right-from-square"></i> Mở bàn</a>
                        </div>
                        <%@ include file="/WEB-INF/views/booking/group-table-detail.jspf" %>
                        <div class="cg-foot">
                            <div class="cg-sums">
                                <c:if test="${bl.discountAmount > 0}"><span style="color: var(--color-success);">Giảm giá: <strong>-<fmt:formatNumber value="${bl.discountAmount}" type="number" groupingUsed="true"/> đ</strong></span></c:if>
                                <span>Tổng bàn: <strong><fmt:formatNumber value="${bl.totalAmount}" type="number" groupingUsed="true"/> đ</strong></span>
                                <span style="color: var(--color-success);">Đã trả: <strong><fmt:formatNumber value="${bk.totalPaid}" type="number" groupingUsed="true"/> đ</strong></span>
                                <span>Còn lại: <strong style="color: #8A5A00;"><fmt:formatNumber value="${bl.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></span>
                            </div>
                            <c:if test="${bl.remainingAmount > 0}">
                                <a href="${ctx}${portalBase}/bookings/checkout?id=${bk.bookingId}" class="btn btn-ghost btn-sm" title="Áp voucher hoặc thu riêng bàn này">Voucher / thu riêng</a>
                            </c:if>
                        </div>
                    </div>
                </c:forEach>
            </div>

            <!-- ===== TONG HOP & THU TIEN ===== -->
            <div class="cg-sticky">
                <div class="card">
                    <div class="card-header">
                        <h3 class="mb-0"><i class="fa-solid fa-people-group"></i> Cả nhóm · ${groupTotals.count} bàn</h3>
                        <span class="text-muted" style="font-size: 0.82rem;">Nhóm của <c:out value="${groupTotals.rootBooker}"/> · ${groupTotals.guests} khách</span>
                    </div>
                    <div class="card-body" style="font-size: 0.9rem;">
                        <table class="cg-recap">
                            <c:forEach var="sec" items="${groupSections}">
                                <tr>
                                    <td><strong>Bàn <c:out value="${sec.booking.tableNumber}"/></strong> <span class="text-muted" style="font-size: 0.78rem;">· <fmt:formatNumber value="${sec.bill.totalAmount}" type="number" groupingUsed="true"/> đ</span></td>
                                    <td class="num">
                                        <c:choose>
                                            <c:when test="${sec.bill.remainingAmount > 0}">còn <strong><fmt:formatNumber value="${sec.bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></c:when>
                                            <c:otherwise><span style="color: var(--color-success);">đã trả đủ</span></c:otherwise>
                                        </c:choose>
                                    </td>
                                </tr>
                            </c:forEach>
                        </table>
                        <div style="display: grid; gap: 6px; margin-top: 12px;">
                            <div class="flex-between"><span>Tạm tính</span><span><fmt:formatNumber value="${groupTotals.subtotal}" type="number" groupingUsed="true"/> đ</span></div>
                            <c:if test="${groupTotals.discount > 0}">
                                <div class="flex-between" style="color: var(--color-success);"><span>Giảm giá</span><span>-<fmt:formatNumber value="${groupTotals.discount}" type="number" groupingUsed="true"/> đ</span></div>
                            </c:if>
                            <div class="flex-between"><strong>Tổng cả nhóm</strong><strong><fmt:formatNumber value="${groupTotals.total}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Đã thanh toán</span><span><fmt:formatNumber value="${groupTotals.paid}" type="number" groupingUsed="true"/> đ</span></div>
                            <div class="flex-between" style="font-size: 1.25rem;">
                                <strong>Còn phải thu</strong>
                                <strong style="color: var(--color-primary);"><fmt:formatNumber value="${groupTotals.remaining}" type="number" groupingUsed="true"/> đ</strong>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- ===== VOUCHER GOI Y TOT NHAT ===== -->
                <c:if test="${not empty voucherTargetId}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-ticket"></i> Voucher</h3></div>
                        <div class="card-body">
                            <c:choose>
                                <c:when test="${groupTotals.remaining <= 0}">
                                    <p class="text-muted mb-0">Hóa đơn đã thanh toán đủ.
                                        <c:if test="${groupTotals.discount > 0}">Đã giảm <fmt:formatNumber value="${groupTotals.discount}" type="number" groupingUsed="true"/> đ<c:if test="${not empty appliedCouponCode}"> (mã <c:out value="${appliedCouponCode}"/>)</c:if>.</c:if></p>
                                </c:when>
                                <c:otherwise>
                                    <p class="text-muted mb-2" style="font-size: 0.8rem;"><i class="fa-solid fa-circle-info"></i> Gợi ý voucher giảm nhiều nhất cho khách. Có thể đổi sang mã tốt hơn trước khi thu tiền.</p>
                                    <c:if test="${not empty appliedCouponCode}">
                                        <div style="display: flex; align-items: center; gap: 10px; padding: 10px 12px; border: 1px solid rgba(22, 128, 80, 0.3); background: var(--color-success-bg); border-radius: 10px; margin-bottom: 10px;">
                                            <span style="flex: 1;">
                                                Đang dùng mã <strong><c:out value="${appliedCouponCode}"/></strong>
                                                <c:choose>
                                                    <c:when test="${voucherTargetBill.discountAmount > 0}"> · giảm <strong style="color: var(--color-success);"><fmt:formatNumber value="${voucherTargetBill.discountAmount}" type="number" groupingUsed="true"/> đ</strong></c:when>
                                                    <c:otherwise><div class="text-muted" style="font-size: 0.8rem;">Đơn đang dưới mức tối thiểu của mã nên chưa được giảm.</div></c:otherwise>
                                                </c:choose>
                                            </span>
                                            <form method="post" action="${ctx}${portalBase}/bookings" style="margin: 0;" data-confirm="Bỏ mã ${appliedCouponCode} khỏi hóa đơn? Mã được trả lại lượt cho khách.">
                                                <input type="hidden" name="action" value="removeCoupon">
                                                <input type="hidden" name="returnTo" value="checkout">
                                                <input type="hidden" name="bookingId" value="${voucherTargetId}">
                                                <button type="submit" class="btn btn-ghost btn-sm"><i class="fa-solid fa-xmark"></i> Bỏ mã</button>
                                            </form>
                                        </div>
                                        <div class="text-muted mb-1" style="font-size: 0.84rem; font-weight: 600;">Đổi sang mã khác (mã cũ được trả lại lượt):</div>
                                    </c:if>
                                    <form method="post" action="${ctx}${portalBase}/bookings">
                                        <input type="hidden" name="action" value="applyCoupon">
                                        <input type="hidden" name="returnTo" value="checkout">
                                        <input type="hidden" name="bookingId" value="${voucherTargetId}">
                                        <c:if test="${empty coupons}"><p class="text-muted" style="font-size: 0.86rem;">${couponGuest ? 'Khách vãng lai không có tài khoản web nên không dùng được mã giảm giá.' : 'Khách chưa có voucher phù hợp.'}</p></c:if>
                                        <div style="display: grid; gap: 8px; margin-bottom: 10px;">
                                            <c:set var="cpMarked" value="false"/>
                                            <c:forEach var="cp" items="${coupons}" varStatus="st">
                                                <c:if test="${cp.code ne appliedCouponCode}">
                                                <c:set var="cpTop" value="${not cpMarked and cp.estimatedDiscount > 0 and (empty appliedCouponCode or cp.estimatedDiscount > voucherTargetBill.discountAmount)}"/>
                                                <label class="${st.index >= 5 ? 'cp-more-row' : ''}" style="display: ${st.index >= 5 ? 'none' : 'flex'}; gap: 10px; align-items: center; padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 10px; cursor: pointer; ${cp.estimatedDiscount <= 0 ? 'opacity: 0.5;' : ''}">
                                                    <input type="radio" name="couponCode" value="<c:out value='${cp.code}'/>" ${cpTop ? 'checked' : ''} ${cp.estimatedDiscount <= 0 ? 'disabled' : ''}>
                                                    <span style="flex: 1;">
                                                        <strong><c:out value="${cp.code}"/></strong>
                                                        <c:if test="${cp.personal}"><span class="badge badge-gold" style="font-size: 0.68rem;">Của khách</span></c:if>
                                                        <c:if test="${cpTop}"><span class="badge badge-success" style="font-size: 0.68rem;">${empty appliedCouponCode ? 'Tốt nhất' : 'Giảm nhiều hơn mã đang dùng'}</span></c:if>
                                                        <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${cp.discountLabel}"/>
                                                            <c:if test="${cp.minOrderValue > 0}"> · đơn từ <fmt:formatNumber value="${cp.minOrderValue}" type="number" groupingUsed="true"/> đ</c:if>
                                                            <c:if test="${not empty cp.maxDiscountAmount}"> · tối đa <fmt:formatNumber value="${cp.maxDiscountAmount}" type="number" groupingUsed="true"/> đ</c:if>
                                                            · còn ${cp.userRemainingUses} lần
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
                </c:if>

                <c:if test="${groupTotals.remaining > 0 and unservedTotal > 0}">
                    <div class="card cg-warn">
                        <div class="card-body">
                            <strong style="color: var(--color-warning);"><i class="fa-solid fa-triangle-exclamation"></i> Chưa thể thanh toán</strong>
                            <p class="mb-2" style="font-size: 0.88rem;">Còn món / dịch vụ chưa lên cho khách:</p>
                            <div style="display: grid; gap: 6px;">
                                <c:forEach var="sec" items="${groupSections}">
                                    <c:if test="${unservedByBooking[sec.booking.bookingId] > 0}">
                                        <a class="btn btn-outline btn-sm" href="${ctx}${portalBase == '/staff' ? '/staff/bookings/detail' : '/admin/checkin/detail'}?id=${sec.booking.bookingId}#service-checklist">
                                            Bàn <c:out value="${sec.booking.tableNumber}"/>: còn ${unservedByBooking[sec.booking.bookingId]} mục chưa lên
                                        </a>
                                    </c:if>
                                </c:forEach>
                            </div>
                        </div>
                    </div>
                </c:if>

                <c:if test="${groupTotals.remaining <= 0}">
                    <div class="card"><div class="card-body" style="color: var(--color-success);">
                        <i class="fa-solid fa-circle-check"></i> Cả nhóm đã thanh toán đủ.
                    </div></div>
                </c:if>

                <c:if test="${groupTotals.remaining > 0 and unservedTotal == 0}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-cash-register"></i> Thu tiền cả nhóm</h3></div>
                        <div class="card-body">
                            <form method="post" action="${ctx}${portalBase}/bookings" id="payForm">
                                <input type="hidden" name="action" value="groupCounterPay">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <input type="hidden" name="paymentMethod" id="payMethod" value="CASH">

                                <div class="mb-3" style="display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px;">
                                    <button type="button" class="btn btn-primary js-method" data-method="CASH"><i class="fa-solid fa-money-bill-wave"></i> Tiền mặt</button>
                                    <button type="button" class="btn btn-outline js-method" data-method="QR"><i class="fa-solid fa-qrcode"></i> Chuyển khoản QR</button>
                                    <button type="button" class="btn btn-outline js-method" data-method="MIXED" title="Cả nhóm trả một phần tiền mặt, phần còn lại chuyển khoản QR"><i class="fa-solid fa-scale-balanced"></i> Hỗn hợp</button>
                                </div>
                                <div id="mixBox" style="display: none;">
                                    <div class="form-group">
                                        <label class="form-label" for="cashPart">Phần trả tiền mặt cho cả nhóm (đ) <span class="text-muted" style="font-weight: 400;">· phải nhỏ hơn số cần thu</span></label>
                                        <input id="cashPart" name="cashPart" type="number" data-money data-no-thousand min="1000" max="${groupTotals.remaining - 1000}" step="1000" class="form-control" style="font-size: 1.2rem;">
                                    </div>
                                    <div class="flex-between" style="font-size: 1.05rem;">
                                        <span>Phần chuyển khoản QR</span>
                                        <strong id="mixQrLabel" style="color: var(--color-primary);">0 đ</strong>
                                    </div>
                                    <p class="text-muted mb-0 mt-1" style="font-size: 0.84rem;">Tiền mặt được trừ lần lượt vào từng bàn; phần còn lại của các bàn gộp chung một mã QR.</p>
                                </div>

                                <div id="cashBox">
                                    <div class="form-group">
                                        <label class="form-label" for="cashReceived">Khách đưa (đ)</label>
                                        <input id="cashReceived" name="cashReceived" type="number" data-money data-no-thousand min="${groupTotals.remaining}" max="${groupTotals.remaining + 499999}" step="1000" class="form-control" style="font-size: 1.2rem;" data-no-hint>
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
                                        Một mã QR cho cả nhóm (<c:out value="${bankName}"/> · <c:out value="${bankAccount}"/>). Khách xác nhận một lần, hệ thống ghi nhận cho từng bàn.
                                    </p>
                                </div>
                                <p class="text-muted" style="font-size: 0.78rem; margin: 10px 0 0;">Tiền được chia vào hóa đơn từng bàn đúng số còn lại của bàn đó.</p>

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

<div id="payConfirmModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 460px;">
        <div class="modal-header">
            <h3 class="mb-0">Xác nhận thu tiền cả nhóm</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body" style="display: grid; gap: 8px; font-size: 0.95rem;">
            <c:forEach var="sec" items="${groupSections}">
                <c:if test="${sec.bill.remainingAmount > 0}">
                    <div class="flex-between text-muted" style="font-size: 0.86rem;"><span>Bàn <c:out value="${sec.booking.tableNumber}"/> · <c:out value="${sec.booking.bookingCode}"/></span><span><fmt:formatNumber value="${sec.bill.remainingAmount}" type="number" groupingUsed="true"/> đ</span></div>
                </c:if>
            </c:forEach>
            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 2px 0;">
            <div class="flex-between"><span>Hình thức</span><strong id="cfMethod"></strong></div>
            <div class="flex-between"><span>Tổng cần thu</span><strong id="cfDue"></strong></div>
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
const DUE = Number('${groupTotals.remaining}');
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
        document.getElementById('cfSubmit').textContent = 'Đã nhận tiền, in hóa đơn gộp';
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
        document.getElementById('cfSubmit').textContent = 'Tạo mã QR cho cả nhóm';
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
