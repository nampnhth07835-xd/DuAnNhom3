<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="mb-2">
            <a href="${ctx}/home" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Trang chủ
            </a>
        </div>

        <!-- Live Table Status Summary -->
        <c:set var="availCnt" value="0"/>
        <c:set var="holdCnt" value="0"/>
        <c:set var="bookedCnt" value="0"/>
        <c:set var="blockedCnt" value="0"/>
        <c:forEach var="tb" items="${tables}">
            <c:choose>
                <c:when test="${tb.currentSlotStatus == 'AVAILABLE'}"><c:set var="availCnt" value="${availCnt + 1}"/></c:when>
                <c:when test="${tb.currentSlotStatus == 'HOLD_TEMPORARY'}"><c:set var="holdCnt" value="${holdCnt + 1}"/></c:when>
                <c:when test="${tb.currentSlotStatus == 'BOOKED'}"><c:set var="bookedCnt" value="${bookedCnt + 1}"/></c:when>
                <c:otherwise><c:set var="blockedCnt" value="${blockedCnt + 1}"/></c:otherwise>
            </c:choose>
        </c:forEach>
        <div class="grid grid-4 mb-3" style="gap: 14px;">
            <div class="card">
                <div class="card-body" style="padding: 16px 18px;">
                    <div class="text-muted" style="font-size: 0.78rem; font-weight: 600;">Bàn còn trống</div>
                    <strong id="availableCountLabel" style="font-size: 1.45rem; color: var(--color-success);">${availCnt} bàn</strong>
                </div>
            </div>
            <div class="card">
                <div class="card-body" style="padding: 16px 18px;">
                    <div class="text-muted" style="font-size: 0.78rem; font-weight: 600;">Đang giữ chỗ tạm</div>
                    <strong style="font-size: 1.45rem; color: var(--color-warning);">${holdCnt} bàn</strong>
                </div>
            </div>
            <div class="card">
                <div class="card-body" style="padding: 16px 18px;">
                    <div class="text-muted" style="font-size: 0.78rem; font-weight: 600;">Bàn đã đặt</div>
                    <strong style="font-size: 1.45rem; color: var(--color-danger);">${bookedCnt} bàn</strong>
                </div>
            </div>
            <div class="card">
                <div class="card-body" style="padding: 16px 18px;">
                    <div class="text-muted" style="font-size: 0.78rem; font-weight: 600;">Tổng số bàn · Khóa</div>
                    <strong style="font-size: 1.45rem; color: var(--color-text);">${tables.size()} bàn <span class="text-muted" style="font-size: 0.85rem; font-weight: 500;">(${blockedCnt} khóa)</span></strong>
                </div>
            </div>
        </div>

        <!-- INTERACTIVE TABLE FLOOR PLAN & AVAILABILITY CHECKER -->
        <section id="floorPlanSection" class="card mb-3">
            <div class="card-header flex-wrap">
                <div>
                    <h2 class="mb-0" style="font-size: 1.45rem;">Sơ đồ bàn &amp; kiểm tra trống theo khung giờ</h2>
                    <div class="text-muted" style="font-size: 0.86rem;">Chọn ngày hẹn, ca phục vụ và vị trí bàn yêu thích để giữ chỗ tạm thời hoặc đặt ngay.</div>
                </div>
                <div class="flex flex-wrap gap-sm" style="font-size: 0.78rem;">
                    <span class="badge badge-success">Trống</span>
                    <span class="badge badge-warning">Đang giữ chỗ</span>
                    <span class="badge badge-primary">Đã đặt</span>
                    <span class="badge badge-neutral">Bảo trì</span>
                </div>
            </div>

            <div class="card-body">
                <!-- Slot & Table Filter Form -->
                <form method="get" action="${ctx}/restaurants/detail" class="grid mb-3" style="grid-template-columns: 1fr 1.2fr 1.2fr 1.3fr auto; gap: 12px; align-items: end;">
                    <input type="hidden" name="id" value="${restaurant.restaurantId}">

                    <div>
                        <label class="form-label" for="planDate">Ngày hẹn hò</label>
                        <input id="planDate" name="bookingDate" type="date" class="form-control"
                               min="<c:out value='${todayDate}'/>" max="<c:out value='${maxDate}'/>" value="<c:out value='${selectedDate}'/>"
                               onchange="if (this.value && this.value < this.min) { App.toast('Không thể chọn ngày trong quá khứ.', 'error'); this.value = this.min; } else if (this.max && this.value > this.max) { App.toast('Chỉ được đặt trước tối đa đến ' + this.max + '.', 'error'); this.value = this.max; }">
                    </div>

                    <div>
                        <label class="form-label" for="planSlot">Khung giờ / ca phục vụ</label>
                        <select id="planSlot" name="slotId" class="form-select">
                            <c:forEach var="ts" items="${timeSlots}">
                                <option value="${ts.slotId}" data-surcharge="0" ${selectedSlotId == ts.slotId ? 'selected' : ''}>
                                    <c:out value="${ts.slotName}"/> (<c:out value="${ts.timeRangeLabel}"/>)
                                    <c:if test="${ts.slotSurcharge > 0}"> +<fmt:formatNumber value="${ts.slotSurcharge}" type="number" groupingUsed="true"/>đ</c:if>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div>
                        <label class="form-label" for="planArea">Lọc theo khu vực</label>
                        <select id="planArea" name="areaId" class="form-select" onchange="this.form.submit()">
                            <option value="">Tất cả khu vực (${areas.size()})</option>
                            <c:forEach var="a" items="${areas}">
                                <option value="${a.areaId}" ${areaIdFilter == a.areaId ? 'selected' : ''}>
                                    <c:out value="${a.areaName}"/> — <c:out value="${a.privacyLabel}"/>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div>
                        <label class="form-label" for="planSearch">Tìm bàn hoặc không gian</label>
                        <input id="planSearch" name="q" type="text" class="form-control"
                               value="<c:out value='${searchQuery}'/>" placeholder="VD: B01, Ban công, VIP...">
                    </div>

                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary" style="white-space: nowrap;">
                            <i class="fa-solid fa-magnifying-glass"></i> Tìm &amp; lọc
                        </button>
                    </div>
                </form>

                <!-- Visual Space Explorer: tang, khu vuc co anh that, chip tieu chi hen ho, the ban -->
                <div class="flex-between flex-wrap gap-sm mb-2">
                    <div class="text-muted" style="font-size: 0.84rem;">
                        <i class="fa-solid fa-hand-pointer" style="color: var(--color-primary);"></i> Chọn tầng, khu vực và tiêu chí hẹn hò, rồi bấm vào <strong>thẻ bàn</strong> để xem ảnh góc ngồi, giữ chỗ 15 phút hoặc đặt ngay.
                    </div>
                    <div class="flex gap-sm" style="align-items: center; font-size: 0.84rem;">
                        <label for="explorerGuests" style="margin: 0; white-space: nowrap; display: inline-flex; align-items: center; gap: 6px;">
                            <i class="fa-solid fa-user-group" style="color: var(--color-primary);"></i> Số khách
                        </label>
                        <input id="explorerGuests" type="number" min="1" max="30" value="2" data-no-hint class="form-control" style="width: 132px; min-height: 34px;">
                    </div>
                </div>
                <div id="guestSpaceExplorer" class="mb-3">
                    <div class="text-muted" style="font-size: 0.85rem;">Đang tải không gian nhà hàng...</div>
                </div>
            </div>
        </section>

    </div>
