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
                <button type="button" id="btnTabCakes" class="btn btn-primary btn-sm" style="border-radius: 999px;" onclick="switchCakeGiftTab('cakes')">
                    <i class="fa-solid fa-cake-candles"></i> Bánh sự kiện (${cakes.size()})
                </button>
                <button type="button" id="btnTabGifts" class="btn btn-outline btn-sm" style="border-radius: 999px;" onclick="switchCakeGiftTab('gifts')">
                    <i class="fa-solid fa-gift"></i> Hoa tươi &amp; Quà tặng (${gifts.size()})
                </button>
            </div>
            <div class="flex gap-sm">
                <button type="button" class="btn btn-primary btn-sm" onclick="openCakeModal()"><i class="fa-solid fa-plus"></i> Thêm Bánh kem</button>
                <button type="button" class="btn btn-gold btn-sm" onclick="openGiftModal()"><i class="fa-solid fa-plus"></i> Thêm Hoa / Quà tặng</button>
            </div>
        </div>

        <!-- Cakes Tab Panel (Catalog + Scheduled Orders) -->
        <div id="tabPanelCakes">
            <div class="card mb-3">
                <div class="card-header"><h3 class="mb-0">Danh mục Bánh sự kiện (${cakes.size()})</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead><tr><th>Bánh</th><th>Hương vị / Cỡ</th><th>Giá</th><th style="text-align: right;">Thao tác</th></tr></thead>
                        <tbody>
                            <c:forEach var="c" items="${cakes}">
                                <tr>
                                    <td>
                                        <strong><c:out value="${c.cakeName}"/></strong>
                                        <div><span class="badge badge-gold"><c:out value="${c.category}"/></span></div>
                                    </td>
                                    <td><c:out value="${c.flavor}"/> · <c:out value="${c.size}"/></td>
                                    <td style="white-space: nowrap;"><fmt:formatNumber value="${c.basePrice}" type="number" groupingUsed="true"/> đ</td>
                                    <td style="text-align: right; white-space: nowrap;">
                                        <button type="button" class="btn btn-ghost btn-sm"
                                                data-id="${c.cakeId}" data-name="<c:out value='${c.cakeName}'/>"
                                                data-cat="<c:out value='${c.category}'/>" data-flavor="<c:out value='${c.flavor}'/>"
                                                data-size="<c:out value='${c.size}'/>" data-price="${c.basePrice}"
                                                data-img="<c:out value='${c.imageUrl}'/>"
                                                onclick="editCakeFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                        <form method="post" action="${ctx}/admin/cakes" style="display: inline;" onsubmit="return confirm('Xóa mẫu bánh này?');">
                                            <input type="hidden" name="action" value="deleteCake">
                                            <input type="hidden" name="cakeId" value="${c.cakeId}">
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                        </form>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h3 class="mb-0">Lịch phục vụ Bánh bất ngờ (${cakeOrders.size()})</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead><tr><th>Booking &amp; Bánh</th><th>Chữ viết &amp; Giờ mang ra</th></tr></thead>
                        <tbody>
                            <c:forEach var="co" items="${cakeOrders}">
                                <tr>
                                    <td>
                                        <strong><c:out value="${co.bookingCode}"/></strong> · <c:out value="${co.cakeName}"/>
                                        <div class="text-muted" style="font-size: 0.78rem;">Nến: <c:out value="${co.candleType}"/> · <c:out value="${co.bookingDate}"/></div>
                                    </td>
                                    <td>
                                        <form method="post" action="${ctx}/admin/cakes" class="flex flex-wrap gap-sm" style="align-items: center;">
                                            <input type="hidden" name="action" value="updateCakeOrder">
                                            <input type="hidden" name="cakeOrderId" value="${co.cakeOrderId}">
                                            <input type="text" name="customWrittenText" class="form-control" style="flex: 1; min-width: 140px; padding: 6px;" value="<c:out value='${co.customWrittenText}'/>">
                                            <input type="time" name="surpriseServingTime" class="form-control" style="width: 115px; padding: 6px;" value="<c:out value='${co.surpriseServingTime}'/>">
                                            <button type="submit" class="btn btn-primary btn-sm">Lưu</button>
                                        </form>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>

        <!-- Gifts Tab Panel (Catalog + Scheduled Orders) -->
        <div id="tabPanelGifts" style="display: none;">
            <div class="card mb-3">
                <div class="card-header"><h3 class="mb-0">Danh mục Hoa &amp; Quà tặng (${gifts.size()})</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead><tr><th>Hoa / Quà</th><th>Nhóm</th><th>Giá</th><th style="text-align: right;">Thao tác</th></tr></thead>
                        <tbody>
                            <c:forEach var="g" items="${gifts}">
                                <tr>
                                    <td>
                                        <strong><c:out value="${g.giftName}"/></strong>
                                        <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${g.description}"/></div>
                                    </td>
                                    <td><span class="badge badge-primary"><c:out value="${g.category}"/></span></td>
                                    <td style="white-space: nowrap;"><fmt:formatNumber value="${g.price}" type="number" groupingUsed="true"/> đ</td>
                                    <td style="text-align: right; white-space: nowrap;">
                                        <button type="button" class="btn btn-ghost btn-sm"
                                                data-id="${g.giftId}" data-name="<c:out value='${g.giftName}'/>"
                                                data-cat="<c:out value='${g.category}'/>" data-desc="<c:out value='${g.description}'/>"
                                                data-price="${g.price}" data-img="<c:out value='${g.imageUrl}'/>"
                                                onclick="editGiftFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                        <form method="post" action="${ctx}/admin/cakes" style="display: inline;" onsubmit="return confirm('Xóa hoa/quà này?');">
                                            <input type="hidden" name="action" value="deleteGift">
                                            <input type="hidden" name="giftId" value="${g.giftId}">
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                        </form>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h3 class="mb-0">Lịch trao Hoa &amp; Thiệp (${giftOrders.size()})</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead><tr><th>Booking &amp; Quà</th><th>Thiệp &amp; Giờ trao</th></tr></thead>
                        <tbody>
                            <c:forEach var="go" items="${giftOrders}">
                                <tr>
                                    <td>
                                        <strong><c:out value="${go.bookingCode}"/></strong> · <c:out value="${go.giftName}"/>
                                        <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${go.bookerName}"/> · <c:out value="${go.bookingDate}"/></div>
                                    </td>
                                    <td>
                                        <form method="post" action="${ctx}/admin/cakes" class="flex flex-wrap gap-sm" style="align-items: center;">
                                            <input type="hidden" name="action" value="updateGiftOrder">
                                            <input type="hidden" name="giftOrderId" value="${go.giftOrderId}">
                                            <input type="text" name="cardMessageContent" class="form-control" style="flex: 1; min-width: 140px; padding: 6px;" value="<c:out value='${go.cardMessageContent}'/>">
                                            <input type="time" name="deliveryTimeSpot" class="form-control" style="width: 115px; padding: 6px;" value="<c:out value='${go.deliveryTimeSpot}'/>">
                                            <button type="submit" class="btn btn-primary btn-sm">Lưu</button>
                                        </form>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </main>
