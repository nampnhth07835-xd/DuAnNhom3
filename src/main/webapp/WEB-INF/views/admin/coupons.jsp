<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="mb-3">
            <button type="button" class="btn btn-primary btn-sm" onclick="openCouponModal()">
                <i class="fa-solid fa-plus"></i> Tạo Mã giảm giá mới
            </button>
        </div>

        <div class="card">
            <div class="card-header"><h3 class="mb-0">Danh sách Mã giảm giá (${coupons.size()})</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã Code</th>
                            <th>Loại &amp; Giá trị giảm</th>
                            <th>Đơn tối thiểu</th>
                            <th>Thời gian hiệu lực</th>
                            <th>Lượt còn lại</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty coupons}">
                                <tr><td colspan="7" class="text-center text-muted" style="padding: 28px;">Chưa có mã giảm giá nào.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="cp" items="${coupons}">
                                    <tr>
                                        <td><span class="badge badge-primary" style="font-size: 0.88rem;"><c:out value="${cp.code}"/></span></td>
                                        <td>
                                            <strong>
                                                <c:choose>
                                                    <c:when test="${cp.discountType == 'PERCENT'}">Giảm <fmt:formatNumber value="${cp.discountValue}" maxFractionDigits="1"/>%</c:when>
                                                    <c:otherwise>Giảm <fmt:formatNumber value="${cp.discountValue}" type="number" groupingUsed="true"/> đ</c:otherwise>
                                                </c:choose>
                                            </strong>
                                            <div class="text-muted" style="font-size: 0.76rem;"><c:out value="${cp.discountType}"/></div>
                                        </td>
                                        <td><fmt:formatNumber value="${cp.minOrderValue}" type="number" groupingUsed="true"/> đ</td>
                                        <td style="font-size: 0.82rem;">
                                            <div>Từ: <c:out value="${cp.startDate}"/></div>
                                            <div>Đến: <c:out value="${cp.endDate}"/></div>
                                        </td>
                                        <td><strong>${cp.usageLimit}</strong> lượt</td>
                                        <td>
                                            <span class="badge ${cp.activeNow ? 'badge-success' : 'badge-neutral'}">
                                                ${cp.activeNow ? 'ĐANG HIỆU LỰC' : 'HẾT HẠN / HẾT LƯỢT'}
                                            </span>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <button type="button" class="btn btn-ghost btn-sm"
                                                    data-id="${cp.couponId}"
                                                    data-code="<c:out value='${cp.code}'/>"
                                                    data-type="<c:out value='${cp.discountType}'/>"
                                                    data-value="<fmt:formatNumber value='${cp.discountValue}' groupingUsed='false'/>"
                                                    data-min="<fmt:formatNumber value='${cp.minOrderValue}' groupingUsed='false'/>"
                                                    data-start="<c:out value='${cp.startDate}'/>"
                                                    data-end="<c:out value='${cp.endDate}'/>"
                                                    data-limit="${cp.usageLimit}"
                                                    onclick="editCouponFromBtn(this)">
                                                <i class="fa-solid fa-pen"></i>
                                            </button>
                                            <form method="post" action="${ctx}/admin/coupons" style="display: inline;" onsubmit="return confirm('Xóa mã giảm giá này?');">
                                                <input type="hidden" name="action" value="delete">
                                                <input type="hidden" name="couponId" value="${cp.couponId}">
                                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                                                    <i class="fa-solid fa-trash"></i>
                                                </button>
                                            </form>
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

