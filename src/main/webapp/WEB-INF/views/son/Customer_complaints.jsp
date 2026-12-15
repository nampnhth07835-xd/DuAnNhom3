<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: Khieu nai & boi hoan. Danh sach / trang thai: Hibernate; boi hoan + voucher: JDBC (ReviewComplaintService).
     Servlet: controller/son/Customer_complaintsServlet --%>
<style>
    .filter-grid {
        display: flex;
        gap: 12px;
        align-items: flex-end;
        flex-wrap: wrap;
    }
    .filter-grid .form-group {
        flex: 1;
        min-width: 170px;
        margin-bottom: 0;
    }
    /* Cot Xu ly: cum nut can trai, Boi hoan luon dung dau nen moi dong thang hang */
    .cc-actions { display: flex; align-items: center; justify-content: flex-start; gap: 6px; white-space: nowrap; }
    .cc-actions form { display: inline-flex; margin: 0; }
    /* Da boi hoan: nut Boi hoan bi khoa va mo di; nut "Da boi hoan" chi doc, cung kich thuoc nut Tu choi / Mo lai */
    .cc-actions .btn.cc-locked:disabled { opacity: 0.45; cursor: not-allowed; box-shadow: none; transform: none; }
    .cc-actions .btn.cc-done:disabled { opacity: 1; cursor: default; color: var(--color-success); background: #EAF6EF; }
</style>
<c:set var="fwdQuery" value="${requestScope['jakarta.servlet.forward.query_string']}"/>
<c:set var="backUrl" value="/admin/customer_complaints/${isFiltering ? 'search' : 'hien-thi'}${empty fwdQuery ? '' : '?'}${fwdQuery}"/>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
    <div class="flex-between mb-3 flex-wrap gap-sm">
        <div class="flex gap-sm flex-wrap">
            <a href="${ctx}/admin/review_photo/hien-thi" class="btn btn-outline btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-star"></i> Đánh giá</a>
            <a href="${ctx}/admin/customer_complaints/hien-thi" class="btn btn-primary btn-sm" style="border-radius: 999px;"><i class="fa-solid fa-triangle-exclamation"></i> Khiếu nại &amp; bồi hoàn</a>
        </div>
        <span class="text-muted" style="font-size: 0.85rem;"><i class="fa-solid fa-bell"></i> Đang chờ xử lý: <strong>${openCount}</strong></span>
    </div>

    <div class="card mb-3">
        <div class="card-header"><h3 class="mb-0">Bộ lọc khiếu nại</h3></div>
        <div class="card-body">
            <form method="get" action="${ctx}/admin/customer_complaints/search">
                <div class="filter-grid">
                    <div class="form-group">
                        <label class="form-label">Từ khóa</label>
                        <input type="text" name="keyword" class="form-control" value="<c:out value='${param.keyword}'/>" placeholder="Mã đơn, tên / SĐT khách, nội dung...">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Trạng thái xử lý</label>
                        <select name="status" class="form-select">
                            <option value="">Tất cả trạng thái</option>
                            <option value="OPEN" ${param.status == 'OPEN' ? 'selected' : ''}>Mới tiếp nhận</option>
                            <option value="INVESTIGATING" ${param.status == 'INVESTIGATING' ? 'selected' : ''}>Đã xác minh · chờ bồi hoàn</option>
                            <option value="RESOLVED" ${param.status == 'RESOLVED' ? 'selected' : ''}>Đã bồi hoàn</option>
                            <option value="REJECTED" ${param.status == 'REJECTED' ? 'selected' : ''}>Từ chối</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Loại khiếu nại</label>
                        <select name="type" class="form-select">
                            <option value="">Tất cả loại</option>
                            <option value="WRONG_DECOR" ${param.type == 'WRONG_DECOR' ? 'selected' : ''}>Trang trí sai cam kết</option>
                            <option value="LATE_CAKE" ${param.type == 'LATE_CAKE' ? 'selected' : ''}>Bánh / quà trễ giờ</option>
                            <option value="NO_PRIVACY" ${param.type == 'NO_PRIVACY' ? 'selected' : ''}>Không riêng tư</option>
                            <option value="BAD_SERVICE" ${param.type == 'BAD_SERVICE' ? 'selected' : ''}>Phục vụ kém</option>
                            <option value="OTHER" ${param.type == 'OTHER' ? 'selected' : ''}>Khác</option>
                        </select>
                    </div>
                    <div class="form-group" style="flex: 0 0 auto;">
                        <label class="form-label">&nbsp;</label>
                        <div class="flex gap-sm">
                            <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-filter"></i> Lọc</button>
                            <c:if test="${isFiltering}"><a href="${ctx}/admin/customer_complaints/hien-thi" class="btn btn-ghost btn-sm">Đặt lại</a></c:if>
                        </div>
                    </div>
                </div>
            </form>
        </div>
    </div>

    <div class="card">
        <div class="card-header"><h3 class="mb-0">Danh sách khiếu nại &amp; bồi hoàn (${listComplaints.size()})</h3></div>
        <div class="table-responsive">
            <table class="data-table" data-pager="page">
                <thead>
                    <tr>
                        <th>Mã / đơn đặt bàn</th>
                        <th>Khách hàng &amp; loại</th>
                        <th>Nội dung sự cố</th>
                        <th>Trạng thái &amp; bồi hoàn</th>
                        <th>Xử lý</th>
                    </tr>
                </thead>
                <tbody>
                    <c:if test="${empty listComplaints}">
                        <tr><td colspan="5" class="text-center text-muted" style="padding: 28px;">Không có phiếu khiếu nại nào.</td></tr>
                    </c:if>
                    <c:forEach var="c" items="${listComplaints}">
                        <c:set var="comp" value="${c.compensation}"/>
                        <tr>
                            <td>
                                <strong>#${c.complaint_id}</strong>
                                <div><a href="${ctx}/admin/bookings/detail?id=${c.booking_id}" style="color: var(--color-primary); font-weight: 600;"><c:out value="${c.bookingCode}"/></a></div>
                                <div class="text-muted" style="font-size: 0.74rem;"><c:out value="${fn:replace(fn:substring(c.created_at, 0, 16), 'T', ' ')}"/></div>
                            </td>
                            <td>
                                <strong><c:out value="${c.customerName}"/></strong>
                                <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${c.customerPhone}"/></div>
                                <span class="badge badge-neutral mt-1">
                                    <c:choose>
                                        <c:when test="${c.complaint_type == 'WRONG_DECOR'}">Trang trí sai cam kết</c:when>
                                        <c:when test="${c.complaint_type == 'LATE_CAKE'}">Bánh / quà trễ giờ</c:when>
                                        <c:when test="${c.complaint_type == 'NO_PRIVACY'}">Không riêng tư</c:when>
                                        <c:when test="${c.complaint_type == 'BAD_SERVICE'}">Phục vụ kém</c:when>
                                        <c:when test="${c.complaint_type == 'OTHER'}">Khác</c:when>
                                        <c:otherwise><c:out value="${c.complaint_type}"/></c:otherwise>
                                    </c:choose>
                                </span>
                            </td>
                            <td style="font-size: 0.86rem; max-width: 280px; word-break: break-word;"><c:out value="${c.content}"/></td>
                            <td style="font-size: 0.84rem;">
                                <c:choose>
                                    <c:when test="${c.status == 'RESOLVED'}"><span class="badge badge-success">Đã bồi hoàn</span></c:when>
                                    <c:when test="${c.status == 'INVESTIGATING'}"><span class="badge badge-info">Đã xác minh · chờ bồi hoàn</span></c:when>
                                    <c:when test="${c.status == 'REJECTED'}"><span class="badge badge-danger">Từ chối</span></c:when>
                                    <c:otherwise><span class="badge badge-warning">Mới tiếp nhận</span></c:otherwise>
                                </c:choose>
                                <c:if test="${not empty comp}">
                                    <div class="mt-1" style="color: var(--color-success);">
                                        <strong>
                                            <c:choose>
                                                <c:when test="${comp.compensation_type == 'VOUCHER'}">Tặng voucher</c:when>
                                                <c:when test="${comp.compensation_type == 'REFUND_PARTIAL'}">Hoàn tiền một phần</c:when>
                                                <c:when test="${comp.compensation_type == 'FREE_DECOR_NEXT_TIME'}">Tặng voucher</c:when>
                                                <c:otherwise><c:out value="${comp.compensation_type}"/></c:otherwise>
                                            </c:choose>
                                        </strong>
                                        <c:if test="${not empty comp.amount and comp.amount > 0}">
                                            · <fmt:formatNumber value="${comp.amount}" type="number" groupingUsed="true"/> đ
                                        </c:if>
                                        <c:if test="${not empty comp.voucher_code and (comp.compensation_type == 'VOUCHER' or comp.compensation_type == 'FREE_DECOR_NEXT_TIME') and comp.amount > 0}">
                                            · <code><c:out value="${comp.voucher_code}"/></code> <span class="text-muted" style="font-size: 0.76rem;">(đã vào tài khoản khách)</span>
                                        </c:if>
                                    </div>
                                    <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${comp.resolution_note}"/></div>
                                </c:if>
                            </td>
                            <td>
                                <%-- Nut Boi hoan luon o dau (can trai) de cac dong thang nhau; nut thu 2: Tu choi / Mo lai / Da boi hoan --%>
                                <div class="cc-actions">
                                    <button type="button" class="btn btn-primary btn-sm${c.status == 'RESOLVED' ? ' cc-locked' : ''}"
                                            data-id="${c.complaint_id}"
                                            data-code="<c:out value='${c.bookingCode}'/>"
                                            data-ctype="<c:out value='${not empty comp ? comp.compensation_type : "VOUCHER"}'/>"
                                            data-amount="<c:if test='${not empty comp and not empty comp.amount}'><fmt:formatNumber value='${comp.amount}' groupingUsed='false' maxFractionDigits='0'/></c:if>"
                                            data-voucher="<c:out value='${comp.voucher_code}'/>"
                                            data-note="<c:out value='${comp.resolution_note}'/>"
                                            ${c.status == 'RESOLVED' ? 'disabled aria-disabled="true" title="Khiếu nại đã bồi hoàn"' : 'onclick="openCompensationModal(this)"'}>
                                        <i class="fa-solid fa-gift"></i> Bồi hoàn
                                    </button>
                                    <c:choose>
                                        <c:when test="${c.status == 'RESOLVED'}">
                                            <button type="button" class="btn btn-ghost btn-sm cc-done" disabled aria-disabled="true"><i class="fa-solid fa-circle-check"></i> Đã bồi hoàn</button>
                                        </c:when>
                                        <c:when test="${c.status == 'REJECTED'}">
                                            <form method="post" action="${ctx}/admin/customer_complaints/update-status">
                                                <input type="hidden" name="complaintId" value="${c.complaint_id}">
                                                <input type="hidden" name="status" value="INVESTIGATING">
                                                <input type="hidden" name="back" value="<c:out value='${backUrl}'/>">
                                                <button type="submit" class="btn btn-ghost btn-sm" title="Mở lại để xác minh">Mở lại</button>
                                            </form>
                                        </c:when>
                                        <c:otherwise>
                                            <form method="post" action="${ctx}/admin/customer_complaints/update-status" data-confirm="Từ chối khiếu nại này?">
                                                <input type="hidden" name="complaintId" value="${c.complaint_id}">
                                                <input type="hidden" name="status" value="REJECTED">
                                                <input type="hidden" name="back" value="<c:out value='${backUrl}'/>">
                                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Từ chối</button>
                                            </form>
                                        </c:otherwise>
                                    </c:choose>
                                    <c:if test="${c.status == 'OPEN'}">
                                        <form method="post" action="${ctx}/admin/customer_complaints/update-status">
                                            <input type="hidden" name="complaintId" value="${c.complaint_id}">
                                            <input type="hidden" name="status" value="INVESTIGATING">
                                            <input type="hidden" name="back" value="<c:out value='${backUrl}'/>">
                                            <button type="submit" class="btn btn-outline btn-sm">Xác minh</button>
                                        </form>
                                    </c:if>
                                </div>
                            </td>
                        </tr>
                    </c:forEach>
                </tbody>
            </table>
        </div>
    </div>
    </main>
</div>

<!-- Modal xu ly boi hoan (JDBC: ReviewComplaintService.resolveComplaintWithCompensation) -->
<div id="compensationModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="compModalTitle" class="mb-0">Đề xuất &amp; xử lý bồi hoàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/customer_complaints/resolve" data-validate="true" novalidate>
            <input type="hidden" id="mCompComplaintId" name="complaintId" value="0">
            <input type="hidden" name="back" value="<c:out value='${backUrl}'/>">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Hình thức bồi hoàn <span class="required">*</span></label>
                    <select id="mCompType" name="compensationType" class="form-select" onchange="syncCompType()">
                        <option value="VOUCHER">Tặng phiếu giảm giá cho đơn sau (trừ vào tổng hóa đơn, dùng 1 lần)</option>
                        <option value="REFUND_PARTIAL">Hoàn tiền một phần (không tạo phiếu giảm giá)</option>
                    </select>
                    <div id="mCompHint" class="text-muted mt-1" style="font-size: 0.8rem;"></div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label" id="mCompAmountLabel">Giá trị voucher (VNĐ)</label>
                        <input id="mCompAmount" name="amount" type="number" min="0" max="50000000" step="1000" class="form-control" placeholder="VD: 200000">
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
    document.getElementById('compModalTitle').textContent = 'Xử lý bồi hoàn · Khiếu nại #' + d.id + ' (' + (d.code || '') + ')';
    document.getElementById('mCompComplaintId').value = d.id || '0';
    // Ban ghi cu "Mien phi trang tri lan sau" nay xu ly nhu phieu giam gia thuong
    document.getElementById('mCompType').value = (d.ctype === 'REFUND_PARTIAL') ? 'REFUND_PARTIAL' : 'VOUCHER';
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
    document.getElementById('mCompAmountLabel').textContent = isVoucher ? 'Giá trị phiếu giảm giá (VNĐ) *' : 'Số tiền hoàn (VNĐ) *';
    document.getElementById('mCompHint').textContent = isVoucher
        ? 'Hệ thống tạo phiếu giảm giá riêng cho khách (hạn 90 ngày), trừ vào tổng hóa đơn của đơn sau. Khách thấy ngay ở Tài khoản → Phiếu giảm giá và khi đặt bàn.'
        : 'Chỉ ghi nhận số tiền hoàn cho khách, KHÔNG tạo phiếu giảm giá. Nhớ chuyển khoản / hoàn tiền thực tế cho khách.';
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
