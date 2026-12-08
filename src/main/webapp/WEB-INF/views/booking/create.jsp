<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<style>
    .bk-steps { display: flex; gap: 8px; margin-bottom: 20px; flex-wrap: wrap; }
    .bk-step-tab { flex: 1; min-width: 160px; display: flex; align-items: center; gap: 10px; padding: 12px 14px;
        border: 1px solid var(--color-border); border-radius: 12px; background: #FFF; color: var(--color-text-light);
        font-weight: 600; cursor: pointer; }
    .bk-step-tab .num { width: 28px; height: 28px; border-radius: 50%; display: inline-flex; align-items: center;
        justify-content: center; background: var(--color-bg); font-size: 0.9rem; }
    .bk-step-tab.active { border-color: var(--color-primary); color: var(--color-primary); }
    .bk-step-tab.active .num, .bk-step-tab.done .num { background: var(--color-primary); color: #FFF; }
    .bk-panel { display: none; }
    .bk-panel.active { display: grid; gap: 20px; }
    .bk-review-row { display: flex; justify-content: space-between; gap: 12px; padding: 8px 0;
        border-bottom: 1px dashed var(--color-border); font-size: 0.92rem; }
    .bk-review-row span:first-child { color: var(--color-text-light); }
    .bk-nav { display: flex; justify-content: space-between; gap: 10px; }
</style>

<main class="section-sm">
    <div class="container">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <h1 class="mb-0" style="font-size: 1.9rem;">Đặt bàn</h1>
            <a href="${ctx}/booking/my-bookings" class="btn btn-outline btn-sm">
                <i class="fa-solid fa-receipt"></i> Đơn của tôi
            </a>
        </div>

        <div class="bk-steps">
            <div class="bk-step-tab" data-step="1" onclick="goStep(1)"><span class="num">1</span> Chọn bàn</div>
            <div class="bk-step-tab" data-step="2" onclick="goStep(2)"><span class="num">2</span> Dịch vụ &amp; liên hệ</div>
            <div class="bk-step-tab" data-step="3" onclick="goStep(3)"><span class="num">3</span> Xem lại &amp; xác nhận</div>
        </div>

        <form id="masterBookingForm" method="post" action="${ctx}/booking/create" novalidate>
            <input type="hidden" id="bkRestaurant" name="restaurantId" value="${restaurants[0].restaurantId}">
            <div style="display: grid; grid-template-columns: 1.35fr 0.85fr; gap: 24px; align-items: start;" class="hero-grid">
                <div>
                    <!-- ===== BUOC 1: SO NGUOI, NGAY, GIO, BAN ===== -->
                    <section class="bk-panel" id="panel1">
                        <div class="card">
                            <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-utensils" style="color: var(--color-primary);"></i> Chọn số người, ngày, giờ &amp; bàn</h3></div>
                            <div class="card-body">
                                <div class="grid grid-2" style="gap: 14px;">
                                    <div class="form-group">
                                        <label class="form-label" for="bkGuests">Số người <span class="required">*</span></label>
                                        <input id="bkGuests" name="guestCount" type="number" min="1" max="20" class="form-control"
                                               value="${draft.guestCount > 0 ? draft.guestCount : 2}">
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="bkDate">Ngày <span class="required">*</span></label>
                                        <input id="bkDate" name="bookingDate" type="date" class="form-control"
                                               min="<c:out value='${todayDate}'/>" max="<c:out value='${maxDate}'/>" value="<c:out value='${draft.bookingDate}'/>">
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="bkTime">Giờ đến <span class="required">*</span></label>
                                        <input id="bkTime" name="arrivalTime" type="time" step="300" class="form-control" data-no-past data-date-input="bkDate" data-lead="<c:out value='${minLeadMinutes}'/>"
                                               value="<c:out value='${draft.arrivalTime}'/>">
                                        <div class="text-muted mt-1" style="font-size: 0.8rem;">
                                            Giờ mở cửa:
                                            <c:forEach var="ts" items="${timeSlots}" varStatus="st">
                                                <c:out value="${ts.timeRangeLabel}"/><c:if test="${!st.last}">, </c:if>
                                            </c:forEach>
                                            <c:if test="${empty timeSlots}"><strong style="color: var(--color-danger);">Ngày này nhà hàng nghỉ</strong></c:if>
                                            <c:if test="${minLeadMinutes > 0}">
                                                <div><i class="fa-regular fa-clock"></i> Vui lòng đặt trước giờ đến ít nhất <strong>${minLeadMinutes} phút</strong>.</div>
                                            </c:if>
                                        </div>
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="bkDuration">Thời gian dùng bữa</label>
                                        <select id="bkDuration" name="durationHours" class="form-select">
                                            <c:forEach var="h" items="1.0,1.5,2.0,2.5,3.0,3.5,4.0,4.5,5.0,6.0,7.0,8.0,10.0,12.0"><c:if test="${h <= maxStayHours}">
                                                <option value="${h}" ${draft.durationHours == h ? 'selected' : ''}>${h} giờ</option></c:if>
                                            </c:forEach>
                                        </select>
                                        <div id="durationNote" class="bk-duration-note"></div>
                                    </div>
                                </div>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="bkTable">Bàn <span class="required">*</span></label>
                                    <select id="bkTable" name="tableId" class="form-select">
                                        <option value="" data-surcharge="0" data-capacity="0">-- Chọn bàn còn trống --</option>
                                        <c:forEach var="t" items="${tables}">
                                            <c:set var="isLocked" value="${t.currentSlotStatus == 'BOOKED' or t.currentSlotStatus == 'BLOCKED' or t.status != 'AVAILABLE'}"/>
                                            <option value="${t.tableId}" data-surcharge="${t.surcharge}" data-capacity="${t.capacity}"
                                                    data-locked="${isLocked}" data-label="Bàn ${t.tableNumber} · ${t.areaName} · ${t.capacity} người"
                                                    ${draft.tableId == t.tableId ? 'selected' : ''}>
                                                Bàn <c:out value="${t.tableNumber}"/> · <c:out value="${t.areaName}"/> · ${t.capacity} người
                                            </option>
                                        </c:forEach>
                                    </select>
                                    <div id="liveTableStatusHint" class="text-muted mt-1" style="font-size: 0.8rem;">
                                        Xem vị trí trên <a href="${ctx}/restaurants/detail?id=${draft.restaurantId}" class="js-service-link">sơ đồ bàn</a>.
                                    </div>
                                </div>
                            </div>
                            <div class="card-body bk-space-picker">
                                <div class="bk-space-head">
                                    <h4 class="mb-0"><i class="fa-solid fa-map-location-dot"></i> Chọn không gian &amp; bàn</h4>
                                    <span>Chọn tầng, khu vực rồi bấm vào bàn còn trống</span>
                                </div>
                                <div id="guestLiveFloorMap"><div class="text-muted" style="font-size: 0.85rem;">Chọn ngày và giờ để xem bàn trống.</div></div>
                            </div>
                        </div>
                        <div class="bk-nav">
                            <span></span>
                            <button type="button" class="btn btn-primary" onclick="goStep(2)">Tiếp tục <i class="fa-solid fa-arrow-right"></i></button>
                        </div>
                    </section>

                    <!-- ===== BUOC 2: DICH VU & THONG TIN LIEN HE ===== -->
                    <section class="bk-panel" id="panel2">
                        <div class="card">
                            <div class="card-header">
                                <h3 class="mb-0"><i class="fa-solid fa-wand-magic-sparkles" style="color: var(--color-primary);"></i> Dịch vụ đi kèm</h3>
                                <span class="text-muted" style="font-size: 0.85rem;">Không bắt buộc</span>
                            </div>
                            <div class="card-body" style="display: grid; gap: 12px;">
                            <!-- 2.1 Theme & Decor -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-palette" style="color: var(--color-primary);"></i> Chủ đề &amp; trang trí bàn</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasDecorSelection()}">
                                                    Chủ đề: <strong><c:out value="${not empty draft.themeName ? draft.themeName : 'Thiết kế riêng'}"/></strong>
                                                    <c:if test="${not empty draft.colorTone}"> · Tông: <c:out value="${draft.colorTone}"/></c:if>
                                                    <c:if test="${draft.keepSecret}"> · <span class="badge badge-warning">Giữ bí mật</span></c:if>
                                                    <c:if test="${not empty draft.customTextContent}">
                                                        <div class="mt-1">Lời chúc: &ldquo;<c:out value="${draft.customTextContent}"/>&rdquo;</div>
                                                    </c:if>
                                                </c:when>
                                                <c:otherwise>Chưa chọn gói trang trí bàn hẹn hò.</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div style="font-weight: 700; color: var(--color-primary);">
                                            <fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/themes" class="btn btn-ghost btn-sm js-service-link">${draft.hasDecorSelection() ? 'Chỉnh sửa' : '+ Chọn trang trí'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.2 Cake -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-cake-candles" style="color: var(--color-primary);"></i> Bánh sự kiện</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasCakeSelection()}">
                                                    <strong><c:out value="${draft.cakeName}"/></strong>
                                                    <c:if test="${not empty draft.cakeWrittenText}"> · Chữ viết: &ldquo;<c:out value="${draft.cakeWrittenText}"/>&rdquo;</c:if>
                                                    <c:if test="${not empty draft.candleType}"> · Nến: <c:out value="${draft.candleType}"/></c:if>
                                                    <c:if test="${not empty draft.cakeSurpriseServingTime}"> · Ra bánh: <c:out value="${draft.cakeSurpriseServingTime}"/></c:if>
                                                </c:when>
                                                <c:otherwise>Chưa đặt bánh kỷ niệm.</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div style="font-weight: 700; color: var(--color-primary);">
                                            <fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/cakes-gifts" class="btn btn-ghost btn-sm js-service-link">${draft.hasCakeSelection() ? 'Chỉnh sửa' : '+ Chọn bánh'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.3 Flowers & Gifts -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-gift" style="color: var(--color-primary);"></i> Hoa tươi &amp; quà tặng</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasGiftSelection()}">
                                                    <strong><c:out value="${draft.giftName}"/></strong>
                                                    <c:if test="${not empty draft.giftCardMessage}"> · Thiệp: &ldquo;<c:out value="${draft.giftCardMessage}"/>&rdquo;</c:if>
                                                    <c:if test="${not empty draft.giftDeliveryTimeSpot}"> · Trao lúc: <c:out value="${draft.giftDeliveryTimeSpot}"/></c:if>
                                                </c:when>
                                                <c:otherwise>Chưa chọn hoa / quà tặng kèm thiệp.</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div style="font-weight: 700; color: var(--color-primary);">
                                            <fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/cakes-gifts" class="btn btn-ghost btn-sm js-service-link">${draft.hasGiftSelection() ? 'Chỉnh sửa' : '+ Chọn hoa/quà'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.4 Menu, Combo & Dietary -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-wine-glass" style="color: var(--color-primary);"></i> Thực đơn, combo cặp đôi &amp; dị ứng</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasMenuSelection()}">
                                                    <c:if test="${not empty draft.comboName}">Combo: <strong><c:out value="${draft.comboName}"/></strong> · </c:if>
                                                    <c:if test="${not empty draft.extraMenuItemQuantities}">+${draft.extraMenuItemQuantities.size()} món gọi thêm</c:if>
                                                    <c:if test="${not empty comboSwapLines}">
                                                        <div class="mt-1"><i class="fa-solid fa-right-left"></i> Đổi món trong combo:
                                                            <c:forEach var="sw" items="${comboSwapLines}" varStatus="st"><c:out value="${sw}"/><c:if test="${not st.last}">; </c:if></c:forEach>
                                                            <c:if test="${draft.comboSwapSurcharge > 0}"> (phụ thu <fmt:formatNumber value="${draft.comboSwapSurcharge}" type="number" groupingUsed="true"/> đ)</c:if>
                                                        </div>
                                                    </c:if>
                                                    <c:if test="${not empty draft.foodAllergies}">
                                                        <div class="mt-1" style="color: var(--color-danger);"><i class="fa-solid fa-triangle-exclamation"></i> Dị ứng: <c:out value="${draft.foodAllergies}"/></div>
                                                    </c:if>
                                                    <c:if test="${draft.vegetarian}"><span class="badge badge-success">Thực đơn chay</span></c:if>
                                                </c:when>
                                                <c:otherwise>Chưa đặt trước combo/món lẻ (có thể gọi món tại quán).</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div style="font-weight: 700; color: var(--color-primary);">
                                            <fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/menu" class="btn btn-ghost btn-sm js-service-link">${draft.hasMenuSelection() ? 'Chỉnh sửa' : '+ Chọn thực đơn'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.5 Surprise Script, Media & Photography -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-heart" style="color: var(--color-primary);"></i> Kịch bản bất ngờ, nhạc/video &amp; chụp ảnh</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasSurpriseSelection()}">
                                                    <c:if test="${not empty draft.scriptTitle}">Kịch bản: <strong><c:out value="${draft.scriptTitle}"/></strong></c:if>
                                                    <c:if test="${not empty draft.songTitle}"> · Nhạc: <c:out value="${draft.songTitle}"/></c:if>
                                                    <c:if test="${not empty draft.photoServiceType}"> · Quay/chụp: <span class="badge badge-info"><c:out value="${draft.photoServiceType}"/></span></c:if>
                                                    <c:if test="${not empty draft.secretPasscode}"> · Mật mã bí mật: <code><c:out value="${draft.secretPasscode}"/></code></c:if>
                                                </c:when>
                                                <c:otherwise>Chưa đăng ký kịch bản bất ngờ / nhiếp ảnh.</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div style="font-weight: 700; color: var(--color-primary);">
                                            <fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/surprises" class="btn btn-ghost btn-sm js-service-link">${draft.hasSurpriseSelection() ? 'Chỉnh sửa' : '+ Lên kịch bản'}</a>
                                    </div>
                                </div>
                            </div>
                            </div>
                        </div>

                        <div class="card">
                            <div class="card-header"><h3 class="mb-0"><i class="fa-regular fa-address-card" style="color: var(--color-primary);"></i> Thông tin liên hệ</h3></div>
                            <div class="card-body">
                                <div class="grid grid-2" style="gap: 14px;">
                                    <div class="form-group">
                                        <label class="form-label" for="bookerName">Họ tên <span class="required">*</span></label>
                                        <input id="bookerName" name="bookerName" type="text" class="form-control js-remember"
                                               value="<c:out value='${currentUser.fullName}'/>" placeholder="Nguyễn Văn A">
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="bookerPhone">Số điện thoại <span class="required">*</span></label>
                                        <input id="bookerPhone" name="bookerPhone" type="tel" class="form-control js-remember"
                                               value="<c:out value='${currentUser.phoneNumber}'/>" placeholder="090xxxxxxx">
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="partnerName">Người đi cùng</label>
                                        <input id="partnerName" name="partnerName" type="text" class="form-control js-remember" placeholder="Không bắt buộc">
                                    </div>
                                </div>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="specialNotes">Ghi chú cho nhà hàng</label>
                                    <textarea id="specialNotes" name="specialNotes" rows="3" class="form-textarea js-remember"
                                              placeholder="VD: Ưu tiên bàn yên tĩnh, có người dị ứng hải sản..."></textarea>
                                </div>
                            </div>
                        </div>
                        <div class="bk-nav">
                            <button type="button" class="btn btn-ghost" onclick="goStep(1)"><i class="fa-solid fa-arrow-left"></i> Quay lại</button>
                            <button type="button" class="btn btn-primary" onclick="goStep(3)">Xem lại đơn <i class="fa-solid fa-arrow-right"></i></button>
                        </div>
                    </section>

                    <!-- ===== BUOC 3: XEM LAI & XAC NHAN ===== -->
                    <section class="bk-panel" id="panel3">
                        <div class="card">
                            <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-clipboard-check" style="color: var(--color-primary);"></i> Xem lại thông tin</h3></div>
                            <div class="card-body">
                                <div class="bk-review-row"><span>Số người</span><strong id="rvGuests"></strong></div>
                                <div class="bk-review-row"><span>Ngày</span><strong id="rvDate"></strong></div>
                                <div class="bk-review-row"><span>Giờ đến</span><strong id="rvTime"></strong></div>
                                <div class="bk-review-row"><span>Bàn</span><strong id="rvTable"></strong></div>
                                <div class="bk-review-row"><span>Dịch vụ</span><strong>
                                    <c:choose>
                                        <c:when test="${hasServices}">
                                            <c:if test="${draft.hasDecorSelection()}">Trang trí · </c:if>
                                            <c:if test="${draft.hasCakeSelection()}">Bánh · </c:if>
                                            <c:if test="${draft.hasGiftSelection()}">Hoa/quà · </c:if>
                                            <c:if test="${draft.hasMenuSelection()}">Thực đơn · </c:if>
                                            <c:if test="${draft.hasSurpriseSelection()}">Bất ngờ</c:if>
                                        </c:when>
                                        <c:otherwise>Không chọn</c:otherwise>
                                    </c:choose>
                                </strong></div>
                                <div class="bk-review-row"><span>Người đặt</span><strong id="rvName"></strong></div>
                                <div class="bk-review-row"><span>Số điện thoại</span><strong id="rvPhone"></strong></div>
                                <div class="bk-review-row" id="rvPartnerRow"><span>Người đi cùng</span><strong id="rvPartner"></strong></div>
                                <div class="bk-review-row" id="rvNotesRow" style="border-bottom: 0;"><span>Ghi chú</span><strong id="rvNotes" style="text-align: right;"></strong></div>

                                <div id="depositNotice" class="alert mt-3 mb-0" style="font-size: 0.88rem;"></div>
                            </div>
                        </div>
                        <div class="bk-nav">
                            <button type="button" class="btn btn-ghost" onclick="goStep(2)"><i class="fa-solid fa-arrow-left"></i> Quay lại</button>
                            <button type="submit" id="submitBookingBtn" class="btn btn-primary" style="padding: 12px 22px;">
                                <i class="fa-solid fa-check-double"></i> <span id="submitBookingLabel">Xác nhận đặt bàn</span>
                            </button>
                        </div>
                    </section>
                </div>

                <!-- ===== TOM TAT HOA DON ===== -->
                <aside style="position: sticky; top: 88px;">
                    <div class="card">
                        <div class="card-header" style="background: linear-gradient(135deg, #3A0D1D, #7B1E3B); color: #FFF;">
                            <h3 class="mb-0" style="color: #FFF;"><i class="fa-solid fa-file-invoice-dollar"></i> Tạm tính</h3>
                        </div>
                        <div class="card-body">
                            <div class="form-group">
                                <label class="form-label" for="couponCodeInput">Mã giảm giá</label>
                                <div style="display: flex; gap: 8px;">
                                    <input id="couponCodeInput" name="couponCode" type="text" class="form-control"
                                           placeholder="VD: LOVE2026" style="text-transform: uppercase;">
                                    <button type="button" class="btn btn-outline btn-sm" onclick="applyCouponAjax()" style="white-space: nowrap;">Áp dụng</button>
                                </div>
                                <div id="couponFeedback" class="mt-1" style="font-size: 0.82rem;"></div>
                                <c:if test="${not empty activeCoupons}">
                                    <div class="flex flex-wrap gap-sm mt-2">
                                        <c:forEach var="cp" items="${activeCoupons}">
                                            <button type="button" class="badge badge-gold" style="border: 1px dashed var(--color-accent); cursor: pointer;"
                                                    data-code="<c:out value='${cp.code}'/>" onclick="pickCouponFromBadge(this)">
                                                <i class="fa-solid fa-ticket"></i> <c:out value="${cp.code}"/>
                                            </button>
                                        </c:forEach>
                                    </div>
                                </c:if>
                            </div>

                            <div style="display: grid; gap: 9px; font-size: 0.92rem;">
                                <div class="flex-between"><span class="text-muted">Phụ thu bàn &amp; giờ ngồi thêm</span><strong id="billTableSurcharge">0 đ</strong></div>
                                <c:if test="${draft.estimatedDecorCost > 0}"><div class="flex-between"><span class="text-muted">Trang trí</span><strong><fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.cakePrice > 0}"><div class="flex-between"><span class="text-muted">Bánh</span><strong><fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.giftPrice > 0}"><div class="flex-between"><span class="text-muted">Hoa &amp; quà</span><strong><fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.estimatedMenuCost > 0}"><div class="flex-between"><span class="text-muted">Thực đơn</span><strong><fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.photographyFee > 0}"><div class="flex-between"><span class="text-muted">Chụp ảnh / quay phim</span><strong><fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <div class="flex-between" style="color: var(--color-success);"><span>Giảm giá</span><strong id="billDiscount">-0 đ</strong></div>
                            </div>
                            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 14px 0;">
                            <div class="flex-between mb-2" style="font-size: 1.1rem;">
                                <strong>Tổng cộng</strong>
                                <strong id="billGrandTotal" style="color: var(--color-primary); font-size: 1.25rem;">0 đ</strong>
                            </div>
                            <div class="flex-between mb-1" style="font-size: 0.88rem;">
                                <span class="text-muted">Tiền cọc</span>
                                <strong id="billDeposit" style="color: #8A5A00;">0 đ</strong>
                            </div>
                            <div class="flex-between" style="font-size: 0.88rem;">
                                <span class="text-muted">Thanh toán tại quán</span>
                                <strong id="billRemaining">0 đ</strong>
                            </div>
                            <c:if test="${not empty policy}">
                                <div class="mt-3" style="padding: 10px 12px; background: var(--color-bg); border-radius: 10px; font-size: 0.8rem; color: var(--color-text-light);">
                                    Hủy trước ${policy.cancellationLeadHours} giờ được hoàn <fmt:formatNumber value="${policy.refundPercentage}" maxFractionDigits="0"/>% tiền cọc.
                                </div>
                            </c:if>
                        </div>
                    </div>
                </aside>
            </div>
        </form>
    </div>
