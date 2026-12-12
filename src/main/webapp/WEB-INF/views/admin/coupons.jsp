<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="metric-grid cp-metrics">
            <a class="metric cp-metric ${empty stateFilter ? 'is-current' : ''}" href="${ctx}/admin/coupons">
                <div class="metric-icon is-primary"><i class="fa-solid fa-ticket"></i></div>
                <div class="metric-body"><div class="metric-label">Tổng số mã giảm giá</div><div class="metric-value">${couponTotal}</div></div>
            </a>
            <a class="metric cp-metric ${stateFilter == 'active' ? 'is-current' : ''}" href="${ctx}/admin/coupons?state=active">
                <div class="metric-icon is-success"><i class="fa-solid fa-circle-check"></i></div>
                <div class="metric-body"><div class="metric-label">Đang hiệu lực</div><div class="metric-value">${couponActive}</div></div>
            </a>
            <a class="metric cp-metric ${stateFilter == 'inactive' ? 'is-current' : ''}" href="${ctx}/admin/coupons?state=inactive">
                <div class="metric-icon is-warning"><i class="fa-solid fa-circle-pause"></i></div>
                <div class="metric-body"><div class="metric-label">Hết hiệu lực</div><div class="metric-value">${couponInactive}</div></div>
            </a>
            <a class="metric cp-metric ${stateFilter == 'expired' ? 'is-current' : ''}" href="${ctx}/admin/coupons?state=expired">
                <div class="metric-icon is-info"><i class="fa-regular fa-calendar-xmark"></i></div>
                <div class="metric-body"><div class="metric-label">Hết hạn hoặc hết lượt</div><div class="metric-value">${couponExpired}</div></div>
            </a>
        </div>

        <div class="card">
            <div class="card-header cp-head">
                <h3 class="mb-0"><i class="fa-solid fa-ticket"></i> Danh sách mã giảm giá
                    <span class="cp-count">${filteredTotal} / ${couponTotal} mã</span></h3>
                <div class="cp-tools">
                    <form method="get" action="${ctx}/admin/coupons" class="cp-filter">
                        <div class="cp-search">
                            <i class="fa-solid fa-magnifying-glass"></i>
                            <input type="search" name="q" value="<c:out value='${q}'/>" class="form-control" placeholder="Tìm theo mã code">
                        </div>
                        <select name="state" class="form-select">
                            <option value="" ${empty stateFilter ? 'selected' : ''}>Tất cả trạng thái</option>
                            <option value="active" ${stateFilter == 'active' ? 'selected' : ''}>Đang hiệu lực</option>
                            <option value="inactive" ${stateFilter == 'inactive' ? 'selected' : ''}>Hết hiệu lực</option>
                            <option value="disabled" ${stateFilter == 'disabled' ? 'selected' : ''}>Đã tắt thủ công</option>
                            <option value="expired" ${stateFilter == 'expired' ? 'selected' : ''}>Hết hạn hoặc hết lượt</option>
                            <option value="upcoming" ${stateFilter == 'upcoming' ? 'selected' : ''}>Chưa đến ngày áp dụng</option>
                        </select>
                        <button type="submit" class="btn btn-outline btn-sm">Tìm</button>
                    </form>
                    <button type="button" class="btn btn-primary btn-sm" onclick="openCouponModal()">
                        <i class="fa-solid fa-plus"></i> Tạo mã mới
                    </button>
                </div>
            </div>
            <div class="table-responsive">
                <table class="data-table cp-table">
                    <thead>
                        <tr>
                            <th>Mã code</th>
                            <th>Mức giảm</th>
                            <th>Đơn tối thiểu</th>
                            <th>Thời gian hiệu lực</th>
                            <th>Lượt còn lại</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Sửa</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty coupons}">
                                <tr><td colspan="7" class="text-center text-muted" style="padding: 28px;">
                                    ${couponTotal == 0 ? 'Chưa có mã giảm giá nào.' : 'Không có mã giảm giá phù hợp bộ lọc.'}
                                </td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="cp" items="${coupons}">
                                    <tr>
                                        <td>
                                            <span class="cp-code"><c:out value="${cp.code}"/></span>
                                            <c:if test="${cp.personal}"><div class="text-muted cp-sub">Voucher riêng của khách</div></c:if>
                                        </td>
                                        <td>
                                            <strong>
                                                <c:choose>
                                                    <c:when test="${cp.discountType == 'PERCENT'}">Giảm <fmt:formatNumber value="${cp.discountValue}" maxFractionDigits="1"/>%</c:when>
                                                    <c:otherwise>Giảm <fmt:formatNumber value="${cp.discountValue}" type="number" groupingUsed="true"/> đ</c:otherwise>
                                                </c:choose>
                                            </strong>
                                            <div class="text-muted cp-sub">${cp.discountType == 'PERCENT' ? 'Giảm theo phần trăm' : 'Giảm số tiền cố định'}</div>
                                            <c:if test="${cp.discountType == 'PERCENT' and not empty cp.maxDiscountAmount}"><div class="text-muted cp-sub">Tối đa <fmt:formatNumber value="${cp.maxDiscountAmount}" type="number" groupingUsed="true"/> đ</div></c:if>
                                        </td>
                                        <td><fmt:formatNumber value="${cp.minOrderValue}" type="number" groupingUsed="true"/> đ</td>
                                        <td class="cp-dates">
                                            <div><span>Từ</span> ${cp.startDateText}</div>
                                            <div><span>Đến</span> ${cp.endDateText}</div>
                                        </td>
                                        <td><strong>${cp.usageLimit}</strong> lượt</td>
                                        <td>
                                            <form method="post" action="${ctx}/admin/coupons" class="cp-toggle-form">
                                                <input type="hidden" name="action" value="toggle">
                                                <input type="hidden" name="couponId" value="${cp.couponId}">
                                                <input type="hidden" name="active" value="${cp.enabled ? '0' : '1'}">
                                                <button type="submit" class="cp-toggle ${cp.activeNow ? 'is-on' : (cp.enabled ? 'is-warn' : '')}"
                                                        title="${cp.enabled ? 'Bấm để tắt hiệu lực' : 'Bấm để bật hiệu lực lại'}">
                                                    <span class="cp-switch"><span></span></span>
                                                    <span class="cp-toggle-text">${cp.statusText}</span>
                                                </button>
                                                <c:if test="${cp.enabled and cp.expired}">
                                                    <div class="text-muted cp-sub">Đã hết hạn hoặc hết lượt</div>
                                                </c:if>
                                            </form>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <button type="button" class="btn btn-ghost btn-sm" title="Sửa mã giảm giá"
                                                    data-id="${cp.couponId}"
                                                    data-code="<c:out value='${cp.code}'/>"
                                                    data-type="<c:out value='${cp.discountType}'/>"
                                                    data-value="${cp.discountValue.stripTrailingZeros().toPlainString()}"
                                                    data-min="${empty cp.minOrderValue ? 0 : cp.minOrderValue.stripTrailingZeros().toPlainString()}"
                                                    data-max="${empty cp.maxDiscountAmount ? '' : cp.maxDiscountAmount.stripTrailingZeros().toPlainString()}"
                                                    data-start="<c:out value='${cp.startDate}'/>"
                                                    data-end="<c:out value='${cp.endDate}'/>"
                                                    data-limit="${cp.usageLimit}"
                                                    onclick="editCouponFromBtn(this)">
                                                <i class="fa-solid fa-pen"></i>
                                            </button>
                                        </td>
                                    </tr>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
            <c:if test="${totalPages > 1}">
                <div class="card-body flex-between flex-wrap gap-sm" style="border-top: 1px solid var(--color-border); padding: 12px 18px;">
                    <span class="text-muted" style="font-size: 0.84rem;">Trang ${currentPage} / ${totalPages} (hiển thị ${coupons.size()} / ${filteredTotal} mã)</span>
                    <div class="flex gap-sm">
                        <c:if test="${currentPage > 1}">
                            <a class="btn btn-outline btn-sm" href="${ctx}/admin/coupons?page=${currentPage - 1}&state=${stateFilter}&q=${q}">« Trước</a>
                        </c:if>
                        <c:if test="${currentPage < totalPages}">
                            <a class="btn btn-outline btn-sm" href="${ctx}/admin/coupons?page=${currentPage + 1}&state=${stateFilter}&q=${q}">Sau »</a>
                        </c:if>
                    </div>
                </div>
            </c:if>
        </div>
    </main>
