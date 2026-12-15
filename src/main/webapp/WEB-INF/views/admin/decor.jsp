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
                    <i class="fa-solid fa-plus"></i> Thêm dịch vụ trang trí
                </button>
                <button type="button" class="btn btn-gold btn-sm" onclick="openStyleModal()">
                    <i class="fa-solid fa-plus"></i> Thêm phong cách trang trí
                </button>
            </div>
            <div class="flex gap-sm">
                <a href="${ctx}/admin/decor/requests" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-wand-sparkles"></i> Duyệt yêu cầu trang trí &rarr;
                </a>
            </div>
        </div>

        <!-- 1. Quản lý Phong cách Trang trí (decor_styles) -->
        <div class="card mb-3">
            <div class="card-header">
                <h3 class="mb-0">Quản lý phong cách trang trí bàn</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Mã / tên phong cách</th>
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
                                        Chưa có phong cách trang trí nào. Nhấn <strong>Thêm phong cách trang trí</strong> để tạo mới.
                                    </td>
                                </tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="st" items="${decorStyles}">
                                    <tr>
                                        <td>
                                            <strong><c:out value="${st.styleName}"/></strong>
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
                                            <form method="post" action="${ctx}/admin/decor" style="display: inline;" data-confirm="Xóa phong cách trang trí này?">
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
                            <option value="">Tất cả nhóm dịch vụ</option>
                            <option value="FLOWER" ${categoryFilter == 'FLOWER' ? 'selected' : ''}>Hoa tươi</option>
                            <option value="CANDLE" ${categoryFilter == 'CANDLE' ? 'selected' : ''}>Nến</option>
                            <option value="STRING_LIGHT" ${categoryFilter == 'STRING_LIGHT' ? 'selected' : ''}>Đèn dây</option>
                            <option value="LED_LIGHT" ${categoryFilter == 'LED_LIGHT' ? 'selected' : ''}>Đèn LED</option>
                            <option value="LIGHTING" ${categoryFilter == 'LIGHTING' ? 'selected' : ''}>Đèn &amp; Ánh sáng</option>
                            <option value="BALLOON" ${categoryFilter == 'BALLOON' ? 'selected' : ''}>Bóng bay</option>
                            <option value="BANNER" ${categoryFilter == 'BANNER' ? 'selected' : ''}>Banner / bảng tên</option>
                            <option value="PHOTO_FRAME" ${categoryFilter == 'PHOTO_FRAME' ? 'selected' : ''}>Khung ảnh</option>
                            <option value="MEMORY_PHOTO" ${categoryFilter == 'MEMORY_PHOTO' ? 'selected' : ''}>Ảnh kỷ niệm</option>
                            <option value="WALKWAY" ${categoryFilter == 'WALKWAY' ? 'selected' : ''}>Lối đi</option>
                            <option value="PRIVATE_ROOM" ${categoryFilter == 'PRIVATE_ROOM' ? 'selected' : ''}>Phòng riêng</option>
                            <option value="COLOR_TONE" ${categoryFilter == 'COLOR_TONE' ? 'selected' : ''}>Theo tông màu</option>
                        </select>
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary btn-sm">Lọc</button>
                        <a href="${ctx}/admin/decor" class="btn btn-ghost btn-sm">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- 2. Danh mục Dịch vụ Trang trí (Chia Nhóm cha -> Dịch vụ con theo mẫu DuAnNhom2) -->
        <div class="card">
            <div class="card-header flex-between flex-wrap gap-sm">
                <h3 class="mb-0">Danh mục dịch vụ trang trí (theo nhóm cha &rarr; dịch vụ con)</h3>
                <span class="text-muted" style="font-size: 0.82rem;">Tổng ${fn:length(decorServices)} dịch vụ</span>
            </div>
            <div class="card-body" style="display: grid; gap: 14px;">
                <c:if test="${empty decorServices}">
                    <div class="text-muted" style="text-align: center; padding: 20px;">Chưa có dịch vụ trang trí nào khớp bộ lọc.</div>
                </c:if>
                <c:forTokens var="grpSpec" items="GROUP_FLOWER|Hoa tươi trang trí|FLOWER,GROUP_LIGHT|Nến & Ánh sáng|CANDLE,GROUP_DECOR|Bóng bay & Banner|BALLOON,GROUP_MEMORY|Ảnh kỷ niệm & Khung ảnh|MEMORY_PHOTO,GROUP_SPACE|Không gian & Phong cách|WALKWAY" delims=",">
                    <c:set var="gp" value="${fn:split(grpSpec, '|')}"/>
                    <c:set var="gCode" value="${gp[0]}"/>
                    <c:set var="gName" value="${gp[1]}"/>
                    <c:set var="gDefCat" value="${gp[2]}"/>
                    <c:set var="gCount" value="0"/>
                    <c:forEach var="cs" items="${decorServices}">
                        <c:if test="${cs.parentGroupCode == gCode}"><c:set var="gCount" value="${gCount + 1}"/></c:if>
                    </c:forEach>
                    <c:if test="${gCount > 0 or empty categoryFilter}">
                        <details class="card" open style="border: 1px solid var(--color-border); box-shadow: none;">
                            <summary class="flex-between flex-wrap gap-sm" style="padding: 12px 16px; background: #FDF7F9; cursor: pointer; list-style: none;">
                                <div class="flex gap-sm" style="align-items: center;">
                                    <i class="fa-solid fa-folder-open" style="color: var(--color-primary);"></i>
                                    <strong><c:out value="${gName}"/></strong>
                                    <span class="badge badge-neutral">${gCount} dịch vụ</span>
                                </div>
                                <button type="button" class="btn btn-primary btn-sm"
                                        onclick="event.stopPropagation(); openServiceModal('${gDefCat}')">
                                    <i class="fa-solid fa-plus"></i> Thêm vào nhóm
                                </button>
                            </summary>
                            <div class="table-responsive">
                                <table class="data-table" data-pager="page_${gCode}">
                                    <thead>
                                        <tr>
                                            <th>Tên dịch vụ con</th>
                                            <th>Loại chi tiết</th>
                                            <th>Đơn giá</th>
                                            <th style="text-align: right;">Thao tác</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <c:choose>
                                            <c:when test="${gCount == 0}">
                                                <tr><td colspan="4" class="text-muted" style="text-align: center; padding: 14px;">Nhóm này chưa có dịch vụ nào.</td></tr>
                                            </c:when>
                                            <c:otherwise>
                                                <c:forEach var="s" items="${decorServices}">
                                                    <c:if test="${s.parentGroupCode == gCode}">
                                                        <tr>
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
                                                                <form method="post" action="${ctx}/admin/decor" style="display: inline;" data-confirm="Xóa dịch vụ trang trí này?">
                                                                    <input type="hidden" name="action" value="deleteService">
                                                                    <input type="hidden" name="serviceId" value="${s.serviceId}">
                                                                    <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" title="Xóa dịch vụ trang trí">
                                                                        <i class="fa-solid fa-trash"></i>
                                                                    </button>
                                                                </form>
                                                            </td>
                                                        </tr>
                                                    </c:if>
                                                </c:forEach>
                                            </c:otherwise>
                                        </c:choose>
                                    </tbody>
                                </table>
                            </div>
                        </details>
                    </c:if>
                </c:forTokens>
            </div>
        </div>
    </main>
