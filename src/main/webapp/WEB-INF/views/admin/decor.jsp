<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between mb-3 flex-wrap gap-sm">
            <div class="flex gap-sm flex-wrap">
                <button type="button" class="btn btn-primary btn-sm" onclick="openServiceModal()">
                    <i class="fa-solid fa-plus"></i> Thêm Dịch vụ Trang trí
                </button>
                <button type="button" class="btn btn-gold btn-sm" onclick="openStyleModal()">
                    <i class="fa-solid fa-plus"></i> Thêm Phong cách Trang trí
                </button>
            </div>
            <div class="flex gap-sm">
                <a href="${ctx}/admin/themes" class="btn btn-ghost btn-sm">&larr; Quản lý Chủ đề</a>
                <a href="${ctx}/admin/decor/requests" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-wand-sparkles"></i> Duyệt yêu cầu trang trí &rarr;
                </a>
            </div>
        </div>

        <!-- 1. Quản lý Phong cách Trang trí (decor_styles) -->
        <div class="card mb-3">
            <div class="card-header">
                <h3 class="mb-0">Quản lý Phong cách Trang trí bàn (${decorStyles.size()})</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã / Tên phong cách</th>
                            <th>Tông màu gợi ý</th>
                            <th>Phụ phí</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty decorStyles}">
                                <tr>
                                    <td colspan="5" style="text-align: center; padding: 20px;" class="text-muted">
                                        Chưa có phong cách trang trí nào. Nhấn <strong>Thêm Phong cách Trang trí</strong> để tạo mới.
                                    </td>
                                </tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="st" items="${decorStyles}">
                                    <tr>
                                        <td>
                                            <span class="badge badge-gold"><c:out value="${st.styleCode}"/></span>
                                            <strong style="margin-left: 6px;"><c:out value="${st.styleName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${st.description}"/></div>
                                        </td>
                                        <td><c:out value="${not empty st.defaultColorTone ? st.defaultColorTone : '—'}"/></td>
                                        <td style="white-space: nowrap;"><strong><fmt:formatNumber value="${st.surchargePrice}" type="number" groupingUsed="true"/> đ</strong></td>
                                        <td>
                                            <span class="badge ${st.active ? 'badge-success' : 'badge-neutral'}">
                                                ${st.active ? 'Đang áp dụng' : 'Tạm ẩn'}
                                            </span>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <button type="button" class="btn btn-ghost btn-sm"
                                                    data-id="${st.styleId}"
                                                    data-code="<c:out value='${st.styleCode}'/>"
                                                    data-name="<c:out value='${st.styleName}'/>"
                                                    data-desc="<c:out value='${st.description}'/>"
                                                    data-tone="<c:out value='${st.defaultColorTone}'/>"
                                                    data-price="${st.surchargePrice}"
                                                    data-img="<c:out value='${st.previewImageUrl}'/>"
                                                    data-active="${st.active ? '1' : '0'}"
                                                    onclick="editStyleFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                            <form method="post" action="${ctx}/admin/decor" style="display: inline;" onsubmit="return confirm('Xóa phong cách trang trí này?');">
                                                <input type="hidden" name="action" value="deleteStyle">
                                                <input type="hidden" name="styleId" value="${st.styleId}">
                                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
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

        <!-- Filter Bar for Decor Services -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/decor" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <div style="flex: 1; min-width: 200px;">
                        <label class="form-label">Tìm dịch vụ trang trí</label>
                        <input name="keyword" type="text" class="form-control" value="<c:out value='${keyword}'/>" placeholder="Hoa tươi, nến, bóng bay, đèn dây, đèn LED...">
                    </div>
                    <div style="width: 220px;">
                        <label class="form-label">Nhóm dịch vụ</label>
                        <select name="category" class="form-select">
                            <option value="">Tất cả nhóm (11 nhóm)</option>
                            <option value="FLOWER" ${categoryFilter == 'FLOWER' ? 'selected' : ''}>Hoa tươi</option>
                            <option value="CANDLE" ${categoryFilter == 'CANDLE' ? 'selected' : ''}>Nến</option>
                            <option value="BALLOON" ${categoryFilter == 'BALLOON' ? 'selected' : ''}>Bóng bay</option>
                            <option value="STRING_LIGHT" ${categoryFilter == 'STRING_LIGHT' ? 'selected' : ''}>Đèn dây</option>
                            <option value="LED_LIGHT" ${categoryFilter == 'LED_LIGHT' ? 'selected' : ''}>Đèn LED</option>
                            <option value="PHOTO_FRAME" ${categoryFilter == 'PHOTO_FRAME' ? 'selected' : ''}>Khung ảnh</option>
                            <option value="MEMORY_PHOTO" ${categoryFilter == 'MEMORY_PHOTO' ? 'selected' : ''}>Ảnh kỷ niệm</option>
                            <option value="WALKWAY" ${categoryFilter == 'WALKWAY' ? 'selected' : ''}>Lối đi</option>
                            <option value="PRIVATE_ROOM" ${categoryFilter == 'PRIVATE_ROOM' ? 'selected' : ''}>Phòng riêng</option>
                            <option value="COLOR_TONE" ${categoryFilter == 'COLOR_TONE' ? 'selected' : ''}>Theo tông màu</option>
                            <option value="BANNER" ${categoryFilter == 'BANNER' ? 'selected' : ''}>Banner / Bảng tên</option>
                        </select>
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary btn-sm">Lọc</button>
                        <a href="${ctx}/admin/decor" class="btn btn-ghost btn-sm">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- 2. Danh mục Dịch vụ Trang trí -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Danh mục Dịch vụ Trang trí (${decorServices.size()})</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã dịch vụ</th>
                            <th>Tên dịch vụ trang trí</th>
                            <th>Nhóm</th>
                            <th>Đơn giá</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="s" items="${decorServices}">
                            <tr>
                                <td><code><c:out value="${s.serviceCode}"/></code></td>
                                <td><strong><c:out value="${s.serviceName}"/></strong></td>
                                <td><span class="badge badge-info"><c:out value="${s.categoryLabel}"/></span></td>
                                <td style="white-space: nowrap;"><strong><fmt:formatNumber value="${s.unitPrice}" type="number" groupingUsed="true"/> đ</strong></td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${s.serviceId}"
                                            data-code="<c:out value='${s.serviceCode}'/>"
                                            data-name="<c:out value='${s.serviceName}'/>"
                                            data-cat="<c:out value='${s.category}'/>"
                                            data-price="${s.unitPrice}"
                                            onclick="editServiceFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                    <form method="post" action="${ctx}/admin/decor" style="display: inline;" onsubmit="return confirm('Xóa dịch vụ trang trí này?');">
                                        <input type="hidden" name="action" value="deleteService">
                                        <input type="hidden" name="serviceId" value="${s.serviceId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" title="Xóa dịch vụ trang trí">
                                            <i class="fa-solid fa-trash"></i>
                                        </button>
                                    </form>
                                </td>
                            </tr>
                        </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>
    </main>