</div>

<!-- Create / Edit Coupon Modal -->
<div id="couponModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="couponModalTitle" class="mb-0">Tạo mã giảm giá mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="couponForm" method="post" action="${ctx}/admin/coupons" data-validate="true" novalidate onsubmit="return validateCouponForm()">
            <input type="hidden" id="mCouponId" name="couponId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Mã coupon <span class="required">*</span></label>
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
                    <div class="form-group" id="mMaxDiscountGroup">
                        <label class="form-label">Giảm tối đa (VNĐ)</label>
                        <input id="mMaxDiscount" name="maxDiscountAmount" type="number" min="0" step="10000" class="form-control" placeholder="Để trống = không giới hạn">
                        <small class="text-muted" style="font-size: 0.76rem;">Chỉ áp dụng cho mã giảm theo %. Mỗi tài khoản dùng mỗi mã 1 lần.</small>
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
                <button type="submit" class="btn btn-primary">Lưu mã giảm giá</button>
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
        document.getElementById('mMaxDiscountGroup').style.display = '';
    } else {
        valEl.min = '1000';
        valEl.removeAttribute('max');
        valEl.step = '1000';
        valEl.placeholder = 'VD: 200000';
        if (hintEl) hintEl.textContent = 'Nhập số tiền giảm (tối thiểu 1.000đ).';
        document.getElementById('mMaxDiscountGroup').style.display = 'none';
        document.getElementById('mMaxDiscount').value = '';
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
    const id = document.getElementById('mCouponId').value;
    const today = new Date().toISOString().slice(0, 10);
    if ((id === '0' || !id) && ((start && start < today) || (end && end < today))) {
        alert('Khi tạo mã mới, ngày bắt đầu và ngày kết thúc không được ở trong quá khứ.');
        return false;
    }
    return true;
}
function openCouponModal() {
    const today = new Date().toISOString().slice(0, 10);
    document.getElementById('couponModalTitle').textContent = 'Tạo mã giảm giá mới';
    document.getElementById('mCouponId').value = '0';
    document.getElementById('mCouponCode').value = '';
    document.getElementById('mDiscountType').value = 'PERCENT';
    document.getElementById('mDiscountValue').value = '';
    document.getElementById('mMinOrder').value = '0';
    document.getElementById('mMaxDiscount').value = '';
    document.getElementById('mStartDate').min = today;
    document.getElementById('mEndDate').min = today;
    document.getElementById('mStartDate').value = today;
    document.getElementById('mEndDate').value = '';
    document.getElementById('mUsageLimit').value = '100';
    updateCouponValueConstraints();
    App.openModal('couponModal');
}
function editCouponFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('mStartDate').removeAttribute('min');
    document.getElementById('mEndDate').removeAttribute('min');
    document.getElementById('couponModalTitle').textContent = 'Cập nhật mã ' + (d.code || '');
    document.getElementById('mCouponId').value = d.id || '0';
    document.getElementById('mCouponCode').value = d.code || '';
    document.getElementById('mDiscountType').value = d.type || 'PERCENT';
    document.getElementById('mDiscountValue').value = d.value || '';
    document.getElementById('mMinOrder').value = d.min || '0';
    document.getElementById('mMaxDiscount').value = d.max || '';
    document.getElementById('mStartDate').value = (d.start || '').substring(0, 10);
    document.getElementById('mEndDate').value = (d.end || '').substring(0, 10);
    document.getElementById('mUsageLimit').value = d.limit || '0';
    updateCouponValueConstraints();
    App.openModal('couponModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
