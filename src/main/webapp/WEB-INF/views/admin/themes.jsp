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
                <button type="button" class="btn btn-primary btn-sm" onclick="openThemeModal()">
                    <i class="fa-solid fa-plus"></i> Thêm chủ đề hẹn hò
                </button>
                <button type="button" class="btn btn-gold btn-sm" onclick="openNewGalleryModal()">
                    <i class="fa-regular fa-image"></i> Thêm hình ảnh mẫu
                </button>
            </div>
            <div class="flex gap-sm">
                <a href="${ctx}/admin/decor" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-wand-magic-sparkles"></i> Quản lý dịch vụ &amp; phong cách trang trí &rarr;
                </a>
            </div>
        </div>

        <!-- Filter Bar -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/themes" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <div style="flex: 1; min-width: 200px;">
                        <label class="form-label">Tìm chủ đề</label>
                        <input name="keyword" type="text" class="form-control" value="<c:out value='${keyword}'/>" placeholder="Mã hoặc tên chủ đề...">
                    </div>
                    <div style="width: 230px;">
                        <label class="form-label">Nhóm chủ đề hẹn hò</label>
                        <select name="themeCategory" class="form-select">
                            <option value="">Tất cả nhóm chủ đề</option>
                            <option value="CLASSIC" ${themeCategory == 'CLASSIC' ? 'selected' : ''}>Phong cách cổ điển</option>
                            <option value="LUXURY_ROMANTIC" ${themeCategory == 'LUXURY_ROMANTIC' ? 'selected' : ''}>Lãng mạn sang trọng</option>
                            <option value="LOVE_ANNIVERSARY" ${themeCategory == 'LOVE_ANNIVERSARY' ? 'selected' : ''}>Kỷ niệm ngày yêu nhau</option>
                            <option value="WEDDING_ANNIVERSARY" ${themeCategory == 'WEDDING_ANNIVERSARY' ? 'selected' : ''}>Kỷ niệm ngày cưới</option>
                            <option value="CONFESSION" ${themeCategory == 'CONFESSION' ? 'selected' : ''}>Tỏ tình</option>
                            <option value="VALENTINE" ${themeCategory == 'VALENTINE' ? 'selected' : ''}>Valentine</option>
                            <option value="LOVER_BIRTHDAY" ${themeCategory == 'LOVER_BIRTHDAY' ? 'selected' : ''}>Sinh nhật người yêu</option>
                        </select>
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary btn-sm">Lọc</button>
                        <a href="${ctx}/admin/themes" class="btn btn-ghost btn-sm">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- 1. Romantic Themes Table -->
        <div class="card mb-3">
            <div class="card-header">
                <h3 class="mb-0">Danh mục chủ đề hẹn hò</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Mã / tên chủ đề</th>
                            <th>Nhóm chủ đề</th>
                            <th>Tông màu chuẩn</th>
                            <th>Giá cơ bản</th>
                            <th>Ảnh mẫu</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="t" items="${themes}">
                            <tr>
                                <td>
                                    <strong><c:out value="${t.themeName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${t.description}"/></div>
                                </td>
                                <td><span class="badge badge-info"><c:out value="${t.categoryLabel}"/></span></td>
                                <td><c:out value="${not empty t.defaultColorTone ? t.defaultColorTone : '—'}"/></td>
                                <td style="white-space: nowrap;"><strong><fmt:formatNumber value="${t.basePrice}" type="number" groupingUsed="true"/> đ</strong></td>
                                <td style="white-space: nowrap;">
                                    <span class="badge badge-neutral">${t.gallery.size()} ảnh</span>
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-theme-id="${t.themeId}" data-theme-name="<c:out value='${t.themeName}'/>"
                                            onclick="openGalleryModalForTheme(this)">+ Thêm</button>
                                </td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${t.themeId}"
                                            data-code="<c:out value='${t.themeCode}'/>"
                                            data-name="<c:out value='${t.themeName}'/>"
                                            data-cat="<c:out value='${t.themeCategory}'/>"
                                            data-tone="<c:out value='${t.defaultColorTone}'/>"
                                            data-desc="<c:out value='${t.description}'/>"
                                            data-price="${t.basePrice}"
                                            onclick="editThemeFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                    <form method="post" action="${ctx}/admin/themes" style="display: inline;" data-confirm="Xóa chủ đề này?">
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

        <!-- 2. Quản lý Hình ảnh mẫu (theme_gallery) -->
        <div class="card">
            <div class="card-header flex-between flex-wrap gap-sm">
                <h3 class="mb-0">Quản lý hình ảnh mẫu theo chủ đề</h3>
                <form method="get" action="${ctx}/admin/themes" class="flex gap-sm" style="align-items: center;">
                    <select name="galleryThemeId" class="form-select" style="width: 240px; padding: 6px 10px; font-size: 0.84rem;" onchange="this.form.submit()">
                        <option value="">Tất cả chủ đề</option>
                        <c:forEach var="t" items="${allThemes}">
                            <option value="${t.themeId}" ${galleryThemeId == t.themeId ? 'selected' : ''}>
                                <c:out value="${t.themeName}"/>
                            </option>
                        </c:forEach>
                    </select>
                </form>
            </div>
            <div class="card-body">
                <c:choose>
                    <c:when test="${empty galleryImages}">
                        <div class="text-muted" style="text-align: center; padding: 24px;">
                            Chưa có hình ảnh mẫu nào. Nhấn <strong>Thêm hình ảnh mẫu</strong> để tải ảnh lên.
                        </div>
                    </c:when>
                    <c:otherwise>
                        <div class="grid grid-3" style="gap: 14px;">
                            <c:forEach var="g" items="${galleryImages}">
                                <div class="card" style="overflow: hidden; border: 1px solid var(--color-border);">
                                    <div style="height: 150px; background: var(--color-bg); position: relative;">
                                        <c:set var="gImg" value="${fn:startsWith(g.imageUrl, 'http') or fn:startsWith(g.imageUrl, '//') ? g.imageUrl : (fn:startsWith(g.imageUrl, '/') ? ctx.concat(g.imageUrl) : ctx.concat('/').concat(g.imageUrl))}"/>
                                        <img src="<c:out value='${gImg}'/>" alt="<c:out value='${g.caption}'/>"
                                             style="width: 100%; height: 100%; object-fit: cover;"
                                             onerror="this.parentElement.innerHTML='<div class=\'img-placeholder\'><i class=\'fa-regular fa-image\'></i><span>Chưa tải được ảnh</span></div>';">
                                        <c:if test="${g.primaryImage}">
                                            <span class="badge badge-success" style="position: absolute; top: 8px; left: 8px;">Ảnh đại diện</span>
                                        </c:if>
                                    </div>
                                    <div class="card-body" style="padding: 12px;">
                                        <div style="font-weight: 700; font-size: 0.9rem;"><c:out value="${g.themeName}"/></div>
                                        <div class="text-muted" style="font-size: 0.8rem; margin: 4px 0;">
                                            Tông màu: <c:out value="${not empty g.colorTone ? g.colorTone : '—'}"/>
                                        </div>
                                        <div class="text-muted" style="font-size: 0.78rem; margin-bottom: 10px;">
                                            <c:out value="${not empty g.caption ? g.caption : 'Chưa có mô tả ảnh'}"/>
                                        </div>
                                        <div class="flex gap-sm">
                                            <button type="button" class="btn btn-outline btn-sm" style="flex: 1;"
                                                    data-gid="${g.galleryId}"
                                                    data-tid="${g.themeId}"
                                                    data-url="<c:out value='${g.imageUrl}'/>"
                                                    data-tone="<c:out value='${g.colorTone}'/>"
                                                    data-caption="<c:out value='${g.caption}'/>"
                                                    data-primary="${g.primaryImage ? '1' : '0'}"
                                                    onclick="editGalleryFromBtn(this)">
                                                <i class="fa-solid fa-pen"></i> Sửa
                                            </button>
                                            <form method="post" action="${ctx}/admin/themes" style="display: inline;" data-confirm="Xóa hình ảnh mẫu này?">
                                                <input type="hidden" name="action" value="deleteGallery">
                                                <input type="hidden" name="galleryId" value="${g.galleryId}">
                                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                                                    <i class="fa-solid fa-trash"></i> Xóa
                                                </button>
                                            </form>
                                        </div>
                                    </div>
                                </div>
                            </c:forEach>
                        </div>
                    </c:otherwise>
                </c:choose>
            </div>
        </div>
    </main>