</div>

<!-- Decor Service Modal -->
<div id="serviceModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 520px;">
        <div class="modal-header">
            <h3 id="serviceModalTitle" class="mb-0">Thêm dịch vụ trang trí</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/decor" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveService">
            <input type="hidden" id="mSvcId" name="serviceId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Mã nội bộ <span class="required">*</span> <span class="text-muted" style="font-weight: 400;">(chỉ dùng trong hệ thống, không hiện cho khách)</span></label>
                        <input id="mSvcCode" name="serviceCode" type="text" class="form-control" data-rules="required" placeholder="FLW_ROSE">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Nhóm dịch vụ <span class="required">*</span></label>
                        <select id="mSvcCat" name="category" class="form-select">
                            <optgroup label="■ Hoa tươi trang trí">
                                <option value="FLOWER">Hoa tươi</option>
                            </optgroup>
                            <optgroup label="■ Nến & Ánh sáng">
                                <option value="CANDLE">Nến</option>
                                <option value="STRING_LIGHT">Đèn dây</option>
                                <option value="LED_LIGHT">Đèn LED</option>
                                <option value="LIGHTING">Đèn &amp; Ánh sáng</option>
                            </optgroup>
                            <optgroup label="■ Bóng bay & Banner">
                                <option value="BALLOON">Bóng bay</option>
                                <option value="BANNER">Banner / bảng tên</option>
                            </optgroup>
                            <optgroup label="■ Ảnh kỷ niệm & Khung ảnh">
                                <option value="PHOTO_FRAME">Khung ảnh</option>
                                <option value="MEMORY_PHOTO">Ảnh kỷ niệm</option>
                            </optgroup>
                            <optgroup label="■ Không gian & Phong cách">
                                <option value="WALKWAY">Lối đi</option>
                                <option value="PRIVATE_ROOM">Phòng riêng</option>
                                <option value="COLOR_TONE">Theo tông màu</option>
                            </optgroup>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tên dịch vụ trang trí <span class="required">*</span></label>
                    <input id="mSvcName" name="serviceName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Đơn giá (VNĐ) <span class="required">*</span></label>
                    <input id="mSvcPrice" name="unitPrice" type="number" step="1000" min="0" max="50000000" class="form-control" data-rules="required|nonNegative">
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
<div id="styleModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 540px;">
        <div class="modal-header">
            <h3 id="styleModalTitle" class="mb-0">Thêm phong cách trang trí</h3>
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
                        <input id="mStylePrice" name="surchargePrice" type="number" step="1000" min="0" max="50000000" class="form-control" value="0">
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
function openServiceModal(defaultCat) {
    document.getElementById('serviceModalTitle').textContent = 'Thêm Dịch vụ Trang trí';
    document.getElementById('mSvcId').value = '0';
    document.getElementById('mSvcCode').value = '';
    document.getElementById('mSvcName').value = '';
    document.getElementById('mSvcCat').value = defaultCat || 'FLOWER';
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
