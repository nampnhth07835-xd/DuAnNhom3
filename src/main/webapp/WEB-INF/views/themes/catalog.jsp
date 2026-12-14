<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ include file="/WEB-INF\views\layout\head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 20px; display: block;">
            <div class="flex-between flex-wrap gap-sm">
                <div>
                    <div class="section-eyebrow"><i class="fa-solid fa-palette"></i> Không gian theo chủ đề</div>
                    <h1 class="section-title mb-0">Danh sách chủ đề hẹn hò</h1>
                    <p class="section-subtitle">Chọn chủ đề yêu thích cho buổi hẹn của bạn.</p>
                </div>
                <button type="button" class="btn btn-gold btn-sm" onclick="App.openModal('customThemeModal')">
                    <i class="fa-solid fa-sparkles"></i> Yêu cầu thiết kế chủ đề &amp; trang trí riêng
                </button>
            </div>
            <form method="get" action="${ctx}/themes" class="flex flex-wrap gap-sm"
                  style="align-items: center; border-top: 1px dashed rgba(123,30,59,0.16); padding-top: 14px; margin-top: 14px;">
                <select name="themeCategory" class="form-select" style="width: 210px;" onchange="this.form.submit()">
                    <option value="">Tất cả loại chủ đề</option>
                    <option value="CLASSIC" ${themeCategory == 'CLASSIC' ? 'selected' : ''}>Phong cách cổ điển</option>
                    <option value="LUXURY_ROMANTIC" ${themeCategory == 'LUXURY_ROMANTIC' ? 'selected' : ''}>Lãng mạn sang trọng</option>
                    <option value="LOVE_ANNIVERSARY" ${themeCategory == 'LOVE_ANNIVERSARY' ? 'selected' : ''}>Kỷ niệm ngày yêu nhau</option>
                    <option value="WEDDING_ANNIVERSARY" ${themeCategory == 'WEDDING_ANNIVERSARY' ? 'selected' : ''}>Kỷ niệm ngày cưới</option>
                    <option value="CONFESSION" ${themeCategory == 'CONFESSION' ? 'selected' : ''}>Tỏ tình</option>
                    <option value="VALENTINE" ${themeCategory == 'VALENTINE' ? 'selected' : ''}>Valentine</option>
                    <option value="LOVER_BIRTHDAY" ${themeCategory == 'LOVER_BIRTHDAY' ? 'selected' : ''}>Sinh nhật người yêu</option>
                </select>
                <input name="keyword" type="text" class="form-control" style="flex: 1; min-width: 200px;"
                       value="<c:out value='${keyword}'/>"
                       placeholder="Tìm tên chủ đề (Cổ điển, Valentine, Tỏ tình...)...">
                <select name="sortBy" class="form-select" style="width: 175px;">
                    <option value="price_asc" ${sortBy == 'price_asc' ? 'selected' : ''}>Giá thấp đến cao</option>
                    <option value="price_desc" ${sortBy == 'price_desc' ? 'selected' : ''}>Giá cao đến thấp</option>
                </select>
                <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                <c:if test="${not empty themeCategory or not empty keyword or (not empty sortBy and sortBy != 'price_asc')}">
                    <a href="${ctx}/themes" class="btn btn-ghost btn-sm">Đặt lại</a>
                </c:if>
            </form>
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
                        <c:if test="${draft.customThemeRequested}">
                            <c:if test="${not empty draft.tableStyle}">
                                <div class="text-muted mt-1" style="font-size: 0.84rem;">Phong cách bàn riêng: <c:out value="${draft.tableStyle}"/></div>
                            </c:if>
                            <c:if test="${not empty draft.customTextContent}">
                                <div class="text-muted mt-1" style="font-size: 0.84rem;">Lời chúc / banner: <c:out value="${draft.customTextContent}"/></div>
                            </c:if>
                            <c:if test="${not empty draft.customThemeIdea}">
                                <div class="text-muted mt-1" style="font-size: 0.84rem;">Ý tưởng chủ đề &amp; trang trí riêng: <c:out value="${draft.customThemeIdea}"/></div>
                            </c:if>
                        </c:if>
                    </div>
                    <div class="flex flex-wrap gap-sm" style="align-items: center;">
                        <strong style="color: var(--color-primary); font-size: 1.08rem;">
                            <c:choose>
                                <c:when test="${draft.customThemeRequested}">Báo giá theo thiết kế</c:when>
                                <c:otherwise><fmt:formatNumber value="${draft.themePrice}" type="number" groupingUsed="true"/> đ</c:otherwise>
                            </c:choose>
                        </strong>
                        <a href="${ctx}/decor" class="btn btn-primary btn-sm">Tiếp tục chọn trang trí &rarr;</a>
                        <a href="${ctx}/booking/create" class="btn btn-gold btn-sm">Đi tới đặt bàn</a>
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
                <div id="themesGrid" class="grid grid-3 mb-3">
                    <c:forEach var="t" items="${themes}">
                        <c:set var="tImg" value="${t.coverImageUrl}"/>
                        <c:if test="${not empty tImg and not fn:startsWith(tImg, 'http') and not fn:startsWith(tImg, '//')}">
                            <c:set var="tImg" value="${ctx}${tImg}"/>
                        </c:if>
                        <c:set var="isPickedTheme" value="${draft.themeId == t.themeId}"/>
                        <div class="card card-hover hover-pick-card theme-grid-item" style="overflow: hidden; display: flex; flex-direction: column; border-width: 2px; border-color: ${isPickedTheme ? 'var(--color-primary)' : 'var(--color-border)'};">
                            <div style="height: 185px; background: #FAF5F6; position: relative; overflow: hidden; cursor: pointer;"
                                 onclick="openThemeGalleryModal('${t.themeId}')" title="Bấm để xem ảnh mẫu chủ đề">
                                <c:choose>
                                    <c:when test="${not empty tImg}">
                                        <img src="${tImg}" alt="<c:out value='${t.themeName}'/>"
                                             style="width: 100%; height: 100%; object-fit: cover; display: block;"
                                             onerror="this.parentElement.innerHTML='<div class=\'img-placeholder\'><i class=\'fa-solid fa-palette\'></i><span>Chưa có ảnh chủ đề</span></div>';">
                                    </c:when>
                                    <c:otherwise>
                                        <div class="img-placeholder"><i class="fa-solid fa-palette"></i><span>Chưa có ảnh chủ đề</span></div>
                                    </c:otherwise>
                                </c:choose>
                                <span class="badge badge-gold" style="position: absolute; top: 10px; left: 10px;">
                                    <c:out value="${t.categoryLabel}"/>
                                </span>
                                <button type="button" class="badge badge-neutral"
                                        style="position: absolute; top: 10px; right: 10px; border: 1px solid rgba(255,255,255,0.65); background: rgba(255,255,255,0.92); color: #2B1B21; cursor: pointer;"
                                        onclick="event.stopPropagation(); openThemeGalleryModal('${t.themeId}')"
                                        title="Xem bộ ảnh mẫu">
                                    <i class="fa-regular fa-images"></i> ${t.gallery.size()} ảnh mẫu
                                </button>
                                <c:if test="${isPickedTheme}">
                                    <span class="badge badge-success" style="position: absolute; bottom: 10px; left: 10px;">
                                        <i class="fa-solid fa-check"></i> Đang chọn
                                    </span>
                                </c:if>
                            </div>

                            <div class="card-body" style="display: flex; flex-direction: column; flex: 1;">
                                <div class="flex-between mb-1">
                                    <h3 class="mb-0" style="font-size: 1.1rem;"><c:out value="${t.themeName}"/></h3>
                                </div>
                                <p class="text-muted" style="font-size: 0.84rem; margin: 6px 0 12px; flex: 1; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;">
                                    <c:out value="${t.description}"/>
                                </p>

                                <!-- Select Theme Color Tone & Submit Form -->
                                <form method="post" action="${ctx}/themes" style="margin-top: auto;">
                                    <input type="hidden" name="action" value="selectTheme">
                                    <input type="hidden" name="themeId" value="${t.themeId}">

                                    <div class="form-group mb-2">
                                        <label class="form-label" style="font-size: 0.78rem; margin-bottom: 4px;">
                                            Tông màu trang trí:
                                        </label>
                                        <c:set var="selectedTone" value="${isPickedTheme and not empty draft.themeColorTone ? draft.themeColorTone : t.defaultColorTone}"/>
                                        <c:set var="seenTones" value="|"/>
                                        <select name="themeColorTone" class="form-select" style="padding: 6px 10px; font-size: 0.83rem;">
                                            <c:if test="${not empty selectedTone}">
                                                <c:set var="seenTones" value="${seenTones}${fn:toLowerCase(selectedTone)}|"/>
                                                <option value="<c:out value='${selectedTone}'/>" selected>
                                                    <c:out value="${selectedTone}"/><c:if test="${selectedTone == t.defaultColorTone}"> (Mặc định)</c:if>
                                                </option>
                                            </c:if>
                                            <c:if test="${not empty t.defaultColorTone and not fn:contains(seenTones, '|'.concat(fn:toLowerCase(t.defaultColorTone)).concat('|'))}">
                                                <c:set var="seenTones" value="${seenTones}${fn:toLowerCase(t.defaultColorTone)}|"/>
                                                <option value="<c:out value='${t.defaultColorTone}'/>"><c:out value="${t.defaultColorTone}"/> (Mặc định)</option>
                                            </c:if>
                                            <c:forEach var="g" items="${t.gallery}">
                                                <c:if test="${not empty g.colorTone and not fn:contains(seenTones, '|'.concat(fn:toLowerCase(g.colorTone)).concat('|'))}">
                                                    <c:set var="seenTones" value="${seenTones}${fn:toLowerCase(g.colorTone)}|"/>
                                                    <option value="<c:out value='${g.colorTone}'/>"><c:out value="${g.colorTone}"/></option>
                                                </c:if>
                                            </c:forEach>
                                            <c:forEach var="preset" items="${fn:split('Đỏ hoa hồng & Vàng ấm|Hồng Pastel & Trắng kem|Trắng ngọc trai & Vàng Champagne', '|')}">
                                                <c:if test="${not fn:contains(seenTones, '|'.concat(fn:toLowerCase(preset)).concat('|'))}">
                                                    <c:set var="seenTones" value="${seenTones}${fn:toLowerCase(preset)}|"/>
                                                    <option value="<c:out value='${preset}'/>"><c:out value="${preset}"/></option>
                                                </c:if>
                                            </c:forEach>
                                        </select>
                                    </div>

                                    <div class="card-footer-cta">
                                        <div>
                                            <span class="text-muted" style="font-size: 0.74rem; display: block;">Chi phí chủ đề</span>
                                            <strong style="color: var(--color-primary); font-size: 1.05rem;">
                                                <fmt:formatNumber value="${t.basePrice}" type="number" groupingUsed="true"/> đ
                                            </strong>
                                        </div>
                                        <c:choose>
                                            <c:when test="${isPickedTheme}">
                                                <div class="flex gap-sm">
                                                    <button type="submit" class="btn btn-outline btn-sm" title="Lưu thay đổi tông màu">Cập nhật màu</button>
                                                    <a href="${ctx}/decor" class="btn btn-primary btn-sm">Sang trang trí &rarr;</a>
                                                </div>
                                            </c:when>
                                            <c:otherwise>
                                                <button type="submit" name="nextStep" value="decor" class="btn btn-primary btn-sm btn-quick-pick">
                                                    <i class="fa-solid fa-plus"></i> Chọn chủ đề
                                                </button>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>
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
                                <c:set var="gImg" value="${g.imageUrl}"/>
                                <c:if test="${not empty gImg and not fn:startsWith(gImg, 'http') and not fn:startsWith(gImg, '//')}">
                                    <c:set var="gImg" value="${ctx}${gImg}"/>
                                </c:if>
                                <span class="g-item"
                                      data-url="<c:out value='${gImg}'/>"
                                      data-tone="<c:out value='${not empty g.colorTone ? g.colorTone : t.defaultColorTone}'/>"
                                      data-caption="<c:out value='${not empty g.caption ? g.caption : t.themeName}'/>"></span>
                            </c:forEach>
                        </div>
                    </c:forEach>
                </div>
                <div id="themesPagination" class="flex-between flex-wrap gap-sm mb-3" style="display: none; align-items: center;"></div>
            </c:otherwise>
        </c:choose>

        <!-- Custom Theme & Decor Design Callout Card -->
        <div class="card" style="border: 1px dashed var(--color-primary); background: #FFF5F7;">
            <div class="card-body flex-between flex-wrap gap-md">
                <div>
                    <h3 class="mb-1" style="font-size: 1.15rem;">Bạn muốn một không gian độc bản theo câu chuyện riêng?</h3>
                    <p class="text-muted mb-0" style="font-size: 0.9rem;">
                        Gửi <strong>Yêu cầu thiết kế chủ đề &amp; trang trí riêng</strong> (chủ đề, tông màu, phong cách bày trí bàn, lời chúc banner và ảnh mẫu) trong một lần duy nhất.
                    </p>
                </div>
                <button type="button" class="btn btn-primary" onclick="App.openModal('customThemeModal')">
                    <i class="fa-solid fa-pen-ruler"></i> Gửi yêu cầu thiết kế chủ đề &amp; trang trí riêng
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
            <div id="gmGalleryGrid"></div>
        </div>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
            <form method="post" action="${ctx}/themes" style="display: inline;">
                <input type="hidden" name="action" value="selectTheme">
                <input type="hidden" id="gmSelectThemeId" name="themeId" value="">
                <button type="submit" name="nextStep" value="decor" class="btn btn-primary">
                    Chọn chủ đề này &amp; sang trang trí &rarr;
                </button>
            </form>
        </div>
    </div>
