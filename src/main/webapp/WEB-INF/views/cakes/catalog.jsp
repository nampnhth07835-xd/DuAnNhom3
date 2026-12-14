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
                    <div>
                        <label class="form-label">Loại bánh</label>
                        <select name="cakeCategory" class="form-select">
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
            </div>
        </div>

        <!-- SECTION 1: CAKES -->
        <div id="cakesTabPanel" class="mb-3">
            <div>
                <h2 class="mb-2" style="font-size: 1.45rem;">1. Danh mục bánh sự kiện</h2>
                <div class="grid grid-3" style="gap: 16px;">
                    <c:forEach var="c" items="${cakes}">
                        <c:set var="cImg" value="${c.imageUrl}"/>
                        <c:if test="${not empty cImg and not fn:startsWith(cImg, 'http') and not fn:startsWith(cImg, '//')}">
                            <c:set var="cImg" value="${ctx}${cImg}"/>
                        </c:if>
                        <div class="card card-hover hover-pick-card" style="overflow: hidden; display: flex; flex-direction: column; border-width: 2px; border-color: ${draft.cakeId == c.cakeId ? 'var(--color-primary)' : 'var(--color-border)'};">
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
                        <div class="card card-hover hover-pick-card" style="overflow: hidden; display: flex; flex-direction: column; border-width: 2px; border-color: ${draft.giftId == g.giftId ? 'var(--color-primary)' : 'var(--color-border)'};">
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
            <h3 class="mb-0"><i class="fa-solid fa-cake-candles"></i> Thiết kế riêng bánh</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body" id="cakeFormCard" style="max-height: 78vh; overflow-y: auto;">
            <form method="post" action="${ctx}/cakes-gifts" enctype="multipart/form-data" id="cakeForm" data-keep-draft>
                <input type="hidden" name="action" value="saveCake">
                <div class="form-group">
                    <label class="form-label">Mẫu bánh đã chọn <span class="required">*</span></label>
                    <select id="selCakeId" name="cakeId" class="form-select" required
                            data-card-picker data-ctx="${ctx}" data-icon="fa-cake-candles" data-none="-- Chọn mẫu bánh --">
                        <option value="">-- Chọn mẫu bánh --</option>
                        <c:forEach var="c" items="${cakes}">
                            <option value="${c.cakeId}" ${draft.cakeId == c.cakeId ? 'selected' : ''}
                                    data-img="<c:out value='${c.imageUrl}'/>"
                                    data-sub="<c:out value='${c.size}'/> · <c:out value='${c.flavor}'/>"
                                    data-base="<fmt:formatNumber value='${c.basePrice}' groupingUsed='false' maxFractionDigits='0'/>"
                                    data-size="<c:out value='${c.size}'/>" data-flavor="<c:out value='${c.flavor}'/>">
                                <c:out value="${c.cakeName}"/> — <fmt:formatNumber value="${c.basePrice}" type="number" groupingUsed="true"/>đ
                            </option>
                        </c:forEach>
                    </select>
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
            <h3 class="mb-0"><i class="fa-solid fa-gift"></i> Thiết kế riêng hoa &amp; quà</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body" id="giftFormCard" style="max-height: 78vh; overflow-y: auto;">
            <form method="post" action="${ctx}/cakes-gifts" id="giftForm" data-keep-draft>
                <input type="hidden" name="action" value="saveGift">
                <div class="form-group">
                    <label class="form-label">Hoa / quà tặng chọn kèm <span class="required">*</span></label>
                    <select id="selGiftId" name="giftId" class="form-select" required
                            data-card-picker data-ctx="${ctx}" data-icon="fa-gift" data-none="-- Chọn hoa / quà --">
                        <option value="">-- Chọn hoa / quà tặng --</option>
                        <c:forEach var="g" items="${gifts}">
                            <option value="${g.giftId}" ${draft.giftId == g.giftId ? 'selected' : ''}
                                    data-img="<c:out value='${g.imageUrl}'/>"
                                    data-base="<fmt:formatNumber value='${empty g.price ? 0 : g.price}' groupingUsed='false' maxFractionDigits='0'/>"
                                    data-category="<c:out value='${g.category}'/>">
                                <c:out value="${g.giftName}"/> — <fmt:formatNumber value="${g.price}" type="number" groupingUsed="true"/>đ
                            </option>
                        </c:forEach>
                    </select>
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
                    <label class="form-label">Nội dung thiệp chúc mừng viết tay</label>
                    <textarea name="cardMessage" rows="3" maxlength="500" class="form-textarea" placeholder="Gửi người thương những lời ngọt ngào nhất..."><c:out value="${draft.giftCardMessage}"/></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label">Thời điểm nhân viên trao hoa / quà</label>
                    <input name="deliveryTimeSpot" type="time" class="form-control" min="${stayStart}" max="${stayEnd}" value="<c:out value='${draft.giftDeliveryTimeSpot}'/>">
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
</style>

