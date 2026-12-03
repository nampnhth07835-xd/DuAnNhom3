<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 20px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-palette"></i> Bước 1 · Chọn Chủ đề Hẹn hò</div>
                <h1 class="section-title mb-0">Danh sách Chủ đề Hẹn hò</h1>
                <p class="section-subtitle">Khám phá 7 phong cách chủ đề lãng mạn, xem hình ảnh mẫu từng chủ đề, chọn màu sắc phù hợp hoặc gửi yêu cầu thiết kế chủ đề riêng.</p>
            </div>
            <div class="flex flex-wrap gap-sm" style="align-items: center;">
                <button type="button" class="btn btn-gold btn-sm" onclick="App.openModal('customThemeModal')">
                    <i class="fa-solid fa-sparkles"></i> Yêu cầu thiết kế chủ đề riêng
                </button>
                <a href="${ctx}/decor" class="btn btn-outline btn-sm">
                    Sang Dịch vụ Trang trí <i class="fa-solid fa-arrow-right"></i>
                </a>
            </div>
        </div>

        <!-- Selected Theme Banner -->
        <c:if test="${draft.hasThemeSelection()}">
            <div class="card mb-3" style="border: 2px solid var(--color-primary); background: var(--color-primary-soft);">
                <div class="card-body flex-between flex-wrap gap-md">
                    <div>
                        <span class="badge badge-success"><i class="fa-solid fa-check"></i> Chủ đề đang chọn</span>
                        <strong style="font-size: 1.08rem; margin-left: 8px;"><c:out value="${draft.themeName}"/></strong>
                        <c:if test="${not empty draft.themeColorTone}">
                            <span class="badge badge-neutral" style="margin-left: 6px;">Tông màu: <c:out value="${draft.themeColorTone}"/></span>
                        </c:if>
                        <c:if test="${draft.customThemeRequested and not empty draft.customThemeIdea}">
                            <div class="text-muted mt-1" style="font-size: 0.86rem;">Ý tưởng riêng: <c:out value="${draft.customThemeIdea}"/></div>
                        </c:if>
                    </div>
                    <div class="flex flex-wrap gap-sm" style="align-items: center;">
                        <strong style="color: var(--color-primary); font-size: 1.08rem;">
                            <c:choose>
                                <c:when test="${draft.customThemeRequested}">Báo giá theo thiết kế</c:when>
                                <c:otherwise><fmt:formatNumber value="${draft.themePrice}" type="number" groupingUsed="true"/> đ</c:otherwise>
                            </c:choose>
                        </strong>
                        <a href="${ctx}/decor" class="btn btn-primary btn-sm">Tiếp tục chọn Trang trí &rarr;</a>
                        <a href="${ctx}/booking/create" class="btn btn-gold btn-sm">Đi tới Đặt bàn</a>
                        <form method="post" action="${ctx}/themes" style="display: inline;">
                            <input type="hidden" name="action" value="clearTheme">
                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                                <i class="fa-solid fa-xmark"></i> Gỡ chủ đề
                            </button>
                        </form>
                    </div>
                </div>
            </div>
        </c:if>

        <!-- 7 Romantic Theme Category Quick-Filter Pills -->
        <div class="flex flex-wrap gap-sm mb-3">
            <a href="${ctx}/themes" class="btn btn-sm ${empty themeCategory ? 'btn-primary' : 'btn-ghost'}">Tất cả chủ đề</a>
            <a href="${ctx}/themes?themeCategory=CLASSIC" class="btn btn-sm ${themeCategory == 'CLASSIC' ? 'btn-primary' : 'btn-ghost'}">Phong cách cổ điển</a>
            <a href="${ctx}/themes?themeCategory=LUXURY_ROMANTIC" class="btn btn-sm ${themeCategory == 'LUXURY_ROMANTIC' ? 'btn-primary' : 'btn-ghost'}">Lãng mạn sang trọng</a>
            <a href="${ctx}/themes?themeCategory=LOVE_ANNIVERSARY" class="btn btn-sm ${themeCategory == 'LOVE_ANNIVERSARY' ? 'btn-primary' : 'btn-ghost'}">Kỷ niệm ngày yêu nhau</a>
            <a href="${ctx}/themes?themeCategory=WEDDING_ANNIVERSARY" class="btn btn-sm ${themeCategory == 'WEDDING_ANNIVERSARY' ? 'btn-primary' : 'btn-ghost'}">Kỷ niệm ngày cưới</a>
            <a href="${ctx}/themes?themeCategory=CONFESSION" class="btn btn-sm ${themeCategory == 'CONFESSION' ? 'btn-primary' : 'btn-ghost'}">Tỏ tình</a>
            <a href="${ctx}/themes?themeCategory=VALENTINE" class="btn btn-sm ${themeCategory == 'VALENTINE' ? 'btn-primary' : 'btn-ghost'}">Valentine</a>
            <a href="${ctx}/themes?themeCategory=LOVER_BIRTHDAY" class="btn btn-sm ${themeCategory == 'LOVER_BIRTHDAY' ? 'btn-primary' : 'btn-ghost'}">Sinh nhật người yêu</a>
        </div>

        <!-- Search & Sort Bar -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/themes" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <c:if test="${not empty themeCategory}">
                        <input type="hidden" name="themeCategory" value="<c:out value='${themeCategory}'/>">
                    </c:if>
                    <div style="flex: 1; min-width: 220px;">
                        <label class="form-label">Tìm kiếm chủ đề hẹn hò</label>
                        <input name="keyword" type="text" class="form-control" value="<c:out value='${keyword}'/>"
                               placeholder="Nhập tên chủ đề: Cổ điển, Valentine, Tỏ tình, Sinh nhật...">
                    </div>
                    <div style="width: 190px;">
                        <label class="form-label">Sắp xếp theo giá</label>
                        <select name="sortBy" class="form-select">
                            <option value="price_asc" ${sortBy == 'price_asc' ? 'selected' : ''}>Giá thấp đến cao</option>
                            <option value="price_desc" ${sortBy == 'price_desc' ? 'selected' : ''}>Giá cao đến thấp</option>
                        </select>
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Tìm kiếm</button>
                        <a href="${ctx}/themes" class="btn btn-ghost btn-sm">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- Themes Grid -->
        <c:choose>
            <c:when test="${empty themes}">
                <div class="card mb-3">
                    <div class="card-body" style="text-align: center; padding: 36px;">
                        <p class="text-muted mb-2">Không tìm thấy chủ đề phù hợp với bộ lọc hiện tại.</p>
                        <a href="${ctx}/themes" class="btn btn-primary btn-sm">Xem tất cả chủ đề</a>
                    </div>
                </div>
            </c:when>
            <c:otherwise>
                <div class="grid grid-3 mb-3">
                    <c:forEach var="t" items="${themes}">
                        <div class="card card-hover" style="display: flex; flex-direction: column; border-width: 2px; border-color: ${draft.themeId == t.themeId ? 'var(--color-primary)' : 'var(--color-border)'};">
                            <div style="height: 175px; background: #880E4F; position: relative; overflow: hidden;">
                                <c:if test="${not empty t.coverImageUrl}">
                                    <img src="${ctx}${t.coverImageUrl}" alt="<c:out value='${t.themeName}'/>"
                                         style="width: 100%; height: 100%; object-fit: cover;" onerror="this.style.display='none';">
                                </c:if>
                                <span class="badge badge-gold" style="position: absolute; top: 10px; left: 10px;">
                                    <c:out value="${t.categoryLabel}"/>
                                </span>
                                <span class="badge badge-neutral" style="position: absolute; top: 10px; right: 10px;">
                                    <i class="fa-regular fa-images"></i> ${t.gallery.size()} ảnh mẫu
                                </span>
                                <c:if test="${draft.themeId == t.themeId}">
                                    <span class="badge badge-success" style="position: absolute; bottom: 10px; left: 10px;">
                                        <i class="fa-solid fa-check"></i> Đang chọn
                                    </span>
                                </c:if>
                            </div>

                            <div class="card-body" style="display: flex; flex-direction: column; flex: 1;">
                                <div class="flex-between mb-1">
                                    <h3 class="mb-0" style="font-size: 1.12rem;"><c:out value="${t.themeName}"/></h3>
                                </div>
                                <p class="text-muted" style="font-size: 0.85rem; margin: 8px 0 12px; flex: 1;">
                                    <c:out value="${t.description}"/>
                                </p>

                                <!-- Select Theme Color Tone & Submit Form -->
                                <form method="post" action="${ctx}/themes" style="margin-top: auto;">
                                    <input type="hidden" name="action" value="selectTheme">
                                    <input type="hidden" name="themeId" value="${t.themeId}">

                                    <div class="form-group mb-2">
                                        <label class="form-label" style="font-size: 0.78rem; margin-bottom: 4px;">
                                            Màu sắc trang trí theo chủ đề:
                                        </label>
                                        <select name="themeColorTone" class="form-select" style="padding: 6px 10px; font-size: 0.84rem;">
                                            <c:if test="${not empty t.defaultColorTone}">
                                                <option value="<c:out value='${t.defaultColorTone}'/>" selected>
                                                    <c:out value="${t.defaultColorTone}"/> (Mặc định)
                                                </option>
                                            </c:if>
                                            <c:forEach var="g" items="${t.gallery}">
                                                <c:if test="${not empty g.colorTone and g.colorTone != t.defaultColorTone}">
                                                    <option value="<c:out value='${g.colorTone}'/>"><c:out value="${g.colorTone}"/></option>
                                                </c:if>
                                            </c:forEach>
                                            <option value="Đỏ hoa hồng &amp; Vàng ấm">Đỏ hoa hồng &amp; Vàng ấm</option>
                                            <option value="Hồng Pastel &amp; Trắng kem">Hồng Pastel &amp; Trắng kem</option>
                                            <option value="Trắng ngọc trai &amp; Vàng Champagne">Trắng ngọc trai &amp; Vàng Champagne</option>
                                        </select>
                                    </div>

                                    <div class="flex-between mb-2">
                                        <span class="text-muted" style="font-size: 0.82rem;">Chi phí chủ đề:</span>
                                        <strong style="color: var(--color-primary); font-size: 1.08rem;">
                                            <fmt:formatNumber value="${t.basePrice}" type="number" groupingUsed="true"/> đ
                                        </strong>
                                    </div>

                                    <div class="flex gap-sm mb-2">
                                        <button type="button" class="btn btn-outline btn-sm" style="flex: 1;"
                                                onclick="openThemeGalleryModal('${t.themeId}')">
                                            <i class="fa-regular fa-images"></i> Xem ảnh mẫu
                                        </button>
                                        <button type="submit" class="btn btn-primary btn-sm" style="flex: 1;">
                                            <i class="fa-solid fa-check"></i> Chọn chủ đề
                                        </button>
                                    </div>
                                    <button type="submit" name="nextStep" value="decor" class="btn btn-ghost btn-sm w-full">
                                        Chọn &amp; Sang Dịch vụ Trang trí &rarr;
                                    </button>
                                </form>
                            </div>
                        </div>

                        <!-- Hidden Gallery Data for Modal Viewer -->
                        <div id="galleryData_${t.themeId}" style="display: none;"
                             data-theme-name="<c:out value='${t.themeName}'/>"
                             data-theme-cat="<c:out value='${t.categoryLabel}'/>"
                             data-theme-price="<fmt:formatNumber value='${t.basePrice}' type='number' groupingUsed='true'/> đ"
                             data-theme-desc="<c:out value='${t.description}'/>">
                            <c:forEach var="g" items="${t.gallery}">
                                <span class="g-item"
                                      data-url="${ctx}${g.imageUrl}"
                                      data-tone="<c:out value='${not empty g.colorTone ? g.colorTone : t.defaultColorTone}'/>"
                                      data-caption="<c:out value='${not empty g.caption ? g.caption : t.themeName}'/>"></span>
                            </c:forEach>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>

        <!-- Custom Theme Design Callout Card -->
        <div class="card" style="border: 1px dashed var(--color-primary); background: #FFF5F7;">
            <div class="card-body flex-between flex-wrap gap-md">
                <div>
                    <h3 class="mb-1" style="font-size: 1.15rem;">Bạn muốn một không gian độc bản theo câu chuyện riêng?</h3>
                    <p class="text-muted mb-0" style="font-size: 0.9rem;">
                        Gửi <strong>Yêu cầu thiết kế chủ đề riêng</strong> kèm tông màu mong muốn và ảnh ý tưởng để đội ngũ decor phác thảo riêng cho đôi bạn.
                    </p>
                </div>
                <button type="button" class="btn btn-primary" onclick="App.openModal('customThemeModal')">
                    <i class="fa-solid fa-pen-ruler"></i> Gửi yêu cầu thiết kế chủ đề riêng
                </button>
            </div>
        </div>
    </div>