</div>

<!-- Modal: Yêu cầu thiết kế chủ đề & trang trí riêng (gộp chung) -->
<div id="customThemeModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 640px;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-pen-ruler"></i> Yêu cầu thiết kế chủ đề &amp; trang trí riêng</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="customThemeForm" method="post" action="${ctx}/themes" enctype="multipart/form-data" data-keep-draft>
            <input type="hidden" name="action" value="requestCustomTheme">
            <div class="modal-body" style="max-height: 70vh; overflow-y: auto;">
                <div class="form-group">
                    <label class="form-label">Tên chủ đề / không gian mong muốn <span class="required">*</span></label>
                    <input name="customThemeTitle" type="text" class="form-control" required
                           value="<c:out value='${draft.customThemeTitle}'/>"
                           placeholder="VD: Đêm Paris thu nhỏ, Kỷ niệm 5 năm gặp nhau tại Đà Lạt...">
                </div>
                <div class="form-group">
                    <label class="form-label">Tông màu chủ đạo mong muốn</label>
                    <input id="customPreferredColorTone" name="preferredColorTone" type="text" class="form-control"
                           spellcheck="false" autocomplete="off"
                           value="<c:out value='${not empty draft.colorTone ? draft.colorTone : draft.themeColorTone}'/>"
                           placeholder="VD: Tím Lavender &amp; Trắng, Đỏ rượu &amp; Vàng Gold...">
                    <c:if test="${not empty colorTones}">
                        <div class="flex flex-wrap gap-sm mt-2">
                            <c:forEach var="tone" items="${colorTones}">
                                <button type="button" class="badge badge-neutral" style="border: 1px solid var(--color-border); cursor: pointer;"
                                        onclick="document.getElementById('customPreferredColorTone').value=this.textContent.trim();">
                                    <c:out value="${tone}"/>
                                </button>
                            </c:forEach>
                        </div>
                    </c:if>
                </div>
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Phong cách bày trí bàn riêng</label>
                        <input name="customTableStyle" type="text" class="form-control"
                               value="<c:out value='${draft.tableStyle}'/>"
                               placeholder="VD: Xếp nến dọc cửa sổ, rải cánh hoa hồng trái tim...">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giờ hoàn tất trang trí (tùy chọn)</label>
                        <input name="setupDeadlineTime" type="time" class="form-control" min="${stayStart}" max="${stayEnd}"
                               value="<c:out value='${draft.setupDeadlineTime}'/>">
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Lời chúc in trên bảng tên / banner (tùy chọn)</label>
                    <input name="customTextContent" type="text" class="form-control"
                           value="<c:out value='${draft.customTextContent}'/>"
                           placeholder="VD: Happy Anniversary! / Làm người yêu anh nhé!">
                </div>
                <div class="form-group">
                    <label class="form-label">Mô tả chi tiết ý tưởng chủ đề &amp; phụ kiện trang trí riêng</label>
                    <textarea name="customThemeIdea" rows="3" class="form-textarea"
                              placeholder="Mô tả phong cách, câu chuyện kỷ niệm, loại hoa, nến, bóng bay, đèn LED hoặc khung ảnh kỷ niệm bạn muốn..."><c:out value="${draft.customThemeIdea}"/></textarea>
                </div>
                <label style="display: flex; align-items: center; gap: 8px; padding: 10px 12px; border-radius: 10px; background: var(--color-primary-soft); margin-bottom: 12px; cursor: pointer; font-size: 0.85rem;">
                    <input type="checkbox" name="keepSecret" value="1" ${draft.keepSecret ? 'checked' : ''}>
                    <span><strong>Giữ bí mật tuyệt đối</strong> với người đi cùng</span>
                </label>
                <div class="form-group mb-0">
                    <label class="form-label">Tải ảnh ý tưởng / ảnh mẫu trang trí tham khảo (tùy chọn)</label>
                    <input name="customThemePhoto" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-outline">Lưu yêu cầu</button>
                <button type="submit" name="nextStep" value="decor" class="btn btn-outline">Chọn thêm phụ kiện</button>
                <button type="submit" name="nextStep" value="checkout" class="btn btn-primary">Lưu &amp; đi tới đặt bàn &rarr;</button>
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
    const items = Array.from(holder.querySelectorAll('.g-item'));
    if (items.length === 0) {
        grid.innerHTML = '<div style="text-align: center; padding: 28px; background: var(--color-bg); border-radius: 10px;" class="text-muted">Chủ đề này chưa có ảnh mẫu tải lên. Đội ngũ trang trí sẽ gửi bản mẫu trực tiếp khi duyệt đơn.</div>';
    } else {
        let idx = 0;
        grid.innerHTML = '<div style="position:relative;border:1px solid var(--color-border);border-radius:12px;overflow:hidden;background:#fff;">'
            + '<img id="gmSlideImg" src="" alt="" style="width:100%;height:320px;object-fit:cover;display:block;">'
            + '<button type="button" id="gmPrev" class="btn btn-outline btn-sm" style="position:absolute;left:10px;top:45%;background:rgba(255,255,255,0.92);">&#10094;</button>'
            + '<button type="button" id="gmNext" class="btn btn-outline btn-sm" style="position:absolute;right:10px;top:45%;background:rgba(255,255,255,0.92);">&#10095;</button>'
            + '<div style="padding:10px 14px;display:flex;justify-content:space-between;align-items:center;gap:10px;">'
            + '<div><div id="gmSlideCap" style="font-weight:600;font-size:0.9rem;"></div><div id="gmSlideTone" class="text-muted" style="font-size:0.78rem;"></div></div>'
            + '<span id="gmSlideCount" class="badge badge-neutral"></span>'
            + '</div></div>';
        function renderSlide() {
            const it = items[idx];
            document.getElementById('gmSlideImg').src = it.dataset.url;
            document.getElementById('gmSlideImg').alt = it.dataset.caption || 'Ảnh mẫu';
            document.getElementById('gmSlideCap').textContent = it.dataset.caption || 'Ảnh mẫu thiết kế';
            document.getElementById('gmSlideTone').textContent = it.dataset.tone ? ('Tông màu: ' + it.dataset.tone) : '';
            document.getElementById('gmSlideCount').textContent = (idx + 1) + ' / ' + items.length;
            document.getElementById('gmPrev').style.display = items.length > 1 ? '' : 'none';
            document.getElementById('gmNext').style.display = items.length > 1 ? '' : 'none';
        }
        document.getElementById('gmPrev').onclick = function () { idx = (idx - 1 + items.length) % items.length; renderSlide(); };
        document.getElementById('gmNext').onclick = function () { idx = (idx + 1) % items.length; renderSlide(); };
        renderSlide();
    }
    App.openModal('themeGalleryModal');
}

