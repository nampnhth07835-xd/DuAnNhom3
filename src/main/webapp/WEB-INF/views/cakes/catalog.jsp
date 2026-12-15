<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 22px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-cake-candles"></i> Ngọt ngào &amp; tinh tế</div>
                <h1 class="section-title mb-0">Bánh sự kiện, hoa tươi &amp; quà tặng</h1>
                <p class="section-subtitle">Bánh, hoa tươi và thiệp cho buổi hẹn.</p>
            </div>
            <div class="flex flex-wrap gap-sm" style="align-items: center;">
                <button type="button" id="btnTabCake" class="btn btn-primary btn-sm" onclick="switchCakeGiftTab('cake')">
                    <i class="fa-solid fa-cake-candles"></i> Bánh sự kiện (${cakes.size()})
                </button>
                <button type="button" id="btnTabGift" class="btn btn-outline btn-sm" onclick="switchCakeGiftTab('gift')">
                    <i class="fa-solid fa-gift"></i> Hoa tươi &amp; quà tặng (${gifts.size()})
                </button>
                <c:if test="${draft.hasCakeSelection()}">
                    <span class="badge badge-success">Bánh: <fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ</span>
                </c:if>
                <c:if test="${draft.hasGiftSelection()}">
                    <span class="badge badge-gold">Hoa/quà: <fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ</span>
                </c:if>
            </div>
        </div>

        <!-- Filter Bar -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/cakes-gifts" class="grid grid-4" style="gap: 12px; align-items: end;">
                    <input type="hidden" name="tab" id="cgTabInput" value="<c:out value='${param.tab}'/>">
                    <input type="hidden" name="cakeFlavor" id="cgFlavorInput" value="<c:out value='${cakeFlavor}'/>">
                    <input type="hidden" name="cakeSize" id="cgSizeInput" value="<c:out value='${cakeSize}'/>">
                    <div>
                        <label class="form-label">Loại bánh</label>
                        <select name="cakeCategory" id="cgCategorySelect" class="form-select">
                            <option value="">Tất cả loại bánh</option>
                            <option value="ANNIVERSARY" ${cakeCategory == 'ANNIVERSARY' ? 'selected' : ''}>Kỷ niệm</option>
                            <option value="VALENTINE" ${cakeCategory == 'VALENTINE' ? 'selected' : ''}>Valentine</option>
                            <option value="BIRTHDAY" ${cakeCategory == 'BIRTHDAY' ? 'selected' : ''}>Sinh nhật</option>
                            <option value="CUSTOM" ${cakeCategory == 'CUSTOM' ? 'selected' : ''}>Thiết kế riêng</option>
                        </select>
                    </div>
                    <div>
                        <label class="form-label">Nhóm hoa / quà</label>
                        <select name="giftCategory" class="form-select">
                            <option value="">Tất cả hoa &amp; quà</option>
                            <option value="FLOWER_BOUQUET" ${giftCategory == 'FLOWER_BOUQUET' ? 'selected' : ''}>Bó hoa tươi</option>
                            <option value="ROSE_BOX" ${giftCategory == 'ROSE_BOX' ? 'selected' : ''}>Hộp hoa hồng</option>
                            <option value="GIFT_BOX" ${giftCategory == 'GIFT_BOX' ? 'selected' : ''}>Hộp quà kỷ niệm</option>
                            <option value="CARD" ${giftCategory == 'CARD' ? 'selected' : ''}>Thiệp thiết kế</option>
                        </select>
                    </div>
                    <div>
                        <label class="form-label">Ngân sách tối đa (VNĐ)</label>
                        <input name="maxPrice" type="number" step="50000" class="form-control" value="<c:out value='${maxPrice}'/>">
                    </div>
                    <div class="flex gap-sm">
                        <select name="sortBy" class="form-select">
                            <option value="price_asc" ${sortBy == 'price_asc' ? 'selected' : ''}>Giá tăng dần</option>
                            <option value="price_desc" ${sortBy == 'price_desc' ? 'selected' : ''}>Giá giảm dần</option>
                        </select>
                        <button type="submit" class="btn btn-primary btn-sm">Lọc</button>
                    </div>
                </form>
                <%-- Loc nhanh bang pill (tab Banh): bam de chon / bam lai de bo, loc ngay danh sach banh ben duoi --%>
                <div class="cg-pills" id="cgPills" data-server-category="<c:out value='${cakeCategory}'/>"
                     data-server-flavor="<c:out value='${cakeFlavor}'/>" data-server-size="<c:out value='${cakeSize}'/>">
                    <div class="cg-pill-row">
                        <span class="cg-pill-label">Loại bánh:</span>
                        <button type="button" class="cg-pill" data-dim="category" data-value="BIRTHDAY">Bánh Sinh Nhật</button>
                        <button type="button" class="cg-pill" data-dim="category" data-value="ANNIVERSARY">Bánh Kỷ Niệm</button>
                        <button type="button" class="cg-pill" data-dim="category" data-value="VALENTINE">Bánh Valentine</button>
                        <button type="button" class="cg-pill" data-dim="category" data-value="CUSTOM">Bánh Thiết Kế Riêng</button>
                    </div>
                    <div class="cg-pill-row">
                        <span class="cg-pill-label">Hương vị:</span>
                        <button type="button" class="cg-pill" data-dim="flavor" data-value="Chocolate">Chocolate</button>
                        <button type="button" class="cg-pill" data-dim="flavor" data-value="Red Velvet">Red Velvet</button>
                        <button type="button" class="cg-pill" data-dim="flavor" data-value="Tiramisu">Tiramisu</button>
                        <button type="button" class="cg-pill" data-dim="flavor" data-value="Strawberry">Strawberry</button>
                    </div>
                    <div class="cg-pill-row">
                        <span class="cg-pill-label">Kích thước:</span>
                        <button type="button" class="cg-pill" data-dim="size" data-value="14cm">14cm</button>
                        <button type="button" class="cg-pill" data-dim="size" data-value="16cm">16cm</button>
                        <button type="button" class="cg-pill" data-dim="size" data-value="18cm">18cm</button>
                        <button type="button" class="cg-pill" data-dim="size" data-value="2 tầng">2 tầng</button>
                    </div>
                </div>
            </div>
        </div>

        <!-- SECTION 1: CAKES -->
        <div id="cakesTabPanel" class="mb-3">
            <div class="cg-layout">
            <section class="cg-list-col">
                <h2 class="mb-2" style="font-size: 1.45rem;">1. Danh mục bánh sự kiện (<span id="cgCakeCount">${fn:length(cakes)}</span>)</h2>
                <c:if test="${empty cakes}">
                    <div class="card"><div class="card-body text-center text-muted">Không có mẫu bánh nào phù hợp bộ lọc.</div></div>
                </c:if>
                <div class="card" id="cgCakeEmpty" hidden><div class="card-body text-center text-muted">Không có mẫu bánh nào khớp lựa chọn. Bấm lại pill đang chọn để bỏ lọc.</div></div>
                <div class="cg-cake-grid" id="cgCakeGrid">
                    <c:forEach var="c" items="${cakes}">
                        <c:set var="cImg" value="${c.imageUrl}"/>
                        <c:if test="${not empty cImg and not fn:startsWith(cImg, 'http') and not fn:startsWith(cImg, '//')}">
                            <c:set var="cImg" value="${ctx}${cImg}"/>
                        </c:if>
                        <c:choose>
                            <c:when test="${c.category == 'BIRTHDAY'}"><c:set var="cCat" value="Sinh nhật"/></c:when>
                            <c:when test="${c.category == 'ANNIVERSARY'}"><c:set var="cCat" value="Kỷ niệm"/></c:when>
                            <c:when test="${c.category == 'VALENTINE'}"><c:set var="cCat" value="Valentine"/></c:when>
                            <c:when test="${c.category == 'CUSTOM'}"><c:set var="cCat" value="Thiết kế riêng"/></c:when>
                            <c:otherwise><c:set var="cCat" value="${c.category}"/></c:otherwise>
                        </c:choose>
                        <%-- data-* = thong tin hien trong card "Banh da chon" cua modal --%>
                        <div class="card card-hover hover-pick-card cg-cake-card" data-category="<c:out value='${c.category}'/>"
                             data-flavor="<c:out value='${c.flavor}'/>" data-size="<c:out value='${c.size}'/>"
                             data-id="${c.cakeId}" data-name="<c:out value='${c.cakeName}'/>" data-cat-label="<c:out value='${cCat}'/>"
                             data-img="<c:out value='${cImg}'/>" data-base="<fmt:formatNumber value='${c.basePrice}' groupingUsed='false' maxFractionDigits='0'/>" style="overflow: hidden; display: flex; flex-direction: column; border-width: 2px; border-color: ${draft.cakeId == c.cakeId ? 'var(--color-primary)' : 'var(--color-border)'};">
                            <div style="height: 150px; background: #FAF5F6; position: relative; overflow: hidden;">
                                <c:choose>
                                    <c:when test="${not empty cImg}">
                                        <img src="${cImg}" alt="<c:out value='${c.cakeName}'/>"
                                             style="width: 100%; height: 100%; object-fit: cover; display: block;"
                                             onerror="this.parentElement.innerHTML='<div class=\'img-placeholder\'><i class=\'fa-solid fa-cake-candles\'></i><span>Chưa có ảnh bánh</span></div>';">
                                    </c:when>
                                    <c:otherwise>
                                        <div class="img-placeholder"><i class="fa-solid fa-cake-candles"></i><span>Chưa có ảnh bánh</span></div>
                                    </c:otherwise>
                                </c:choose>
                                <span class="badge badge-gold" style="position: absolute; top: 10px; left: 10px;"><c:choose><c:when test="${c.category == 'BIRTHDAY'}">Sinh nhật</c:when><c:when test="${c.category == 'ANNIVERSARY'}">Kỷ niệm</c:when><c:when test="${c.category == 'VALENTINE'}">Valentine</c:when><c:when test="${c.category == 'CUSTOM'}">Thiết kế riêng</c:when><c:otherwise><c:out value="${c.category}"/></c:otherwise></c:choose></span>
                                <c:if test="${draft.cakeId == c.cakeId}">
                                    <span class="badge badge-success" style="position: absolute; bottom: 10px; left: 10px;"><i class="fa-solid fa-check"></i> Đang chọn</span>
                                </c:if>
                            </div>
                            <div class="card-body" style="padding: 16px; display: flex; flex-direction: column; flex: 1;">
                                <h4 class="mb-1"><c:out value="${c.cakeName}"/></h4>
                                <div class="text-muted" style="font-size: 0.82rem; margin-bottom: 12px;">
                                    Vị: <strong><c:out value="${c.flavor}"/></strong> · Cỡ: <strong><c:out value="${c.size}"/></strong>
                                </div>
                                <div class="card-footer-cta">
                                    <strong style="color: var(--color-primary);">
                                        <fmt:formatNumber value="${c.basePrice}" type="number" groupingUsed="true"/> đ
                                    </strong>
                                    <button type="button" class="btn ${draft.cakeId == c.cakeId ? 'btn-primary' : 'btn-outline'} btn-sm btn-quick-pick"
                                            data-id="${c.cakeId}" data-name="<c:out value='${c.cakeName}'/>"
                                            onclick="selectCake(this)">
                                        <c:choose>
                                            <c:when test="${draft.cakeId == c.cakeId}"><i class="fa-solid fa-sliders"></i> Đổi tùy chỉnh</c:when>
                                            <c:otherwise><i class="fa-solid fa-plus"></i> Chọn / tùy chỉnh</c:otherwise>
                                        </c:choose>
                                    </button>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </section>

            <%-- Banh thiet ke rieng: luu vao don nhap (1 don chi kem 1 banh - luu lai se thay banh dang chon) --%>
            <c:set var="draftCustom" value="${draft.hasCakeSelection() and draft.cakeCategory == 'CUSTOM'}"/>
            <aside class="cg-custom-card" id="customCakeCard">
                <h3 class="cg-custom-title">Đặt Bánh Thiết Kế Riêng</h3>
                <p class="text-muted cg-custom-sub">Tùy chỉnh chiếc bánh kỷ niệm mang dấu ấn riêng cho buổi hẹn của bạn</p>
                <c:choose>
                    <c:when test="${empty customCakeTemplate}">
                        <div class="text-muted">Hiện nhà hàng chưa nhận đặt bánh thiết kế riêng.</div>
                    </c:when>
                    <c:otherwise>
                <form method="post" action="${ctx}/cakes-gifts" id="customCakeForm" data-keep-draft
                      data-base="${customBasePrice}">
                    <input type="hidden" name="action" value="saveCustomCake">
                    <c:if test="${draft.hasCakeSelection() and not draftCustom}">
                        <div class="cg-replace-note"><i class="fa-solid fa-circle-info"></i> Mỗi đơn đặt bàn chỉ kèm 1 bánh. Lưu bánh thiết kế riêng sẽ thay cho <strong><c:out value="${draft.cakeName}"/></strong>.</div>
                    </c:if>
                    <div class="form-group">
                        <label class="form-label" for="ccFlavor">Hương vị bánh <span class="required">*</span></label>
                        <select id="ccFlavor" name="cakeFlavor" class="form-select" required>
                            <option value="">-- Chọn hương vị --</option>
                            <c:forEach var="f" items="${cakeFlavors}">
                                <option value="${f}" ${draftCustom and (draft.cakeFlavor == f or (empty draft.cakeFlavor and customCakeTemplate.flavor == f)) ? 'selected' : ''}><c:out value="${flavorLabels[f]}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="ccSize">Kích thước bánh <span class="required">*</span></label>
                        <select id="ccSize" name="cakeSize" class="form-select" required>
                            <c:forEach var="e" items="${cakeSizeFees}">
                                <option value="${e.key}" data-fee="${e.value}" ${draftCustom and (draft.cakeSize == e.key or (empty draft.cakeSize and customCakeTemplate.size == e.key)) ? 'selected' : ''}><c:out value="${fn:replace(cakeSizeLabels[e.key], ' · ', ' - ')}"/><c:if test="${e.value == 0}"> (Tiêu chuẩn)</c:if></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="ccColor">Màu sắc bánh <span class="required">*</span></label>
                        <input id="ccColor" name="cakeColor" type="text" maxlength="50" class="form-control" required
                               value="<c:if test='${draftCustom}'><c:out value='${draft.cakeColor}'/></c:if>" placeholder="VD: Đỏ Burgundy, Hồng Pastel, Trắng Kem...">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="ccText">Nội dung chữ viết trên bánh</label>
                        <input id="ccText" name="cakeWrittenText" type="text" maxlength="40" class="form-control"
                               value="<c:if test='${draftCustom}'><c:out value='${draft.cakeWrittenText}'/></c:if>" placeholder="VD: Happy Anniversary My Love">
                        <div class="cg-hint">Tối đa 40 ký tự để đảm bảo thẩm mỹ trên mặt bánh.</div>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="ccRefUrl">Link hình ảnh mẫu bánh mong muốn (Tùy chọn)</label>
                        <input id="ccRefUrl" name="cakeRefImageUrl" type="url" maxlength="500" class="form-control"
                               value="<c:if test='${draftCustom and fn:startsWith(draft.cakeReferenceImageUrl, "http")}'><c:out value='${draft.cakeReferenceImageUrl}'/></c:if>" placeholder="https://example.com/cake.jpg">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="ccCandle">Mẫu nến sinh nhật</label>
                        <select id="ccCandle" name="candleType" class="form-select">
                            <c:forEach var="e" items="${candleFees}">
                                <option value="${e.key}" data-fee="${e.value}" ${(draftCustom and draft.candleType == e.key) or ((not draftCustom or empty draft.candleType) and e.key == 'Không dùng nến') ? 'selected' : ''}>
                                    <c:out value="${e.key}"/><c:if test="${e.value > 0}"> (+<fmt:formatNumber value="${e.value}" type="number" groupingUsed="true"/>đ)</c:if>
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="ccServe">Thời gian dự kiến phục vụ bánh <span class="required">*</span></label>
                        <input id="ccServe" name="servingTime" type="time" class="form-control js-cc-time" data-offset="60" required
                               min="${stayStart}" max="${stayEnd}" value="${draftCustom and not empty draft.cakeServingTime ? draft.cakeServingTime : '20:00'}">
                        <c:if test="${not empty stayStart}"><div class="cg-hint">Trong lúc ngồi: <strong>${stayStart} – ${stayEnd}</strong></div></c:if>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="ccSurprise">Thời điểm mang bánh ra bất ngờ <span class="required">*</span></label>
                        <input id="ccSurprise" name="surpriseServingTime" type="time" class="form-control js-cc-time" data-offset="90" required
                               min="${stayStart}" max="${stayEnd}" value="${draftCustom and not empty draft.cakeSurpriseServingTime ? draft.cakeSurpriseServingTime : '20:30'}">
                        <div class="cg-hint">Chọn giờ cụ thể để nhân viên mang bánh ra tạo bất ngờ.</div>
                    </div>
                    <div class="cg-price">
                        <div><span>Bánh thiết kế riêng (gồm phụ thu kích thước)</span><span id="ccBase">—</span></div>
                        <div id="ccCandleRow" hidden><span>Nến</span><span id="ccCandleFee"></span></div>
                        <div class="total"><span>Tạm tính</span><span id="ccTotal">—</span></div>
                    </div>
                    <label class="cg-confirm">
                        <input type="checkbox" name="designConfirmed" value="true" required>
                        <span>Tôi xác nhận đã kiểm tra kỹ thông số bánh, lời chúc và thời điểm phục vụ trước khi đặt.</span>
                    </label>
                    <button type="submit" class="btn btn-primary w-full cg-custom-submit">
                        <i class="fa-solid fa-cake-candles"></i> ${draftCustom ? 'Cập nhật bánh trong đơn đặt bàn' : 'Thêm bánh vào đơn đặt bàn'}
                    </button>
                </form>
                    </c:otherwise>
                </c:choose>
            </aside>
            </div>
        </div>

        <!-- SECTION 2: FLOWERS & GIFTS -->
        <div id="giftsTabPanel" style="display: none;">
            <div>
                <h2 class="mb-2" style="font-size: 1.45rem;">2. Hoa tươi &amp; quà tặng đi kèm</h2>
                <div class="grid grid-3" style="gap: 16px;">
                    <c:forEach var="g" items="${gifts}">
                        <c:set var="gImg" value="${g.imageUrl}"/>
                        <c:if test="${not empty gImg and not fn:startsWith(gImg, 'http') and not fn:startsWith(gImg, '//')}">
                            <c:set var="gImg" value="${ctx}${gImg}"/>
                        </c:if>
                        <c:choose>
                            <c:when test="${g.category == 'FLOWER_BOUQUET'}"><c:set var="gCat" value="Bó hoa tươi"/></c:when>
                            <c:when test="${g.category == 'ROSE_BOX'}"><c:set var="gCat" value="Hộp hoa hồng"/></c:when>
                            <c:when test="${g.category == 'GIFT_BOX'}"><c:set var="gCat" value="Hộp quà"/></c:when>
                            <c:when test="${g.category == 'CARD'}"><c:set var="gCat" value="Thiệp"/></c:when>
                            <c:otherwise><c:set var="gCat" value="${g.category}"/></c:otherwise>
                        </c:choose>
                        <%-- data-* = thong tin hien trong card "Hoa qua da chon" cua modal --%>
                        <div class="card card-hover hover-pick-card cg-gift-card" data-id="${g.giftId}" data-name="<c:out value='${g.giftName}'/>"
                             data-category="<c:out value='${g.category}'/>" data-cat-label="<c:out value='${gCat}'/>" data-img="<c:out value='${gImg}'/>"
                             data-base="<fmt:formatNumber value='${empty g.price ? 0 : g.price}' groupingUsed='false' maxFractionDigits='0'/>"
                             data-desc="<c:out value='${g.description}'/>"
                             style="overflow: hidden; display: flex; flex-direction: column; border-width: 2px; border-color: ${draft.giftId == g.giftId ? 'var(--color-primary)' : 'var(--color-border)'};">
                            <div style="height: 150px; background: #FAF5F6; position: relative; overflow: hidden;">
                                <c:choose>
                                    <c:when test="${not empty gImg}">
                                        <img src="${gImg}" alt="<c:out value='${g.giftName}'/>"
                                             style="width: 100%; height: 100%; object-fit: cover; display: block;"
                                             onerror="this.parentElement.innerHTML='<div class=\'img-placeholder\'><i class=\'fa-solid fa-gift\'></i><span>Chưa có ảnh quà</span></div>';">
                                    </c:when>
                                    <c:otherwise>
                                        <div class="img-placeholder"><i class="fa-solid fa-gift"></i><span>Chưa có ảnh hoa / quà</span></div>
                                    </c:otherwise>
                                </c:choose>
                                <span class="badge badge-primary" style="position: absolute; top: 10px; left: 10px;"><c:choose><c:when test="${g.category == 'FLOWER_BOUQUET'}">Bó hoa tươi</c:when><c:when test="${g.category == 'ROSE_BOX'}">Hộp hoa hồng</c:when><c:when test="${g.category == 'GIFT_BOX'}">Hộp quà</c:when><c:when test="${g.category == 'CARD'}">Thiệp</c:when><c:otherwise><c:out value="${g.category}"/></c:otherwise></c:choose></span>
                                <c:if test="${draft.giftId == g.giftId}">
                                    <span class="badge badge-success" style="position: absolute; bottom: 10px; left: 10px;"><i class="fa-solid fa-check"></i> Đang chọn</span>
                                </c:if>
                            </div>
                            <div class="card-body" style="padding: 16px; display: flex; flex-direction: column; flex: 1;">
                                <h4 class="mb-1"><c:out value="${g.giftName}"/></h4>
                                <p class="text-muted" style="font-size: 0.84rem; margin-bottom: 12px;"><c:out value="${g.description}"/></p>
                                <div class="card-footer-cta">
                                    <strong style="color: var(--color-primary);">
                                        <fmt:formatNumber value="${g.price}" type="number" groupingUsed="true"/> đ
                                    </strong>
                                    <button type="button" class="btn ${draft.giftId == g.giftId ? 'btn-primary' : 'btn-outline'} btn-sm btn-quick-pick"
                                            data-id="${g.giftId}" onclick="selectGift(this)">
                                        <c:choose>
                                            <c:when test="${draft.giftId == g.giftId}"><i class="fa-solid fa-sliders"></i> Đổi tùy chỉnh</c:when>
                                            <c:otherwise><i class="fa-solid fa-plus"></i> Chọn / tùy chỉnh</c:otherwise>
                                        </c:choose>
                                    </button>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </div>
        </div>
    </div>
