<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Tab Switcher -->
        <div class="flex flex-wrap gap-sm mb-3">
            <a href="${ctx}/admin/reviews?tab=reviews" class="btn btn-sm ${activeTab != 'complaints' ? 'btn-primary' : 'btn-outline'}">
                <i class="fa-solid fa-star"></i> Đánh giá 5 tiêu chí (${reviews.size()})
            </a>
            <a href="${ctx}/admin/reviews?tab=complaints" class="btn btn-sm ${activeTab == 'complaints' ? 'btn-primary' : 'btn-outline'}">
                <i class="fa-solid fa-triangle-exclamation"></i> Khiếu nại &amp; bồi hoàn (${complaints.size()})
            </a>
        </div>

        <c:choose>
            <c:when test="${activeTab == 'complaints'}">
                <!-- COMPLAINTS FILTER -->
                <div class="card mb-3">
                    <div class="card-body">
                        <form method="get" action="${ctx}/admin/reviews" class="grid grid-3" style="gap: 12px; align-items: end;">
                            <input type="hidden" name="tab" value="complaints">
                            <div>
                                <label class="form-label">Trạng thái xử lý</label>
                                <select name="complaintStatus" class="form-select">
                                    <option value="">Tất cả trạng thái</option>
                                    <option value="OPEN" ${complaintStatusFilter == 'OPEN' ? 'selected' : ''}>Mới tiếp nhận</option>
                                    <option value="INVESTIGATING" ${complaintStatusFilter == 'INVESTIGATING' ? 'selected' : ''}>Đang xác minh</option>
                                    <option value="RESOLVED" ${complaintStatusFilter == 'RESOLVED' ? 'selected' : ''}>Đã bồi hoàn</option>
                                    <option value="REJECTED" ${complaintStatusFilter == 'REJECTED' ? 'selected' : ''}>Từ chối</option>
                                </select>
                            </div>
                            <div>
                                <label class="form-label">Loại khiếu nại</label>
                                <select name="complaintType" class="form-select">
                                    <option value="">Tất cả loại</option>
                                    <option value="WRONG_DECOR" ${complaintTypeFilter == 'WRONG_DECOR' ? 'selected' : ''}>Trang trí sai cam kết</option>
                                    <option value="LATE_CAKE" ${complaintTypeFilter == 'LATE_CAKE' ? 'selected' : ''}>Bánh / quà trễ giờ</option>
                                    <option value="NO_PRIVACY" ${complaintTypeFilter == 'NO_PRIVACY' ? 'selected' : ''}>Không riêng tư</option>
                                    <option value="BAD_SERVICE" ${complaintTypeFilter == 'BAD_SERVICE' ? 'selected' : ''}>Phục vụ kém</option>
                                    <option value="OTHER" ${complaintTypeFilter == 'OTHER' ? 'selected' : ''}>Khác</option>
                                </select>
                            </div>
                            <div style="display: flex; gap: 8px;">
                                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-filter"></i> Lọc</button>
                                <a href="${ctx}/admin/reviews?tab=complaints" class="btn btn-ghost">Đặt lại</a>
                            </div>
                        </form>
                    </div>
                </div>

                <!-- COMPLAINTS TABLE -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Danh sách khiếu nại &amp; đề xuất bồi hoàn</h3></div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead>
                                <tr>
                                    <th>Mã / đơn đặt bàn</th>
                                    <th>Khách hàng &amp; loại</th>
                                    <th>Nội dung sự cố</th>
                                    <th>Trạng thái &amp; bồi hoàn</th>
                                    <th style="text-align: right;">Xử lý</th>
                                </tr>
                            </thead>
                            <tbody>
                                <c:choose>
                                    <c:when test="${empty complaints}">
                                        <tr><td colspan="5" class="text-center text-muted" style="padding: 28px;">Không có phiếu khiếu nại nào.</td></tr>
                                    </c:when>
                                    <c:otherwise>
                                        <c:forEach var="c" items="${complaints}">
                                            <tr>
                                                <td>
                                                    <strong>#${c.complaintId}</strong>
                                                    <div><a href="${ctx}/admin/bookings/detail?id=${c.bookingId}" style="color: var(--color-primary); font-weight: 600;"><c:out value="${c.bookingCode}"/></a></div>
                                                    <div class="text-muted" style="font-size: 0.74rem;"><c:out value="${c.createdAt}"/></div>
                                                </td>
                                                <td>
                                                    <strong><c:out value="${c.customerName}"/></strong>
                                                    <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${c.customerPhone}"/> · <c:out value="${c.restaurantName}"/></div>
                                                    <span class="badge badge-neutral mt-1"><c:out value="${c.complaintTypeLabel}"/></span>
                                                </td>
                                                <td style="font-size: 0.86rem; max-width: 280px;"><c:out value="${c.content}"/></td>
                                                <td style="font-size: 0.84rem;">
                                                    <c:choose>
                                                        <c:when test="${c.status == 'RESOLVED'}"><span class="badge badge-success">RESOLVED</span></c:when>
                                                        <c:when test="${c.status == 'INVESTIGATING'}"><span class="badge badge-info">INVESTIGATING</span></c:when>
                                                        <c:when test="${c.status == 'REJECTED'}"><span class="badge badge-danger">REJECTED</span></c:when>
                                                        <c:otherwise><span class="badge badge-warning">OPEN</span></c:otherwise>
                                                    </c:choose>
                                                    <c:if test="${not empty c.compensation}">
                                                        <div class="mt-1" style="color: var(--color-success);">
                                                            <strong><c:out value="${c.compensation.compensationTypeLabel}"/></strong>
                                                            <c:if test="${not empty c.compensation.amount and c.compensation.amount > 0}">
                                                                · <fmt:formatNumber value="${c.compensation.amount}" type="number" groupingUsed="true"/> đ
                                                            </c:if>
                                                            <c:if test="${not empty c.compensation.voucherCode and c.compensation.compensationType == 'VOUCHER'}">
                                                                · <code><c:out value="${c.compensation.voucherCode}"/></code> <span class="text-muted" style="font-size: 0.76rem;">(đã vào tài khoản khách)</span>
                                                            </c:if>
                                                        </div>
                                                        <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${c.compensation.resolutionNote}"/></div>
                                                    </c:if>
                                                </td>
                                                <td style="text-align: right; white-space: nowrap;">
                                                    <c:if test="${c.status == 'OPEN'}">
                                                        <form method="post" action="${ctx}/admin/complaints" style="display: inline;">
                                                            <input type="hidden" name="action" value="updateComplaintStatus">
                                                            <input type="hidden" name="complaintId" value="${c.complaintId}">
                                                            <input type="hidden" name="status" value="INVESTIGATING">
                                                            <button type="submit" class="btn btn-outline btn-sm">Xác minh</button>
                                                        </form>
                                                    </c:if>
                                                    <c:set var="compTypeVal" value="VOUCHER"/>
                                                    <c:set var="compVoucherVal" value=""/>
                                                    <c:set var="compNoteVal" value=""/>
                                                    <c:if test="${not empty c.compensation}">
                                                        <c:set var="compTypeVal" value="${c.compensation.compensationType}"/>
                                                        <c:set var="compVoucherVal" value="${c.compensation.voucherCode}"/>
                                                        <c:set var="compNoteVal" value="${c.compensation.resolutionNote}"/>
                                                    </c:if>
                                                    <button type="button" class="btn btn-primary btn-sm"
                                                            data-id="${c.complaintId}"
                                                            data-code="<c:out value='${c.bookingCode}'/>"
                                                            data-ctype="<c:out value='${compTypeVal}'/>"
                                                            data-amount="<c:if test='${not empty c.compensation and not empty c.compensation.amount}'><fmt:formatNumber value='${c.compensation.amount}' groupingUsed='false'/></c:if>"
                                                            data-voucher="<c:out value='${compVoucherVal}'/>"
                                                            data-note="<c:out value='${compNoteVal}'/>"
                                                            onclick="openCompensationModal(this)">
                                                        <i class="fa-solid fa-gift"></i> Bồi hoàn
                                                    </button>
                                                    <c:if test="${c.status != 'REJECTED' and c.status != 'RESOLVED'}">
                                                        <form method="post" action="${ctx}/admin/complaints" style="display: inline;" onsubmit="return confirm('Từ chối khiếu nại này?');">
                                                            <input type="hidden" name="action" value="updateComplaintStatus">
                                                            <input type="hidden" name="complaintId" value="${c.complaintId}">
                                                            <input type="hidden" name="status" value="REJECTED">
                                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Từ chối</button>
                                                        </form>
                                                    </c:if>
                                                </td>
                                            </tr>
                                        </c:forEach>
                                    </c:otherwise>
                                </c:choose>
                            </tbody>
                        </table>
                    </div>
                </div>
            </c:when>

            <c:otherwise>
                <!-- REVIEWS FILTER -->
                <div class="card mb-3">
                    <div class="card-body">
                        <form method="get" action="${ctx}/admin/reviews" class="grid grid-4" style="gap: 12px; align-items: end;">
                            <input type="hidden" name="tab" value="reviews">
                            <div>
                                <label class="form-label">Nhà hàng</label>
                                <select name="restaurantId" class="form-select">
                                    <option value="">Tất cả nhà hàng</option>
                                    <c:forEach var="r" items="${restaurants}">
                                        <option value="${r.restaurantId}" ${restaurantIdFilter == r.restaurantId ? 'selected' : ''}><c:out value="${r.restaurantName}"/></option>
                                    </c:forEach>
                                </select>
                            </div>
                            <div>
                                <label class="form-label">Điểm tổng tối thiểu</label>
                                <select name="minRating" class="form-select">
                                    <option value="">Tất cả sao</option>
                                    <option value="5" ${minRatingFilter == 5 ? 'selected' : ''}>5 sao</option>
                                    <option value="4" ${minRatingFilter == 4 ? 'selected' : ''}>Từ 4 sao</option>
                                    <option value="3" ${minRatingFilter == 3 ? 'selected' : ''}>Từ 3 sao</option>
                                </select>
                            </div>
                            <div>
                                <label class="form-label">Từ khóa / mã đơn</label>
                                <input name="keyword" type="text" class="form-control" value="<c:out value='${keyword}'/>" placeholder="BK..., nhận xét...">
                            </div>
                            <div style="display: flex; gap: 8px;">
                                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                                <a href="${ctx}/admin/reviews?tab=reviews" class="btn btn-ghost">Đặt lại</a>
                            </div>
                        </form>
                    </div>
                </div>

                <!-- REVIEWS TABLE -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Đánh giá khách hàng · 5 Tiêu chí</h3></div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead>
                                <tr>
                                    <th>Đơn &amp; khách hàng</th>
                                    <th>5 Tiêu chí chấm điểm</th>
                                    <th>Nhận xét &amp; ảnh</th>
                                    <th style="text-align: right;">Kiểm duyệt</th>
                                </tr>
                            </thead>
                            <tbody>
                                <c:choose>
                                    <c:when test="${empty reviews}">
                                        <tr><td colspan="4" class="text-center text-muted" style="padding: 28px;">Chưa có đánh giá nào phù hợp.</td></tr>
                                    </c:when>
                                    <c:otherwise>
                                        <c:forEach var="rv" items="${reviews}">
                                            <tr>
                                                <td>
                                                    <strong><c:out value="${rv.customerName}"/></strong>
                                                    <div><a href="${ctx}/admin/bookings/detail?id=${rv.bookingId}" style="color: var(--color-primary); font-weight: 600;"><c:out value="${rv.bookingCode}"/></a></div>
                                                    <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${rv.restaurantName}"/></div>
                                                </td>
                                                <td style="font-size: 0.82rem; white-space: nowrap;">
                                                    <div><span class="badge badge-gold">Tổng thể: ${rv.overallRating}/5 ★</span></div>
                                                    <div class="text-muted mt-1">Riêng tư: ${rv.privacyRating} · Món: ${rv.foodRating} · Decor: ${rv.decorRating} · Phục vụ: ${rv.serviceRating}</div>
                                                </td>
                                                <td style="font-size: 0.86rem; max-width: 340px;">
                                                    <div><c:out value="${rv.comment}"/></div>
                                                    <c:if test="${not empty rv.photoUrls}">
                                                        <div class="flex flex-wrap gap-sm mt-1">
                                                            <c:forEach var="purl" items="${rv.photoUrls}">
                                                                <a href="${ctx}${purl}" target="_blank">
                                                                    <img src="${ctx}${purl}" alt="Ảnh đánh giá" style="width: 52px; height: 52px; object-fit: cover; border-radius: 6px; border: 1px solid var(--color-border);">
                                                                </a>
                                                            </c:forEach>
                                                        </div>
                                                    </c:if>
                                                </td>
                                                <td style="text-align: right;">
                                                    <form method="post" action="${ctx}/admin/reviews" onsubmit="return confirm('Xóa đánh giá này và tính lại điểm trung bình nhà hàng?');">
                                                        <input type="hidden" name="action" value="deleteReview">
                                                        <input type="hidden" name="reviewId" value="${rv.reviewId}">
                                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" title="Xóa đánh giá vi phạm">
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
            </c:otherwise>
        </c:choose>
    </main>