</main>

<script src="${ctx}/assets/js/floor-map.js?v=20261208w"></script>
<script>
const CTX = '${ctx}';
const TODAY = '<c:out value="${todayDate}"/>';
const HAS_SERVICES = ${hasServices ? 'true' : 'false'};
const DEPOSIT_PERCENT = Number('${not empty policy ? policy.depositRequirementPercent : 30}');
const DEPOSIT_MINUTES = Number('${depositMinutes}');
const MAX_ADVANCE_DAYS = Number('${maxAdvanceDays}') || 10;
const MAX_STAY_HOURS = Number('${maxStayHours}') || 4;
const FREE_STAY_HOURS = Number('${freeStayHours}') || 2;
const EXTRA_HOUR_FEE = Number('${extraHourFee}') || 0;
const MIN_LEAD = Math.max(0, Number('${minLeadMinutes}') || 0);
const SERVICES_TOTAL = Number('${draft.estimatedDecorCost != null ? draft.estimatedDecorCost : 0}')
    + Number('${draft.cakePrice != null ? draft.cakePrice : 0}')
    + Number('${draft.giftPrice != null ? draft.giftPrice : 0}')
    + Number('${draft.estimatedMenuCost != null ? draft.estimatedMenuCost : 0}')
    + Number('${draft.photographyFee != null ? draft.photographyFee : 0}');