</main>

<!-- Modal: Tuy chinh banh su kien (chi hien khi bam Chon / tuy chinh) -->
<div id="cakeCustomModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 820px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-cake-candles"></i> Bánh đã chọn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body" id="cakeFormCard" style="max-height: 78vh; overflow-y: auto;">
            <form method="post" action="${ctx}/cakes-gifts" enctype="multipart/form-data" id="cakeForm" data-keep-draft>
                <input type="hidden" name="action" value="saveCake">
                <div class="form-group">
                    <label class="form-label">Mẫu bánh đã chọn <span class="required">*</span></label>
                    <%-- ID mau banh dang chon (selectCake() gan khi bam "Chon / tuy chinh"); data-base / data-size dung tinh gia --%>
                    <input type="hidden" id="selCakeId" name="cakeId" value="${draft.cakeId}">
                    <div class="cg-picked" id="cgPicked">
                        <div class="cg-picked-img" id="cgPickedImg"><div class="img-placeholder"><i class="fa-solid fa-cake-candles"></i></div></div>
                        <div class="cg-picked-info">
                            <h4 id="cgPickedName" class="mb-1">—</h4>
                            <div class="cg-picked-price" id="cgPickedPrice"></div>
                            <dl class="cg-picked-meta">
                                <dt>Loại bánh</dt><dd id="cgPickedCat">—</dd>
                                <dt>Kích thước</dt><dd id="cgPickedSize">—</dd>
                                <dt>Hương vị</dt><dd id="cgPickedFlavor">—</dd>
                            </dl>
                        </div>
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label" for="cakeSize">Kích cỡ</label>
                        <select id="cakeSize" name="cakeSize" class="form-select">
                            <option value="">Giữ cỡ theo mẫu</option>
                            <c:forEach var="e" items="${cakeSizeFees}">
                                <option value="${e.key}" data-fee="${e.value}" ${draft.cakeSize == e.key ? 'selected' : ''}><c:out value="${cakeSizeLabels[e.key]}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="cakeFlavor">Vị bánh</label>
                        <select id="cakeFlavor" name="cakeFlavor" class="form-select">
                            <option value="">Giữ vị theo mẫu</option>
                            <c:forEach var="f" items="${cakeFlavors}">
                                <option value="${f}" ${draft.cakeFlavor == f ? 'selected' : ''}><c:out value="${flavorLabels[f]}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label" for="cakeColor">Màu kem / tông trang trí <span class="text-muted" style="font-weight: 400;">(tùy chọn)</span></label>
                    <input id="cakeColor" name="cakeColor" type="text" maxlength="50" class="form-control" value="<c:out value='${draft.cakeColor}'/>" placeholder="VD: hồng pastel, trắng viền vàng">
                </div>
                <div class="form-group">
                    <label class="form-label">Nội dung chữ viết trên bánh</label>
                    <input name="cakeWrittenText" type="text" maxlength="40" class="form-control" value="<c:out value='${draft.cakeWrittenText}'/>" placeholder="VD: Happy Anniversary My Love">
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label" for="candleType">Loại nến</label>
                        <select id="candleType" name="candleType" class="form-select">
                            <c:forEach var="e" items="${candleFees}">
                                <option value="${e.key}" data-fee="${e.value}" ${draft.candleType == e.key or (empty draft.candleType and e.key == 'Không dùng nến') ? 'selected' : ''}>
                                    <c:out value="${e.key}"/><c:if test="${e.value > 0}"> (+<fmt:formatNumber value="${e.value}" type="number" groupingUsed="true"/>đ)</c:if>
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giờ mang bánh bất ngờ</label>
                        <input name="surpriseServingTime" type="time" class="form-control" min="${stayStart}" max="${stayEnd}" value="<c:out value='${draft.cakeSurpriseServingTime}'/>">
                        <c:if test="${not empty stayStart}"><div class="text-muted mt-1" style="font-size: 0.78rem;">Trong lúc ngồi: <strong>${stayStart} – ${stayEnd}</strong></div></c:if>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label" for="cakeSpecialRequest">Yêu cầu thêm cho bếp bánh</label>
                    <textarea id="cakeSpecialRequest" name="cakeSpecialRequest" rows="2" maxlength="300" class="form-textarea" placeholder="VD: ít ngọt, thêm dâu tươi..."><c:out value="${draft.cakeSpecialRequest}"/></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label">Tải ảnh mẫu bánh mong muốn (nếu có)</label>
                    <input name="cakeRefImage" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                </div>
                <div class="cg-price" id="cakePriceBox">
                    <div><span>Giá mẫu</span><span id="ckBase">—</span></div>
                    <div id="ckSizeRow" hidden><span>Chênh lệch đổi cỡ</span><span id="ckSize"></span></div>
                    <div id="ckCandleRow" hidden><span>Nến</span><span id="ckCandle"></span></div>
                    <div class="total"><span>Thành tiền</span><span id="ckTotal">—</span></div>
                    <small id="ckNote" hidden></small>
                </div>
                <div style="display: grid; gap: 8px;" class="mt-2">
                    <button type="submit" class="btn btn-primary w-full"><i class="fa-solid fa-cake-candles"></i> ${draft.hasCakeSelection() ? 'Cập nhật bánh trong đơn' : 'Thêm bánh vào đơn đặt bàn'}</button>
                    <button type="submit" name="goCheckout" value="1" class="btn btn-gold w-full">Lưu &amp; đi tới đặt bàn ngay &rarr;</button>
                </div>
            </form>
            <c:if test="${draft.hasCakeSelection()}">
                <form method="post" action="${ctx}/cakes-gifts" class="mt-2">
                    <input type="hidden" name="action" value="clearCake">
                    <button type="submit" class="btn btn-ghost btn-sm w-full" style="color: var(--color-danger);">Gỡ bánh đã chọn</button>
                </form>
            </c:if>
        </div>
    </div>