</div>

<!-- Theme Modal -->
<div id="themeModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="themeModalTitle" class="mb-0">Thêm chủ đề hẹn hò</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/themes" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveTheme">
            <input type="hidden" id="mThemeId" name="themeId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Mã chủ đề <span class="required">*</span></label>
                        <input id="mThemeCode" name="themeCode" type="text" class="form-control" data-rules="required" placeholder="THEME_VALENTINE">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giá cơ bản (VNĐ) <span class="required">*</span></label>
                        <input id="mThemePrice" name="basePrice" type="number" step="1000" min="0" max="50000000" class="form-control" data-rules="required|nonNegative">
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Nhóm chủ đề <span class="required">*</span></label>
                        <select id="mThemeCat" name="themeCategory" class="form-select">
                            <option value="CLASSIC">Phong cách cổ điển</option>
                            <option value="LUXURY_ROMANTIC">Lãng mạn sang trọng</option>
                            <option value="LOVE_ANNIVERSARY">Kỷ niệm ngày yêu nhau</option>
                            <option value="WEDDING_ANNIVERSARY">Kỷ niệm ngày cưới</option>
                            <option value="CONFESSION">Tỏ tình</option>
                            <option value="VALENTINE">Valentine</option>
                            <option value="LOVER_BIRTHDAY">Sinh nhật người yêu</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Tông màu chuẩn</label>
                        <input id="mThemeTone" name="defaultColorTone" type="text" class="form-control" placeholder="VD: Đỏ hoa hồng &amp; Vàng Gold">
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