</main>

<!-- Customer SVG Table Detail & Quick Hold/Book Modal -->
<div id="guestTableModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 520px;">
        <div class="modal-header">
            <h3 id="gtmTitle" class="mb-0">Chi tiết bàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div class="modal-body">
            <div id="gtmPhotoWrap" style="display: none; height: 175px; border-radius: 10px; overflow: hidden; margin-bottom: 12px; background: var(--color-bg);">
                <img id="gtmPhoto" src="" alt="Ảnh góc bàn" style="width: 100%; height: 100%; object-fit: cover;">
            </div>
            <div class="flex-between mb-2">
                <strong id="gtmArea" style="color: var(--color-primary);"></strong>
                <span id="gtmStatusBadge" class="badge"></span>
            </div>
            <div id="gtmFeatures" class="flex flex-wrap gap-sm mb-2"></div>
            <p id="gtmDesc" class="text-muted mb-2" style="font-size: 0.88rem;"></p>
            <div class="grid grid-2" style="gap: 10px; padding: 10px 12px; background: var(--color-bg); border-radius: 10px; font-size: 0.88rem;">
                <div>Sức chứa: <strong id="gtmCapacity"></strong></div>
                <div>Phụ phí bàn: <strong id="gtmSurcharge" style="color: var(--color-primary);"></strong></div>
            </div>
            <div id="gtmHoldNote" class="text-muted mt-2" style="font-size: 0.82rem; display: none;"></div>
        </div>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
            <button type="button" id="gtmHoldBtn" class="btn btn-outline"><i class="fa-solid fa-hourglass-half"></i> Giữ chỗ 15p</button>
            <a id="gtmBookLink" href="#" class="btn btn-primary">Đặt bàn này &rarr;</a>
        </div>
    </div>