</div>

<!-- Modal: Tuy chinh hoa & qua tang (chi hien khi bam Chon / tuy chinh) -->
<div id="giftCustomModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 820px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-gift"></i> Hoa quà đã chọn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body" id="giftFormCard" style="max-height: 78vh; overflow-y: auto;">
            <form method="post" action="${ctx}/cakes-gifts" id="giftForm" data-keep-draft>
                <input type="hidden" name="action" value="saveGift">
                <div class="form-group">
                    <label class="form-label">Hoa quà đã chọn <span class="required">*</span></label>
                    <%-- ID hoa/qua dang chon (selectGift() gan khi bam "Chon / tuy chinh"); data-base / data-category dung tinh gia --%>
                    <input type="hidden" id="selGiftId" name="giftId" value="${draft.giftId}" data-draft-id="${draft.giftId}">
                    <div class="cg-picked" id="gfPicked">
                        <div class="cg-picked-img" id="gfPickedImg"><div class="img-placeholder"><i class="fa-solid fa-gift"></i></div></div>
                        <div class="cg-picked-info">
                            <h4 id="gfPickedName" class="mb-1">—</h4>
                            <div class="cg-picked-price" id="gfPickedPrice"></div>
                            <dl class="cg-picked-meta">
                                <dt>Loại</dt><dd id="gfPickedCat">—</dd>
                            </dl>
                            <p class="cg-picked-desc" id="gfPickedDesc" hidden></p>
                            <span class="badge badge-success cg-picked-badge" id="gfPickedInDraft" hidden><i class="fa-solid fa-check"></i> Đang có trong đơn đặt bàn</span>
                        </div>
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group" id="giftSizeGroup">
                        <label class="form-label" for="giftSize">Kích cỡ bó hoa</label>
                        <select id="giftSize" name="giftSize" class="form-select">
                            <c:forEach var="e" items="${giftSizeFactors}">
                                <option value="${e.key}" data-factor="${e.value}" ${draft.giftSize == e.key ? 'selected' : ''}><c:out value="${giftSizeLabels[e.key]}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="giftColorTone">Tông màu</label>
                        <select id="giftColorTone" name="giftColorTone" class="form-select">
                            <option value="">Theo mẫu (như ảnh)</option>
                            <c:forEach var="t" items="${giftColorTones}">
                                <option value="<c:out value='${t}'/>" ${draft.giftColorTone == t ? 'selected' : ''}><c:out value="${t}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label" for="giftSpecialRequest">Yêu cầu thêm cho shop hoa</label>
                    <textarea id="giftSpecialRequest" name="giftSpecialRequest" rows="2" maxlength="300" class="form-textarea" placeholder="VD: thay giấy gói màu kem..."><c:out value="${draft.giftSpecialRequest}"/></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label" for="gfCardMessage">Nội dung thiệp chúc mừng viết tay</label>
                    <textarea id="gfCardMessage" name="cardMessage" rows="3" maxlength="500" class="form-textarea" placeholder="Gửi người thương những lời ngọt ngào nhất..."><c:out value="${draft.giftCardMessage}"/></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label" for="gfDeliveryTime">Thời điểm nhân viên trao hoa / quà</label>
                    <input id="gfDeliveryTime" name="deliveryTimeSpot" type="time" class="form-control" min="${stayStart}" max="${stayEnd}" value="<c:out value='${draft.giftDeliveryTimeSpot}'/>">
                </div>
                <div class="cg-price">
                    <div><span>Giá mẫu</span><span id="gfBase">—</span></div>
                    <div id="gfSizeRow" hidden><span>Phụ thu đổi cỡ</span><span id="gfSize"></span></div>
                    <div class="total"><span>Thành tiền</span><span id="gfTotal">—</span></div>
                </div>
                <div style="display: grid; gap: 10px;" class="mt-2">
                    <button type="submit" class="btn btn-primary w-full"><i class="fa-solid fa-gift"></i> ${draft.hasGiftSelection() ? 'Cập nhật hoa/quà trong đơn' : 'Thêm hoa/quà vào đơn đặt bàn'}</button>
                    <button type="submit" name="goCheckout" value="1" class="btn btn-gold w-full">Lưu &amp; đi tới đặt bàn ngay &rarr;</button>
                </div>
            </form>
            <c:if test="${draft.hasGiftSelection()}">
                <form method="post" action="${ctx}/cakes-gifts" class="mt-2">
                    <input type="hidden" name="action" value="clearGift">
                    <button type="submit" class="btn btn-ghost btn-sm w-full" style="color: var(--color-danger);">Gỡ hoa/quà đã chọn</button>
                </form>
            </c:if>
        </div>
    </div>