</div>

<!-- Decor Service Modal -->
<div id="serviceModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 520px;">
        <div class="modal-header">
            <h3 id="serviceModalTitle" class="mb-0">Thêm Dịch vụ Trang trí</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/decor" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveService">
            <input type="hidden" id="mSvcId" name="serviceId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Mã dịch vụ <span class="required">*</span></label>
                        <input id="mSvcCode" name="serviceCode" type="text" class="form-control" data-rules="required" placeholder="FLW_ROSE">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Nhóm dịch vụ <span class="required">*</span></label>
                        <select id="mSvcCat" name="category" class="form-select">
                            <option value="FLOWER">Hoa tươi (FLOWER)</option>
                            <option value="CANDLE">Nến (CANDLE)</option>
                            <option value="BALLOON">Bóng bay (BALLOON)</option>
                            <option value="STRING_LIGHT">Đèn dây (STRING_LIGHT)</option>
                            <option value="LED_LIGHT">Đèn LED (LED_LIGHT)</option>
                            <option value="PHOTO_FRAME">Khung ảnh (PHOTO_FRAME)</option>
                            <option value="MEMORY_PHOTO">Ảnh kỷ niệm (MEMORY_PHOTO)</option>
                            <option value="WALKWAY">Lối đi (WALKWAY)</option>
                            <option value="PRIVATE_ROOM">Phòng riêng (PRIVATE_ROOM)</option>
                            <option value="COLOR_TONE">Theo tông màu (COLOR_TONE)</option>
                            <option value="BANNER">Banner / Bảng tên (BANNER)</option>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tên dịch vụ trang trí <span class="required">*</span></label>
                    <input id="mSvcName" name="serviceName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Đơn giá (VNĐ) <span class="required">*</span></label>
                    <input id="mSvcPrice" name="unitPrice" type="number" step="10000" min="0" class="form-control" data-rules="required|nonNegative">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu dịch vụ</button>
            </div>
        </form>
    </div>