</div>

<script src="${ctx}/assets/js/floor-map.js?v=20261213d"></script>
<script>
const DETAIL_CTX = '${ctx}';
const DETAIL_REST_ID = '${restaurant.restaurantId}';
const DETAIL_SLOT_ID = '${selectedSlotId}';
const DETAIL_DATE = '<c:out value="${selectedDate}"/>';

const GUEST_MAP = ${empty guestMapJson ? '{"areas":[],"tables":[]}' : guestMapJson};
const SLOT_LABEL = { AVAILABLE: 'Còn trống', HOLD: 'Đang giữ chỗ', BOOKED: 'Đã đặt', BLOCKED: 'Tạm ngưng' };
let guestExplorer = null;

function bookUrl(tableId) {
    return DETAIL_CTX + '/booking/create?restaurantId=' + encodeURIComponent(DETAIL_REST_ID)
        + '&tableId=' + encodeURIComponent(tableId)
        + '&slotId=' + encodeURIComponent(DETAIL_SLOT_ID)
        + '&bookingDate=' + encodeURIComponent(DETAIL_DATE);
}

/* Modal xem anh goc ngoi + giu cho 15 phut + dat ban nay (t = du lieu the ban) */
function openGuestTableModal(t, status) {
    status = status || LiveFloorMap.tableStatus(t);
    const area = (GUEST_MAP.areas || []).find(a => String(a.areaId) === String(t.areaId)) || {};
    document.getElementById('gtmTitle').textContent = 'Bàn ' + t.tableNumber;
    document.getElementById('gtmArea').textContent = (t.areaName || 'Không gian chính') + (area.privacyLabel ? ' · ' + area.privacyLabel : '');

    const badge = document.getElementById('gtmStatusBadge');
    badge.textContent = SLOT_LABEL[status] || status;
    badge.className = 'badge ' + (status === 'AVAILABLE' ? 'badge-success' : (status === 'HOLD' ? 'badge-warning' : (status === 'BOOKED' ? 'badge-primary' : 'badge-neutral')));

    const photoWrap = document.getElementById('gtmPhotoWrap');
    const photoImg = document.getElementById('gtmPhoto');
    const photo = t.primaryPhotoUrl || area.coverImageUrl || GUEST_MAP.defaultImageUrl;
    if (photo) {
        photoImg.src = /^(https?:)?\/\//.test(photo) ? photo : (DETAIL_CTX + photo);
        photoWrap.style.display = 'block';
    } else {
        photoWrap.style.display = 'none';
    }

    const feats = [];
    if (t.isWindowSide) feats.push('<span class="badge badge-info">Cạnh cửa sổ</span>');
    if (t.hasCityView) feats.push('<span class="badge badge-gold">View thành phố</span>');
    if (t.hasCurtainDivider) feats.push('<span class="badge badge-primary">Có rèm riêng tư</span>');
    if (t.isQuietZone) feats.push('<span class="badge badge-success">Khu yên tĩnh</span>');
    document.getElementById('gtmFeatures').innerHTML = feats.join(' ');

    document.getElementById('gtmDesc').textContent = t.viewDescription || area.description || 'Bàn hẹn hò lãng mạn được sắp xếp riêng tư trong không gian nhà hàng.';
    document.getElementById('gtmCapacity').textContent = (t.capacity || 2) + ' khách';
    const sur = Number(t.surcharge || 0);
    document.getElementById('gtmSurcharge').textContent = sur > 0 ? (Math.round(sur).toLocaleString('vi-VN') + ' đ') : 'Miễn phí';

    const holdNote = document.getElementById('gtmHoldNote');
    const holdBtn = document.getElementById('gtmHoldBtn');
    const bookLink = document.getElementById('gtmBookLink');

    if (status === 'AVAILABLE' && DETAIL_SLOT_ID) {
        holdNote.style.display = 'none';
        holdBtn.style.display = 'inline-flex';
        holdBtn.disabled = false;
        holdBtn.onclick = async function () {
            holdBtn.disabled = true;
            try {
                const body = new URLSearchParams({ tableId: t.tableId, slotId: DETAIL_SLOT_ID, bookingDate: DETAIL_DATE });
                await App.fetchJson('/api/booking/hold', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                });
                t.currentSlotStatus = 'HOLD_TEMPORARY';
                badge.textContent = SLOT_LABEL.HOLD;
                badge.className = 'badge badge-warning';
                App.toast('Đã giữ tạm bàn ' + t.tableNumber + ' trong 15 phút! Bạn có thể bấm Đặt bàn ngay.', 'success');
                holdBtn.style.display = 'none';
                if (guestExplorer) guestExplorer.update(GUEST_MAP);
            } catch (err) {
                holdBtn.disabled = false;
                if (err.message && err.message !== 'Unauthorized') App.toast(err.message, 'error');
            }
        };
        bookLink.style.display = 'inline-flex';
        bookLink.href = bookUrl(t.tableId);
    } else if (status === 'HOLD') {
        holdNote.style.display = 'block';
        holdNote.textContent = 'Bàn đang được giữ chỗ tạm thời' + (t.holdExpiresAt ? (' đến ' + t.holdExpiresAt) : '') + '.';
        holdBtn.style.display = 'none';
        bookLink.style.display = 'inline-flex';
        bookLink.href = bookUrl(t.tableId);
    } else {
        holdNote.style.display = 'block';
        holdNote.textContent = 'Bàn không khả dụng ở khung giờ này. Vui lòng chọn một bàn còn trống.';
        holdBtn.style.display = 'none';
        bookLink.style.display = 'none';
    }

    App.openModal('guestTableModal');
}