const SLOTS = [
    <c:forEach var="ts" items="${timeSlots}" varStatus="st">
    { id: ${ts.slotId}, start: '<c:out value="${ts.startTime}"/>'.substring(0, 5), end: '<c:out value="${ts.endTime}"/>'.substring(0, 5), surcharge: 0 }<c:if test="${!st.last}">,</c:if>
    </c:forEach>
];
let appliedDiscount = 0;
let currentStep = 1;

const $ = (id) => document.getElementById(id);
function fmtVnd(n) { return Math.round(n).toLocaleString('vi-VN') + ' đ'; }
function fmtDate(iso) { if (!iso) return ''; const p = iso.split('-'); return p[2] + '/' + p[1] + '/' + p[0]; }

function findSlot(time) {
    if (!time) return null;
    return SLOTS.find(s => s.end > s.start ? (time >= s.start && time < s.end) : (time >= s.start || time < s.end)) || null;
}

/* ---------- Luu tam lua chon de khong phai chon lai khi di chon dich vu ---------- */
function saveDraft() {
    const body = new URLSearchParams({
        action: 'saveDraft',
        bookingDate: $('bkDate').value,
        arrivalTime: $('bkTime').value,
        guestCount: $('bkGuests').value,
        durationHours: $('bkDuration').value,
        tableId: $('bkTable').value
    });
    return fetch(CTX + '/booking/create', { method: 'POST', body: body, headers: { 'X-Requested-With': 'XMLHttpRequest' } })
        .catch(() => {});
}
function rememberContact() {
    document.querySelectorAll('.js-remember').forEach(el => { try { sessionStorage.setItem('bk_' + el.id, el.value); } catch (e) {} });
}
function restoreContact() {
    document.querySelectorAll('.js-remember').forEach(el => {
        try { const v = sessionStorage.getItem('bk_' + el.id); if (v !== null && v !== '') el.value = v; } catch (e) {}
    });
}