</div>

<!-- Compensation Resolution Modal -->
<div id="compensationModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="compModalTitle" class="mb-0">Đề xuất &amp; xử lý bồi hoàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/complaints" data-validate="true" novalidate>
            <input type="hidden" name="action" value="resolveCompensation">
            <input type="hidden" id="mCompComplaintId" name="complaintId" value="0">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Hình thức bồi hoàn <span class="required">*</span></label>
                    <select id="mCompType" name="compensationType" class="form-select" onchange="syncCompType()">
                        <option value="VOUCHER">Tặng phiếu giảm giá vào tài khoản khách (dùng 1 lần)</option>
                        <option value="REFUND_PARTIAL">Hoàn tiền một phần (không tạo phiếu giảm giá)</option>
                        <option value="FREE_DECOR_NEXT_TIME">Miễn phí trang trí lần sau (không tạo phiếu giảm giá)</option>
                    </select>
                    <div id="mCompHint" class="text-muted mt-1" style="font-size: 0.8rem;"></div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label" id="mCompAmountLabel">Giá trị voucher (VNĐ)</label>
                        <input id="mCompAmount" name="amount" type="number" min="0" step="10000" class="form-control" placeholder="VD: 200000">
                    </div>
                    <div class="form-group" id="mCompVoucherGroup">
                        <label class="form-label">Mã phiếu giảm giá <span class="required">*</span></label>
                        <input id="mCompVoucher" name="voucherCode" type="text" class="form-control" style="text-transform: uppercase;" placeholder="VD: SORRY200">
                    </div>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Nội dung giải quyết gửi khách hàng <span class="required">*</span></label>
                    <textarea id="mCompNote" name="resolutionNote" rows="3" class="form-textarea" data-rules="required"
                              placeholder="Xin lỗi quý khách về sự cố... Nhà hàng xin gửi tặng phương án bồi hoàn..."></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                <button type="submit" class="btn btn-success"><i class="fa-solid fa-check"></i> Lưu bồi hoàn &amp; đóng khiếu nại</button>
            </div>
        </form>
    </div>