</div>

<!-- Cake Modal -->
<div id="cakeModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="cakeModalTitle" class="mb-0">Thêm Bánh sự kiện</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/cakes" enctype="multipart/form-data" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveCake">
            <input type="hidden" id="mCakeId" name="cakeId" value="0">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên bánh <span class="required">*</span></label>
                    <input id="mCakeName" name="cakeName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="grid grid-3" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Loại bánh</label>
                        <select id="mCakeCat" name="category" class="form-select">
                            <option value="ANNIVERSARY">ANNIVERSARY</option>
                            <option value="VALENTINE">VALENTINE</option>
                            <option value="BIRTHDAY">BIRTHDAY</option>
                            <option value="CUSTOM">CUSTOM</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Hương vị <span class="required">*</span></label>
                        <input id="mCakeFlavor" name="flavor" type="text" class="form-control" data-rules="required">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Kích thước <span class="required">*</span></label>
                        <input id="mCakeSize" name="size" type="text" class="form-control" data-rules="required" placeholder="16cm">
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group mb-0">
                        <label class="form-label">Giá bán (VNĐ) <span class="required">*</span></label>
                        <input id="mCakePrice" name="basePrice" type="number" step="10000" class="form-control" data-rules="required|positive">
                    </div>
                    <div class="form-group mb-0">
                        <label class="form-label">Ảnh bánh</label>
                        <input name="imageFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                        <input type="hidden" id="mCakeImg" name="imageUrl">
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu bánh</button>
            </div>
        </form>
    </div>
