<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: khach dat hoa & qua tang kem thiep cho don dat ban da co (Hibernate). Servlet: controller/son/Booking_gift_ordersServlet --%>
<style>
    /* Thẻ quà tặng */
    .cake-card {
        border: none;
        border-radius: 15px;
        overflow: hidden;
        transition: 0.3s;
        background-color: #fff;
        box-shadow: 0 4px 14px rgba(0, 0, 0, 0.05);
    }

    /* Hiệu ứng khi di chuột */
    .cake-card:hover {
        transform: translateY(-5px);
        box-shadow: 0 8px 20px rgba(0, 0, 0, 0.12) !important;
    }

    /* Hình ảnh */
    .cake-img {
        height: 155px;
        flex: none;
        position: relative;
        overflow: hidden;
    }

    .cake-img img {
        width: 100%;
        height: 100%;
        object-fit: cover;
        object-position: center;
        display: block;
    }

    /* Tên quà tặng: tối đa 2 dòng, giữ cùng chiều cao để giá / nút thẳng hàng */
    .cake-title {
        font-size: 16px;
        font-weight: 700;
        color: #263238;
        line-height: 1.35;
        min-height: 2.7em;
        margin: 0 0 6px;
        display: -webkit-box;
        -webkit-line-clamp: 2;
        -webkit-box-orient: vertical;
        overflow: hidden;
    }

    /* Mô tả ngắn: 1 hàng, quá dài thì "..." (di chuột để xem đủ) */
    .cake-meta { display: flex; align-items: center; gap: 6px; color: #777; font-size: 13.5px; min-width: 0; }
    .cake-meta i { color: #9b4765; font-size: 12px; flex: none; }
    .cake-meta span { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }

    /* Giá quà tặng */
    .cake-price {
        display: flex;
        flex-direction: column;
        margin: 8px 0 12px;
    }

    .cake-price strong {
        font-size: 18px;
        color: #8b1e45;
    }

    /* Nút đẩy xuống đáy thẻ -> các thẻ cùng hàng cao bằng nhau, nút thẳng hàng */
    .btn-detail {
        margin-top: auto;
        width: 100%;
        height: 38px;
        display: inline-flex;
        align-items: center;
        justify-content: center;
        gap: 6px;
        white-space: nowrap;
        background-color: #8b1e45;
        color: white;
        border-radius: 8px;
    }

    .btn-detail:hover {
        background-color: #681431;
        color: white;
    }

    .btn-choice-pill {
        border: 1px solid #e6d5cf;
        background-color: #fffaf7;
        color: #3d2c31;
        border-radius: 999px;
        padding: 6px 14px;
        font-size: 13px;
        font-weight: 500;
        transition: all 0.2s ease;
        cursor: pointer;
    }

    .btn-choice-pill:hover {
        border-color: #881337;
        color: #881337;
        background-color: #fff5f7;
    }

    .btn-choice-pill.active {
        background-color: #881337;
        border-color: #881337;
        color: #ffffff;
        font-weight: 600;
    }
    .cake-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(230px, 1fr)); gap: 18px; }
    .cake-card { display: flex; flex-direction: column; height: 100%; }
    .cake-card .card-body { display: flex; flex-direction: column; flex: 1; padding: 14px; }
    .cake-img { background: #FAF5F6; }
    .gift-badge { position: absolute; top: 12px; left: 12px; background-color: #8b1e45; color: #fff; padding: 6px 10px; border-radius: 20px; font-size: 12px; font-weight: 600; }
    .pill-row { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
    .pill-row .pill-label { font-weight: 700; font-size: 13px; min-width: 100px; }
    .booking-picker { border: 2px solid #f0e6e1; background: #fffaf7; }
    .filter-grid { display: flex; gap: 12px; align-items: flex-end; flex-wrap: wrap; margin-bottom: 16px; }
    .filter-grid > div { flex: 1; min-width: 160px; }
    .lead-note { display: flex; gap: 8px; align-items: flex-start; background: #f6f1ff; border: 1px solid #e4dafb; color: #4c3a75; border-radius: 12px; padding: 10px 14px; margin-top: 10px; font-size: 0.88rem; }
    .lead-warn { display: flex; gap: 8px; align-items: flex-start; background: #fdecef; border: 1px solid #f9c6d1; color: #9f1239; border-radius: 12px; padding: 10px 14px; margin-top: 10px; font-size: 0.88rem; }
    .lead-note[hidden], .lead-warn[hidden], .form-group[hidden] { display: none; }
    .price-box { background: #fffaf7; border: 1px solid #f0e6e1; border-radius: 12px; padding: 12px 14px; font-size: 0.9rem; }
    .price-box .row-line { display: flex; justify-content: space-between; padding: 3px 0; }
    .price-box .row-line.total { border-top: 1px dashed #e6d5cf; margin-top: 6px; padding-top: 8px; font-weight: 700; color: #8b1e45; font-size: 1.02rem; }
    .form-row-2 { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }
    @media (max-width: 560px) { .form-row-2 { grid-template-columns: 1fr; } }
</style>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>
<main class="section-sm">
<div class="container">
    <div class="section-header" style="margin-bottom: 18px;">
        <div>
            <div class="section-eyebrow"><i class="fa-solid fa-gift"></i> Trao gửi yêu thương</div>
            <h1 class="section-title mb-0">Hoa tươi, quà tặng &amp; thiệp chúc mừng</h1>
            <p class="section-subtitle">Đặt bó hoa tươi hoặc hộp quà kèm thiệp viết tay, nhân viên trao tận bàn đúng giờ bạn hẹn.</p>
        </div>
        <a href="${ctx}/booking_cake_order/hien-thi${not empty selectedBookingId ? '?bookingId=' += selectedBookingId : ''}" class="btn btn-outline btn-sm"><i class="fa-solid fa-cake-candles"></i> Đặt bánh kem</a>
    </div>

    <div class="card booking-picker mb-3">
        <div class="card-body">
            <c:choose>
                <c:when test="${empty activeBookings}">
                    <div class="flex-between flex-wrap gap-sm">
                        <div>
                            <strong><i class="fa-regular fa-calendar-xmark"></i> Bạn chưa có đơn đặt bàn nào đang hiệu lực.</strong>
                            <div class="text-muted" style="font-size: 0.88rem;">Hoa &amp; quà được gắn vào một đơn đặt bàn (chờ cọc / đã xác nhận / đang dùng bữa). Hãy đặt bàn trước.</div>
                        </div>
                        <a href="${ctx}/booking/create" class="btn btn-primary btn-sm"><i class="fa-regular fa-calendar-check"></i> Đặt bàn ngay</a>
                    </div>
                </c:when>
                <c:otherwise>
                    <label class="form-label" for="bookingPicker"><i class="fa-solid fa-receipt"></i> Gắn hoa / quà vào đơn đặt bàn <span class="required">*</span></label>
                    <select id="bookingPicker" class="form-select">
                        <c:forEach var="b" items="${activeBookings}">
                            <option value="${b.bookingId}" ${b.hasGift ? 'disabled' : ''} ${b.bookingId == selectedBookingId ? 'selected' : ''}
                                    data-start="${b.startTime}" data-end="${b.endTime}" data-hours="${b.hoursUntil}">
                                <c:out value="${b.bookingCode}"/> — <c:out value="${b.bookingDateLabel}"/> lúc <c:out value="${b.startTime}"/><c:if test="${not empty b.tableNumber}"> · Bàn <c:out value="${b.tableNumber}"/></c:if><c:if test="${b.hasGift}"> (đã có hoa / quà)</c:if>
                            </option>
                        </c:forEach>
                    </select>
                    <div class="text-muted" style="font-size: 0.82rem; margin-top: 6px;">Mỗi đơn đặt bàn đặt được 1 phần hoa / quà. Tiền quà được cộng vào hóa đơn của đơn đó.</div>
                </c:otherwise>
            </c:choose>
        </div>
    </div>

    <form id="quickSelectForm" action="${ctx}/booking_gift_orders/search" method="get" class="card mb-3">
        <div class="card-body">
            <c:if test="${not empty selectedBookingId}"><input type="hidden" name="bookingId" value="${selectedBookingId}"></c:if>
            <div class="filter-grid">
                <div style="flex: 2;">
                    <label class="form-label">Từ khóa</label>
                    <input type="text" name="keyword" value="<c:out value='${param.keyword}'/>" class="form-control" placeholder="Tìm theo tên, mô tả hoa / quà...">
                </div>
                <div>
                    <label class="form-label">Danh mục</label>
                    <select class="form-select" name="category" id="selectCategory">
                        <option value="">-- Tất cả --</option>
                        <option value="FLOWER_BOUQUET" ${param.category == 'FLOWER_BOUQUET' ? 'selected' : ''}>Bó hoa tươi</option>
                        <option value="ROSE_BOX" ${param.category == 'ROSE_BOX' ? 'selected' : ''}>Hộp hoa hồng</option>
                        <option value="GIFT_BOX" ${param.category == 'GIFT_BOX' ? 'selected' : ''}>Hộp quà</option>
                        <option value="CARD" ${param.category == 'CARD' ? 'selected' : ''}>Thiệp</option>
                    </select>
                </div>
                <div>
                    <label class="form-label">Mức giá</label>
                    <select class="form-select" name="priceRange">
                        <option value="">-- Tất cả --</option>
                        <option value="under500" ${param.priceRange == 'under500' ? 'selected' : ''}>Dưới 500.000đ</option>
                        <option value="500to800" ${param.priceRange == '500to800' ? 'selected' : ''}>500.000đ - 800.000đ</option>
                        <option value="above800" ${param.priceRange == 'above800' ? 'selected' : ''}>Trên 800.000đ</option>
                    </select>
                </div>
                <div style="flex: 0 0 auto;">
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-filter"></i> Lọc</button>
                </div>
            </div>
            <div class="pill-row">
                <span class="pill-label">Loại quà:</span>
                <button type="button" class="btn-choice-pill ${param.category == 'FLOWER_BOUQUET' ? 'active' : ''}" onclick="selectQuickFilter('selectCategory', 'FLOWER_BOUQUET')">Bó hoa tươi</button>
                <button type="button" class="btn-choice-pill ${param.category == 'ROSE_BOX' ? 'active' : ''}" onclick="selectQuickFilter('selectCategory', 'ROSE_BOX')">Hộp hoa hồng</button>
                <button type="button" class="btn-choice-pill ${param.category == 'GIFT_BOX' ? 'active' : ''}" onclick="selectQuickFilter('selectCategory', 'GIFT_BOX')">Hộp quà</button>
                <button type="button" class="btn-choice-pill ${param.category == 'CARD' ? 'active' : ''}" onclick="selectQuickFilter('selectCategory', 'CARD')">Thiệp chúc mừng</button>
                <c:if test="${not empty param.keyword or not empty param.category or not empty param.priceRange}">
                    <a href="${ctx}/booking_gift_orders/hien-thi${not empty selectedBookingId ? '?bookingId=' += selectedBookingId : ''}" class="btn btn-ghost btn-sm">Bỏ lọc</a>
                </c:if>
            </div>
        </div>
    </form>

    <h2 style="font-size: 1.35rem; margin: 26px 0 14px;">Danh mục hoa tươi &amp; quà tặng (${fn:length(listGift)})</h2>
    <c:if test="${empty listGift}">
        <div class="card"><div class="card-body text-center text-muted">Không có hoa / quà nào phù hợp bộ lọc.</div></div>
    </c:if>
    <div class="cake-grid">
        <c:forEach var="gift" items="${listGift}">
            <div class="card cake-card">
                <div class="cake-img">
                    <c:if test="${not empty gift.imageUrl}">
                        <img src="${fn:startsWith(gift.imageUrl, 'http') ? gift.imageUrl : ctx += gift.imageUrl}" alt="<c:out value='${gift.giftName}'/>" onerror="this.remove()">
                    </c:if>
                    <span class="gift-badge">
                        <c:choose>
                            <c:when test="${gift.category == 'FLOWER_BOUQUET'}">Bó hoa tươi</c:when>
                            <c:when test="${gift.category == 'ROSE_BOX'}">Hộp hoa hồng</c:when>
                            <c:when test="${gift.category == 'GIFT_BOX'}">Hộp quà</c:when>
                            <c:when test="${gift.category == 'CARD'}">Thiệp</c:when>
                            <c:otherwise><c:out value="${gift.category}"/></c:otherwise>
                        </c:choose>
                    </span>
                </div>
                <div class="card-body">
                    <h5 class="cake-title"><c:out value="${gift.giftName}"/></h5>
                    <div class="cake-meta" title="<c:out value='${gift.description}'/>"><i class="fa-regular fa-note-sticky"></i><span><c:out value="${not empty gift.description ? gift.description : 'Quà tặng kỷ niệm'}"/></span></div>
                    <div class="cake-price">
                        <strong><fmt:formatNumber value="${gift.price}" type="number" groupingUsed="true"/> đ</strong>
                    </div>
                    <button type="button" class="btn btn-detail" ${empty activeBookings ? 'disabled' : ''}
                            data-id="${gift.giftId}" data-name="<c:out value='${gift.giftName}'/>"
                            data-category="<c:out value='${gift.category}'/>" data-base="<fmt:formatNumber value='${empty gift.price ? 0 : gift.price}' groupingUsed='false' maxFractionDigits='0'/>"
                            onclick="openGiftModal(this)">
                        <i class="fa-solid fa-gift"></i> Đặt / tùy chỉnh quà
                    </button>
                </div>
            </div>
        </c:forEach>
    </div>
</div>
</main>

<div id="orderGiftModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Đặt hoa &amp; quà tặng kèm thiệp</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form action="${ctx}/booking_gift_orders/add" method="post" id="giftOrderForm" data-lead="${giftLeadHours}">
            <input type="hidden" name="bookingId" id="giftBookingId">
            <input type="hidden" name="giftId" id="modalGiftId">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Sản phẩm đã chọn</label>
                    <input type="text" id="modalGiftName" class="form-control" readonly>
                    <div class="text-muted" style="font-size: 0.8rem; margin-top: 4px;">Giữ nguyên mẫu hoặc chỉnh lại theo ý bạn bên dưới. Giá được tính lại tự động.</div>
                </div>
                <div class="form-row-2">
                    <div class="form-group" id="giftSizeGroup">
                        <label class="form-label" for="giftSize">Kích cỡ bó hoa</label>
                        <select name="giftSize" id="giftSize" class="form-select">
                            <c:forEach var="e" items="${giftSizeFactors}">
                                <option value="${e.key}" data-factor="${e.value}"><c:out value="${giftSizeLabels[e.key]}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="colorTone">Tông màu</label>
                        <select name="colorTone" id="colorTone" class="form-select">
                            <option value="">Theo mẫu (như ảnh)</option>
                            <c:forEach var="t" items="${giftColorTones}">
                                <option value="<c:out value='${t}'/>"><c:out value="${t}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label" for="giftSpecialRequest">Yêu cầu thêm cho shop hoa <span class="text-muted" style="font-weight: 400;">(không bắt buộc)</span></label>
                    <textarea name="specialRequest" id="giftSpecialRequest" class="form-textarea" rows="2" maxlength="300"
                              placeholder="VD: thay giấy gói màu kem, thêm vài nhánh baby trắng, bỏ ruy băng..."></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label">Nội dung viết thiệp chúc mừng</label>
                    <textarea name="cardMessageContent" class="form-textarea" rows="3" maxlength="500"
                              placeholder="VD: Gửi em - người con gái anh yêu nhất..."></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label" for="giftDeliveryTime">Thời điểm trao quà bất ngờ <span class="required">*</span></label>
                    <input type="time" name="deliveryTimeSpot" id="giftDeliveryTime" class="form-control js-serve-time" required>
                    <div class="text-muted js-stay-hint" style="font-size: 0.8rem; margin-top: 4px;"></div>
                </div>
                <div class="price-box">
                    <div class="row-line"><span>Giá mẫu</span><span id="gBase">0 đ</span></div>
                    <div class="row-line" id="gSizeLine" hidden><span>Phụ thu đổi cỡ</span><span id="gSize">0 đ</span></div>
                    <div class="row-line total"><span>Thành tiền (cộng vào hóa đơn)</span><span id="gTotal">0 đ</span></div>
                </div>
                <div class="lead-note" id="giftModNote" hidden>
                    <i class="fa-solid fa-circle-info"></i>
                    <span>Quà có chỉnh sửa so với mẫu cần đặt trước ít nhất <strong>${giftLeadHours} giờ</strong> so với giờ hẹn để shop hoa kịp chuẩn bị.</span>
                </div>
                <div class="lead-warn js-lead-warn" hidden></div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                <button type="submit" class="btn btn-primary js-submit"><i class="fa-solid fa-check"></i> Xác nhận đặt quà</button>
            </div>
        </form>
    </div>
</div>

<script>
    function selectQuickFilter(inputId, value) {
        const el = document.getElementById(inputId);
        el.value = el.value === value ? '' : value;
        document.getElementById('quickSelectForm').submit();
    }

    const RESIZABLE = ['FLOWER_BOUQUET', 'ROSE_BOX'];
    const giftForm = document.getElementById('giftOrderForm');
    const sizeSel = document.getElementById('giftSize');
    const toneSel = document.getElementById('colorTone');
    const reqBox = document.getElementById('giftSpecialRequest');
    const picker = document.getElementById('bookingPicker');
    let giftBase = 0;
    let giftCategory = '';

    function vnd(n) { return Math.round(n).toLocaleString('vi-VN') + ' đ'; }

    function openGiftModal(btn) {
        document.getElementById('modalGiftId').value = btn.dataset.id;
        document.getElementById('modalGiftName').value = btn.dataset.name;
        giftBase = Number(btn.dataset.base || 0);
        giftCategory = (btn.dataset.category || '').toUpperCase();
        const resizable = RESIZABLE.indexOf(giftCategory) >= 0;
        document.getElementById('giftSizeGroup').hidden = !resizable;
        sizeSel.selectedIndex = 0;
        sizeSel.disabled = !resizable;
        toneSel.value = '';
        reqBox.value = '';
        recalcGift();
        App.openModal('orderGiftModal');
    }

    function isGiftModified() {
        return (!sizeSel.disabled && sizeSel.selectedIndex > 0) || toneSel.value !== '' || reqBox.value.trim() !== '';
    }

    function recalcGift() {
        const opt = sizeSel.selectedOptions[0];
        const factor = !sizeSel.disabled && opt ? Number(opt.dataset.factor || 1) : 1;
        const total = Math.round(giftBase * factor / 1000) * 1000;
        const total2 = factor === 1 ? giftBase : total;
        document.getElementById('gBase').textContent = vnd(giftBase);
        document.getElementById('gSizeLine').hidden = factor === 1;
        document.getElementById('gSize').textContent = '+' + vnd(total2 - giftBase);
        document.getElementById('gTotal').textContent = vnd(total2);
        document.getElementById('giftModNote').hidden = !isGiftModified();
        checkLead();
    }

    function currentBooking() {
        const o = picker && picker.selectedOptions.length ? picker.selectedOptions[0] : null;
        return o && !o.disabled ? { id: o.value, start: o.dataset.start, end: o.dataset.end, hours: Number(o.dataset.hours || 0) } : null;
    }
    function addMinutes(hhmm, mins) {
        const p = hhmm.split(':'); const t = Number(p[0]) * 60 + Number(p[1]) + mins;
        return String(Math.floor(t / 60) % 24).padStart(2, '0') + ':' + String(t % 60).padStart(2, '0');
    }
    function checkLead() {
        const b = currentBooking();
        const warn = giftForm.querySelector('.js-lead-warn');
        const lead = Number(giftForm.dataset.lead || 0);
        const late = !!b && lead > 0 && isGiftModified() && b.hours < lead;
        warn.hidden = !late;
        if (late) warn.innerHTML = '<i class="fa-solid fa-triangle-exclamation"></i> Đơn này hẹn lúc ' + b.start + ', còn chưa tới ' + lead
            + ' giờ nên shop hoa không kịp làm quà theo yêu cầu riêng. Hãy giữ nguyên mẫu hoặc chọn đơn hẹn muộn hơn.';
        giftForm.querySelector('.js-submit').disabled = late || !b;
    }
    function syncBooking() {
        const b = currentBooking();
        document.getElementById('giftBookingId').value = b ? b.id : '';
        const t = document.getElementById('giftDeliveryTime');
        const hint = document.querySelector('.js-stay-hint');
        if (b && b.start) {
            const end = b.end || addMinutes(b.start, 240);
            if (end > b.start) {
                t.min = b.start; t.max = end;
                if (!t.value || t.value < b.start || t.value > end) t.value = addMinutes(b.start, 60) > end ? b.start : addMinutes(b.start, 60);
            } else {
                // Ngồi qua nửa đêm: không giới hạn min/max (trình duyệt không hỗ trợ khoảng vắt qua 0h)
                t.removeAttribute('min'); t.removeAttribute('max');
                if (!t.value) t.value = addMinutes(b.start, 60);
            }
            hint.textContent = 'Trong giờ bạn ngồi: ' + b.start + ' – ' + end;
        }
        checkLead();
    }

    (function () {
        if (picker) {
            if (picker.selectedOptions.length === 0 || picker.selectedOptions[0].disabled) {
                const firstOk = Array.from(picker.options).find(function (o) { return !o.disabled; });
                if (firstOk) picker.value = firstOk.value;
            }
            picker.addEventListener('change', syncBooking);
        }
        [sizeSel, toneSel].forEach(function (el) { el.addEventListener('change', recalcGift); });
        reqBox.addEventListener('input', recalcGift);
        syncBooking();
        giftForm.addEventListener('submit', function (e) {
            syncBooking();
            if (!document.getElementById('giftBookingId').value) {
                e.preventDefault();
                alert('Vui lòng chọn đơn đặt bàn (còn chưa có hoa / quà) để gắn quà.');
            }
        });
    })();
</script>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