</div>

<style>
    .cg-price { background: #fffaf7; border: 1px solid #f0e6e1; border-radius: 12px; padding: 10px 12px; font-size: 0.88rem; }
    .cg-price > div { display: flex; justify-content: space-between; padding: 3px 0; }
    .cg-price > div[hidden] { display: none; }
    .cg-price .total { border-top: 1px dashed #e6d5cf; margin-top: 4px; padding-top: 7px; font-weight: 700; color: var(--color-primary); }
    .cg-price small { display: block; color: var(--color-text-muted); margin-top: 4px; }
    .cg-price small[hidden], .form-group[hidden] { display: none; }
    /* Pill loc nhanh */
    .cg-pills { border-top: 1px dashed #eadcd6; margin-top: 16px; padding-top: 14px; }
    .cg-pill-row { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; margin-bottom: 10px; }
    .cg-pill-row:last-child { margin-bottom: 0; }
    .cg-pill-label { font-weight: 700; font-size: 0.85rem; min-width: 96px; }
    .cg-pill { border: 1px solid #e6d5cf; background: #fffaf7; color: #3d2c31; border-radius: 999px; padding: 6px 14px;
               font-size: 0.82rem; font-weight: 500; cursor: pointer; transition: all 0.2s ease; }
    .cg-pill:hover { border-color: var(--color-primary); color: var(--color-primary); background: #fff5f7; }
    .cg-pill.active { background: var(--color-primary); border-color: var(--color-primary); color: #fff; font-weight: 600; }
    /* Bo cuc 2 cot: danh sach banh | form banh thiet ke rieng; man hinh nho xep 1 cot */
    .cg-layout { display: grid; grid-template-columns: minmax(0, 1fr) minmax(340px, 400px); gap: 24px; align-items: start; }
    @media (max-width: 1024px) { .cg-layout { grid-template-columns: 1fr; } }
    .cg-cake-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(230px, 1fr)); gap: 16px; }
    .cg-cake-card[hidden] { display: none !important; }
    .cg-custom-card { background: #fff; border: 1px solid #f0e6e1; border-radius: 16px; padding: 24px;
                      box-shadow: 0 8px 24px rgba(136, 19, 55, 0.06); scroll-margin-top: 90px;
                      transition: box-shadow 0.3s ease, border-color 0.3s ease; }
    .cg-custom-card.is-highlight { border-color: var(--color-primary); box-shadow: 0 0 0 4px rgba(136, 19, 55, 0.18), 0 8px 24px rgba(136, 19, 55, 0.1); }
    .cg-custom-title { font-size: 1.3rem; color: var(--color-primary); margin: 0 0 4px; }
    .cg-custom-sub { font-size: 0.88rem; margin: 0 0 18px; }
    .cg-hint { font-size: 0.78rem; color: var(--color-text-muted); margin-top: 4px; }
    .cg-replace-note { font-size: 0.82rem; background: #fff8e6; border: 1px solid #f3e2b3; border-radius: 10px; padding: 8px 12px; margin-bottom: 14px; }
    .cg-confirm { display: flex; gap: 8px; align-items: flex-start; cursor: pointer; font-size: 0.88rem; background: #fff3eb;
                  border: 1px solid #f3e0d4; border-radius: 12px; padding: 12px 14px; margin: 14px 0 16px; }
    .cg-confirm input { margin-top: 4px; flex: none; }
    .cg-custom-submit { height: 46px; font-size: 0.98rem; }
    /* Modal "Banh da chon": 1 card - anh trai, thong tin phai */
    .cg-picked { display: flex; gap: 16px; align-items: stretch; border: 1px solid #f0e6e1; background: #fffaf7; border-radius: 14px; padding: 12px; }
    .cg-picked-img { flex: none; width: 168px; aspect-ratio: 4 / 3; border-radius: 12px; overflow: hidden; background: #FAF5F6; }
    .cg-picked-img img { width: 100%; height: 100%; object-fit: cover; display: block; }
    .cg-picked-img .img-placeholder { height: 100%; }
    .cg-picked-info { flex: 1; min-width: 0; display: flex; flex-direction: column; justify-content: center; }
    .cg-picked-info h4 { font-size: 1.08rem; overflow-wrap: anywhere; }
    .cg-picked-price { font-weight: 700; font-size: 1.05rem; color: var(--color-primary); margin-bottom: 8px; }
    .cg-picked-meta { display: grid; grid-template-columns: auto 1fr; gap: 3px 12px; margin: 0; font-size: 0.86rem; }
    .cg-picked-meta dt { color: var(--color-text-muted); }
    .cg-picked-meta dd { margin: 0; font-weight: 600; }
    .cg-picked-desc { font-size: 0.84rem; color: var(--color-text-muted); margin: 8px 0 0; display: -webkit-box; -webkit-line-clamp: 3; -webkit-box-orient: vertical; overflow: hidden; }
    .cg-picked-desc[hidden], .cg-picked-badge[hidden] { display: none; }
    .cg-picked-badge { align-self: flex-start; margin-top: 8px; }
    @media (max-width: 520px) { .cg-picked { flex-direction: column; } .cg-picked-img { width: 100%; } }
</style>

<script>
const RESIZABLE_GIFTS = ['FLOWER_BOUQUET', 'ROSE_BOX'];
const SIZE_FEE = {};
document.querySelectorAll('#cakeSize option[data-fee]').forEach(function (o) { SIZE_FEE[o.value] = Number(o.dataset.fee); });
function vnd(n) { return Math.round(n).toLocaleString('vi-VN') + ' đ'; }
/** Cac co cua mau ("16cm, 18cm") -> khoa bang phu thu, giong CakeGiftOptions.cakeSizes; co dau = co tinh gia goc */
function cakeSizes(s) {
    const out = [];
    String(s || '').split(',').forEach(function (p) {
        const v = p.toLowerCase().replace(/\s+/g, '');
        const k = (v.indexOf('2tầng') >= 0 || v.indexOf('2tang') >= 0) ? '2 tầng' : (['14cm', '16cm', '18cm'].find(function (x) { return v.indexOf(x) >= 0; }) || null);
        if (k && out.indexOf(k) < 0) out.push(k);
    });
    return out;
}
function sizeKey(s) { return cakeSizes(s)[0] || null; }
function calcCake() {
    const opt = document.getElementById('selCakeId');
    if (!opt || !opt.value || !opt.dataset.base) { ['ckBase', 'ckTotal'].forEach(function (id) { document.getElementById(id).textContent = '—'; }); return; }
    const base = Number(opt.dataset.base || 0);
    const from = sizeKey(opt.dataset.size);
    const sizeSel = document.getElementById('cakeSize');
    let delta = 0;
    const allowed = cakeSizes(opt.dataset.size);
    const canResize = allowed.length > 1;
    Array.from(sizeSel.options).forEach(function (o) { if (o.value) { o.disabled = allowed.indexOf(o.value) < 0; o.hidden = o.disabled; } });
    if (sizeSel.value && allowed.indexOf(sizeSel.value) < 0) sizeSel.value = '';
    if (sizeSel.value && canResize) delta = SIZE_FEE[sizeSel.value] - SIZE_FEE[from];
    const cake = Math.max(base + delta, base * 0.5);
    const candleOpt = document.getElementById('candleType').selectedOptions[0];
    const candle = candleOpt ? Number(candleOpt.dataset.fee || 0) : 0;
    document.getElementById('ckBase').textContent = vnd(base);
    document.getElementById('ckSizeRow').hidden = !(sizeSel.value && canResize);
    document.getElementById('ckSize').textContent = (cake - base >= 0 ? '+' : '') + vnd(cake - base);
    document.getElementById('ckCandleRow').hidden = candle === 0;
    document.getElementById('ckCandle').textContent = '+' + vnd(candle);
    document.getElementById('ckTotal').textContent = vnd(cake + candle);
    document.getElementById('ckNote').hidden = canResize;
    if (!canResize) document.getElementById('ckNote').textContent = 'Mẫu này chỉ có cỡ "' + (opt.dataset.size || '') + '"; muốn cỡ khác hãy đặt bánh thiết kế riêng.';
}
function calcGift() {
    const opt = document.getElementById('selGiftId');
    const sizeSel = document.getElementById('giftSize');
    if (!opt || !opt.value || !opt.dataset.base) { ['gfBase', 'gfTotal'].forEach(function (id) { document.getElementById(id).textContent = '—'; }); return; }
    const base = Number(opt.dataset.base || 0);
    const resizable = RESIZABLE_GIFTS.indexOf((opt.dataset.category || '').toUpperCase()) >= 0;
    document.getElementById('giftSizeGroup').hidden = !resizable;
    sizeSel.disabled = !resizable;
    const factor = resizable && sizeSel.selectedOptions[0] ? Number(sizeSel.selectedOptions[0].dataset.factor || 1) : 1;
    const total = factor === 1 ? base : Math.round(base * factor / 1000) * 1000;
    document.getElementById('gfBase').textContent = vnd(base);
    document.getElementById('gfSizeRow').hidden = factor === 1;
    document.getElementById('gfSize').textContent = '+' + vnd(total - base);
    document.getElementById('gfTotal').textContent = vnd(total);
}
function selectCake(btn) {
    // Mau "Thiet ke rieng" -> dien form ben phai thay vi cua so tuy chinh banh co san
    const card = btn.closest('.cg-cake-card');
    if (card && card.dataset.category === 'CUSTOM' && document.getElementById('customCakeForm')) { focusCustomCake(); return; }
    switchCakeGiftTab('cake');
    if (card) showPickedCake(card.dataset);
    App.openModal('cakeCustomModal');
}
// Card "Banh da chon": chi hien dung 1 banh khach vua bam, ID luu o input an selCakeId
function showPickedCake(d) {
    const sel = document.getElementById('selCakeId');
    sel.value = d.id;
    sel.dataset.base = d.base || '0';
    sel.dataset.size = d.size || '';
    document.getElementById('cgPickedName').textContent = d.name || '—';
    document.getElementById('cgPickedPrice').textContent = vnd(Number(d.base || 0));
    document.getElementById('cgPickedCat').textContent = d.catLabel || '—';
    document.getElementById('cgPickedSize').textContent = d.size || '—';
    document.getElementById('cgPickedFlavor').textContent = d.flavor || '—';
    const box = document.getElementById('cgPickedImg');
    box.innerHTML = '';
    if (d.img) {
        const img = new Image();
        img.src = d.img;
        img.alt = d.name || '';
        img.onerror = function () { box.innerHTML = '<div class="img-placeholder"><i class="fa-solid fa-cake-candles"></i></div>'; };
        box.appendChild(img);
    } else {
        box.innerHTML = '<div class="img-placeholder"><i class="fa-solid fa-cake-candles"></i></div>';
    }
    calcCake();
}
function selectGift(btn) {
    switchCakeGiftTab('gift');
    const card = btn.closest('.cg-gift-card');
    if (card) showPickedGift(card.dataset);
    App.openModal('giftCustomModal');
}
// Gia tri tuy chinh hoa/qua dang luu trong don (may chu dien san luc tai trang) - chup lai truoc khi doi san pham
const GIFT_FIELDS = ['giftSize', 'giftColorTone', 'giftSpecialRequest', 'gfCardMessage', 'gfDeliveryTime'];
const GIFT_SAVED = {};
GIFT_FIELDS.forEach(function (id) { GIFT_SAVED[id] = document.getElementById(id).value; });
// Card "Hoa qua da chon": chi hien dung 1 san pham khach vua bam, ID luu o input an selGiftId.
// Dung hoa/qua dang co trong don -> dien lai tuy chinh da luu; san pham khac -> o tuy chinh ve mac dinh.
function showPickedGift(d) {
    const sel = document.getElementById('selGiftId');
    const prev = sel.value;
    const inDraft = !!sel.dataset.draftId && sel.dataset.draftId === d.id;
    sel.value = d.id;
    sel.dataset.base = d.base || '0';
    sel.dataset.category = d.category || '';
    document.getElementById('gfPickedName').textContent = d.name || '—';
    document.getElementById('gfPickedPrice').textContent = vnd(Number(d.base || 0));
    document.getElementById('gfPickedCat').textContent = d.catLabel || '—';
    const desc = document.getElementById('gfPickedDesc');
    desc.textContent = d.desc || '';
    desc.hidden = !d.desc;
    document.getElementById('gfPickedInDraft').hidden = !inDraft;
    const box = document.getElementById('gfPickedImg');
    box.innerHTML = '';
    if (d.img) {
        const img = new Image();
        img.src = d.img;
        img.alt = d.name || '';
        img.onerror = function () { box.innerHTML = '<div class="img-placeholder"><i class="fa-solid fa-gift"></i></div>'; };
        box.appendChild(img);
    } else {
        box.innerHTML = '<div class="img-placeholder"><i class="fa-solid fa-gift"></i></div>';
    }
    // Mo lai dung san pham vua xem -> giu nguyen nhung gi khach dang go
    if (prev !== d.id) {
        GIFT_FIELDS.forEach(function (id) {
            const el = document.getElementById(id);
            if (inDraft) el.value = GIFT_SAVED[id];
            else if (el.tagName === 'SELECT') el.selectedIndex = 0;
            else el.value = '';
        });
    }
    calcGift();
}
function switchCakeGiftTab(tab) {
    const cPanel = document.getElementById('cakesTabPanel');
    const gPanel = document.getElementById('giftsTabPanel');
    const cBtn = document.getElementById('btnTabCake');
    const gBtn = document.getElementById('btnTabGift');
    if (!cPanel || !gPanel || !cBtn || !gBtn) return;
    const isCake = tab === 'cake';
    cPanel.style.display = isCake ? 'block' : 'none';
    gPanel.style.display = isCake ? 'none' : 'block';
    const pills = document.getElementById('cgPills');
    if (pills) pills.hidden = !isCake;
    cBtn.className = 'btn btn-sm ' + (isCake ? 'btn-primary' : 'btn-outline');
    gBtn.className = 'btn btn-sm ' + (!isCake ? 'btn-primary' : 'btn-outline');
    const tabInp = document.getElementById('cgTabInput');
    if (tabInp) tabInp.value = isCake ? 'cakes' : 'gifts';
}
['cakeSize', 'candleType'].forEach(function (id) { document.getElementById(id).addEventListener('change', calcCake); });
// Don nhap da co banh co san trong danh sach -> dien san card "Banh da chon"
(function () {
    const id = document.getElementById('selCakeId').value;
    const card = id && document.querySelector('.cg-cake-card[data-id="' + id + '"]');
    if (card) showPickedCake(card.dataset);
})();
['giftSize'].forEach(function (id) { document.getElementById(id).addEventListener('change', calcGift); });
// Don nhap da co hoa/qua trong danh sach -> dien san card "Hoa qua da chon"
(function () {
    const sel = document.getElementById('selGiftId');
    const card = sel.value && document.querySelector('.cg-gift-card[data-id="' + sel.value + '"]');
    if (!card) return;
    sel.value = '';
    showPickedGift(card.dataset);
})();
calcCake();
calcGift();

// ---- Loc nhanh bang pill: loc ngay tren danh sach da tai. Neu may chu da loc san 1 tieu chi ma khach doi gia tri
// -> gui form loc (giu ngan sach / sap xep) de lay lai danh sach tu may chu.
(function () {
    const box = document.getElementById('cgPills');
    if (!box) return;
    const INPUT = { category: 'cgCategorySelect', flavor: 'cgFlavorInput', size: 'cgSizeInput' };
    const server = { category: box.dataset.serverCategory || '', flavor: box.dataset.serverFlavor || '', size: box.dataset.serverSize || '' };
    const state = Object.assign({}, server);
    function apply() {
        const cards = Array.from(document.querySelectorAll('#cgCakeGrid .cg-cake-card'));
        let shown = 0;
        cards.forEach(function (c) {
            const d = c.dataset;
            const ok = (!state.category || d.category === state.category)
                && (!state.flavor || (d.flavor || '').toLowerCase().indexOf(state.flavor.toLowerCase()) >= 0)
                && (!state.size || cakeSizes(d.size).indexOf(state.size) >= 0);
            c.hidden = !ok;
            if (ok) shown++;
        });
        document.getElementById('cgCakeCount').textContent = shown;
        document.getElementById('cgCakeEmpty').hidden = shown > 0 || cards.length === 0;
        box.querySelectorAll('.cg-pill').forEach(function (p) {
            const on = state[p.dataset.dim] === p.dataset.value;
            p.classList.toggle('active', on);
            p.setAttribute('aria-pressed', on ? 'true' : 'false');
        });
    }
    function set(dim, value) {
        state[dim] = value;
        document.getElementById(INPUT[dim]).value = value;
        if (server[dim] && value !== server[dim]) { document.getElementById(INPUT[dim]).form.submit(); return; }
        apply();
        if (dim === 'category' && value === 'CUSTOM') focusCustomCake();
    }
    box.querySelectorAll('.cg-pill').forEach(function (p) {
        p.addEventListener('click', function () { set(p.dataset.dim, state[p.dataset.dim] === p.dataset.value ? '' : p.dataset.value); });
    });
    document.getElementById('cgCategorySelect').addEventListener('change', function (e) { set('category', e.target.value); });
    apply();
})();

function focusCustomCake() {
    const card = document.getElementById('customCakeCard');
    if (!card) return;
    switchCakeGiftTab('cake');
    card.scrollIntoView({ behavior: 'smooth', block: 'start' });
    card.classList.add('is-highlight');
    clearTimeout(card._hl);
    card._hl = setTimeout(function () { card.classList.remove('is-highlight'); }, 1800);
}

// ---- Form banh thiet ke rieng: tam tinh gia (server tinh lai khi luu) + dua gio mac dinh vao khung gio ngoi
(function () {
    const form = document.getElementById('customCakeForm');
    if (!form) return;
    const base = Number(form.dataset.base || 0);
    function calc() {
        const sizeOpt = document.getElementById('ccSize').selectedOptions[0];
        const to = sizeOpt ? sizeOpt.value : null;
        const cake = base + (to && SIZE_FEE[to] !== undefined ? SIZE_FEE[to] : 0);
        const cOpt = document.getElementById('ccCandle').selectedOptions[0];
        const candle = cOpt ? Number(cOpt.dataset.fee || 0) : 0;
        document.getElementById('ccBase').textContent = vnd(cake);
        document.getElementById('ccCandleRow').hidden = candle === 0;
        document.getElementById('ccCandleFee').textContent = '+' + vnd(candle);
        document.getElementById('ccTotal').textContent = vnd(cake + candle);
    }
    ['ccSize', 'ccCandle'].forEach(function (id) { document.getElementById(id).addEventListener('change', calc); });
    calc();
    function addMin(hm, m) {
        const p = hm.split(':'), t = (Number(p[0]) * 60 + Number(p[1]) + m) % 1440;
        return String(Math.floor(t / 60)).padStart(2, '0') + ':' + String(t % 60).padStart(2, '0');
    }
    form.querySelectorAll('.js-cc-time').forEach(function (t) {
        // Chi kep khi khung gio khong vat qua nua dem (input time khong ho tro min > max); server van kiem tra
        if (!t.min || !t.max || t.max <= t.min) { t.removeAttribute('min'); t.removeAttribute('max'); return; }
        if (t.value < t.min || t.value > t.max) {
            const want = addMin(t.min, Number(t.dataset.offset || 60));
            t.value = want <= t.max ? want : t.min;
        }
    });
})();

if (new URLSearchParams(location.search).get('tab') === 'gifts') switchCakeGiftTab('gift');
</script>
<script src="${ctx}/assets/js/menu-picker.js?v=20261215k"></script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