</div>

<script>
function openCompensationModal(btn) {
    const d = btn.dataset;
    document.getElementById('compModalTitle').textContent = 'Xử lý Bồi hoàn · Khiếu nại #' + d.id + ' (' + (d.code || '') + ')';
    document.getElementById('mCompComplaintId').value = d.id || '0';
    document.getElementById('mCompType').value = d.ctype || 'VOUCHER';
    document.getElementById('mCompAmount').value = d.amount || '';
    document.getElementById('mCompVoucher').value = d.voucher || ('SORRY' + d.id);
    document.getElementById('mCompNote').value = d.note || '';
    syncCompType();
    App.openModal('compensationModal');
}
/** Chi "Tang phieu giam gia" moi co ma va tao phieu trong tai khoan khach; cac hinh thuc khac an o ma. */
function syncCompType() {
    const type = document.getElementById('mCompType').value;
    const isVoucher = type === 'VOUCHER';
    document.getElementById('mCompVoucherGroup').style.display = isVoucher ? '' : 'none';
    document.getElementById('mCompVoucher').disabled = !isVoucher;
    document.getElementById('mCompAmountLabel').textContent = isVoucher ? 'Giá trị voucher (VNĐ) *'
        : (type === 'REFUND_PARTIAL' ? 'Số tiền hoàn (VNĐ) *' : 'Giá trị (VNĐ, không bắt buộc)');
    document.getElementById('mCompHint').textContent = isVoucher
        ? 'Hệ thống tạo phiếu giảm giá riêng cho khách (hạn 90 ngày). Khách thấy ngay ở Tài khoản → Phiếu giảm giá và khi đặt bàn.'
        : (type === 'REFUND_PARTIAL'
            ? 'Chỉ ghi nhận số tiền hoàn cho khách, KHÔNG tạo phiếu giảm giá. Nhớ chuyển khoản / hoàn tiền thực tế cho khách.'
            : 'Chỉ ghi nhận cam kết miễn phí trang trí lần sau, KHÔNG tạo phiếu giảm giá.');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