/* ---------- Ban trong theo gio + loc theo so nguoi ---------- */
// Ly do khong cho chon ban luc nay (gio da qua, ngoai gio mo cua, loi tai du lieu); rong = duoc chon
let tableLockReason = '';
function nowHHMM() {
    const n = new Date();
    return String(n.getHours()).padStart(2, '0') + ':' + String(n.getMinutes()).padStart(2, '0');
}
/** Gio den som nhat dat duoc = bay gio + so phut dat truoc toi thieu, lam tron len moc 5 phut. */
function earliestArrival() {
    const e = new Date();
    e.setSeconds(0, 0);
    e.setMinutes(e.getMinutes() + Math.max(1, MIN_LEAD));
    const mod = e.getMinutes() % 5;
    if (mod) e.setMinutes(e.getMinutes() + 5 - mod);
    return e;
}
function fmtEarliest() {
    const e = earliestArrival();
    const hm = String(e.getHours()).padStart(2, '0') + ':' + String(e.getMinutes()).padStart(2, '0');
    const iso = e.getFullYear() + '-' + String(e.getMonth() + 1).padStart(2, '0') + '-' + String(e.getDate()).padStart(2, '0');
    return hm + (iso === TODAY ? ' hôm nay' : ' ngày ' + fmtDate(iso).slice(0, 5));
}
function arrivalIssue() {
    const d = $('bkDate').value, t = $('bkTime').value;
    if (!d || !t) return 'Vui lòng chọn ngày và giờ đến để xem bàn trống.';
    if (d < TODAY) return 'Ngày đã chọn đã qua.';
    const at = new Date(d + 'T' + t);
    const min = new Date(); min.setSeconds(0, 0); min.setMinutes(min.getMinutes() + MIN_LEAD);
    if (MIN_LEAD > 0 ? at < min : at <= new Date()) {
        return MIN_LEAD > 0
            ? 'Vui lòng đặt trước ít nhất ' + MIN_LEAD + ' phút. Giờ đến sớm nhất có thể chọn là ' + fmtEarliest() + '.'
            : 'Giờ đến ' + t + ' đã qua. Vui lòng chọn giờ sau ' + nowHHMM() + '.';
    }
    if (!findSlot(t)) return 'Giờ đã chọn nằm ngoài giờ mở cửa.';
    return '';
}
function lockAllTables(reason) {
    tableLockReason = reason;
    const sel = $('bkTable');
    Array.from(sel.options).forEach(o => { if (o.value) { o.disabled = true; o.textContent = o.dataset.label || o.textContent; } });
    sel.value = '';
    $('liveTableStatusHint').textContent = reason;
    recalcBillSummary();
}
function applyTableFilter() {
    if (tableLockReason) { lockAllTables(tableLockReason); return; }
    const guests = Number($('bkGuests').value || 1);
    const sel = $('bkTable');
    let available = 0;
    Array.from(sel.options).forEach(opt => {
        if (!opt.value) return;
        const cap = Number(opt.dataset.capacity || 0);
        const locked = opt.dataset.locked === 'true';
        const tooSmall = cap > 0 && cap < guests;
        opt.disabled = locked || tooSmall;
        opt.textContent = opt.dataset.label + (locked ? ' (đã có khách)' : (tooSmall ? ' (không đủ chỗ)' : ''));
        if (!opt.disabled) available++;
    });
    if (sel.selectedOptions[0] && sel.selectedOptions[0].disabled) sel.value = '';
    // Doan dong hon ban lon nhat cua nha hang: dat online chi chon duoc 1 ban -> goi nha hang de Quan ly dat ghep ban
    const maxCap = Array.from(sel.options).reduce((m, o) => Math.max(m, Number(o.dataset.capacity || 0)), 0);
    $('liveTableStatusHint').textContent = (maxCap > 0 && guests > maxCap)
        ? 'Đoàn ' + guests + ' người đông hơn bàn lớn nhất của nhà hàng (' + maxCap + ' chỗ). Đặt online chỉ chọn được 1 bàn, '
          + 'vui lòng gọi Hotline 1900 6868 để nhà hàng ghép bàn cho đoàn, hoặc giảm số người.'
        : (available > 0
            ? 'Còn ' + available + ' bàn phù hợp cho ' + guests + ' người.'
            : 'Không còn bàn phù hợp, vui lòng đổi giờ hoặc số người (đoàn đông có thể gọi Hotline 1900 6868 để được ghép bàn).');
    recalcBillSummary();
}

