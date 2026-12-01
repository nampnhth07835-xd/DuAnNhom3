<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 22px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-cake-candles"></i> Ngọt ngào &amp; Tinh tế</div>
                <h1 class="section-title mb-0">Bánh Sự kiện, Hoa tươi &amp; Quà tặng</h1>
                <p class="section-subtitle">Chọn bánh kèm lời viết tay, loại nến, hẹn giờ mang bánh bất ngờ và đặt bó hoa tươi cùng thiệp chúc mừng.</p>
            </div>
            <div class="flex flex-wrap gap-sm" style="align-items: center;">
                <button type="button" id="btnTabCake" class="btn btn-primary btn-sm" onclick="switchCakeGiftTab('cake')">
                    <i class="fa-solid fa-cake-candles"></i> Bánh sự kiện (${cakes.size()})
                </button>
                <button type="button" id="btnTabGift" class="btn btn-outline btn-sm" onclick="switchCakeGiftTab('gift')">
                    <i class="fa-solid fa-gift"></i> Hoa tươi &amp; Quà tặng (${gifts.size()})
                </button>
                <c:if test="${draft.hasCakeSelection()}">
                    <span class="badge badge-success">Bánh: <fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ</span>
                </c:if>
                <c:if test="${draft.hasGiftSelection()}">
                    <span class="badge badge-gold">Hoa/Quà: <fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ</span>
                </c:if>
            </div>
        </div>

        <!-- Filter Bar -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/cakes-gifts" class="grid grid-4" style="gap: 12px; align-items: end;">
                    <div>
                        <label class="form-label">Loại bánh</label>
                        <select name="cakeCategory" class="form-select">
                            <option value="">Tất cả loại bánh</option>
                            <option value="ANNIVERSARY" ${cakeCategory == 'ANNIVERSARY' ? 'selected' : ''}>Kỷ niệm (ANNIVERSARY)</option>
                            <option value="VALENTINE" ${cakeCategory == 'VALENTINE' ? 'selected' : ''}>Valentine</option>
                            <option value="BIRTHDAY" ${cakeCategory == 'BIRTHDAY' ? 'selected' : ''}>Sinh nhật (BIRTHDAY)</option>
                            <option value="CUSTOM" ${cakeCategory == 'CUSTOM' ? 'selected' : ''}>Thiết kế riêng (CUSTOM)</option>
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
        <div id="cakesTabPanel" class="grid grid-2 mb-3" style="grid-template-columns: 1.25fr 0.75fr; align-items: start;">
            <div>
                <h2 class="mb-2" style="font-size: 1.45rem;">1. Danh mục Bánh sự kiện (${cakes.size()})</h2>
                <div class="grid grid-2" style="gap: 16px;">
                    <c:forEach var="c" items="${cakes}">
                        <div class="card card-hover" style="border-width: 2px; border-color: ${draft.cakeId == c.cakeId ? 'var(--color-primary)' : 'var(--color-border)'};">
                            <div style="height: 135px; background: linear-gradient(135deg, #6A1833, #C8A26A); position: relative;">
                                <c:if test="${not empty c.imageUrl}">
                                    <img src="${ctx}${c.imageUrl}" alt="<c:out value='${c.cakeName}'/>"
                                         style="width: 100%; height: 100%; object-fit: cover;" onerror="this.style.display='none';">
                                </c:if>
                                <span class="badge badge-gold" style="position: absolute; top: 10px; left: 10px;"><c:out value="${c.category}"/></span>
                            </div>
                            <div class="card-body" style="padding: 16px;">
                                <h4 class="mb-1"><c:out value="${c.cakeName}"/></h4>
                                <div class="text-muted" style="font-size: 0.82rem; margin-bottom: 10px;">
                                    Vị: <strong><c:out value="${c.flavor}"/></strong> · Cỡ: <strong><c:out value="${c.size}"/></strong>
                                </div>
                                <div class="flex-between">
                                    <strong style="color: var(--color-primary);">
                                        <fmt:formatNumber value="${c.basePrice}" type="number" groupingUsed="true"/> đ
                                    </strong>
                                    <button type="button" class="btn btn-outline btn-sm"
                                            data-id="${c.cakeId}" data-name="<c:out value='${c.cakeName}'/>"
                                            onclick="selectCake(this)">Chọn bánh</button>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </div>

            <!-- Cake Customization Form -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Tùy chỉnh Bánh bất ngờ</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}/cakes-gifts" enctype="multipart/form-data">
                        <input type="hidden" name="action" value="saveCake">

                        <div class="form-group">
                            <label class="form-label">Mẫu bánh đã chọn <span class="required">*</span></label>
                            <select id="selCakeId" name="cakeId" class="form-select" required>
                                <option value="">-- Chọn mẫu bánh --</option>
                                <c:forEach var="c" items="${cakes}">
                                    <option value="${c.cakeId}" ${draft.cakeId == c.cakeId ? 'selected' : ''}>
                                        <c:out value="${c.cakeName}"/> (<c:out value="${c.size}"/>) — <fmt:formatNumber value="${c.basePrice}" type="number" groupingUsed="true"/>đ
                                    </option>
                                </c:forEach>
                            </select>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Nội dung chữ viết trên bánh</label>
                            <input name="cakeWrittenText" type="text" maxlength="100" class="form-control"
                                   value="<c:out value='${draft.cakeWrittenText}'/>" placeholder="VD: Happy Anniversary My Love">
                        </div>

                        <div class="grid grid-2" style="gap: 10px;">
                            <div class="form-group">
                                <label class="form-label">Loại nến</label>
                                <select name="candleType" class="form-select">
                                    <option value="Nến trái tim" ${draft.candleType == 'Nến trái tim' ? 'selected' : ''}>Nến trái tim</option>
                                    <option value="Nến số" ${draft.candleType == 'Nến số' ? 'selected' : ''}>Nến số tuổi / số năm</option>
                                    <option value="Nến pháo sáng" ${draft.candleType == 'Nến pháo sáng' ? 'selected' : ''}>Nến pháo sáng</option>
                                    <option value="Nến điện tử" ${draft.candleType == 'Nến điện tử' ? 'selected' : ''}>Nến điện tử</option>
                                    <option value="Nến thường" ${draft.candleType == 'Nến thường' ? 'selected' : ''}>Nến thường</option>
                                </select>
                            </div>
                            <div class="form-group">
                                <label class="form-label">Giờ mang bánh bất ngờ</label>
                                <input name="surpriseServingTime" type="time" class="form-control" value="<c:out value='${draft.cakeSurpriseServingTime}'/>">
                            </div>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Tải ảnh mẫu bánh mong muốn (nếu có)</label>
                            <input name="cakeRefImage" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                        </div>

                        <button type="submit" class="btn btn-primary w-full">
                            <i class="fa-solid fa-cake-candles"></i> Thêm Bánh vào Đơn đặt bàn
                        </button>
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

        <!-- SECTION 2: FLOWERS & GIFTS -->
        <div id="giftsTabPanel" class="grid grid-2" style="grid-template-columns: 1.25fr 0.75fr; align-items: start; display: none;">
            <div>
                <h2 class="mb-2" style="font-size: 1.45rem;">2. Hoa tươi &amp; Quà tặng đi kèm (${gifts.size()})</h2>
                <div class="grid grid-2" style="gap: 16px;">
                    <c:forEach var="g" items="${gifts}">
                        <div class="card card-hover" style="border-width: 2px; border-color: ${draft.giftId == g.giftId ? 'var(--color-primary)' : 'var(--color-border)'};">
                            <div class="card-body" style="padding: 16px;">
                                <span class="badge badge-primary mb-1"><c:out value="${g.category}"/></span>
                                <h4 class="mb-1"><c:out value="${g.giftName}"/></h4>
                                <p class="text-muted" style="font-size: 0.84rem; margin-bottom: 12px;"><c:out value="${g.description}"/></p>
                                <div class="flex-between">
                                    <strong style="color: var(--color-primary);">
                                        <fmt:formatNumber value="${g.price}" type="number" groupingUsed="true"/> đ
                                    </strong>
                                    <button type="button" class="btn btn-outline btn-sm" data-id="${g.giftId}" onclick="selectGift(this)">Chọn quà</button>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </div>

            <!-- Gift Card & Delivery Spot Form -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Viết Thiệp &amp; Hẹn giờ trao quà</h3></div>
                <div class="card-body">
                    <form method="post" action="${ctx}/cakes-gifts">
                        <input type="hidden" name="action" value="saveGift">

                        <div class="form-group">
                            <label class="form-label">Hoa / Quà tặng chọn kèm <span class="required">*</span></label>
                            <select id="selGiftId" name="giftId" class="form-select" required>
                                <option value="">-- Chọn hoa / quà tặng --</option>
                                <c:forEach var="g" items="${gifts}">
                                    <option value="${g.giftId}" ${draft.giftId == g.giftId ? 'selected' : ''}>
                                        <c:out value="${g.giftName}"/> — <fmt:formatNumber value="${g.price}" type="number" groupingUsed="true"/>đ
                                    </option>
                                </c:forEach>
                            </select>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Nội dung thiệp chúc mừng viết tay</label>
                            <textarea name="cardMessage" rows="3" class="form-textarea"
                                      placeholder="Gửi người thương những lời ngọt ngào nhất..."><c:out value="${draft.giftCardMessage}"/></textarea>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Thời điểm nhân viên trao hoa / quà</label>
                            <input name="deliveryTimeSpot" type="time" class="form-control" value="<c:out value='${draft.giftDeliveryTimeSpot}'/>">
                        </div>

                        <div style="display: grid; gap: 10px;">
                            <button type="submit" class="btn btn-primary w-full">
                                <i class="fa-solid fa-gift"></i> Thêm Hoa/Quà vào Đơn đặt bàn
                            </button>
                            <button type="submit" name="goCheckout" value="1" class="btn btn-gold w-full">
                                Lưu &amp; Đi tới Đặt bàn ngay &rarr;
                            </button>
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
    </div>
</main>

<script>
function selectCake(btn) {
    const sel = document.getElementById('selCakeId');
    if (sel) { sel.value = btn.dataset.id; sel.focus(); }
}
function selectGift(btn) {
    const sel = document.getElementById('selGiftId');
    if (sel) { sel.value = btn.dataset.id; sel.focus(); }
}
function switchCakeGiftTab(tab) {
    const cPanel = document.getElementById('cakesTabPanel');
    const gPanel = document.getElementById('giftsTabPanel');
    const cBtn = document.getElementById('btnTabCake');
    const gBtn = document.getElementById('btnTabGift');
    if (!cPanel || !gPanel || !cBtn || !gBtn) return;
    const isCake = tab === 'cake';
    cPanel.style.display = isCake ? 'grid' : 'none';
    gPanel.style.display = isCake ? 'none' : 'grid';
    cBtn.className = 'btn btn-sm ' + (isCake ? 'btn-primary' : 'btn-outline');
    gBtn.className = 'btn btn-sm ' + (!isCake ? 'btn-primary' : 'btn-outline');
}
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