<!-- Gallery Add/Edit Modal -->
<div id="galleryModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 500px;">
        <div class="modal-header">
            <h3 id="galleryModalTitle" class="mb-0">Thêm hình ảnh mẫu</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/themes" enctype="multipart/form-data">
            <input type="hidden" id="mGalleryAction" name="action" value="addGallery">
            <input type="hidden" id="mGalleryId" name="galleryId" value="0">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Chủ đề áp dụng <span class="required">*</span></label>
                    <select id="mGalleryThemeId" name="themeId" class="form-select" required>
                        <c:forEach var="t" items="${allThemes}">
                            <option value="${t.themeId}"><c:out value="${t.themeName}"/></option>
                        </c:forEach>
                    </select>
                </div>
                <div class="form-group">
                    <label class="form-label">Tông màu của ảnh mẫu</label>
                    <input id="mGalleryTone" name="colorTone" type="text" class="form-control" placeholder="VD: Đỏ hoa hồng, Trắng pastel">
                </div>
                <div class="form-group">
                    <label class="form-label">Mô tả ngắn / chú thích ảnh</label>
                    <input id="mGalleryCaption" name="caption" type="text" class="form-control" placeholder="VD: Góc bàn nến cổ điển bên cửa sổ">
                </div>
                <div class="form-group">
                    <label class="form-label">Tải tệp ảnh lên</label>
                    <input name="imageFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                </div>
                <div class="form-group">
                    <label class="form-label">Hoặc nhập URL ảnh (/uploads/...)</label>
                    <input id="mGalleryUrl" name="imageUrl" type="text" class="form-control">
                </div>
                <label style="display: flex; align-items: center; gap: 8px; font-size: 0.88rem; cursor: pointer;">
                    <input id="mGalleryPrimary" type="checkbox" name="isPrimary" value="1">
                    <span>Đặt làm ảnh đại diện chính của chủ đề</span>
                </label>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu hình ảnh mẫu</button>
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
    document.getElementById('mThemeCat').value = 'LUXURY_ROMANTIC';
    document.getElementById('mThemeTone').value = '';
    document.getElementById('mThemeDesc').value = '';
    document.getElementById('mThemePrice').value = '750000';
    App.openModal('themeModal');
}
function editThemeFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('themeModalTitle').textContent = 'Cập nhật Chủ đề #' + d.id;
    document.getElementById('mThemeId').value = d.id;
    document.getElementById('mThemeCode').value = d.code || '';
    document.getElementById('mThemeName').value = d.name || '';
    document.getElementById('mThemeCat').value = d.cat || 'LUXURY_ROMANTIC';
    document.getElementById('mThemeTone').value = d.tone || '';
    document.getElementById('mThemeDesc').value = d.desc || '';
    document.getElementById('mThemePrice').value = d.price || '0';
    App.openModal('themeModal');
}
function openNewGalleryModal() {
    document.getElementById('galleryModalTitle').textContent = 'Thêm Hình ảnh mẫu';
    document.getElementById('mGalleryAction').value = 'addGallery';
    document.getElementById('mGalleryId').value = '0';
    document.getElementById('mGalleryTone').value = '';
    document.getElementById('mGalleryCaption').value = '';
    document.getElementById('mGalleryUrl').value = '';
    document.getElementById('mGalleryPrimary').checked = false;
    App.openModal('galleryModal');
}
function openGalleryModalForTheme(btn) {
    openNewGalleryModal();
    document.getElementById('galleryModalTitle').textContent = 'Thêm ảnh mẫu cho: ' + btn.dataset.themeName;
    document.getElementById('mGalleryThemeId').value = btn.dataset.themeId;
}
function editGalleryFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('galleryModalTitle').textContent = 'Cập nhật Hình ảnh mẫu #' + d.gid;
    document.getElementById('mGalleryAction').value = 'updateGallery';
    document.getElementById('mGalleryId').value = d.gid;
    document.getElementById('mGalleryThemeId').value = d.tid;
    document.getElementById('mGalleryUrl').value = d.url || '';
    document.getElementById('mGalleryTone').value = d.tone || '';
    document.getElementById('mGalleryCaption').value = d.caption || '';
    document.getElementById('mGalleryPrimary').checked = (d.primary === '1');
    App.openModal('galleryModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