async function refreshLiveTables() {
    const issue = arrivalIssue();
    if (issue) { lockAllTables(issue); return; }
    const slot = findSlot($('bkTime').value);
    try {
        const url = CTX + '/api/tables/availability?withLayout=1&online=1&restaurantId=' + encodeURIComponent($('bkRestaurant').value)
            + '&bookingDate=' + encodeURIComponent($('bkDate').value) + '&slotId=' + slot.id
            + '&arrivalTime=' + encodeURIComponent($('bkTime').value) + '&durationHours=' + encodeURIComponent($('bkDuration').value);
        const json = await (await fetch(url)).json();
        if (!json.success || !json.data) { lockAllTables(json.message || 'Không tải được danh sách bàn, vui lòng thử lại.'); return; }
        tableLockReason = '';
        const sel = $('bkTable');
        const prev = sel.value;
        sel.innerHTML = '<option value="" data-surcharge="0" data-capacity="0">-- Chọn bàn còn trống --</option>';
        (json.data.tables || []).forEach(t => {
            const opt = document.createElement('option');
            opt.value = t.tableId;
            opt.dataset.surcharge = t.surcharge || 0;
            opt.dataset.capacity = t.capacity || 0;
            opt.dataset.locked = String(t.currentSlotStatus === 'BOOKED' || t.currentSlotStatus === 'BLOCKED' || t.status !== 'AVAILABLE');
            opt.dataset.label = 'Bàn ' + t.tableNumber + ' · ' + (t.floorName || ('Tầng ' + (t.floorNumber || 1))) + ' · ' + (t.areaName || '') + ' · ' + (t.tableTypeLabel || (t.capacity + ' người'));
            if (String(t.tableId) === String(prev)) opt.selected = true;
            sel.appendChild(opt);
        });
        applyTableFilter();
        renderGuestFloorMap(json.data);
    } catch (e) {
        recalcBillSummary();
    }
}

