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
            <div class="flex gap-sm">
                <button type="button" id="btnTabThemes" class="btn btn-primary btn-sm" style="border-radius: 999px;" onclick="switchThemeAdminTab('themes')">
                    <i class="fa-solid fa-heart"></i> Chủ đề Hẹn hò (${themes.size()})
                </button>
                <button type="button" id="btnTabServices" class="btn btn-outline btn-sm" style="border-radius: 999px;" onclick="switchThemeAdminTab('services')">
                    <i class="fa-solid fa-wand-magic-sparkles"></i> Dịch vụ Trang trí (${decorServices.size()})
                </button>
            </div>
            <div class="flex gap-sm flex-wrap">
                <button type="button" class="btn btn-primary btn-sm" onclick="openThemeModal()">
                    <i class="fa-solid fa-plus"></i> Thêm Chủ đề
                </button>
                <button type="button" class="btn btn-gold btn-sm" onclick="openServiceModal()">
                    <i class="fa-solid fa-plus"></i> Thêm Dịch vụ Trang trí
                </button>
                <a href="${ctx}/admin/decor/requests" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-wand-sparkles"></i> Duyệt yêu cầu trang trí khách đặt &rarr;
                </a>
            </div>
        </div>

        <!-- 1. Romantic Themes & Gallery -->
        <div id="tabPanelThemes" class="card mb-3">
            <div class="card-header"><h3 class="mb-0">Danh mục Chủ đề Hẹn hò &amp; Thư viện ảnh mẫu (${themes.size()})</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã / Tên chủ đề</th>
                            <th>Giá cơ bản</th>
                            <th>Hình ảnh mẫu (theme_gallery)</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="t" items="${themes}">
                            <tr>
                                <td>
                                    <span class="badge badge-gold"><c:out value="${t.themeCode}"/></span>
                                    <strong style="margin-left: 6px;"><c:out value="${t.themeName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${t.description}"/></div>
                                </td>
                                <td style="white-space: nowrap;"><strong><fmt:formatNumber value="${t.basePrice}" type="number" groupingUsed="true"/> đ</strong></td>
                                <td>
                                    <div class="flex flex-wrap gap-sm" style="align-items: center;">
                                        <c:forEach var="g" items="${t.gallery}">
                                            <form method="post" action="${ctx}/admin/themes" style="display: inline;" onsubmit="return confirm('Xóa ảnh mẫu này?');">
                                                <input type="hidden" name="action" value="deleteGallery">
                                                <input type="hidden" name="galleryId" value="${g.galleryId}">
                                                <button type="submit" class="badge badge-neutral" style="border: none; cursor: pointer;">
                                                    <i class="fa-regular fa-image"></i> <c:out value="${not empty g.colorTone ? g.colorTone : 'Ảnh mẫu'}"/> &times;
                                                </button>
                                            </form>
                                        </c:forEach>
                                        <button type="button" class="btn btn-ghost btn-sm"
                                                data-theme-id="${t.themeId}" data-theme-name="<c:out value='${t.themeName}'/>"
                                                onclick="openGalleryModal(this)">+ Ảnh mẫu</button>
                                    </div>
                                </td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${t.themeId}"
                                            data-code="<c:out value='${t.themeCode}'/>"
                                            data-name="<c:out value='${t.themeName}'/>"
                                            data-desc="<c:out value='${t.description}'/>"
                                            data-price="${t.basePrice}"
                                            onclick="editThemeFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                    <form method="post" action="${ctx}/admin/themes" style="display: inline;" onsubmit="return confirm('Xóa chủ đề này?');">
                                        <input type="hidden" name="action" value="deleteTheme">
                                        <input type="hidden" name="themeId" value="${t.themeId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                    </form>
                                </td>
                            </tr>
                        </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>

        <!-- 2. Decor Services -->
        <div id="tabPanelDecorServices" class="card" style="display: none;">
            <div class="card-header"><h3 class="mb-0">Danh mục Dịch vụ Trang trí chọn kèm (${decorServices.size()})</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã dịch vụ</th>
                            <th>Tên dịch vụ</th>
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
                                <td><span class="badge badge-info"><c:out value="${s.category}"/></span></td>
                                <td><fmt:formatNumber value="${s.unitPrice}" type="number" groupingUsed="true"/> đ</td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${s.serviceId}"
                                            data-code="<c:out value='${s.serviceCode}'/>"
                                            data-name="<c:out value='${s.serviceName}'/>"
                                            data-cat="<c:out value='${s.category}'/>"
                                            data-price="${s.unitPrice}"
                                            onclick="editServiceFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                    <form method="post" action="${ctx}/admin/themes" style="display: inline;" onsubmit="return confirm('Xóa dịch vụ này?');">
                                        <input type="hidden" name="action" value="deleteService">
                                        <input type="hidden" name="serviceId" value="${s.serviceId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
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