</main>

<!-- Modal: Xem hình ảnh mẫu của từng chủ đề -->
<div id="themeGalleryModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 780px;">
        <div class="modal-header">
            <div>
                <h3 id="gmThemeTitle" class="mb-0">Hình ảnh mẫu chủ đề</h3>
                <div id="gmThemeMeta" class="text-muted" style="font-size: 0.84rem;"></div>
            </div>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body">
            <p id="gmThemeDesc" class="text-muted mb-2" style="font-size: 0.9rem;"></p>
            <div id="gmGalleryGrid" class="grid grid-2" style="gap: 14px;"></div>
        </div>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
            <form method="post" action="${ctx}/themes" style="display: inline;">
                <input type="hidden" name="action" value="selectTheme">
                <input type="hidden" id="gmSelectThemeId" name="themeId" value="">
                <button type="submit" name="nextStep" value="decor" class="btn btn-primary">
                    Chọn chủ đề này &amp; Sang Trang trí &rarr;
                </button>
            </form>
        </div>
    </div>
</div>

<!-- Modal: Yêu cầu thiết kế chủ đề riêng -->
<div id="customThemeModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 560px;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-pen-ruler"></i> Yêu cầu thiết kế chủ đề riêng</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/themes" enctype="multipart/form-data">
            <input type="hidden" name="action" value="requestCustomTheme">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên / Chủ đề mong muốn <span class="required">*</span></label>
                    <input name="customThemeTitle" type="text" class="form-control" required
                           value="<c:out value='${draft.customThemeTitle}'/>"
                           placeholder="VD: Đêm Paris thu nhỏ, Kỷ niệm 5 năm gặp nhau tại Đà Lạt...">
                </div>
                <div class="form-group">
                    <label class="form-label">Tông màu chủ đạo mong muốn</label>
                    <input name="preferredColorTone" type="text" list="themeColorList" class="form-control"
                           value="<c:out value='${draft.themeColorTone}'/>"
                           placeholder="VD: Tím Lavender &amp; Trắng, Đỏ rượu &amp; Vàng Gold...">
                    <datalist id="themeColorList">
                        <c:forEach var="tone" items="${colorTones}">
                            <option value="<c:out value='${tone}'/>"></option>
                        </c:forEach>
                    </datalist>
                </div>
                <div class="form-group">
                    <label class="form-label">Mô tả ý tưởng thiết kế chi tiết</label>
                    <textarea name="customThemeIdea" rows="3" class="form-textarea"
                              placeholder="Mô tả phong cách, câu chuyện kỷ niệm, loại hoa hoặc ánh sáng bạn muốn..."><c:out value="${draft.customThemeIdea}"/></textarea>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Tải ảnh ý tưởng / bản phác thảo tham khảo (tùy chọn)</label>
                    <input name="customThemePhoto" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-outline">Lưu chủ đề riêng</button>
                <button type="submit" name="nextStep" value="decor" class="btn btn-primary">Lưu &amp; Sang Trang trí &rarr;</button>
            </div>
        </form>
    </div>