document.addEventListener('DOMContentLoaded', () => {
    const box = document.getElementById('guestSpaceExplorer');
    const guests = document.getElementById('explorerGuests');
    if (box && window.LiveFloorMap) {
        guestExplorer = LiveFloorMap.render(box, GUEST_MAP, {
            staffMode: false,
            ctx: DETAIL_CTX,
            guestCount: Number(guests ? guests.value : 2),
            onTableClick: function (t, status) { openGuestTableModal(t, status); return true; }
        });
        if (guests) {
            const syncGuests = () => guestExplorer.setGuestCount(Number(guests.value || 0));
            guests.addEventListener('input', syncGuests);
            guests.addEventListener('change', syncGuests);
        }
    }
});

document.addEventListener('DOMContentLoaded', () => {
    // Toggle Favorite
    const favBtn = document.getElementById('detailFavBtn');
    if (favBtn) {
        favBtn.addEventListener('click', async () => {
            const body = new URLSearchParams({ restaurantId: favBtn.dataset.restaurantId });
            try {
                const res = await App.fetchJson('/api/favorites/restaurant', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                });
                const isFav = res.data && res.data.favorited;
                favBtn.className = 'btn btn-sm ' + (isFav ? 'btn-primary' : 'btn-outline');
                favBtn.innerHTML = (isFav ? '<i class="fa-solid fa-heart"></i> <span>Đã yêu thích</span>' : '<i class="fa-regular fa-heart"></i> <span>Yêu thích</span>');
                App.toast(res.message, 'success');
            } catch (err) {}
        });
    }

    // Hold Table Temporarily (AJAX)
    document.querySelectorAll('.btn-hold-table').forEach(btn => {
        btn.addEventListener('click', async () => {
            const tableId = btn.dataset.tableId;
            const tableNumber = btn.dataset.tableNumber;
            const slotId = btn.dataset.slotId;
            const bookingDate = btn.dataset.bookingDate;

            btn.disabled = true;
            try {
                const body = new URLSearchParams({ tableId, slotId, bookingDate });
                const res = await App.fetchJson('/api/booking/hold', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: body.toString()
                });
                App.toast('Đã giữ tạm bàn ' + tableNumber + ' thành công! Bạn có thể tiếp tục đặt bàn ngay.', 'success');
                const badge = document.getElementById('tableStatusBadge-' + tableId);
                if (badge) {
                    badge.className = 'badge badge-warning';
                    badge.textContent = 'HOLD_TEMPORARY';
                }
                btn.textContent = 'Đã giữ chỗ';
            } catch (err) {
                btn.disabled = false;
                if (err.message && err.message !== 'Unauthorized') {
                    App.toast(err.message, 'error');
                }
            }
        });
    });
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