<!-- Theme Modal -->
<div id="themeModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="themeModalTitle" class="mb-0">Thêm Chủ đề Hẹn hò</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/themes" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveTheme">
            <input type="hidden" id="mThemeId" name="themeId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Mã chủ đề <span class="required">*</span></label>
                        <input id="mThemeCode" name="themeCode" type="text" class="form-control" data-rules="required" placeholder="VALENTINE_VIP">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giá cơ bản (VNĐ) <span class="required">*</span></label>
                        <input id="mThemePrice" name="basePrice" type="number" step="50000" min="0" class="form-control" data-rules="required|nonNegative">
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tên chủ đề <span class="required">*</span></label>
                    <input id="mThemeName" name="themeName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Mô tả phong cách</label>
                    <textarea id="mThemeDesc" name="description" rows="3" class="form-textarea"></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu chủ đề</button>
            </div>
        </form>
    </div>
</div>

<!-- Gallery Modal -->
<div id="galleryModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 460px;">
        <div class="modal-header">
            <h3 id="galleryModalTitle" class="mb-0">Thêm ảnh mẫu</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/themes" enctype="multipart/form-data">
            <input type="hidden" name="action" value="addGallery">
            <input type="hidden" id="mGalleryThemeId" name="themeId" value="">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tông màu</label>
                    <input name="colorTone" type="text" class="form-control" placeholder="VD: Đỏ hoa hồng, Trắng pastel">
                </div>
                <div class="form-group">
                    <label class="form-label">Tải tệp ảnh lên</label>
                    <input name="imageFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Hoặc nhập URL ảnh (/media/...)</label>
                    <input name="imageUrl" type="text" class="form-control">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Thêm ảnh</button>
            </div>
        </form>
    </div>
</div>

<!-- Decor Service Modal -->
<div id="serviceModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 500px;">
        <div class="modal-header">
            <h3 id="serviceModalTitle" class="mb-0">Thêm Dịch vụ Trang trí</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/themes" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveService">
            <input type="hidden" id="mSvcId" name="serviceId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Mã dịch vụ <span class="required">*</span></label>
                        <input id="mSvcCode" name="serviceCode" type="text" class="form-control" data-rules="required" placeholder="FLW_ROSE">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Nhóm <span class="required">*</span></label>
                        <select id="mSvcCat" name="category" class="form-select">
                            <option value="FLOWER">FLOWER</option>
                            <option value="CANDLE">CANDLE</option>
                            <option value="BALLOON">BALLOON</option>
                            <option value="LIGHTING">LIGHTING</option>
                            <option value="PHOTO_FRAME">PHOTO_FRAME</option>
                            <option value="BANNER">BANNER</option>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tên dịch vụ <span class="required">*</span></label>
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

<script>
function openThemeModal() {
    document.getElementById('themeModalTitle').textContent = 'Thêm Chủ đề Hẹn hò';
    document.getElementById('mThemeId').value = '0';
    document.getElementById('mThemeCode').value = '';
    document.getElementById('mThemeName').value = '';
    document.getElementById('mThemeDesc').value = '';
    document.getElementById('mThemePrice').value = '500000';
    App.openModal('themeModal');
}
function editThemeFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('themeModalTitle').textContent = 'Cập nhật Chủ đề #' + d.id;
    document.getElementById('mThemeId').value = d.id;
    document.getElementById('mThemeCode').value = d.code || '';
    document.getElementById('mThemeName').value = d.name || '';
    document.getElementById('mThemeDesc').value = d.desc || '';
    document.getElementById('mThemePrice').value = d.price || '0';
    App.openModal('themeModal');
}
function openGalleryModal(btn) {
    document.getElementById('galleryModalTitle').textContent = 'Ảnh mẫu cho: ' + btn.dataset.themeName;
    document.getElementById('mGalleryThemeId').value = btn.dataset.themeId;
    App.openModal('galleryModal');
}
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
function switchThemeAdminTab(tab) {
    const isThemes = tab !== 'services';
    const pThemes = document.getElementById('tabPanelThemes');
    const pServices = document.getElementById('tabPanelDecorServices');
    const bThemes = document.getElementById('btnTabThemes');
    const bServices = document.getElementById('btnTabServices');
    if (pThemes) pThemes.style.display = isThemes ? '' : 'none';
    if (pServices) pServices.style.display = isThemes ? 'none' : '';
    if (bThemes) { bThemes.className = 'btn btn-sm ' + (isThemes ? 'btn-primary' : 'btn-outline'); }
    if (bServices) { bServices.className = 'btn btn-sm ' + (isThemes ? 'btn-outline' : 'btn-primary'); }
    try { sessionStorage.setItem('adminThemesActiveTab', tab); } catch (e) {}
}
(function () {
    try {
        const saved = sessionStorage.getItem('adminThemesActiveTab');
        if (saved === 'services') switchThemeAdminTab('services');
    } catch (e) {}
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