/* ---------- So do ban nhieu tang: khach xem tang, trang thai ban va bam de chon ---------- */
let guestFloorMap = null;
function renderGuestFloorMap(data) {
    const box = $('guestLiveFloorMap');
    if (!box || !window.LiveFloorMap || !data) return;
    guestFloorMap = LiveFloorMap.render(box, data, {
        staffMode: false,
        ctx: CTX,
        selectedTableId: $('bkTable').value,
        guestCount: Number($('bkGuests').value || 0),
        onTableClick: function (t, status) {
            const opt = Array.from($('bkTable').options).find(o => String(o.value) === String(t.tableId));
            const issue = tableLockReason || arrivalIssue();
            if (issue) { lockAllTables(issue); return false; }
            if (status !== 'AVAILABLE' || !opt || opt.disabled) {
                $('liveTableStatusHint').textContent = 'Bàn ' + t.tableNumber + ' ('
                    + (t.tableTypeLabel || '') + ') hiện không thể chọn: '
                    + (status !== 'AVAILABLE' ? (LiveFloorMap.STATUS[status] || {}).label : 'không đủ chỗ cho số người đã nhập') + '.';
                return false;
            }
            $('bkTable').value = String(t.tableId);
            $('liveTableStatusHint').textContent = 'Đã chọn bàn ' + t.tableNumber + ' · ' + (t.floorName || '') + ' · ' + (t.tableTypeLabel || '');
            recalcBillSummary();
            saveDraft();
            return true;
        }
    });
}

/* ---------- Tien coc ---------- */
/* ---------- Thoi gian dung bua: mien phi ban trong FREE_STAY_HOURS gio, qua gio thu phu phi + bat buoc coc ---------- */
function durationHours() { return Number($('bkDuration').value) || FREE_STAY_HOURS; }
function isOvertime() { return durationHours() > FREE_STAY_HOURS; }
function overtimeFee() {
    if (!isOvertime()) return 0;
    const halfHours = Math.ceil((durationHours() - FREE_STAY_HOURS) * 2);
    return Math.round(EXTRA_HOUR_FEE * halfHours / 2);
}
function durationLabel(h) {
    const whole = Math.floor(h), mins = Math.round((h - whole) * 60);
    return (whole ? whole + ' giờ' : '') + (mins ? (whole ? ' ' : '') + mins + ' phút' : '');
}
function renderDurationNote() {
    const sel = $('bkDuration');
    if (!sel) return;
    Array.from(sel.options).forEach(o => {
        const h = Number(o.value);
        o.textContent = durationLabel(h) + (h <= FREE_STAY_HOURS ? ' · miễn phí bàn' : ' · có phụ phí');
    });
    const note = $('durationNote');
    if (!note) return;
    if (isOvertime()) {
        note.className = 'bk-duration-note is-warn';
        note.innerHTML = '<i class="fa-solid fa-triangle-exclamation"></i> Bạn chọn ' + durationLabel(durationHours())
            + ', vượt ' + durationLabel(durationHours() - FREE_STAY_HOURS) + ' so với thời gian miễn phí. Phụ phí <strong>'
            + fmtVnd(overtimeFee()) + '</strong> và <strong>bắt buộc đặt cọc</strong>.';
    } else {
        note.className = 'bk-duration-note';
        note.innerHTML = '<i class="fa-regular fa-clock"></i> Dùng bữa từ <strong>' + durationLabel(FREE_STAY_HOURS)
            + ' trở xuống</strong> không tính phí giờ ngồi. Ngồi lâu hơn thu thêm '
            + fmtVnd(EXTRA_HOUR_FEE) + ' mỗi giờ và phải đặt cọc.';
    }
}