</div>

<!-- Decor Style Modal (Quản lý phong cách trang trí) -->
<div id="styleModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 540px;">
        <div class="modal-header">
            <h3 id="styleModalTitle" class="mb-0">Thêm Phong cách Trang trí</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/decor" enctype="multipart/form-data" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveStyle">
            <input type="hidden" id="mStyleId" name="styleId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Mã phong cách <span class="required">*</span></label>
                        <input id="mStyleCode" name="styleCode" type="text" class="form-control" data-rules="required" placeholder="STYLE_CANDLE_CLASSIC">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Phụ phí (VNĐ)</label>
                        <input id="mStylePrice" name="surchargePrice" type="number" step="50000" min="0" class="form-control" value="0">
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tên phong cách trang trí <span class="required">*</span></label>
                    <input id="mStyleName" name="styleName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Tông màu gợi ý</label>
                        <input id="mStyleTone" name="defaultColorTone" type="text" class="form-control" placeholder="VD: Đỏ rượu &amp; Kem">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Trạng thái</label>
                        <select id="mStyleActive" name="isActive" class="form-select">
                            <option value="1">Đang áp dụng</option>
                            <option value="0">Tạm ẩn</option>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Mô tả phong cách bày trí</label>
                    <textarea id="mStyleDesc" name="description" rows="2" class="form-textarea"></textarea>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Ảnh minh họa phong cách (tùy chọn)</label>
                    <input name="previewImageFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                    <input id="mStyleImg" name="previewImageUrl" type="hidden" value="">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu phong cách</button>
            </div>
        </form>
    </div>
</div>

<script>
function openServiceModal() {
    document.getElementById('serviceModalTitle').textContent = 'Thêm Dịch vụ Trang trí';
    document.getElementById('mSvcId').value = '0';
    document.getElementById('mSvcCode').value = '';
    document.getElementById('mSvcName').value = '';
    document.getElementById('mSvcCat').value = 'FLOWER';
    document.getElementById('mSvcPrice').value = '200000';
    App.openModal('serviceModal');
}
function editServiceFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('serviceModalTitle').textContent = 'Cập nhật Dịch vụ #' + d.id;
    document.getElementById('mSvcId').value = d.id;
    document.getElementById('mSvcCode').value = d.code || '';
    document.getElementById('mSvcName').value = d.name || '';
    document.getElementById('mSvcCat').value = d.cat || 'FLOWER';
    document.getElementById('mSvcPrice').value = d.price || '0';
    App.openModal('serviceModal');
}
function openStyleModal() {
    document.getElementById('styleModalTitle').textContent = 'Thêm Phong cách Trang trí';
    document.getElementById('mStyleId').value = '0';
    document.getElementById('mStyleCode').value = '';
    document.getElementById('mStyleName').value = '';
    document.getElementById('mStyleDesc').value = '';
    document.getElementById('mStyleTone').value = '';
    document.getElementById('mStylePrice').value = '150000';
    document.getElementById('mStyleActive').value = '1';
    document.getElementById('mStyleImg').value = '';
    App.openModal('styleModal');
}
function editStyleFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('styleModalTitle').textContent = 'Cập nhật Phong cách #' + d.id;
    document.getElementById('mStyleId').value = d.id;
    document.getElementById('mStyleCode').value = d.code || '';
    document.getElementById('mStyleName').value = d.name || '';
    document.getElementById('mStyleDesc').value = d.desc || '';
    document.getElementById('mStyleTone').value = d.tone || '';
    document.getElementById('mStylePrice').value = d.price || '0';
    document.getElementById('mStyleActive').value = d.active || '1';
    document.getElementById('mStyleImg').value = d.img || '';
    App.openModal('styleModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