</div>

<script>
function openThemeGalleryModal(themeId) {
    const holder = document.getElementById('galleryData_' + themeId);
    if (!holder) return;
    document.getElementById('gmThemeTitle').textContent = holder.dataset.themeName || 'Hình ảnh mẫu';
    document.getElementById('gmThemeMeta').textContent = (holder.dataset.themeCat || '') + ' · ' + (holder.dataset.themePrice || '');
    document.getElementById('gmThemeDesc').textContent = holder.dataset.themeDesc || '';
    document.getElementById('gmSelectThemeId').value = themeId;

    const grid = document.getElementById('gmGalleryGrid');
    grid.innerHTML = '';
    const items = holder.querySelectorAll('.g-item');
    if (items.length === 0) {
        grid.innerHTML = '<div style="grid-column: 1 / -1; text-align: center; padding: 28px; background: var(--color-bg); border-radius: 10px;" class="text-muted">Chủ đề này chưa có ảnh mẫu tải lên. Đội ngũ trang trí sẽ gửi bản mẫu trực tiếp khi duyệt đơn.</div>';
    } else {
        items.forEach(item => {
            const card = document.createElement('div');
            card.style.border = '1px solid var(--color-border)';
            card.style.borderRadius = '10px';
            card.style.overflow = 'hidden';
            card.style.background = '#fff';

            const img = document.createElement('img');
            img.src = item.dataset.url;
            img.alt = item.dataset.caption || 'Ảnh mẫu chủ đề';
            img.style.width = '100%';
            img.style.height = '190px';
            img.style.objectFit = 'cover';

            const cap = document.createElement('div');
            cap.style.padding = '10px 12px';
            cap.innerHTML = '<div style="font-weight: 600; font-size: 0.88rem;"></div><div class="text-muted" style="font-size: 0.78rem;"></div>';
            cap.children[0].textContent = item.dataset.caption || 'Ảnh mẫu thiết kế';
            cap.children[1].textContent = item.dataset.tone ? ('Tông màu: ' + item.dataset.tone) : '';

            card.appendChild(img);
            card.appendChild(cap);
            grid.appendChild(card);
        });
    }
    App.openModal('themeGalleryModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