(function () {
    const items = Array.from(document.querySelectorAll('#themesGrid .theme-grid-item'));
    const pager = document.getElementById('themesPagination');
    const PAGE_SIZE = 10;
    if (!pager || items.length <= PAGE_SIZE) return;
    let cur = 1;
    const totalPages = Math.ceil(items.length / PAGE_SIZE);
    function render(p) {
        cur = Math.max(1, Math.min(totalPages, p));
        const from = (cur - 1) * PAGE_SIZE, to = from + PAGE_SIZE;
        items.forEach((el, idx) => { el.style.display = (idx >= from && idx < to) ? '' : 'none'; });
        pager.style.display = 'flex';
        let html = '<span class="text-muted" style="font-size: 0.84rem;">Hiển thị <strong>'
            + (from + 1) + '–' + Math.min(to, items.length) + '</strong> / <strong>' + items.length + '</strong> chủ đề</span>'
            + '<div class="flex gap-sm" style="flex-wrap: wrap;">'
            + '<button type="button" class="btn btn-outline btn-sm" ' + (cur <= 1 ? 'disabled' : '') + ' data-pg="' + (cur - 1) + '">&lsaquo; Trước</button>';
        for (let i = 1; i <= totalPages; i++) {
            html += '<button type="button" class="btn ' + (i === cur ? 'btn-primary' : 'btn-outline') + ' btn-sm" data-pg="' + i + '">' + i + '</button>';
        }
        html += '<button type="button" class="btn btn-outline btn-sm" ' + (cur >= totalPages ? 'disabled' : '') + ' data-pg="' + (cur + 1) + '">Sau &rsaquo;</button></div>';
        pager.innerHTML = html;
    }
    pager.addEventListener('click', e => {
        const b = e.target.closest('button[data-pg]');
        if (b && !b.disabled) { render(Number(b.dataset.pg)); window.scrollTo({ top: 0, behavior: 'smooth' }); }
    });
    render(1);
})();
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