function selectedTableSurcharge() {
    const tableOpt = $('bkTable').selectedOptions[0];
    return tableOpt ? Number(tableOpt.dataset.surcharge || 0) : 0;
}
function depositRequired() {
    // Bat buoc coc khi co dich vu, ngoi qua gio mien phi hoac ban co phu thu
    return HAS_SERVICES || isOvertime() || selectedTableSurcharge() > 0;
}
function getSubtotal() {
    const slot = findSlot($('bkTime').value);
    const tableOpt = $('bkTable').selectedOptions[0];
    const tableFee = tableOpt ? Number(tableOpt.dataset.surcharge || 0) : 0;
    return (slot ? slot.surcharge : 0) + tableFee + overtimeFee() + SERVICES_TOTAL;
}
function recalcBillSummary() {
    renderDurationNote();
    const slot = findSlot($('bkTime').value);
    const tableOpt = $('bkTable').selectedOptions[0];
    const fees = (slot ? slot.surcharge : 0) + (tableOpt ? Number(tableOpt.dataset.surcharge || 0) : 0) + overtimeFee();
    const total = Math.max(0, getSubtotal() - appliedDiscount);
    const deposit = depositRequired() ? Math.round(total * DEPOSIT_PERCENT / 100) : 0;
    $('billTableSurcharge').textContent = fmtVnd(fees);
    $('billDiscount').textContent = '-' + fmtVnd(appliedDiscount);
    $('billGrandTotal').textContent = fmtVnd(total);
    $('billDeposit').textContent = deposit > 0 ? fmtVnd(deposit) : 'Không cần cọc';
    $('billRemaining').textContent = fmtVnd(Math.max(0, total - deposit));

    const notice = $('depositNotice');
    if (deposit > 0) {
        notice.className = 'alert alert-warning mt-3 mb-0';
        const why = [];
        if (HAS_SERVICES) why.push('có chọn dịch vụ');
        if (selectedTableSurcharge() > 0) why.push('bàn có phụ thu ' + fmtVnd(selectedTableSurcharge()));
        if (isOvertime()) why.push('ngồi quá ' + durationLabel(FREE_STAY_HOURS));
        notice.innerHTML = '<i class="fa-solid fa-qrcode"></i> ' + (why.length ? 'Do ' + why.join(', ') + ', cần' : 'Cần')
            + ' đặt cọc <strong>' + fmtVnd(deposit) + '</strong> ('
            + DEPOSIT_PERCENT + '%) bằng chuyển khoản QR. Sau khi xác nhận bạn có <strong>' + DEPOSIT_MINUTES
            + ' phút</strong> để chuyển khoản, quá hạn đơn sẽ tự hủy.';
        $('submitBookingLabel').textContent = 'Xác nhận & chuyển khoản cọc';
    } else {
        notice.className = 'alert alert-success mt-3 mb-0';
        notice.innerHTML = '<i class="fa-solid fa-circle-check"></i> Không cần đặt cọc. '
            + 'Bạn đặt bàn không phụ thu trong ' + durationLabel(FREE_STAY_HOURS) + ' và không chọn dịch vụ nên '
            + 'chỉ cần thanh toán tại nhà hàng.';
        $('submitBookingLabel').textContent = 'Xác nhận đặt bàn';
    }
}

/* ---------- Kiem tra tung buoc ---------- */
function validateStep(step) {
    if (step >= 2) {
        const d = $('bkDate').value, t = $('bkTime').value;
        if (!d) return fail('Vui lòng chọn ngày.', 1, 'bkDate');
        if (d < TODAY) return fail('Ngày đặt bàn không được là ngày trong quá khứ.', 1, 'bkDate');
        if (d > $('bkDate').max) return fail('Chỉ được đặt trước tối đa ' + MAX_ADVANCE_DAYS + ' ngày.', 1, 'bkDate');
        const g = Number($('bkGuests').value);
        if (!g || g < 1 || g > 20) return fail('Số người phải từ 1 đến 20.', 1, 'bkGuests');
        if (!t) return fail('Vui lòng chọn giờ đến.', 1, 'bkTime');
        if (!findSlot(t)) return fail('Giờ ' + t + ' nằm ngoài giờ mở cửa.', 1, 'bkTime');
        const tooSoon = arrivalIssue();
        if (tooSoon && tooSoon.indexOf('ngoài giờ mở cửa') < 0) return fail(tooSoon, 1, 'bkTime');
        if (Number($('bkDuration').value) > MAX_STAY_HOURS) return fail('Thời gian dùng bữa tối đa ' + MAX_STAY_HOURS + ' giờ.', 1, 'bkDuration');
        if (!$('bkTable').value) return fail('Vui lòng chọn bàn.', 1, 'bkTable');
    }
    if (step >= 3) {
        if ($('bookerName').value.trim().length < 2) return fail('Vui lòng nhập họ tên.', 2, 'bookerName');
        if (!/^0\d{9}$/.test($('bookerPhone').value.replace(/\s+/g, ''))) return fail('Số điện thoại không hợp lệ (VD: 0901234567).', 2, 'bookerPhone');
    }
    return true;
}
function fail(msg, step, fieldId) {
    showStep(step);
    if (typeof App !== 'undefined' && App.toast) App.toast(msg, 'error'); else alert(msg);
    const el = $(fieldId); if (el) el.focus();
    return false;
}