<script>
const RESIZABLE_GIFTS = ['FLOWER_BOUQUET', 'ROSE_BOX'];
const SIZE_FEE = {};
document.querySelectorAll('#cakeSize option[data-fee]').forEach(function (o) { SIZE_FEE[o.value] = Number(o.dataset.fee); });
function vnd(n) { return Math.round(n).toLocaleString('vi-VN') + ' đ'; }
function sizeKey(s) {
    if (!s) return null;
    const v = s.toLowerCase().replace(/\s+/g, '');
    if (v.indexOf('2tầng') >= 0 || v.indexOf('2tang') >= 0) return '2 tầng';
    for (const k of ['14cm', '16cm', '18cm']) if (v.indexOf(k) >= 0) return k;
    return null;
}
function calcCake() {
    const opt = document.getElementById('selCakeId').selectedOptions[0];
    if (!opt || !opt.value) { ['ckBase', 'ckTotal'].forEach(function (id) { document.getElementById(id).textContent = '—'; }); return; }
    const base = Number(opt.dataset.base || 0);
    const from = sizeKey(opt.dataset.size);
    const sizeSel = document.getElementById('cakeSize');
    let delta = 0;
    const canResize = from !== null;
    Array.from(sizeSel.options).forEach(function (o) { if (o.value) o.disabled = !canResize; });
    if (!canResize && sizeSel.value) sizeSel.value = '';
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
    if (!canResize) document.getElementById('ckNote').textContent = 'Mẫu này có cỡ "' + (opt.dataset.size || '') + '" nên không đổi cỡ được; muốn cỡ khác hãy đặt bánh thiết kế riêng.';
}
function calcGift() {
    const opt = document.getElementById('selGiftId').selectedOptions[0];
    const sizeSel = document.getElementById('giftSize');
    if (!opt || !opt.value) { ['gfBase', 'gfTotal'].forEach(function (id) { document.getElementById(id).textContent = '—'; }); return; }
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
    switchCakeGiftTab('cake');
    const sel = document.getElementById('selCakeId');
    if (sel) {
        sel.value = btn.dataset.id;
        sel.dispatchEvent(new Event('change', { bubbles: true }));
    }
    App.openModal('cakeCustomModal');
}
function selectGift(btn) {
    switchCakeGiftTab('gift');
    const sel = document.getElementById('selGiftId');
    if (sel) {
        sel.value = btn.dataset.id;
        sel.dispatchEvent(new Event('change', { bubbles: true }));
    }
    App.openModal('giftCustomModal');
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
    cBtn.className = 'btn btn-sm ' + (isCake ? 'btn-primary' : 'btn-outline');
    gBtn.className = 'btn btn-sm ' + (!isCake ? 'btn-primary' : 'btn-outline');
    const tabInp = document.getElementById('cgTabInput');
    if (tabInp) tabInp.value = isCake ? 'cakes' : 'gifts';
}
['selCakeId', 'cakeSize', 'candleType'].forEach(function (id) { document.getElementById(id).addEventListener('change', calcCake); });
['selGiftId', 'giftSize'].forEach(function (id) { document.getElementById(id).addEventListener('change', calcGift); });
calcCake();
calcGift();
if (new URLSearchParams(location.search).get('tab') === 'gifts') switchCakeGiftTab('gift');
</script>
<script src="${ctx}/assets/js/menu-picker.js?v=20261214d"></script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