<!-- Create / Edit Coupon Modal -->
<div id="couponModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="couponModalTitle" class="mb-0">Tạo Mã giảm giá mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="couponForm" method="post" action="${ctx}/admin/coupons" data-validate="true" novalidate onsubmit="return validateCouponForm()">
            <input type="hidden" id="mCouponId" name="couponId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Mã Coupon <span class="required">*</span></label>
                        <input id="mCouponCode" name="code" type="text" class="form-control" data-rules="required"
                               style="text-transform: uppercase;" placeholder="VD: LOVE2026">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Loại giảm giá</label>
                        <select id="mDiscountType" name="discountType" class="form-select" onchange="updateCouponValueConstraints()">
                            <option value="PERCENT">Phần trăm (%)</option>
                            <option value="FIXED">Số tiền cố định (VNĐ)</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giá trị giảm <span class="required">*</span></label>
                        <input id="mDiscountValue" name="discountValue" type="number" step="1" min="1" max="100" class="form-control" data-rules="required" placeholder="VD: 15 (tối đa 100%)">
                        <small id="mDiscountValueHint" class="text-muted" style="font-size: 0.76rem;">Nhập % giảm từ 1 đến 100%.</small>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Đơn hàng tối thiểu (VNĐ)</label>
                        <input id="mMinOrder" name="minOrderValue" type="number" min="0" step="10000" class="form-control" value="0">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Ngày bắt đầu <span class="required">*</span></label>
                        <input id="mStartDate" name="startDate" type="date" class="form-control" data-rules="required">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Ngày kết thúc <span class="required">*</span></label>
                        <input id="mEndDate" name="endDate" type="date" class="form-control" data-rules="required">
                    </div>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Số lượt sử dụng tối đa</label>
                    <input id="mUsageLimit" name="usageLimit" type="number" min="0" class="form-control" value="100">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu Mã giảm giá</button>
            </div>
        </form>
    </div>
</div>

<script>
function updateCouponValueConstraints() {
    const typeEl = document.getElementById('mDiscountType');
    const valEl = document.getElementById('mDiscountValue');
    const hintEl = document.getElementById('mDiscountValueHint');
    if (!typeEl || !valEl) return;
    if (typeEl.value === 'PERCENT') {
        valEl.min = '1';
        valEl.max = '100';
        valEl.step = '1';
        valEl.placeholder = 'VD: 15 (tối đa 100%)';
        if (hintEl) hintEl.textContent = 'Nhập % giảm từ 1 đến 100%.';
        if (parseFloat(valEl.value) > 100) valEl.value = '100';
    } else {
        valEl.min = '1000';
        valEl.removeAttribute('max');
        valEl.step = '1000';
        valEl.placeholder = 'VD: 200000';
        if (hintEl) hintEl.textContent = 'Nhập số tiền giảm (tối thiểu 1.000đ).';
    }
}
function validateCouponForm() {
    const type = document.getElementById('mDiscountType').value;
    const val = parseFloat(document.getElementById('mDiscountValue').value);
    const start = document.getElementById('mStartDate').value;
    const end = document.getElementById('mEndDate').value;
    if (isNaN(val) || (type === 'PERCENT' && (val < 1 || val > 100))) {
        alert('Giá trị giảm theo % phải nằm trong khoảng từ 1 đến 100%.');
        return false;
    }
    if (type === 'FIXED' && val < 1000) {
        alert('Số tiền giảm cố định phải tối thiểu 1.000đ.');
        return false;
    }
    if (start && end && end < start) {
        alert('Ngày kết thúc phải lớn hơn hoặc bằng ngày bắt đầu.');
        return false;
    }
    return true;
}
function openCouponModal() {
    document.getElementById('couponModalTitle').textContent = 'Tạo Mã giảm giá mới';
    document.getElementById('mCouponId').value = '0';
    document.getElementById('mCouponCode').value = '';
    document.getElementById('mDiscountType').value = 'PERCENT';
    document.getElementById('mDiscountValue').value = '';
    document.getElementById('mMinOrder').value = '0';
    document.getElementById('mStartDate').value = '';
    document.getElementById('mEndDate').value = '';
    document.getElementById('mUsageLimit').value = '100';
    updateCouponValueConstraints();
    App.openModal('couponModal');
}
function editCouponFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('couponModalTitle').textContent = 'Cập nhật Mã ' + (d.code || '');
    document.getElementById('mCouponId').value = d.id || '0';
    document.getElementById('mCouponCode').value = d.code || '';
    document.getElementById('mDiscountType').value = d.type || 'PERCENT';
    document.getElementById('mDiscountValue').value = d.value || '';
    document.getElementById('mMinOrder').value = d.min || '0';
    document.getElementById('mStartDate').value = (d.start || '').substring(0, 10);
    document.getElementById('mEndDate').value = (d.end || '').substring(0, 10);
    document.getElementById('mUsageLimit').value = d.limit || '0';
    updateCouponValueConstraints();
    App.openModal('couponModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
