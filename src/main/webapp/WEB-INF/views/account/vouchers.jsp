<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<style>
    .voucher-card { display: flex; border: 1px solid var(--color-border, #EADFD8); border-radius: 14px; overflow: hidden; background: #FFF; }
    .voucher-card.best { border-color: var(--color-primary); box-shadow: 0 6px 18px rgba(123, 30, 59, 0.12); }
    .voucher-left { width: 120px; flex-shrink: 0; display: flex; flex-direction: column; align-items: center; justify-content: center;
        background: linear-gradient(135deg, #3A0D1D, #7B1E3B); color: #FFF; padding: 14px; text-align: center; }
    .voucher-left .amount { font-size: 1.25rem; font-weight: 800; line-height: 1.2; }
    .voucher-body { flex: 1; padding: 14px 16px; display: flex; flex-direction: column; gap: 4px; }
    .voucher-code { font-family: monospace; font-weight: 700; font-size: 1rem; letter-spacing: 1px; }
</style>

<main class="section-sm">
    <div class="container" style="max-width: 900px;">
        <div class="section-header" style="margin-bottom: 20px;">
            <div>
                <h1 class="section-title mb-0">Phiếu giảm giá của tôi</h1>
            </div>
            <a href="${ctx}/booking/create" class="btn btn-primary btn-sm"><i class="fa-solid fa-utensils"></i> Đặt bàn</a>
        </div>

        <div class="card mb-3">
            <div class="card-body" style="padding: 14px 18px;">
                <form method="post" action="${ctx}/account/vouchers" class="flex flex-wrap gap-sm" style="align-items: center;">
                    <label for="claimCodeInput" class="form-label mb-0" style="margin-right: 6px;"><i class="fa-solid fa-ticket"></i> Nhập mã nhận ưu đãi:</label>
                    <input id="claimCodeInput" name="claimCode" type="text" class="form-control" style="max-width: 240px; text-transform: uppercase;"
                           placeholder="VD: LOVE2026" required>
                    <button type="submit" class="btn btn-primary btn-sm">Lưu vào kho</button>
                </form>
            </div>
        </div>

        <div class="alert alert-info mb-3" style="font-size: 0.86rem;">
            <i class="fa-solid fa-circle-info"></i>
            <div><strong>Cách dùng mã:</strong> mã được trừ vào <strong>hóa đơn cuối</strong>, khi bạn trả trước toàn bộ trong trang chi tiết đơn hoặc khi thanh toán tại quán (đưa mã cho nhân viên).
                Tiền cọc giữ bàn không áp mã, nên gọi thêm món tại quán vẫn chọn được mã tốt nhất. Mỗi đơn dùng 1 mã; đơn bị hủy được trả lại lượt dùng.</div>
        </div>

        <c:choose>
            <c:when test="${empty vouchers}">
                <div class="card"><div class="card-body text-center text-muted" style="padding: 32px;">
                    Bạn chưa có phiếu giảm giá nào.
                </div></div>
            </c:when>
            <c:otherwise>
                <div class="grid grid-2" style="gap: 14px;">
                    <c:forEach var="v" items="${vouchers}" varStatus="st">
                        <div class="voucher-card ${st.first ? 'best' : ''}">
                            <div class="voucher-left">
                                <div class="amount">
                                    <c:choose>
                                        <c:when test="${v.discountType == 'PERCENT'}"><fmt:formatNumber value="${v.discountValue}" maxFractionDigits="0"/>%</c:when>
                                        <c:otherwise><fmt:formatNumber value="${v.discountValue}" type="number" groupingUsed="true"/>đ</c:otherwise>
                                    </c:choose>
                                </div>
                                <div style="font-size: 0.75rem; opacity: 0.85;">Giảm</div>
                            </div>
                            <div class="voucher-body">
                                <div class="flex gap-sm" style="align-items: center; flex-wrap: wrap;">
                                    <span class="voucher-code"><c:out value="${v.code}"/></span>
                                    <c:if test="${st.first}"><span class="badge badge-success">Tốt nhất</span></c:if>
                                    <c:if test="${v.personal}"><span class="badge badge-gold">Dành riêng cho bạn</span></c:if>
                                    <c:if test="${v.decorOnly}"><span class="badge badge-info" title="Chỉ trừ vào tiền chủ đề / trang trí của đơn, không trừ tiền bàn, món, bánh, quà">Miễn phí trang trí</span></c:if>
                                </div>
                                <div class="text-muted" style="font-size: 0.85rem;">
                                    <c:choose>
                                        <c:when test="${v.minOrderValue > 0}">Đơn từ <fmt:formatNumber value="${v.minOrderValue}" type="number" groupingUsed="true"/>đ</c:when>
                                        <c:otherwise>Không yêu cầu đơn tối thiểu</c:otherwise>
                                    </c:choose>
                                    <c:if test="${not empty v.maxDiscountAmount}"> · giảm tối đa <fmt:formatNumber value="${v.maxDiscountAmount}" type="number" groupingUsed="true"/>đ</c:if>
                                    · bạn còn dùng được <strong>${v.userRemainingUses}</strong>/${v.perUserLimit} lần
                                </div>
                                <div class="text-muted" style="font-size: 0.85rem;">
                                    Dùng được từ ${v.startDateText} đến <strong>${v.endDateText}</strong>
                                </div>
                                <div style="margin-top: auto;">
                                    <button type="button" class="btn btn-ghost btn-sm js-copy-code" data-code="<c:out value='${v.code}'/>">
                                        <i class="fa-regular fa-copy"></i> Sao chép mã
                                    </button>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>
    </div>
</main>

<script>
document.querySelectorAll('.js-copy-code').forEach(function (btn) {
    btn.addEventListener('click', function () {
        const code = btn.dataset.code;
        const done = function () { if (typeof App !== 'undefined' && App.toast) App.toast('Đã sao chép mã ' + code, 'success'); };
        if (navigator.clipboard) navigator.clipboard.writeText(code).then(done).catch(function () {});
    });
});
</script>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