</div>

<!-- Gift Modal -->
<div id="giftModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="giftModalTitle" class="mb-0">Thêm Hoa / Quà tặng</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/cakes" enctype="multipart/form-data" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveGift">
            <input type="hidden" id="mGiftId" name="giftId" value="0">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên hoa / quà <span class="required">*</span></label>
                    <input id="mGiftName" name="giftName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Nhóm</label>
                        <select id="mGiftCat" name="category" class="form-select">
                            <option value="FLOWER_BOUQUET">FLOWER_BOUQUET</option>
                            <option value="ROSE_BOX">ROSE_BOX</option>
                            <option value="GIFT_BOX">GIFT_BOX</option>
                            <option value="CARD">CARD</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giá bán (VNĐ) <span class="required">*</span></label>
                        <input id="mGiftPrice" name="price" type="number" step="10000" class="form-control" data-rules="required|positive">
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Mô tả</label>
                    <textarea id="mGiftDesc" name="description" rows="2" class="form-textarea"></textarea>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Ảnh minh họa</label>
                    <input name="imageFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                    <input type="hidden" id="mGiftImg" name="imageUrl">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu quà tặng</button>
            </div>
        </form>
    </div>
</div>

<script>
function openCakeModal() {
    document.getElementById('cakeModalTitle').textContent = 'Thêm Bánh sự kiện';
    document.getElementById('mCakeId').value = '0';
    document.getElementById('mCakeName').value = '';
    document.getElementById('mCakeFlavor').value = '';
    document.getElementById('mCakeSize').value = '16cm';
    document.getElementById('mCakePrice').value = '450000';
    document.getElementById('mCakeImg').value = '';
    App.openModal('cakeModal');
}
function editCakeFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('cakeModalTitle').textContent = 'Cập nhật Bánh #' + d.id;
    document.getElementById('mCakeId').value = d.id;
    document.getElementById('mCakeName').value = d.name || '';
    document.getElementById('mCakeCat').value = d.cat || 'ANNIVERSARY';
    document.getElementById('mCakeFlavor').value = d.flavor || '';
    document.getElementById('mCakeSize').value = d.size || '';
    document.getElementById('mCakePrice').value = d.price || '0';
    document.getElementById('mCakeImg').value = d.img || '';
    App.openModal('cakeModal');
}
function openGiftModal() {
    document.getElementById('giftModalTitle').textContent = 'Thêm Hoa / Quà tặng';
    document.getElementById('mGiftId').value = '0';
    document.getElementById('mGiftName').value = '';
    document.getElementById('mGiftDesc').value = '';
    document.getElementById('mGiftPrice').value = '500000';
    document.getElementById('mGiftImg').value = '';
    App.openModal('giftModal');
}
function editGiftFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('giftModalTitle').textContent = 'Cập nhật Hoa/Quà #' + d.id;
    document.getElementById('mGiftId').value = d.id;
    document.getElementById('mGiftName').value = d.name || '';
    document.getElementById('mGiftCat').value = d.cat || 'FLOWER_BOUQUET';
    document.getElementById('mGiftDesc').value = d.desc || '';
    document.getElementById('mGiftPrice').value = d.price || '0';
    document.getElementById('mGiftImg').value = d.img || '';
    App.openModal('giftModal');
}
function switchCakeGiftTab(tab) {
    const isCakes = tab !== 'gifts';
    const pCakes = document.getElementById('tabPanelCakes');
    const pGifts = document.getElementById('tabPanelGifts');
    const bCakes = document.getElementById('btnTabCakes');
    const bGifts = document.getElementById('btnTabGifts');
    if (pCakes) pCakes.style.display = isCakes ? '' : 'none';
    if (pGifts) pGifts.style.display = isCakes ? 'none' : '';
    if (bCakes) { bCakes.className = 'btn btn-sm ' + (isCakes ? 'btn-primary' : 'btn-outline'); }
    if (bGifts) { bGifts.className = 'btn btn-sm ' + (isCakes ? 'btn-outline' : 'btn-primary'); }
    try { sessionStorage.setItem('adminCakesGiftsTab', tab); } catch (e) {}
}
(function () {
    try {
        const saved = sessionStorage.getItem('adminCakesGiftsTab');
        if (saved === 'gifts') switchCakeGiftTab('gifts');
    } catch (e) {}
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