function fillReview() {
    const tableOpt = $('bkTable').selectedOptions[0];
    $('rvGuests').textContent = $('bkGuests').value + ' người';
    $('rvDate').textContent = fmtDate($('bkDate').value);
    $('rvTime').textContent = $('bkTime').value + ' (' + $('bkDuration').value + ' giờ)';
    $('rvTable').textContent = tableOpt && tableOpt.value ? tableOpt.dataset.label : '';
    $('rvName').textContent = $('bookerName').value;
    $('rvPhone').textContent = $('bookerPhone').value;
    $('rvPartner').textContent = $('partnerName').value;
    $('rvPartnerRow').style.display = $('partnerName').value ? '' : 'none';
    $('rvNotes').textContent = $('specialNotes').value;
    $('rvNotesRow').style.display = $('specialNotes').value ? '' : 'none';
}

function showStep(step) {
    currentStep = step;
    document.querySelectorAll('.bk-panel').forEach(p => p.classList.toggle('active', p.id === 'panel' + step));
    document.querySelectorAll('.bk-step-tab').forEach(t => {
        const n = Number(t.dataset.step);
        t.classList.toggle('active', n === step);
        t.classList.toggle('done', n < step);
    });
    if (step === 3) fillReview();
    try { sessionStorage.setItem('bk_step', String(step)); } catch (e) {}
    window.scrollTo({ top: 0, behavior: 'smooth' });
}
function goStep(step) {
    if (step > currentStep && !validateStep(step)) return;
    if (step > 1) saveDraft();
    rememberContact();
    showStep(step);
}

/* ---------- Ma giam gia ---------- */
function pickCouponFromBadge(btn) { $('couponCodeInput').value = btn.dataset.code || ''; applyCouponAjax(); }
async function applyCouponAjax() {
    const code = ($('couponCodeInput').value || '').trim();
    const feedback = $('couponFeedback');
    appliedDiscount = 0;
    if (!code) { feedback.innerHTML = ''; recalcBillSummary(); return; }
    try {
        const res = await fetch(CTX + '/api/coupons/validate?code=' + encodeURIComponent(code) + '&subtotal=' + encodeURIComponent(getSubtotal()));
        const json = await res.json();
        if (json.success && json.data) {
            appliedDiscount = Number(json.data.discountAmount || 0);
            feedback.style.color = 'var(--color-success)';
            feedback.textContent = 'Đã áp dụng ' + json.data.code + ': giảm ' + fmtVnd(appliedDiscount);
        } else {
            feedback.style.color = 'var(--color-danger)';
            feedback.textContent = json.message || 'Mã giảm giá không hợp lệ.';
        }
    } catch (err) {
        feedback.style.color = 'var(--color-danger)';
        feedback.textContent = 'Không thể kiểm tra mã giảm giá lúc này.';
    }
    recalcBillSummary();
}

document.addEventListener('DOMContentLoaded', function () {
    restoreContact();

    // Doi ngay -> tai lai trang de lay gio mo cua cua ngay moi (giu nguyen cac lua chon khac)
    $('bkDate').addEventListener('change', async function () {
        if (this.value && this.value < TODAY) { fail('Ngày đặt bàn không được là ngày trong quá khứ.', 1, 'bkDate'); this.value = TODAY; return; }
        rememberContact();
        await saveDraft();
        try { sessionStorage.setItem('bk_step', '1'); } catch (e) {}
        window.location.href = CTX + '/booking/create';
    });
    $('bkTime').addEventListener('change', function () { refreshLiveTables(); saveDraft(); });
    $('bkGuests').addEventListener('input', function () { applyTableFilter(); if (guestFloorMap) guestFloorMap.setGuestCount(Number($('bkGuests').value || 0)); });
    $('bkGuests').addEventListener('change', saveDraft);
    $('bkDuration').addEventListener('change', function () { refreshLiveTables(); recalcBillSummary(); saveDraft(); });
    $('bkTable').addEventListener('change', function () { recalcBillSummary(); saveDraft(); if (guestFloorMap) guestFloorMap.select($('bkTable').value); });

    // Di chon dich vu: luu lai ngay/gio/ban/lien he truoc khi chuyen trang, quay lai mo dung buoc 2
    document.querySelectorAll('.js-service-link').forEach(a => a.addEventListener('click', async function (e) {
        e.preventDefault();
        rememberContact();
        try { sessionStorage.setItem('bk_step', currentStep === 1 ? '1' : '2'); } catch (err) {}
        await saveDraft();
        window.location.href = this.href;
    }));

    $('masterBookingForm').addEventListener('submit', function (e) {
        if (!validateStep(3)) { e.preventDefault(); return; }
        rememberContact();
        $('submitBookingBtn').disabled = true;
        try { sessionStorage.removeItem('bk_step'); } catch (err) {}
    });

    // Ngay luu tu lan truoc da qua -> dua ve hom nay, khong cho chon ngay qua khu
    if ($('bkDate').value && $('bkDate').value < TODAY) { $('bkDate').value = TODAY; }
    applyTableFilter();
    refreshLiveTables(); // ve so do ban theo tang ngay khi mo trang (chua chon gio / gio da qua -> khoa chon ban)
    // De trang mo lau ma gio den troi qua thi khoa lai, khong de giu ban da chon
    setInterval(function () {
        const issue = arrivalIssue();
        if (issue && issue !== tableLockReason) lockAllTables(issue);
    }, 30000);
    let start = 1;
    try { start = Number(sessionStorage.getItem('bk_step') || (location.hash === '#step-review' ? 3 : 1)); } catch (e) {}
    if (location.hash === '#step-review') start = 3;
    showStep(start >= 1 && start <= 3 ? start : 1);
});
</script>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
