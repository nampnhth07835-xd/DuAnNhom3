<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<style>
    .bk-steps { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin-bottom: 12px; }
    .bk-step-tab { display: flex; align-items: center; gap: 8px; padding: 10px 12px;
        border: 1.5px solid var(--color-border); border-radius: 12px; background: #FFF; color: var(--color-text-muted);
        font-weight: 600; font-size: 0.85rem; cursor: pointer; transition: all .18s ease; }
    .bk-step-tab:hover { border-color: var(--color-border-strong); color: var(--color-text); }
    .bk-step-tab .num { width: 24px; height: 24px; border-radius: 50%; display: inline-flex; align-items: center;
        justify-content: center; background: var(--color-surface-alt); font-size: 0.8rem; font-variant-numeric: tabular-nums; flex-shrink: 0; }
    .bk-step-tab.active { border-color: var(--color-primary); background: var(--color-primary-soft); color: var(--color-primary-dark); box-shadow: 0 4px 12px rgba(123,30,59,0.1); }
    .bk-step-tab.active .num, .bk-step-tab.done .num { background: var(--color-primary); color: #FFF; }
    .bk-panel { display: none; }
    .bk-panel.active { display: grid; gap: 16px; animation: fcFlipIn .24s ease-out; }
    @keyframes fcFlipIn {
        from { opacity: 0; transform: translateY(8px) scale(0.99); }
        to { opacity: 1; transform: translateY(0) scale(1); }
    }
    .fc-progress { height: 5px; background: var(--color-surface-alt); border-radius: 999px; overflow: hidden; margin-bottom: 18px; }
    .fc-progress-bar { height: 100%; background: var(--color-primary); border-radius: 999px; transition: width .25s ease; }
    .fc-chips { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 6px; }
    .fc-chip { border: 1px solid var(--color-border); background: #FFF; color: var(--color-text); border-radius: 999px;
        padding: 5px 12px; font-size: 0.8rem; font-weight: 600; cursor: pointer; transition: all .15s ease; }
    .fc-chip:hover { border-color: var(--color-primary); color: var(--color-primary); }
    .fc-chip.is-picked { background: var(--color-primary); color: #FFF; border-color: var(--color-primary); }
    .fc-skip-banner { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap;
        padding: 12px 16px; border-radius: 12px; background: #FDF4F7; border: 1px dashed var(--color-primary); }
    @media (max-width: 720px) { .bk-steps { grid-template-columns: repeat(2, 1fr); } }
    .bk-review-row { display: flex; justify-content: space-between; gap: 12px; padding: 10px 0;
        border-bottom: 1px dashed var(--color-border); font-size: 0.92rem; font-variant-numeric: tabular-nums; }
    .bk-review-row span:first-child { color: var(--color-text-muted); }
    .bk-nav { display: flex; justify-content: space-between; gap: 12px; }
    .bk-addon-row { padding: 14px 16px; border: 1px solid var(--color-border); border-radius: 10px; background: #FFF; transition: border-color .16s ease; }
    .bk-addon-row:hover { border-color: var(--color-border-strong); }
    .bk-addon-price { font-weight: 600; color: var(--color-primary); font-variant-numeric: tabular-nums; margin-bottom: 4px; }
    .bk-summary-nums { font-variant-numeric: tabular-nums; }
    .bk-summary-card .flex-between { gap: 10px; align-items: baseline; }
    .bk-summary-card .flex-between strong { white-space: nowrap; flex-shrink: 0; }
    .bk-summary-card .form-select { width: 100%; max-width: 100%; overflow: hidden; text-overflow: ellipsis; }
    .bk-layout-step1 { grid-template-columns: 1fr !important; max-width: 780px; margin: 0 auto; }
    .bk-layout-step1 > aside { display: none !important; }
</style>

<main class="section-sm">
    <div class="container">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <h1 class="mb-0" style="font-size: 1.9rem;">Đặt bàn</h1>
            <a href="${ctx}/booking/my-bookings" class="btn btn-outline btn-sm">
                <i class="fa-solid fa-receipt"></i> Đơn của tôi
            </a>
        </div>

        <c:if test="${restaurantClosed}">
            <div class="alert alert-warning mb-3">
                <i class="fa-solid fa-store-slash"></i>
                <strong>Nhà hàng hiện đang tạm ngừng nhận đặt bàn trực tuyến.</strong> Vui lòng quay lại sau hoặc gọi Hotline 1900 6868 để được hỗ trợ.
            </div>
            <div class="flex gap-sm mb-3"><a href="${ctx}/booking/my-bookings" class="btn btn-outline">Xem đơn của tôi</a><a href="${ctx}/home" class="btn btn-primary">Về trang chủ</a></div>
        </c:if>
        <c:if test="${not restaurantClosed}">

        <div class="bk-steps">
            <div class="bk-step-tab" data-step="1" onclick="goStep(1)"><span class="num">1</span> Lịch hẹn</div>
            <div class="bk-step-tab" data-step="2" onclick="goStep(2)"><span class="num">2</span> Chọn bàn</div>
            <div class="bk-step-tab" data-step="3" onclick="goStep(3)"><span class="num">3</span> Dịch vụ &amp; liên hệ</div>
            <div class="bk-step-tab" data-step="4" onclick="goStep(4)"><span class="num">4</span> Xác nhận</div>
        </div>
        <div class="fc-progress"><div class="fc-progress-bar" id="fcProgressBar" style="width: 25%;"></div></div>

        <form id="masterBookingForm" method="post" action="${ctx}/booking/create" novalidate>
            <input type="hidden" id="bkRestaurant" name="restaurantId" value="${restaurants[0].restaurantId}">
            <div id="bkGrid" style="display: grid; grid-template-columns: 1.35fr 0.85fr; gap: 24px; align-items: start;" class="hero-grid">
                <div>
                    <!-- ===== THE 1: SO NGUOI, NGAY, GIO ===== -->
                    <section class="bk-panel" id="panel1">
                        <div class="card">
                            <div class="card-header flex-between">
                                <h3 class="mb-0"><i class="fa-regular fa-calendar-check" style="color: var(--color-primary);"></i> Thẻ 1/4 · Khi nào hai bạn đến?</h3>
                                <span class="badge badge-neutral">Chọn nhanh</span>
                            </div>
                            <div class="card-body">
                                <div class="grid grid-2" style="gap: 16px;">
                                    <div class="form-group">
                                        <label class="form-label" for="bkGuests">Số người <span class="required">*</span></label>
                                        <input id="bkGuests" name="guestCount" type="number" min="${guestMin}" max="${guestMax}" class="form-control" data-no-hint
                                               value="${draft.guestCount > 0 ? draft.guestCount : (guestMin > 2 ? guestMin : (guestMax < 2 ? guestMax : 2))}">
                                        <div class="fc-chips" id="guestQuickChips">
                                            <button type="button" class="fc-chip" data-guests="2">2 người</button>
                                            <button type="button" class="fc-chip" data-guests="4">4 người</button>
                                            <button type="button" class="fc-chip" data-guests="6">6 người</button>
                                            <button type="button" class="fc-chip" data-guests="8">8 người</button>
                                        </div>
                                        <div class="fe-hint">Từ <strong>${guestMin} đến ${guestMax} người</strong> (theo bàn của nhà hàng). Đoàn đông hơn gọi 1900 6868.</div>
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="bkDate">Ngày hẹn <span class="required">*</span></label>
                                        <input id="bkDate" name="bookingDate" type="date" class="form-control"
                                               min="<c:out value='${todayDate}'/>" max="<c:out value='${maxDate}'/>" value="<c:out value='${draft.bookingDate}'/>">
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="bkTime">Giờ đến <span class="required">*</span></label>
                                        <input id="bkTime" name="arrivalTime" type="time" step="300" class="form-control" data-ranges="<c:forEach var='ts' items='${timeSlots}' varStatus='st'><c:out value='${fn:substring(ts.startTime, 0, 5)}'/>-<c:out value='${fn:substring(ts.endTime, 0, 5)}'/><c:if test='${!st.last}'>,</c:if></c:forEach>" data-no-past data-date-input="bkDate" data-lead="<c:out value='${minLeadMinutes}'/>"
                                               value="<c:out value='${draft.arrivalTime}'/>">
                                        <div class="text-muted mt-1" style="font-size: 0.8rem;">
                                            Giờ mở cửa:
                                            <c:forEach var="ts" items="${timeSlots}" varStatus="st">
                                                <c:out value="${ts.timeRangeLabel}"/><c:if test="${!st.last}">, </c:if>
                                            </c:forEach>
                                            <c:if test="${empty timeSlots}"><strong style="color: var(--color-danger);">Ngày này nhà hàng nghỉ</strong></c:if>
                                            <div id="bkLeadReqBox" class="mt-1" style="${minLeadMinutes > 0 ? '' : 'display:none;'}"><i class="fa-regular fa-clock"></i>
                                                <span id="bkLeadReasonTxt"><c:if test="${not empty leadReason}"><c:out value="${leadReason}"/>: </c:if></span>đặt trước ít nhất <strong id="bkLeadLabelTxt"><c:out value="${leadLabel}"/></strong><span id="bkLeadSuffixTxt"><c:if test="${not empty leadReason}"> để nhà hàng kịp chuẩn bị</c:if></span>.
                                            </div>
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
                            </div>
                        </div>
                        <div class="bk-nav">
                            <span></span>
                            <button type="button" class="btn btn-primary" onclick="goStep(2)">Tiếp tục · Chọn bàn <i class="fa-solid fa-arrow-right"></i></button>
                        </div>
                    </section>

                    <!-- ===== THE 2: CHON BAN ===== -->
                    <section class="bk-panel" id="panel2">
                        <div class="card">
                            <div class="card-header flex-between">
                                <h3 class="mb-0"><i class="fa-solid fa-map-location-dot" style="color: var(--color-primary);"></i> Thẻ 2/4 · Sơ đồ bàn</h3>
                                <span class="text-muted" style="font-size: 0.82rem;">Chạm bàn trống trên sơ đồ hoặc chọn bên Tạm tính</span>
                            </div>
                            <div class="card-body bk-space-picker">
                                <div id="guestLiveFloorMap"><div class="text-muted" style="font-size: 0.85rem;">Chọn ngày và giờ để xem bàn trống.</div></div>
                            </div>
                        </div>
                        <div class="bk-nav">
                            <button type="button" class="btn btn-ghost" onclick="goStep(1)"><i class="fa-solid fa-arrow-left"></i> Đổi ngày/giờ</button>
                            <button type="button" class="btn btn-primary" onclick="goStep(3)">Tiếp tục · Dịch vụ &amp; liên hệ <i class="fa-solid fa-arrow-right"></i></button>
                        </div>
                    </section>

                    <!-- ===== THE 3: DICH VU & THONG TIN LIEN HE ===== -->
                    <section class="bk-panel" id="panel3">
                        <div class="fc-skip-banner">
                            <div>
                                <strong>Chỉ đặt bàn nhanh?</strong>
                                <div class="text-muted" style="font-size: 0.82rem;">Điền thông tin liên hệ bên dưới nếu muốn gọi món tại quán.</div>
                            </div>
                            <button type="button" class="btn btn-outline btn-sm" onclick="goStep(4)">Bỏ qua dịch vụ · Xác nhận ngay <i class="fa-solid fa-forward"></i></button>
                        </div>
                        <div class="card">
                            <div class="card-header">
                                <h3 class="mb-0"><i class="fa-solid fa-wand-magic-sparkles" style="color: var(--color-primary);"></i> Thẻ 3/4 · Dịch vụ đi kèm</h3>
                                <span class="text-muted" style="font-size: 0.85rem;">Không bắt buộc</span>
                            </div>
                            <div class="card-body" style="display: grid; gap: 12px;">
                            <!-- 2.1 Theme & Decor -->
                            <div class="bk-addon-row">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-palette" style="color: var(--color-primary);"></i> Chủ đề &amp; trang trí bàn</strong>
                                        <div class="text-muted" id="sumDecorText" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasDecorSelection()}">
                                                    Chủ đề: <strong><c:out value="${not empty draft.themeName ? draft.themeName : 'Thiết kế riêng'}"/></strong>
                                                    <c:if test="${not empty draft.colorTone}"> · Tông: <c:out value="${draft.colorTone}"/></c:if>
                                                    <c:if test="${draft.keepSecret}"> · <span class="badge badge-warning">Giữ bí mật</span></c:if>
                                                    <c:if test="${not empty draft.customTextContent}"> · Lời chúc: &ldquo;<c:out value="${draft.customTextContent}"/>&rdquo;</c:if>
                                                </c:when>
                                                <c:otherwise>Chưa chọn gói trang trí bàn hẹn hò.</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div class="bk-addon-price" id="sumDecorPrice">
                                            <fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <button type="button" class="btn btn-ghost btn-sm" id="btnPickDecor" onclick="openServiceModal('bkDecorModal')">${draft.hasDecorSelection() ? 'Chỉnh sửa' : '+ Chọn trang trí'}</button>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.2 Cake -->
                            <div class="bk-addon-row">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-cake-candles" style="color: var(--color-primary);"></i> Bánh sự kiện</strong>
                                        <div class="text-muted" id="sumCakeText" style="font-size: 0.84rem;">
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
                                        <div class="bk-addon-price" id="sumCakePrice">
                                            <fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <button type="button" class="btn btn-ghost btn-sm" id="btnPickCake" onclick="openServiceModal('bkCakeModal')">${draft.hasCakeSelection() ? 'Chỉnh sửa' : '+ Chọn bánh'}</button>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.3 Flowers & Gifts -->
                            <div class="bk-addon-row">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-gift" style="color: var(--color-primary);"></i> Hoa tươi &amp; quà tặng</strong>
                                        <div class="text-muted" id="sumGiftText" style="font-size: 0.84rem;">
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
                                        <div class="bk-addon-price" id="sumGiftPrice">
                                            <fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <button type="button" class="btn btn-ghost btn-sm" id="btnPickGift" onclick="openServiceModal('bkGiftModal')">${draft.hasGiftSelection() ? 'Chỉnh sửa' : '+ Chọn hoa/quà'}</button>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.4 Menu, Combo & Dietary -->
                            <div class="bk-addon-row">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-wine-glass" style="color: var(--color-primary);"></i> Thực đơn, combo cặp đôi &amp; dị ứng</strong>
                                        <div class="text-muted" id="sumMenuText" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasMenuSelection()}">
                                                    <c:if test="${not empty draft.comboName}">Combo: <strong><c:out value="${draft.comboName}"/></strong> · </c:if>
                                                    <c:if test="${not empty draft.extraMenuItemQuantities}">+${draft.extraMenuItemQuantities.size()} món gọi thêm</c:if>
                                                    <c:if test="${not empty comboSwapLines}">
                                                        <div class="mt-1"><i class="fa-solid fa-right-left"></i> Đổi món:
                                                            <c:forEach var="sw" items="${comboSwapLines}" varStatus="st"><c:out value="${sw}"/><c:if test="${not st.last}">; </c:if></c:forEach>
                                                            <c:if test="${draft.comboSwapSurcharge > 0}"> (+<fmt:formatNumber value="${draft.comboSwapSurcharge}" type="number" groupingUsed="true"/> đ)</c:if>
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
                                        <div class="bk-addon-price" id="sumMenuPrice">
                                            <fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <button type="button" class="btn btn-ghost btn-sm" id="btnPickMenu" onclick="openServiceModal('bkMenuModal')">${draft.hasMenuSelection() ? 'Chỉnh sửa' : '+ Chọn thực đơn'}</button>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.5 Surprise Script, Media & Photography -->
                            <div class="bk-addon-row">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-heart" style="color: var(--color-primary);"></i> Kịch bản bất ngờ, nhạc/video &amp; chụp ảnh</strong>
                                        <div class="text-muted" id="sumSurpriseText" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasSurpriseSelection()}">
                                                    <c:if test="${not empty draft.scriptTitle}">Kịch bản: <strong><c:out value="${draft.scriptTitle}"/></strong></c:if>
                                                    <c:if test="${not empty draft.songTitle}"> · Nhạc: <c:out value="${draft.songTitle}"/></c:if>
                                                    <c:if test="${not empty draft.photoServiceType}"> · Quay/chụp: <span class="badge badge-info"><c:out value="${CodeLabels.of(draft.photoServiceType)}"/></span></c:if>
                                                    <c:if test="${not empty draft.secretPasscode}"> · Mật mã: <code><c:out value="${draft.secretPasscode}"/></code></c:if>
                                                </c:when>
                                                <c:otherwise>Chưa đăng ký kịch bản bất ngờ / nhiếp ảnh.</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div class="bk-addon-price" id="sumSurprisePrice">
                                            <fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <button type="button" class="btn btn-ghost btn-sm" id="btnPickSurprise" onclick="openServiceModal('bkSurpriseModal')">${draft.hasSurpriseSelection() ? 'Chỉnh sửa' : '+ Lên kịch bản'}</button>
                                    </div>
                                </div>
                            </div>
                            </div>
                        </div>

                        <div class="card">
                            <div class="card-header flex-between flex-wrap gap-sm">
                                <h3 class="mb-0"><i class="fa-regular fa-address-card" style="color: var(--color-primary);"></i> Thông tin liên hệ</h3>
                                <div class="flex gap-sm" style="align-items: center;">
                                    <label class="fc-chip is-picked" id="chipModeSelf" data-own-name="<c:out value='${currentUser.fullName}'/>" data-own-phone="<c:out value='${currentUser.phoneNumber}'/>" style="margin: 0; display: inline-flex; align-items: center; gap: 6px;">
                                        <input type="radio" name="bookingMode" value="SELF" checked style="accent-color: #fff;"> Đặt cho tôi
                                    </label>
                                    <label class="fc-chip" id="chipModeProxy" style="margin: 0; display: inline-flex; align-items: center; gap: 6px;">
                                        <input type="radio" name="bookingMode" value="PROXY" style="accent-color: #fff;"> Đặt hộ người khác
                                    </label>
                                </div>
                            </div>
                            <div class="card-body">
                                <c:if test="${not empty openBookings}">
                                    <div class="alert alert-info mb-3" style="display: block; font-size: 0.85rem;">
                                        <i class="fa-solid fa-circle-info"></i>
                                        Tài khoản đang có <strong>${fn:length(openBookings)}</strong> đơn chưa hoàn tất:
                                        <c:forEach var="ob" items="${openBookings}" varStatus="st">
                                            <a href="${ctx}/booking/detail?id=${ob.bookingId}"><strong><c:out value="${ob.bookingCode}"/></strong></a>
                                            (<c:if test="${not empty ob.bookingDate}"><fmt:parseDate value="${ob.bookingDate}" pattern="yyyy-MM-dd" var="obD"/><fmt:formatDate value="${obD}" pattern="dd/MM"/></c:if><c:if test="${not empty ob.displayTime}"> ${fn:substring(ob.displayTime, 0, 5)}</c:if> · <c:out value="${ob.bookerName}"/>)<c:if test="${!st.last}">, </c:if>
                                        </c:forEach>.
                                    </div>
                                </c:if>
                                <div id="bkSelfHint" class="text-muted mb-2" style="font-size: 0.82rem;">
                                    <i class="fa-regular fa-calendar-check"></i> Có thể đặt nhiều đơn cho chính mình miễn <strong>khác ngày hoặc không trùng khung giờ</strong>. Nếu đi đoàn đông cần nhiều bàn cùng giờ, liên hệ quán để ghép bàn.
                                </div>
                                <div id="bkProxyHint" class="alert alert-warning mb-2" style="display: none; font-size: 0.84rem; align-items: flex-start;">
                                    <i class="fa-solid fa-user-check" style="margin-top: 3px; flex-shrink: 0;"></i>
                                    <div style="flex: 1; min-width: 0;">
                                        <strong>Đặt hộ người khác:</strong> nhập tên &amp; SĐT người trực tiếp dùng bữa (<em>khác SĐT tài khoản của bạn</em>). Được đặt trùng giờ với đơn của bạn; tiền cọc &amp; quyền theo dõi đơn vẫn thuộc tài khoản của bạn, và không áp hồ sơ dị ứng cá nhân của bạn.
                                    </div>
                                </div>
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
                                </div>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="specialNotes">Ghi chú cho nhà hàng</label>
                                    <textarea id="specialNotes" name="specialNotes" rows="3" class="form-textarea js-remember"
                                              placeholder="VD: Ưu tiên bàn yên tĩnh, có người dị ứng hải sản..."></textarea>
                                </div>
                            </div>
                        </div>
                        <div class="bk-nav">
                            <button type="button" class="btn btn-ghost" onclick="goStep(2)"><i class="fa-solid fa-arrow-left"></i> Đổi bàn</button>
                            <button type="button" class="btn btn-primary" onclick="goStep(4)">Xem lại &amp; xác nhận <i class="fa-solid fa-arrow-right"></i></button>
                        </div>
                    </section>

                    <!-- ===== THE 4: XEM LAI & XAC NHAN ===== -->
                    <section class="bk-panel" id="panel4">
                        <div class="card">
                            <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-clipboard-check" style="color: var(--color-primary);"></i> Thẻ 4/4 · Xem lại &amp; xác nhận</h3></div>
                            <div class="card-body">
                                <div class="bk-review-row"><span>Số người</span><strong id="rvGuests"></strong></div>
                                <div class="bk-review-row"><span>Ngày</span><strong id="rvDate"></strong></div>
                                <div class="bk-review-row"><span>Giờ đến</span><strong id="rvTime"></strong></div>
                                <div class="bk-review-row"><span>Bàn</span><strong id="rvTable"></strong></div>
                                <div class="bk-review-row"><span>Dịch vụ</span><strong id="rvServices">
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
                                <div class="bk-review-row"><span>Hình thức đặt</span><strong id="rvMode">Đặt cho chủ tài khoản</strong></div>
                                <div class="bk-review-row"><span>Người đặt</span><strong id="rvName"></strong></div>
                                <div class="bk-review-row"><span>Số điện thoại</span><strong id="rvPhone"></strong></div>
                                <div class="bk-review-row" id="rvNotesRow" style="border-bottom: 0;"><span>Ghi chú</span><strong id="rvNotes" style="text-align: right;"></strong></div>

                                <div id="depositNotice" class="alert mt-3 mb-0" style="font-size: 0.88rem; display: block; line-height: 1.55;"></div>
                            </div>
                        </div>
                        <div class="bk-nav">
                            <button type="button" class="btn btn-ghost" onclick="goStep(3)"><i class="fa-solid fa-arrow-left"></i> Quay lại</button>
                            <button type="submit" id="submitBookingBtn" class="btn btn-primary" style="padding: 12px 22px;" ${restaurantClosed ? 'disabled' : ''}>
                                <i class="fa-solid fa-check-double"></i> <span id="submitBookingLabel">Xác nhận đặt bàn</span>
                            </button>
                        </div>
                    </section>
                </div>

                <!-- ===== TOM TAT HOA DON ===== -->
                <aside style="position: sticky; top: 88px;">
                    <div class="card bk-summary-card">
                        <div class="card-header" style="background: #360E1D; color: #FFF;">
                            <h3 class="mb-0" style="color: #FFF;"><i class="fa-solid fa-file-invoice-dollar"></i> Tạm tính</h3>
                        </div>
                        <div class="card-body">
                            <div class="form-group">
                                <label class="form-label" for="bkTable">Tìm &amp; chọn bàn đang đặt <span class="required">*</span></label>
                                <select id="bkTable" name="tableId" class="form-select" data-cascade="floor-area">
                                    <option value="" data-surcharge="0" data-capacity="0">-- Chọn bàn còn trống --</option>
                                    <c:forEach var="t" items="${tables}">
                                        <c:set var="isLocked" value="${t.currentSlotStatus == 'BOOKED' or t.currentSlotStatus == 'BLOCKED' or t.status != 'AVAILABLE'}"/>
                                        <option value="${t.tableId}" data-surcharge="${t.surcharge}" data-capacity="${t.capacity}"
                                                data-floor="<c:out value='${t.floorName}'/>" data-area="<c:out value='${t.areaName}'/>"
                                                data-locked="${isLocked}" data-label="Bàn ${t.tableNumber} · ${t.capacity} người${t.surcharge > 0 ? ' · Phụ thu VIP' : ''}"
                                                ${draft.tableId == t.tableId ? 'selected' : ''}>
                                            Bàn <c:out value="${t.tableNumber}"/> · ${t.capacity} người<c:if test="${t.surcharge > 0}"> · Phụ thu VIP</c:if>
                                        </option>
                                    </c:forEach>
                                </select>
                                <div id="tableDroppedNotice" class="alert alert-warning mt-2 mb-0" style="display: none; font-size: 0.8rem; padding: 8px 10px;"></div>
                                <div id="liveTableStatusHint" class="text-muted mt-1" style="font-size: 0.78rem;">
                                    Xem vị trí trên <button type="button" style="background:none;border:0;padding:0;color:var(--color-primary);cursor:pointer;text-decoration:underline;font:inherit;" onclick="goStep(2)">sơ đồ bàn</button>.
                                </div>
                            </div>
                            <div class="bk-summary-nums" style="display: grid; gap: 10px; font-size: 0.92rem;">
                                <div class="flex-between"><span class="text-muted">Phụ thu bàn &amp; giờ ngồi thêm</span><strong id="billTableSurcharge">0 đ</strong></div>
                                <div class="flex-between" id="billRowDecor" style="${draft.estimatedDecorCost > 0 ? '' : 'display:none;'}"><span class="text-muted">Trang trí</span><strong id="billDecorAmt"><fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ</strong></div>
                                <div class="flex-between" id="billRowCake" style="${draft.cakePrice > 0 ? '' : 'display:none;'}"><span class="text-muted">Bánh</span><strong id="billCakeAmt"><fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ</strong></div>
                                <div class="flex-between" id="billRowGift" style="${draft.giftPrice > 0 ? '' : 'display:none;'}"><span class="text-muted">Hoa &amp; quà</span><strong id="billGiftAmt"><fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ</strong></div>
                                <div class="flex-between" id="billRowMenu" style="${draft.estimatedMenuCost > 0 ? '' : 'display:none;'}"><span class="text-muted">Thực đơn</span><strong id="billMenuAmt"><fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ</strong></div>
                                <div class="flex-between" id="billRowPhoto" style="${draft.photographyFee > 0 ? '' : 'display:none;'}"><span class="text-muted">Chụp ảnh / quay phim</span><strong id="billPhotoAmt"><fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ</strong></div>
                            </div>
                            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 14px 0;">
                            <div class="flex-between mb-2" style="font-size: 1.1rem;">
                                <strong>Tổng cộng</strong>
                                <strong id="billGrandTotal" style="color: var(--color-primary); font-size: 1.25rem;">0 đ</strong>
                            </div>
                            <div class="flex-between mb-1" style="font-size: 0.88rem;">
                                <span class="text-muted">Tiền cọc <span id="billDepositPct">(<fmt:formatNumber value="${not empty policy ? policy.depositRequirementPercent : 30}" maxFractionDigits="0"/>% tổng)</span></span>
                                <strong id="billDeposit" style="color: #8A5A00;">0 đ</strong>
                            </div>
                            <div class="flex-between" style="font-size: 0.88rem;">
                                <span class="text-muted">Thanh toán tại quán</span>
                                <strong id="billRemaining">0 đ</strong>
                            </div>
                            <div class="mt-2 text-muted" style="font-size: 0.78rem;">
                                <i class="fa-solid fa-ticket"></i> Mã giảm giá được áp dụng khi thanh toán hóa đơn.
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
        </c:if>
    </div>
</main>
<c:if test="${not restaurantClosed}">

<%-- POPUP 1: Chu de & Trang tri ban --%>
<div id="bkDecorModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 1020px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-palette" style="color: var(--color-primary);"></i> Chủ đề &amp; trang trí bàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="bkDecorForm">
            <div class="modal-body" style="padding: 16px 20px; max-height: 76vh; overflow-y: auto; display: grid; gap: 14px;">
                <div class="flex flex-wrap gap-sm" style="border-bottom: 1px solid var(--color-border); padding-bottom: 10px;">
                    <button type="button" class="btn btn-primary btn-sm bk-decor-tab" data-tab="1" onclick="switchBkDecorTab(1)"><i class="fa-solid fa-palette"></i> 1. Chủ đề &amp; kiểu bàn</button>
                    <button type="button" class="btn btn-outline btn-sm bk-decor-tab" data-tab="2" onclick="switchBkDecorTab(2)"><i class="fa-solid fa-wand-magic-sparkles"></i> 2. Phụ kiện trang trí</button>
                </div>
                <div id="bkDecorPanel1" style="display: grid; gap: 14px;">
                    <div>
                        <label class="form-label" for="bkThemeId">Chủ đề trang trí</label>
                        <select id="bkThemeId" name="themeId" class="form-select" data-card-picker data-ctx="${ctx}" data-icon="fa-wand-magic-sparkles" data-none="Không chọn chủ đề">
                            <option value="" data-price="0">Không chọn</option>
                            <c:forEach var="th" items="${themes}">
                                <option value="${th.themeId}" data-price="${th.basePrice}" data-img="<c:out value='${th.coverImageUrl}'/>"
                                        data-sub="<c:out value='${th.categoryLabel}'/>"
                                        ${draft.themeId == th.themeId ? 'selected' : ''}>
                                    <c:out value="${th.themeName}"/> · <fmt:formatNumber value="${th.basePrice}" type="number" groupingUsed="true"/>đ
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="bkStyleId">Kiểu bày trí bàn</label>
                        <select id="bkStyleId" name="decorStyleId" class="form-select" data-card-picker data-ctx="${ctx}" data-icon="fa-chair" data-none="Không chọn kiểu bày">
                            <option value="" data-price="0">Không chọn</option>
                            <c:forEach var="ds" items="${decorStyles}">
                                <option value="${ds.styleId}" data-price="${ds.surchargePrice}" data-img="<c:out value='${ds.previewImageUrl}'/>"
                                        ${draft.decorStyleId == ds.styleId ? 'selected' : ''}>
                                    <c:out value="${ds.styleName}"/> · <fmt:formatNumber value="${ds.surchargePrice}" type="number" groupingUsed="true"/>đ
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="grid grid-3" style="gap: 12px;">
                        <div>
                            <label class="form-label" for="bkColorTone">Tông màu trang trí</label>
                            <input id="bkColorTone" name="colorTone" type="text" class="form-control" maxlength="100"
                                   value="<c:out value='${not empty draft.colorTone ? draft.colorTone : draft.themeColorTone}'/>"
                                   placeholder="VD: Vàng Champagne, Đỏ rượu...">
                        </div>
                        <div>
                            <label class="form-label" for="bkSetupTime">Giờ hoàn tất trang trí</label>
                            <input id="bkSetupTime" name="setupDeadlineTime" type="time" class="form-control"
                                   value="<c:out value='${draft.setupDeadlineTime}'/>">
                            <div id="bkSetupTimeHint" class="nb-live-hint"></div>
                        </div>
                        <div>
                            <label class="form-label" for="bkDecorText">Lời chúc / chữ bảng tên</label>
                            <input id="bkDecorText" name="customTextContent" type="text" class="form-control" maxlength="200"
                                   value="<c:out value='${draft.customTextContent}'/>" placeholder="VD: Happy Anniversary!">
                        </div>
                    </div>
                    <label style="display: inline-flex; align-items: center; gap: 8px; font-size: 0.88rem; cursor: pointer;">
                        <input type="checkbox" name="keepSecret" value="1" ${draft.keepSecret ? 'checked' : ''}>
                        <span>Giữ bí mật tuyệt đối cho tới giờ bất ngờ</span>
                    </label>
                </div>
                <div id="bkDecorPanel2" style="display: none;">
                    <label class="form-label mb-1">Phụ kiện trang trí chọn kèm</label>
                    <div class="dc-svc-grid">
                        <c:forEach var="s" items="${decorServices}">
                            <c:set var="dq" value="${not empty draft.decorServiceQuantities[s.serviceId] ? draft.decorServiceQuantities[s.serviceId] : 0}"/>
                            <div class="dc-svc-card ${dq > 0 ? 'is-picked' : ''}">
                                <div style="display: flex; justify-content: space-between; gap: 6px; align-items: flex-start;">
                                    <strong style="font-size: 0.84rem; line-height: 1.3;"><c:out value="${s.serviceName}"/></strong>
                                    <span class="badge badge-neutral" style="font-size: 0.68rem; flex-shrink: 0;"><c:out value="${s.categoryLabel}"/></span>
                                </div>
                                <div class="dc-svc-foot">
                                    <strong style="color: var(--color-primary); font-size: 0.85rem;"><fmt:formatNumber value="${s.unitPrice}" type="number" groupingUsed="true"/>đ</strong>
                                    <div class="flex" style="align-items: center; gap: 4px;">
                                        <button type="button" class="btn btn-outline btn-sm" style="width: 28px; height: 28px; padding: 0;" onclick="stepBkSvcQty(this, -1)">&minus;</button>
                                        <input type="number" name="svcQty_${s.serviceId}" min="0" max="50" value="${dq}" class="form-control bk-decor-qty"
                                               data-price="${s.unitPrice}" style="width: 44px; min-height: 28px; padding: 2px; text-align: center;">
                                        <button type="button" class="btn btn-outline btn-sm" style="width: 28px; height: 28px; padding: 0;" onclick="stepBkSvcQty(this, 1)">+</button>
                                    </div>
                                </div>
                            </div>
                        </c:forEach>
                    </div>
                </div>
            </div>
            <div class="modal-footer flex-between" style="width: 100%;">
                <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="clearDecorPopup()">Xóa chọn</button>
                <div class="flex gap-sm" style="align-items: center;">
                    <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-check"></i> Lưu trang trí</button>
                </div>
            </div>
        </form>
    </div>
</div>

<%-- POPUP 2: Banh su kien --%>
<div id="bkCakeModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 860px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-cake-candles" style="color: var(--color-primary);"></i> Bánh sự kiện</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="bkCakeForm">
            <div class="modal-body" style="padding: 16px 20px; max-height: 75vh; overflow-y: auto; display: grid; gap: 12px;">
                <div>
                    <label class="form-label" for="bkCakeId">Mẫu bánh sự kiện</label>
                    <select id="bkCakeId" name="cakeId" class="form-select" data-card-picker data-ctx="${ctx}" data-icon="fa-cake-candles" data-none="Không chọn bánh">
                        <option value="" data-price="0">Không chọn</option>
                        <c:forEach var="ck" items="${cakes}">
                            <option value="${ck.cakeId}" data-price="${ck.basePrice}" data-img="<c:out value='${ck.imageUrl}'/>"
                                    data-sub="<c:out value='${ck.size}'/> · <c:out value='${ck.flavor}'/>"
                                    data-size="<c:out value='${ck.size}'/>" data-category="<c:out value='${ck.category}'/>"
                                    ${draft.cakeId == ck.cakeId ? 'selected' : ''}>
                                <c:out value="${ck.cakeName}"/> · <fmt:formatNumber value="${ck.basePrice}" type="number" groupingUsed="true"/>đ
                            </option>
                        </c:forEach>
                    </select>
                </div>
                <div class="grid grid-3" style="gap: 10px;">
                    <div id="bkCakeSizeGroup">
                        <label class="form-label" for="bkCakeSize">Kích cỡ</label>
                        <select id="bkCakeSize" name="cakeSize" class="form-select">
                            <option value="">Giữ cỡ mẫu</option>
                            <c:forEach var="sz" items="${cakeSizeFees}">
                                <option value="${sz.key}" ${draft.cakeSize == sz.key ? 'selected' : ''}><c:out value="${cakeSizeLabels[sz.key]}"/></option>
                            </c:forEach>
                        </select>
                        <div id="bkCakeSizeHint" class="nb-live-hint"></div>
                    </div>
                    <div>
                        <label class="form-label" for="bkCakeFlavor">Vị bánh</label>
                        <select id="bkCakeFlavor" name="cakeFlavor" class="form-select">
                            <option value="">Giữ vị mẫu</option>
                            <c:forEach var="fl" items="${cakeFlavors}">
                                <option value="${fl}" ${draft.cakeFlavor == fl ? 'selected' : ''}><c:out value="${flavorLabels[fl]}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="bkCandle">Nến</label>
                        <select id="bkCandle" name="candleType" class="form-select">
                            <c:forEach var="cd" items="${candleFees}">
                                <option value="${cd.key}" ${(empty draft.candleType and cd.key == 'Không dùng nến') or draft.candleType == cd.key ? 'selected' : ''}>
                                    <c:out value="${cd.key}"/><c:if test="${cd.value > 0}"> (+<fmt:formatNumber value="${cd.value}" type="number" groupingUsed="true"/>đ)</c:if>
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="bkCakeText">Chữ viết trên bánh</label>
                        <input id="bkCakeText" name="cakeWrittenText" type="text" class="form-control" maxlength="40"
                               value="<c:out value='${draft.cakeWrittenText}'/>" placeholder="VD: Happy Anniversary">
                    </div>
                    <div>
                        <label class="form-label" for="bkCakeTime">Giờ mang bánh ra</label>
                        <input id="bkCakeTime" name="cakeServingTime" type="time" class="form-control" value="<c:out value='${draft.cakeSurpriseServingTime}'/>">
                        <div id="bkCakeTimeHint" class="nb-live-hint"></div>
                    </div>
                    <div>
                        <label class="form-label" for="bkCakeColor">Màu kem</label>
                        <input id="bkCakeColor" name="cakeColor" type="text" class="form-control" maxlength="50"
                               value="<c:out value='${draft.cakeColor}'/>" placeholder="VD: hồng pastel">
                    </div>
                </div>
                <div>
                    <label class="form-label" for="bkCakeReq">Yêu cầu thêm</label>
                    <input id="bkCakeReq" name="cakeSpecialRequest" type="text" class="form-control" maxlength="300"
                           value="<c:out value='${draft.cakeSpecialRequest}'/>" placeholder="VD: ít ngọt, trang trí thêm dâu">
                </div>
            </div>
            <div class="modal-footer flex-between" style="width: 100%;">
                <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="clearSimplePopup('bkCakeForm', 'bkCakeId', 'saveCakePopup', 'bkCakeModal')">Gỡ bánh</button>
                <div class="flex gap-sm">
                    <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-check"></i> Lưu bánh</button>
                </div>
            </div>
        </form>
    </div>
</div>

<%-- POPUP 3: Hoa tuoi & Qua tang --%>
<div id="bkGiftModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 860px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-gift" style="color: var(--color-primary);"></i> Hoa tươi &amp; quà tặng</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="bkGiftForm">
            <div class="modal-body" style="padding: 16px 20px; max-height: 75vh; overflow-y: auto; display: grid; gap: 12px;">
                <div>
                    <label class="form-label" for="bkGiftId">Hoa / quà tặng</label>
                    <select id="bkGiftId" name="giftId" class="form-select" data-card-picker data-ctx="${ctx}" data-icon="fa-gift" data-none="Không chọn hoa / quà">
                        <option value="" data-price="0">Không chọn</option>
                        <c:forEach var="gf" items="${gifts}">
                            <option value="${gf.giftId}" data-price="${gf.price}" data-img="<c:out value='${gf.imageUrl}'/>"
                                    data-category="<c:out value='${gf.category}'/>"
                                    ${draft.giftId == gf.giftId ? 'selected' : ''}>
                                <c:out value="${gf.giftName}"/> · <fmt:formatNumber value="${gf.price}" type="number" groupingUsed="true"/>đ
                            </option>
                        </c:forEach>
                    </select>
                </div>
                <div class="grid grid-3" style="gap: 10px;">
                    <div id="bkGiftSizeGroup">
                        <label class="form-label" for="bkGiftSize">Cỡ bó hoa</label>
                        <select id="bkGiftSize" name="giftSize" class="form-select">
                            <c:forEach var="gs" items="${giftSizeFactors}">
                                <option value="${gs.key}" ${draft.giftSize == gs.key ? 'selected' : ''}><c:out value="${giftSizeLabels[gs.key]}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="bkGiftTone">Tông màu</label>
                        <select id="bkGiftTone" name="giftColorTone" class="form-select">
                            <option value="">Như mẫu</option>
                            <c:forEach var="tn" items="${giftColorTones}">
                                <option value="${tn}" ${draft.giftColorTone == tn ? 'selected' : ''}><c:out value="${tn}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="bkGiftTime">Giờ trao hoa / quà</label>
                        <input id="bkGiftTime" name="giftDeliveryTime" type="time" class="form-control" value="<c:out value='${draft.giftDeliveryTimeSpot}'/>">
                        <div id="bkGiftTimeHint" class="nb-live-hint"></div>
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div>
                        <label class="form-label" for="bkGiftMsg">Lời nhắn trên thiệp</label>
                        <input id="bkGiftMsg" name="giftCardMessage" type="text" class="form-control" maxlength="500"
                               value="<c:out value='${draft.giftCardMessage}'/>" placeholder="Lời chúc gửi người thương...">
                    </div>
                    <div>
                        <label class="form-label" for="bkGiftReq">Yêu cầu thêm</label>
                        <input id="bkGiftReq" name="giftSpecialRequest" type="text" class="form-control" maxlength="300"
                               value="<c:out value='${draft.giftSpecialRequest}'/>" placeholder="VD: giấy gói màu kem">
                    </div>
                </div>
            </div>
            <div class="modal-footer flex-between" style="width: 100%;">
                <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="clearSimplePopup('bkGiftForm', 'bkGiftId', 'saveGiftPopup', 'bkGiftModal')">Gỡ hoa / quà</button>
                <div class="flex gap-sm">
                    <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-check"></i> Lưu hoa / quà</button>
                </div>
            </div>
        </form>
    </div>
</div>

<%-- POPUP 4: Thuc don & Combo (Mon chinh co dinh | Mon phu doi duoc + POS goi mon co anh) --%>
<div id="bkMenuModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 1060px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-utensils" style="color: var(--color-primary);"></i> Thực đơn, combo cặp đôi &amp; dị ứng</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="bkMenuForm">
            <div class="modal-body" style="padding: 16px 20px; max-height: 75vh; overflow-y: auto; display: grid; gap: 14px;">
                <div>
                    <label class="form-label">Combo cặp đôi (món chính cố định, món phụ có thể đổi nếu cho phép)</label>
                    <select id="bkComboId" name="comboId" class="form-select" style="display: none;">
                        <option value="" ${empty draft.comboId ? 'selected' : ''}>Không chọn</option>
                        <c:forEach var="cb" items="${combos}">
                            <option value="${cb.comboId}" ${draft.comboId == cb.comboId ? 'selected' : ''}><c:out value="${cb.comboName}"/></option>
                        </c:forEach>
                    </select>
                    <div class="nb-combo-cards" id="bkComboCards">
                        <button type="button" class="nb-combo-card ${empty draft.comboId ? 'is-picked' : ''}" data-combo-pick="">
                            <div class="nb-combo-head">
                                <span class="nb-combo-thumb"><i class="fa-solid fa-ban"></i></span>
                                <div>
                                    <strong style="font-size: 0.9rem;">Không chọn combo</strong>
                                    <div class="text-muted" style="font-size: 0.76rem;">Chỉ chọn món lẻ hoặc gọi tại quán</div>
                                </div>
                                <span class="badge badge-neutral">0 đ</span>
                            </div>
                        </button>
                        <c:forEach var="cb" items="${combos}">
                            <c:set var="cbImg" value="${cb.imageUrl}"/>
                            <c:if test="${not empty cbImg and not fn:startsWith(cbImg, 'http') and not fn:startsWith(cbImg, '//')}">
                                <c:set var="cbImg" value="${ctx}${cbImg}"/>
                            </c:if>
                            <button type="button" class="nb-combo-card ${draft.comboId == cb.comboId ? 'is-picked' : ''}" data-combo-pick="${cb.comboId}">
                                <div class="nb-combo-head">
                                    <span class="nb-combo-thumb">
                                        <c:choose>
                                            <c:when test="${not empty cbImg}"><img src="${cbImg}" alt="<c:out value='${cb.comboName}'/>" loading="lazy" onerror="this.parentElement.innerHTML='<i class=\'fa-solid fa-plate-wheat\'></i>';"></c:when>
                                            <c:otherwise><i class="fa-solid fa-plate-wheat"></i></c:otherwise>
                                        </c:choose>
                                    </span>
                                    <div style="min-width: 0;">
                                        <strong style="font-size: 0.9rem; display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;"><c:out value="${cb.comboName}"/></strong>
                                        <div class="text-muted" style="font-size: 0.75rem;">${cb.totalItemsCount} món · <c:out value="${cb.cuisineType}"/></div>
                                    </div>
                                    <strong style="color: var(--color-primary); font-size: 0.88rem; white-space: nowrap;"><fmt:formatNumber value="${cb.effectivePrice}" type="number" groupingUsed="true"/>đ</strong>
                                </div>
                                <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 6px; font-size: 0.75rem; color: var(--color-text-muted); border-top: 1px solid #F3ECE7; padding-top: 6px;">
                                    <div style="min-width: 0;">
                                        <strong style="color: #2B1B21; display: block;">Món chính (cố định)</strong>
                                        <c:forEach var="cd" items="${cb.details}">
                                            <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) == 'MAIN_COURSE'}">
                                                <div style="white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">• ${cd.quantity}x <c:out value="${cd.itemName}"/></div>
                                            </c:if>
                                        </c:forEach>
                                    </div>
                                    <div style="min-width: 0;">
                                        <strong style="color: #2B1B21; display: block;">Món phụ &amp; đồ uống</strong>
                                        <c:forEach var="cd" items="${cb.details}">
                                            <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) != 'MAIN_COURSE'}">
                                                <div style="white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">• ${cd.quantity}x <c:out value="${cd.itemName}"/><c:if test="${cd.optionalSwap}"> <em>(đổi được)</em></c:if></div>
                                            </c:if>
                                        </c:forEach>
                                    </div>
                                </div>
                            </button>
                        </c:forEach>
                    </div>
                    <c:forEach var="cb" items="${combos}">
                        <div class="nb-swap-box bk-combo-split" data-swap-combo="${cb.comboId}" style="${draft.comboId == cb.comboId ? '' : 'display: none;'} margin-top: 10px; padding: 12px; border: 1px solid var(--color-border); border-radius: 12px; background: #FFF;">
                            <div style="font-weight: 700; font-size: 0.86rem; margin-bottom: 8px;"><i class="fa-solid fa-layer-group"></i> Thành phần combo <c:out value="${cb.comboName}"/></div>
                            <div class="cd-split-grid">
                                <div class="cd-split-col">
                                    <div class="cd-split-head"><span><i class="fa-solid fa-utensils"></i> Món chính</span><span class="badge badge-neutral">Cố định</span></div>
                                    <c:set var="hasMainCol" value="false"/>
                                    <c:forEach var="cd" items="${cb.details}">
                                        <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) == 'MAIN_COURSE'}">
                                            <c:set var="hasMainCol" value="true"/>
                                            <c:set var="cdImg" value="${cd.itemImageUrl}"/>
                                            <c:if test="${not empty cdImg and not fn:startsWith(cdImg, 'http') and not fn:startsWith(cdImg, '//')}">
                                                <c:set var="cdImg" value="${ctx}${cdImg}"/>
                                            </c:if>
                                            <div class="cd-dish-row">
                                                <span class="cd-dish-thumb">
                                                    <c:choose>
                                                        <c:when test="${not empty cdImg}"><img src="${cdImg}" alt="<c:out value='${cd.itemName}'/>" loading="lazy" onerror="this.parentElement.innerHTML='<i class=\'fa-solid fa-utensils\'></i>';"></c:when>
                                                        <c:otherwise><i class="fa-solid fa-utensils"></i></c:otherwise>
                                                    </c:choose>
                                                </span>
                                                <div style="min-width: 0;">
                                                    <strong style="font-size: 0.83rem; display: block;">${cd.quantity}x <c:out value="${cd.itemName}"/></strong>
                                                    <span class="text-muted" style="font-size: 0.74rem;"><fmt:formatNumber value="${cd.itemUnitPrice}" type="number" groupingUsed="true"/>đ</span>
                                                </div>
                                                <span class="badge badge-neutral" style="font-size: 0.68rem;">Cố định</span>
                                            </div>
                                        </c:if>
                                    </c:forEach>
                                    <c:if test="${not hasMainCol}"><div class="text-muted" style="font-size: 0.8rem;">Không có món chính riêng.</div></c:if>
                                </div>
                                <div class="cd-split-col">
                                    <div class="cd-split-head"><span><i class="fa-solid fa-bowl-food"></i> Món phụ &amp; đồ uống</span><span class="badge badge-info">Có thể đổi nếu cho phép</span></div>
                                    <c:set var="hasSideCol" value="false"/>
                                    <c:forEach var="cd" items="${cb.details}">
                                        <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) != 'MAIN_COURSE'}">
                                            <c:set var="hasSideCol" value="true"/>
                                            <c:set var="cdImg" value="${cd.itemImageUrl}"/>
                                            <c:if test="${not empty cdImg and not fn:startsWith(cdImg, 'http') and not fn:startsWith(cdImg, '//')}">
                                                <c:set var="cdImg" value="${ctx}${cdImg}"/>
                                            </c:if>
                                            <div class="cd-dish-row">
                                                <span class="cd-dish-thumb">
                                                    <c:choose>
                                                        <c:when test="${not empty cdImg}"><img src="${cdImg}" alt="<c:out value='${cd.itemName}'/>" loading="lazy" onerror="this.parentElement.innerHTML='<i class=\'fa-solid fa-bowl-food\'></i>';"></c:when>
                                                        <c:otherwise><i class="fa-solid fa-bowl-food"></i></c:otherwise>
                                                    </c:choose>
                                                </span>
                                                <div style="min-width: 0;">
                                                    <strong style="font-size: 0.83rem; display: block;">${cd.quantity}x <c:out value="${cd.itemName}"/></strong>
                                                    <span class="text-muted" style="font-size: 0.74rem;"><c:out value="${CodeLabels.of(cd.itemCategory)}"/> · <fmt:formatNumber value="${cd.itemUnitPrice}" type="number" groupingUsed="true"/>đ</span>
                                                </div>
                                                <span class="badge ${cd.optionalSwap ? 'badge-info' : 'badge-neutral'}" style="font-size: 0.68rem;">${cd.optionalSwap ? 'Đổi được' : 'Cố định'}</span>
                                                <c:if test="${cd.optionalSwap}">
                                                    <c:set var="curAlt" value="${draft.comboId == cb.comboId ? draft.swappedComboItems[cd.itemId] : ''}"/>
                                                    <c:set var="curSq" value="${draft.comboId == cb.comboId and not empty draft.swappedComboQty[cd.itemId] ? draft.swappedComboQty[cd.itemId] : cd.quantity}"/>
                                                    <div class="cd-dish-swap">
                                                        <select name="swap_${cb.comboId}_${cd.itemId}" class="form-select bk-swap-sel" ${draft.comboId == cb.comboId ? '' : 'disabled'}>
                                                            <option value="">Giữ nguyên: <c:out value="${cd.itemName}"/></option>
                                                            <c:forEach var="alt" items="${menuItems}">
                                                                <c:if test="${alt.itemId != cd.itemId and not empty alt.category and not empty cd.itemCategory
                                                                              and fn:toUpperCase(fn:trim(alt.category)) == fn:toUpperCase(fn:trim(cd.itemCategory))}">
                                                                    <c:set var="swapExtra" value="${alt.unitPrice - cd.itemUnitPrice}"/>
                                                                    <c:if test="${swapExtra < 0}"><c:set var="swapExtra" value="0"/></c:if>
                                                                    <option value="${alt.itemId}" ${curAlt == alt.itemId ? 'selected' : ''}>
                                                                        Đổi sang: <c:out value="${alt.itemName}"/>
                                                                        <c:choose>
                                                                            <c:when test="${swapExtra > 0}">(+<fmt:formatNumber value="${swapExtra}" type="number" groupingUsed="true"/>đ/phần)</c:when>
                                                                            <c:otherwise>(không phụ thu)</c:otherwise>
                                                                        </c:choose>
                                                                    </option>
                                                                </c:if>
                                                            </c:forEach>
                                                        </select>
                                                        <c:if test="${cd.quantity > 1}">
                                                            <select name="swapqty_${cb.comboId}_${cd.itemId}" class="form-select bk-swap-qty mt-1" data-for="swap_${cb.comboId}_${cd.itemId}" ${not empty curAlt and draft.comboId == cb.comboId ? '' : 'disabled'} style="${not empty curAlt and draft.comboId == cb.comboId ? '' : 'display: none;'}">
                                                                <c:forEach var="k" begin="1" end="${cd.quantity}">
                                                                    <c:set var="kk" value="${cd.quantity - k + 1}"/>
                                                                    <option value="${kk}" ${curSq == kk ? 'selected' : ''}>
                                                                        <c:choose>
                                                                            <c:when test="${kk == cd.quantity}">Đổi cả ${kk} phần</c:when>
                                                                            <c:otherwise>Chỉ đổi ${kk} phần, giữ ${cd.quantity - kk} phần <c:out value="${cd.itemName}"/></c:otherwise>
                                                                        </c:choose>
                                                                    </option>
                                                                </c:forEach>
                                                            </select>
                                                        </c:if>
                                                    </div>
                                                </c:if>
                                            </div>
                                        </c:if>
                                    </c:forEach>
                                    <c:if test="${not hasSideCol}"><div class="text-muted" style="font-size: 0.8rem;">Không có món phụ.</div></c:if>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>

                <div class="menu-picker mp-pos" data-menu-picker data-ctx="${ctx}" id="bkMenuPicker">
                    <div class="mp-head">
                        <div>
                            <label class="form-label mb-0">Món gọi thêm &amp; tùy chọn</label>
                            <div class="mp-picked" data-mp-picked>Chưa chọn món nào</div>
                        </div>
                        <div class="mp-search">
                            <i class="fa-solid fa-magnifying-glass"></i>
                            <input type="search" class="form-control" placeholder="Tìm món lẻ..." autocomplete="off">
                        </div>
                    </div>
                    <div class="mp-tabs" data-mp-tabs></div>
                    <div class="mp-list" data-mp-list>
                        <c:forEach var="mi" items="${menuItems}">
                            <c:set var="mq" value="${not empty draft.extraMenuItemQuantities[mi.itemId] ? draft.extraMenuItemQuantities[mi.itemId] : 0}"/>
                            <div class="mp-row" data-name="<c:out value='${mi.itemName}'/>" data-cat="<c:out value='${mi.category}'/>" data-img="<c:out value='${mi.imageUrl}'/>">
                                <span class="mp-name"><c:out value="${mi.itemName}"/><c:if test="${mi.vegetarian}"> <i class="fa-solid fa-leaf mp-veg" title="Món chay"></i></c:if></span>
                                <span class="mp-price"><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</span>
                                <span class="mp-qty">
                                    <input type="hidden" name="menuItemId" value="${mi.itemId}">
                                    <button type="button" class="mp-step" data-step="-1" aria-label="Bớt"><i class="fa-solid fa-minus"></i></button>
                                    <input type="number" name="menuItemQty" min="0" max="20" value="${mq}" class="form-control js-qty" data-price="${mi.unitPrice}" aria-label="Số lượng">
                                    <button type="button" class="mp-step" data-step="1" aria-label="Thêm"><i class="fa-solid fa-plus"></i></button>
                                </span>
                            </div>
                        </c:forEach>
                    </div>
                </div>

                <div class="grid grid-2" style="gap: 10px;">
                    <input type="text" name="foodAllergies" class="form-control" value="<c:out value='${draft.foodAllergies}'/>" placeholder="Dị ứng thực phẩm cần tránh (VD: Hải sản, đậu phộng)">
                    <input type="text" name="excludedIngredients" class="form-control" value="<c:out value='${draft.excludedIngredients}'/>" placeholder="Nguyên liệu không sử dụng (VD: Không hành, không ngò)">
                    <input type="text" name="seasoningRequest" class="form-control" value="<c:out value='${draft.seasoningRequest}'/>" placeholder="Gia vị / độ chín (VD: Bò chín vừa, ít cay)">
                    <input type="text" name="servingScheduleNote" class="form-control" value="<c:out value='${draft.servingScheduleNote}'/>" placeholder="Lịch lên món (VD: Lên khai vị trước 15 phút)">
                </div>
                <label style="display: inline-flex; align-items: center; gap: 8px; font-size: 0.88rem; cursor: pointer;">
                    <input type="checkbox" name="isVegetarian" value="1" ${draft.vegetarian ? 'checked' : ''}>
                    <span>Yêu cầu chế biến theo chế độ ăn chay</span>
                </label>
            </div>
            <div class="modal-footer flex-between" style="width: 100%;">
                <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="clearMenuPopup()">Xóa thực đơn</button>
                <div class="flex gap-sm">
                    <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-check"></i> Lưu thực đơn</button>
                </div>
            </div>
        </form>
    </div>
</div>

<%-- POPUP 5: Kich ban bat ngo & Chup anh --%>
<div id="bkSurpriseModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 820px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-heart" style="color: var(--color-primary);"></i> Kịch bản bất ngờ &amp; chụp ảnh</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form id="bkSurpriseForm">
            <div class="modal-body" style="padding: 16px 20px; max-height: 75vh; overflow-y: auto; display: grid; gap: 12px;">
                <div>
                    <label class="form-label" for="bkScriptId">Kịch bản bất ngờ</label>
                    <select id="bkScriptId" name="scriptId" class="form-select">
                        <option value="">Không chọn kịch bản</option>
                        <c:forEach var="sc" items="${scripts}">
                            <option value="${sc.scriptId}" data-steps="${fn:escapeXml(sc.stepsText)}"
                                    ${draft.scriptId == sc.scriptId ? 'selected' : ''}>
                                <c:out value="${sc.scriptTitle}"/> (<c:out value="${sc.scriptTypeLabel}"/>)
                            </option>
                        </c:forEach>
                    </select>
                    <div id="bkScriptPreview" class="text-muted mt-1" style="font-size: 0.8rem; white-space: pre-line; display: none; background: #FFF8F5; padding: 8px 10px; border-radius: 8px; border: 1px solid #EFE2DA;"></div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div>
                        <label class="form-label" for="bkSong">Bài hát yêu cầu</label>
                        <input id="bkSong" name="songTitle" type="text" class="form-control" maxlength="150"
                               value="<c:out value='${draft.songTitle}'/>" placeholder="VD: Perfect, A Thousand Years">
                    </div>
                    <div>
                        <label class="form-label" for="bkArtist">Ca sĩ / bản phối</label>
                        <input id="bkArtist" name="artistName" type="text" class="form-control" maxlength="150"
                               value="<c:out value='${draft.artistName}'/>" placeholder="VD: Ed Sheeran (Acoustic)">
                    </div>
                    <div>
                        <label class="form-label" for="bkPlayTime">Thời điểm thực hiện</label>
                        <input id="bkPlayTime" name="playTimeSpot" type="time" class="form-control" value="<c:out value='${draft.playTimeSpot}'/>">
                        <div id="bkPlayTimeHint" class="nb-live-hint"></div>
                    </div>
                    <div>
                        <label class="form-label" for="bkVideoUrl">Link video / ảnh kỷ niệm</label>
                        <input id="bkVideoUrl" name="customVideoUrl" type="text" class="form-control" maxlength="500"
                               value="<c:out value='${draft.customVideoUrl}'/>" placeholder="Link Google Drive, YouTube...">
                    </div>
                    <div>
                        <label class="form-label" for="bkPhotoType">Chụp ảnh / quay phim</label>
                        <select id="bkPhotoType" name="photoServiceType" class="form-select">
                            <option value="">Không cần</option>
                            <c:forEach var="e" items="${photoPricing}">
                                <option value="${e.key}" ${draft.photoServiceType == e.key ? 'selected' : ''}>
                                    <c:choose><c:when test="${e.key == 'STAFF_TAKE_PHOTO'}">Nhân viên hỗ trợ chụp (miễn phí ${e.value.included}p, thêm <fmt:formatNumber value="${e.value.extraPer30}" type="number" groupingUsed="true"/>đ/30p)</c:when><c:when test="${e.key == 'PRO_PHOTOGRAPHER'}">Nhiếp ảnh gia (<fmt:formatNumber value="${e.value.base}" type="number" groupingUsed="true"/>đ/${e.value.included}p)</c:when><c:otherwise>Quay phim (<fmt:formatNumber value="${e.value.base}" type="number" groupingUsed="true"/>đ/${e.value.included}p)</c:otherwise></c:choose>
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="bkPhotoDur">Thời lượng</label>
                        <select id="bkPhotoDur" name="photoDurationMinutes" class="form-select">
                            <c:forEach var="m" begin="30" end="${photoMaxMinutes}" step="30">
                                <option value="${m}" ${draft.photoDurationMinutes == m ? 'selected' : ''}>${m} phút</option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="bkSecretCode">Mật mã với nhân viên</label>
                        <input id="bkSecretCode" name="secretPasscode" type="text" class="form-control" maxlength="20"
                               value="<c:out value='${draft.secretPasscode}'/>" placeholder="VD: LOVE2026">
                    </div>
                    <div style="display: flex; align-items: flex-end;">
                        <label style="display: inline-flex; align-items: center; gap: 8px; font-size: 0.88rem; cursor: pointer;">
                            <input type="checkbox" name="useProjector" value="1" ${draft.useProjector ? 'checked' : ''}>
                            <span>Dùng máy chiếu / màn hình</span>
                        </label>
                    </div>
                </div>
            </div>
            <div class="modal-footer flex-between" style="width: 100%;">
                <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="clearSurprisePopup()">Xóa chọn</button>
                <div class="flex gap-sm">
                    <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-check"></i> Lưu kịch bản</button>
                </div>
            </div>
        </form>
    </div>
</div>

<script src="${ctx}/assets/js/floor-map.js?v=20261215k"></script>
<script src="${ctx}/assets/js/menu-picker.js?v=20261215k"></script>
<script>
function switchBkDecorTab(tab) {
    var p1 = document.getElementById('bkDecorPanel1');
    var p2 = document.getElementById('bkDecorPanel2');
    if (p1) p1.style.display = tab === 1 ? 'grid' : 'none';
    if (p2) p2.style.display = tab === 2 ? 'block' : 'none';
    document.querySelectorAll('.bk-decor-tab').forEach(function (b) {
        var on = Number(b.dataset.tab) === tab;
        b.className = 'btn ' + (on ? 'btn-primary' : 'btn-outline') + ' btn-sm bk-decor-tab';
    });
}
const CTX = '${ctx}';
const TODAY = '<c:out value="${todayDate}"/>';
let HAS_SERVICES = ${hasServices ? 'true' : 'false'};
const DEPOSIT_PERCENT = Number('${not empty policy ? policy.depositRequirementPercent : 30}');
const DEPOSIT_MINUTES = Number('${depositMinutes}');
const MAX_ADVANCE_DAYS = Number('${maxAdvanceDays}') || 10;
const MAX_STAY_HOURS = Number('${maxStayHours}') || 4;
const FREE_STAY_HOURS = Number('${freeStayHours}') || 2;
const EXTRA_HOUR_FEE = Number('${extraHourFee}') || 0;
const MIN_GUESTS = Number('${guestMin}') || 1;
const MAX_GUESTS = Number('${guestMax}') || 20;
let MIN_LEAD = Math.max(0, Number('${minLeadMinutes}') || 0);
// Don co trang tri / banh / qua can chuan bi -> thoi gian dat truoc dai hon (tinh o may chu)
let LEAD_LABEL = '${leadLabel}';
let LEAD_REASON = '${leadReason}';
let SERVICES_TOTAL = Number('${draft.estimatedDecorCost != null ? draft.estimatedDecorCost : 0}')
    + Number('${draft.cakePrice != null ? draft.cakePrice : 0}')
    + Number('${draft.giftPrice != null ? draft.giftPrice : 0}')
    + Number('${draft.estimatedMenuCost != null ? draft.estimatedMenuCost : 0}')
    + Number('${draft.photographyFee != null ? draft.photographyFee : 0}');
const SLOTS = [
    <c:forEach var="ts" items="${timeSlots}" varStatus="st">
    { id: ${ts.slotId}, start: '<c:out value="${ts.startTime}"/>'.substring(0, 5), end: '<c:out value="${ts.endTime}"/>'.substring(0, 5), surcharge: 0 }<c:if test="${!st.last}">,</c:if>
    </c:forEach>
];
const BK_UID = '${not empty currentUser ? currentUser.userId : 0}';
const OWN_NAME = (document.getElementById('chipModeSelf') && document.getElementById('chipModeSelf').dataset.ownName) || '';
const OWN_PHONE = (document.getElementById('chipModeSelf') && document.getElementById('chipModeSelf').dataset.ownPhone) || '';
const OPEN_BOOKINGS = [
    <c:forEach var="ob" items="${openBookings}" varStatus="st">
    { code: '<c:out value="${ob.bookingCode}"/>', date: '<c:out value="${ob.bookingDate}"/>', start: '<c:out value="${fn:substring(ob.displayTime, 0, 5)}"/>', dur: Number('${ob.durationHours != null ? ob.durationHours : 2}'), phone: '<c:out value="${ob.bookerPhone}"/>' }<c:if test="${!st.last}">,</c:if>
    </c:forEach>
];
let currentStep = 1;

const $ = (id) => document.getElementById(id);
function clearBookingStorage() {
    try {
        Object.keys(sessionStorage).forEach(k => { if (k.indexOf('bk_') === 0 || k.indexOf('feKeep:') === 0) sessionStorage.removeItem(k); });
    } catch (e) {}
}
(function () {
    try {
        if (sessionStorage.getItem('bk_uid') !== BK_UID) {
            clearBookingStorage();
            sessionStorage.setItem('bk_uid', BK_UID);
        }
    } catch (e) {}
})();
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
            ? (LEAD_REASON ? LEAD_REASON + ' cần đặt trước giờ đến ít nhất ' + LEAD_LABEL + '.' : 'Vui lòng đặt trước ít nhất ' + LEAD_LABEL + '.')
              + ' Giờ đến sớm nhất có thể chọn là ' + fmtEarliest() + '.'
            : 'Giờ đến ' + t + ' đã qua. Vui lòng chọn giờ sau ' + nowHHMM() + '.';
    }
    if (!findSlot(t)) return 'Giờ đã chọn nằm ngoài giờ mở cửa.';
    return '';
}
/** Ban dang chon bi bo chon (gio den qua sat, ban vua co nguoi dat...) -> bao ro cho khach vi sao tong tien thay doi. */
function notifyTableDropped(opt, reason) {
    if (!opt || !opt.value) return;
    const label = (opt.dataset.label || opt.textContent || '').split(' · ')[0];
    const fee = Number(opt.dataset.surcharge || 0);
    const msg = 'Đã bỏ chọn ' + label + ': ' + reason
        + (fee > 0 ? ' Phụ thu bàn ' + fmtVnd(fee) + ' được trừ khỏi tạm tính, tiền cọc tính lại theo tổng mới.' : '')
        + ' Vui lòng chọn lại bàn.';
    if (typeof App !== 'undefined' && App.toast) App.toast(msg, 'warning', 6000);
    const box = $('tableDroppedNotice');
    if (box) { box.textContent = msg; box.style.display = ''; }
}
function lockAllTables(reason) {
    tableLockReason = reason;
    const sel = $('bkTable');
    const dropped = sel.value ? sel.selectedOptions[0] : null;
    Array.from(sel.options).forEach(o => { if (o.value) { o.disabled = true; o.textContent = o.dataset.label || o.textContent; } });
    sel.value = '';
    $('liveTableStatusHint').textContent = reason;
    if (dropped) { notifyTableDropped(dropped, reason); saveDraft(); }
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
    if (sel.selectedOptions[0] && sel.selectedOptions[0].disabled) {
        const dropped = sel.selectedOptions[0];
        sel.value = '';
        notifyTableDropped(dropped, dropped.dataset.locked === 'true'
            ? 'bàn vừa có khách khác đặt trong khung giờ này.'
            : 'bàn không đủ chỗ cho ' + guests + ' người.');
        saveDraft();
    }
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
        const prevOpt = prev ? sel.selectedOptions[0] : null;
        sel.innerHTML = '<option value="" data-surcharge="0" data-capacity="0">-- Chọn bàn còn trống --</option>';
        (json.data.tables || []).forEach(t => {
            const opt = document.createElement('option');
            opt.value = t.tableId;
            opt.dataset.surcharge = t.surcharge || 0;
            opt.dataset.capacity = t.capacity || 0;
            opt.dataset.floor = t.floorName || ('Tầng ' + (t.floorNumber || 1));
            opt.dataset.area = t.areaName || 'Khu vực chung';
            opt.dataset.locked = String(t.currentSlotStatus === 'BOOKED' || t.currentSlotStatus === 'BLOCKED' || t.status !== 'AVAILABLE');
            const surText = Number(t.surcharge || 0) > 0 ? (' · +' + fmtVnd(t.surcharge)) : ' · miễn phí';
            opt.dataset.label = 'Bàn ' + t.tableNumber + ' · ' + (t.tableTypeLabel || (t.capacity + ' chỗ')) + surText;
            if (String(t.tableId) === String(prev)) opt.selected = true;
            sel.appendChild(opt);
        });
        if (prevOpt && sel.value !== prev) { notifyTableDropped(prevOpt, 'bàn không còn trong danh sách bàn của khung giờ này.'); saveDraft(); }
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
            $('tableDroppedNotice').style.display = 'none';
            $('liveTableStatusHint').textContent = 'Đã chọn bàn ' + t.tableNumber + ' · ' + (t.floorName || '') + ' · ' + (t.tableTypeLabel || '');
            recalcBillSummary();
            saveDraft();
            return true;
        }
    });
}

/* ---------- Tien coc ---------- */
/* ---------- Thoi gian dung bua (khong thu phu phi ngoi them gio) ---------- */
function durationHours() { return Number($('bkDuration').value) || 2; }
function isOvertime() { return false; }
function overtimeFee() { return 0; }
function durationLabel(h) {
    const whole = Math.floor(h), mins = Math.round((h - whole) * 60);
    return (whole ? whole + ' giờ' : '') + (mins ? (whole ? ' ' : '') + mins + ' phút' : '');
}
function renderDurationNote() {
    const sel = $('bkDuration');
    if (!sel) return;
    Array.from(sel.options).forEach(o => {
        const h = Number(o.value);
        o.textContent = durationLabel(h);
    });
    const note = $('durationNote');
    if (!note) return;
    note.className = 'bk-duration-note';
    note.innerHTML = '<i class="fa-regular fa-clock"></i> Thời lượng dùng bữa tối đa <strong>' + durationLabel(MAX_STAY_HOURS) + '</strong>. Hết giờ hệ thống tự động giải phóng bàn để dọn dẹp.';
}

function selectedTableSurcharge() {
    const tableOpt = $('bkTable').selectedOptions[0];
    return tableOpt ? Number(tableOpt.dataset.surcharge || 0) : 0;
}
function depositRequired() {
    // Bat buoc coc khi co dich vu hoac ban co phu thu
    return HAS_SERVICES || selectedTableSurcharge() > 0;
}
function getSubtotal() {
    const slot = findSlot($('bkTime').value);
    const tableOpt = $('bkTable').selectedOptions[0];
    const tableFee = tableOpt ? Number(tableOpt.dataset.surcharge || 0) : 0;
    return (slot ? slot.surcharge : 0) + tableFee + SERVICES_TOTAL;
}
function recalcBillSummary() {
    renderDurationNote();
    const slot = findSlot($('bkTime').value);
    const tableOpt = $('bkTable').selectedOptions[0];
    const fees = (slot ? slot.surcharge : 0) + (tableOpt ? Number(tableOpt.dataset.surcharge || 0) : 0);
    const total = Math.max(0, getSubtotal());
    const deposit = depositRequired() ? Math.round(total * DEPOSIT_PERCENT / 100) : 0;
    $('billTableSurcharge').textContent = fmtVnd(fees);
    $('billGrandTotal').textContent = fmtVnd(total);
    $('billDeposit').textContent = deposit > 0 ? fmtVnd(deposit) : 'Không cần cọc';
    $('billDepositPct').style.display = deposit > 0 ? '' : 'none';
    $('billRemaining').textContent = fmtVnd(Math.max(0, total - deposit));

    const notice = $('depositNotice');
    if (deposit > 0) {
        notice.className = 'alert alert-warning mt-3 mb-0';
        const why = [];
        if (HAS_SERVICES) why.push('có chọn dịch vụ đi kèm');
        if (selectedTableSurcharge() > 0) why.push('bàn có phụ thu');
        const parts = [];
        if (selectedTableSurcharge() > 0) parts.push('phụ thu bàn ' + fmtVnd(selectedTableSurcharge()));
        if (SERVICES_TOTAL > 0) parts.push('dịch vụ đi kèm ' + fmtVnd(SERVICES_TOTAL));
        notice.innerHTML = '<div><i class="fa-solid fa-qrcode"></i> <strong>Tiền cọc ' + fmtVnd(deposit) + '</strong> = '
            + DEPOSIT_PERCENT + '% của tổng tạm tính <strong>' + fmtVnd(total) + '</strong>'
            + (parts.length > 1 ? ' (gồm ' + parts.join(' + ') + ')' : (parts.length ? ' (' + parts[0] + ')' : '')) + '.'
            + '<div class="mt-1">Phải đặt cọc vì ' + why.join(', ') + '. Phần còn lại <strong>' + fmtVnd(Math.max(0, total - deposit))
            + '</strong> thanh toán tại quán.</div>'
            + '<div class="mt-1">Sau khi xác nhận, bạn có <strong>' + DEPOSIT_MINUTES + ' phút</strong> để chuyển khoản QR, quá hạn đơn sẽ tự hủy.</div></div>';
        $('submitBookingLabel').textContent = 'Xác nhận & chuyển khoản cọc';
    } else {
        notice.className = 'alert alert-success mt-3 mb-0';
        notice.innerHTML = '<i class="fa-solid fa-circle-check"></i> Không cần đặt cọc. '
            + 'Bạn đặt bàn không phụ thu và không chọn dịch vụ nên chỉ cần thanh toán tại nhà hàng.';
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
        if (!g || g < MIN_GUESTS) return fail('Số người phải từ ' + MIN_GUESTS + ' trở lên (bàn nhỏ nhất ' + MIN_GUESTS + ' chỗ).', 1, 'bkGuests');
        if (g > MAX_GUESTS) return fail('Đặt online tối đa ' + MAX_GUESTS + ' người (bàn lớn nhất của nhà hàng). Đoàn ' + g + ' người vui lòng gọi Hotline 1900 6868 để nhà hàng ghép bàn.', 1, 'bkGuests');
        if (!t) return fail('Vui lòng chọn giờ đến.', 1, 'bkTime');
        if (!findSlot(t)) return fail('Giờ ' + t + ' nằm ngoài giờ mở cửa.', 1, 'bkTime');
        const tooSoon = arrivalIssue();
        if (tooSoon && tooSoon.indexOf('ngoài giờ mở cửa') < 0) return fail(tooSoon, 1, 'bkTime');
        if (Number($('bkDuration').value) > MAX_STAY_HOURS) return fail('Thời gian dùng bữa tối đa ' + MAX_STAY_HOURS + ' giờ.', 1, 'bkDuration');
    }
    if (step >= 3) {
        if (!$('bkTable').value) return fail('Vui lòng chọn bàn.', 2, 'bkTable');
    }
    if (step >= 4) {
        if ($('bookerName').value.trim().length < 2) return fail('Vui lòng nhập họ tên.', 3, 'bookerName');
        const rawPh = $('bookerPhone').value.replace(/\s+/g, '');
        if (!/^0\d{9}$/.test(rawPh)) return fail('Số điện thoại không hợp lệ (VD: 0901234567).', 3, 'bookerPhone');
        const normPh = (s) => {
            let d = String(s || '').replace(/\D/g, '');
            if (d.startsWith('84') && d.length === 11) d = '0' + d.substring(2);
            return d;
        };
        const isProxy = getBookingMode() === 'PROXY';
        const np = normPh(rawPh), op = normPh(OWN_PHONE);
        if (isProxy && op && np === op) {
            return fail('Bạn đang chọn "Đặt hộ người khác" — vui lòng nhập SĐT của người dùng bữa (khác SĐT của bạn).', 3, 'bookerPhone');
        }
        const bkD = $('bkDate').value, bkT = $('bkTime').value, bkDur = Number($('bkDuration').value || 2);
        if (bkD && /^[0-2]\d:[0-5]\d$/.test(bkT || '')) {
            const toMin = (hhmm) => parseInt(hhmm.slice(0, 2), 10) * 60 + parseInt(hhmm.slice(3, 5), 10);
            const ns = toMin(bkT), ne = ns + Math.round(bkDur * 60);
            const clash = OPEN_BOOKINGS.find(ob => ob.date === bkD && ob.start && normPh(ob.phone) === np && (function () {
                const bs = toMin(ob.start), be = bs + Math.round((ob.dur || 2) * 60);
                return ns < be && bs < ne;
            })());
            if (clash) {
                return fail(isProxy
                    ? ('Số điện thoại ' + rawPh + ' đã có đơn ' + clash.code + ' trùng khung giờ ngày ' + fmtDate(bkD) + '.')
                    : ('Bạn đã có đơn ' + clash.code + ' trùng khung giờ ngày ' + fmtDate(bkD) + '. Nếu đặt hộ bạn bè đi cùng giờ, hãy chọn "Đặt hộ người khác" và nhập SĐT của họ.'),
                    3, 'bookerPhone');
            }
        }
    }
    return true;
}
function fail(msg, step, fieldId) {
    showStep(step);
    if (typeof App !== 'undefined' && App.toast) App.toast(msg, 'error'); else alert(msg);
    const el = $(fieldId); if (el) el.focus();
    return false;
}

function getBookingMode() {
    const r = document.querySelector('input[name="bookingMode"]:checked');
    return r ? r.value : 'SELF';
}
function applyBookingModeUI(mode, touchFields) {
    const isProxy = mode === 'PROXY';
    if ($('chipModeSelf')) $('chipModeSelf').classList.toggle('is-picked', !isProxy);
    if ($('chipModeProxy')) $('chipModeProxy').classList.toggle('is-picked', isProxy);
    if ($('bkSelfHint')) $('bkSelfHint').style.display = isProxy ? 'none' : '';
    if ($('bkProxyHint')) $('bkProxyHint').style.display = isProxy ? '' : 'none';
    if ($('bookerName')) $('bookerName').placeholder = isProxy ? 'Họ tên người trực tiếp đến ăn' : 'Nguyễn Văn A';
    if ($('bookerPhone')) $('bookerPhone').placeholder = isProxy ? 'SĐT người dùng bữa (khác SĐT của bạn)' : '090xxxxxxx';
    // Dat cho toi: ho ten / SDT lay theo tai khoan va khoa lai (tai khoan thieu / sai dinh dang thi van cho nhap)
    const lockName = !isProxy && OWN_NAME.trim().length >= 2;
    const lockPhone = !isProxy && /^0\d{9}$/.test(OWN_PHONE.replace(/\s+/g, ''));
    if (touchFields && isProxy) {
        if ($('bookerName') && $('bookerName').value.trim() === OWN_NAME.trim()) $('bookerName').value = '';
        if ($('bookerPhone') && $('bookerPhone').value.trim() === OWN_PHONE.trim()) $('bookerPhone').value = '';
    }
    [['bookerName', lockName, OWN_NAME], ['bookerPhone', lockPhone, OWN_PHONE]].forEach(([id, lock, own]) => {
        const el = $(id);
        if (!el) return;
        if (lock) el.value = own;
        el.readOnly = lock;
        el.title = lock ? 'Lấy theo tài khoản. Muốn đổi, hãy cập nhật hồ sơ hoặc chọn "Đặt hộ người khác".' : '';
    });
    try { sessionStorage.setItem('bk_mode', mode); } catch (e) {}
}

function fillReview() {
    const tableOpt = $('bkTable').selectedOptions[0];
    $('rvGuests').textContent = $('bkGuests').value + ' người';
    $('rvDate').textContent = fmtDate($('bkDate').value);
    $('rvTime').textContent = $('bkTime').value + ' (' + $('bkDuration').value + ' giờ)';
    $('rvTable').textContent = tableOpt && tableOpt.value ? tableOpt.dataset.label : '';
    if ($('rvMode')) {
        $('rvMode').textContent = getBookingMode() === 'PROXY' ? 'Đặt hộ người khác' : 'Đặt cho chủ tài khoản';
    }
    $('rvName').textContent = $('bookerName').value;
    $('rvPhone').textContent = $('bookerPhone').value;
    $('rvNotes').textContent = $('specialNotes').value;
    $('rvNotesRow').style.display = $('specialNotes').value ? '' : 'none';
}

function showStep(step) {
    currentStep = step;
    const grid = $('bkGrid');
    if (grid) grid.classList.toggle('bk-layout-step1', step === 1);
    document.querySelectorAll('.bk-panel').forEach(p => p.classList.toggle('active', p.id === 'panel' + step));
    document.querySelectorAll('.bk-step-tab').forEach(t => {
        const n = Number(t.dataset.step);
        t.classList.toggle('active', n === step);
        t.classList.toggle('done', n < step);
    });
    const bar = $('fcProgressBar');
    if (bar) bar.style.width = (step * 25) + '%';
    if (step === 4) fillReview();
    window.scrollTo({ top: 0, behavior: 'smooth' });
}
function goStep(step) {
    if (step > currentStep && !validateStep(step)) return;
    if (step > 1) saveDraft();
    rememberContact();
    showStep(step);
}

document.addEventListener('DOMContentLoaded', function () {
    const canResume = (() => { try { return sessionStorage.getItem('bk_resume') === '1'; } catch (e) { return false; } })();
    try { sessionStorage.removeItem('bk_resume'); } catch (e) {}
    if (canResume || location.hash === '#step-review') {
        restoreContact();
        try {
            const savedMode = sessionStorage.getItem('bk_mode');
            const mr = savedMode ? document.querySelector('input[name="bookingMode"][value="' + savedMode + '"]') : null;
            if (mr) mr.checked = true;
        } catch (e) {}
    }
    document.querySelectorAll('input[name="bookingMode"]').forEach(r => {
        r.addEventListener('change', () => applyBookingModeUI(r.value, true));
    });
    applyBookingModeUI(getBookingMode(), false);

    // Doi ngay -> tai lai trang de lay gio mo cua cua ngay moi (giu nguyen cac lua chon khac)
    $('bkDate').addEventListener('change', async function () {
        if (this.value && this.value < TODAY) { fail('Ngày đặt bàn không được là ngày trong quá khứ.', 1, 'bkDate'); this.value = TODAY; return; }
        rememberContact();
        await saveDraft();
        try { sessionStorage.setItem('bk_step', '1'); sessionStorage.setItem('bk_resume', '1'); } catch (e) {}
        window.location.href = CTX + '/booking/create';
    });
    $('bkTime').addEventListener('change', function () { refreshLiveTables(); saveDraft(); });
    function syncGuestChips() {
        const g = String($('bkGuests').value || '');
        document.querySelectorAll('#guestQuickChips .fc-chip').forEach(ch => {
            ch.classList.toggle('is-picked', ch.dataset.guests === g);
        });
    }
    document.querySelectorAll('#guestQuickChips .fc-chip').forEach(ch => ch.addEventListener('click', function () {
        $('bkGuests').value = this.dataset.guests;
        syncGuestChips();
        applyTableFilter();
        if (guestFloorMap) guestFloorMap.setGuestCount(Number($('bkGuests').value || 0));
        saveDraft();
    }));
    document.querySelectorAll('#guestQuickChips .fc-chip').forEach(ch => { if (Number(ch.dataset.guests) > MAX_GUESTS || Number(ch.dataset.guests) < MIN_GUESTS) ch.remove(); });
    syncGuestChips();
    $('bkGuests').addEventListener('input', function () { syncGuestChips(); applyTableFilter(); if (guestFloorMap) guestFloorMap.setGuestCount(Number($('bkGuests').value || 0)); });
    $('bkGuests').addEventListener('change', saveDraft);
    $('bkDuration').addEventListener('change', function () { refreshLiveTables(); recalcBillSummary(); saveDraft(); });
    $('bkTable').addEventListener('change', function () { if (this.value) $('tableDroppedNotice').style.display = 'none'; recalcBillSummary(); saveDraft(); if (guestFloorMap) guestFloorMap.select($('bkTable').value); });

    // Mo popup dich vu truc tiep ngay tren trang dat ban (khong load ca trang khac vao iframe)
    function esc(s) {
        return String(s || '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
    }
    window.openServiceModal = function (modalId) {
        if (window.MenuPicker) {
            MenuPicker.init();
            if (MenuPicker.syncPickers) MenuPicker.syncPickers();
        }
        syncPopupCakeGiftOpts();
        if (window.syncPopupStayBounds) syncPopupStayBounds();
        App.openModal(modalId);
    };
    window.stepBkSvcQty = function (btn, delta) {
        const inp = btn.parentElement.querySelector('.bk-decor-qty');
        if (!inp) return;
        const v = Math.max(0, Math.min(50, (Number(inp.value) || 0) + delta));
        inp.value = v;
        const card = inp.closest('.dc-svc-card');
        if (card) card.classList.toggle('is-picked', v > 0);
    };
    function applyPopupResult(d) {
        if (!d) return;
        HAS_SERVICES = !!d.hasServices;
        SERVICES_TOTAL = Number(d.servicesTotal || 0);
        MIN_LEAD = Math.max(0, Number(d.minLeadMinutes || 0));
        LEAD_LABEL = d.leadLabel || '';
        LEAD_REASON = d.leadReason || '';
        if ($('bkTime')) $('bkTime').dataset.lead = String(MIN_LEAD);
        if ($('bkLeadReqBox')) {
            $('bkLeadReqBox').style.display = MIN_LEAD > 0 ? '' : 'none';
            $('bkLeadReasonTxt').textContent = LEAD_REASON ? (LEAD_REASON + ': ') : '';
            $('bkLeadLabelTxt').textContent = LEAD_LABEL;
            $('bkLeadSuffixTxt').textContent = LEAD_REASON ? ' để nhà hàng kịp chuẩn bị' : '';
        }

        // Cap nhat The 3 & Tam tinh & The 4
        $('sumDecorPrice').textContent = fmtVnd(d.decorCost || 0);
        $('btnPickDecor').textContent = d.hasDecor ? 'Chỉnh sửa' : '+ Chọn trang trí';
        $('sumDecorText').innerHTML = d.hasDecor
            ? ('Chủ đề: <strong>' + esc(d.decorThemeName || 'Thiết kế riêng') + '</strong>'
                + (d.decorColorTone ? ' · Tông: ' + esc(d.decorColorTone) : '')
                + (d.decorKeepSecret ? ' · <span class="badge badge-warning">Giữ bí mật</span>' : '')
                + (d.decorText ? ' · Lời chúc: &ldquo;' + esc(d.decorText) + '&rdquo;' : ''))
            : 'Chưa chọn gói trang trí bàn hẹn hò.';

        $('sumCakePrice').textContent = fmtVnd(d.cakeCost || 0);
        $('btnPickCake').textContent = d.hasCake ? 'Chỉnh sửa' : '+ Chọn bánh';
        $('sumCakeText').innerHTML = d.hasCake
            ? ('<strong>' + esc(d.cakeName) + '</strong>'
                + (d.cakeText ? ' · Chữ viết: &ldquo;' + esc(d.cakeText) + '&rdquo;' : '')
                + (d.cakeCandle ? ' · Nến: ' + esc(d.cakeCandle) : '')
                + (d.cakeTime ? ' · Ra bánh: ' + esc(d.cakeTime) : ''))
            : 'Chưa đặt bánh kỷ niệm.';

        $('sumGiftPrice').textContent = fmtVnd(d.giftCost || 0);
        $('btnPickGift').textContent = d.hasGift ? 'Chỉnh sửa' : '+ Chọn hoa/quà';
        $('sumGiftText').innerHTML = d.hasGift
            ? ('<strong>' + esc(d.giftName) + '</strong>'
                + (d.giftCardMsg ? ' · Thiệp: &ldquo;' + esc(d.giftCardMsg) + '&rdquo;' : '')
                + (d.giftTime ? ' · Trao lúc: ' + esc(d.giftTime) : ''))
            : 'Chưa chọn hoa / quà tặng kèm thiệp.';

        $('sumMenuPrice').textContent = fmtVnd(d.menuCost || 0);
        $('btnPickMenu').textContent = d.hasMenu ? 'Chỉnh sửa' : '+ Chọn thực đơn';
        if (d.hasMenu) {
            let mh = '';
            if (d.menuComboName) mh += 'Combo: <strong>' + esc(d.menuComboName) + '</strong> · ';
            if (Number(d.menuExtrasCount || 0) > 0) mh += '+' + Number(d.menuExtrasCount) + ' món gọi thêm';
            if (d.menuSwapLines && d.menuSwapLines.length) {
                mh += '<div class="mt-1"><i class="fa-solid fa-right-left"></i> Đổi món: ' + d.menuSwapLines.map(esc).join('; ')
                    + (Number(d.menuSwapSurcharge || 0) > 0 ? ' (+' + fmtVnd(d.menuSwapSurcharge) + ')' : '') + '</div>';
            }
            if (d.menuAllergies) mh += '<div class="mt-1" style="color: var(--color-danger);"><i class="fa-solid fa-triangle-exclamation"></i> Dị ứng: ' + esc(d.menuAllergies) + '</div>';
            if (d.menuVegetarian) mh += ' <span class="badge badge-success">Thực đơn chay</span>';
            $('sumMenuText').innerHTML = mh || 'Đã lưu ghi chú thực đơn.';
        } else {
            $('sumMenuText').textContent = 'Chưa đặt trước combo/món lẻ (có thể gọi món tại quán).';
        }

        $('sumSurprisePrice').textContent = fmtVnd(d.photoFee || 0);
        $('btnPickSurprise').textContent = d.hasSurprise ? 'Chỉnh sửa' : '+ Lên kịch bản';
        if (d.hasSurprise) {
            let sh = '';
            if (d.surpriseScriptTitle) sh += 'Kịch bản: <strong>' + esc(d.surpriseScriptTitle) + '</strong>';
            if (d.surpriseSongTitle) sh += ' · Nhạc: ' + esc(d.surpriseSongTitle);
            if (d.surprisePhotoLabel) sh += ' · Quay/chụp: <span class="badge badge-info">' + esc(d.surprisePhotoLabel) + '</span>';
            if (d.surprisePasscode) sh += ' · Mật mã: <code>' + esc(d.surprisePasscode) + '</code>';
            $('sumSurpriseText').innerHTML = sh || 'Đã lưu kịch bản bất ngờ.';
        } else {
            $('sumSurpriseText').textContent = 'Chưa đăng ký kịch bản bất ngờ / nhiếp ảnh.';
        }

        if ($('rvServices')) $('rvServices').textContent = d.reviewServicesText || 'Không chọn';

        [['Decor', d.decorCost], ['Cake', d.cakeCost], ['Gift', d.giftCost], ['Menu', d.menuCost], ['Photo', d.photoFee]].forEach(pair => {
            const row = $('billRow' + pair[0]), amt = $('bill' + pair[0] + 'Amt');
            const v = Number(pair[1] || 0);
            if (row && amt) { row.style.display = v > 0 ? '' : 'none'; amt.textContent = fmtVnd(v); }
        });
        recalcBillSummary();
        refreshLiveTables();
    }
    async function submitPopupForm(action, formEl, modalId) {
        const params = new URLSearchParams(new FormData(formEl));
        params.set('action', action);
        params.set('bookingDate', $('bkDate').value);
        params.set('arrivalTime', $('bkTime').value);
        params.set('durationHours', $('bkDuration').value);
        try {
            const res = await fetch(CTX + '/booking/create', {
                method: 'POST', body: params, headers: { 'X-Requested-With': 'XMLHttpRequest' }
            });
            const json = await res.json();
            if (!json.success) {
                App.toast(json.message || 'Không thể lưu lựa chọn.', 'error');
                return;
            }
            applyPopupResult(json.data);
            App.closeModal(modalId);
            App.toast(json.message || 'Đã cập nhật dịch vụ.', 'success');
        } catch (err) {
            App.toast('Lỗi kết nối khi lưu dịch vụ.', 'error');
        }
    }
    window.clearSimplePopup = function (formId, selId, action, modalId) {
        const f = $(formId);
        if (!f) return;
        f.reset();
        if ($(selId)) { $(selId).value = ''; $(selId).dispatchEvent(new Event('change', { bubbles: true })); }
        submitPopupForm(action, f, modalId);
    };
    window.clearDecorPopup = function () {
        const f = $('bkDecorForm');
        if (!f) return;
        f.querySelectorAll('input[type="text"], input[type="time"]').forEach(i => i.value = '');
        f.querySelectorAll('.bk-decor-qty').forEach(i => { i.value = '0'; const c = i.closest('.dc-svc-card'); if (c) c.classList.remove('is-picked'); });
        ['bkThemeId', 'bkStyleId'].forEach(id => { if ($(id)) { $(id).value = ''; $(id).dispatchEvent(new Event('change', { bubbles: true })); } });
        submitPopupForm('saveDecorPopup', f, 'bkDecorModal');
    };
    window.clearMenuPopup = function () {
        const f = $('bkMenuForm');
        if (!f) return;
        if ($('bkComboId')) { $('bkComboId').value = ''; syncBkComboBoxes(); }
        f.querySelectorAll('.js-qty').forEach(i => { i.value = '0'; i.dispatchEvent(new Event('input', { bubbles: true })); });
        f.querySelectorAll('input[type="text"]').forEach(i => i.value = '');
        const veg = f.querySelector('input[name="isVegetarian"]');
        if (veg) veg.checked = false;
        submitPopupForm('saveMenuPopup', f, 'bkMenuModal');
    };
    window.clearSurprisePopup = function () {
        const f = $('bkSurpriseForm');
        if (!f) return;
        f.querySelectorAll('select, input[type="text"], input[type="time"]').forEach(i => i.value = '');
        const pj = f.querySelector('input[name="useProjector"]'); if (pj) pj.checked = false;
        if ($('bkScriptPreview')) $('bkScriptPreview').style.display = 'none';
        submitPopupForm('saveSurprisePopup', f, 'bkSurpriseModal');
    };

    function syncBkComboBoxes() {
        const cid = $('bkComboId') ? $('bkComboId').value : '';
        document.querySelectorAll('#bkComboCards .nb-combo-card').forEach(c => c.classList.toggle('is-picked', (c.dataset.comboPick || '') === cid));
        document.querySelectorAll('#bkMenuModal .bk-combo-split').forEach(box => {
            const on = box.dataset.swapCombo === cid;
            box.style.display = on ? '' : 'none';
            box.querySelectorAll('select.bk-swap-sel').forEach(s => { s.disabled = !on; if (!on) s.value = ''; });
        });
        document.querySelectorAll('#bkMenuModal select.bk-swap-qty').forEach(q => {
            const s = document.querySelector('#bkMenuModal select[name="' + q.dataset.for + '"]');
            const on = !!(s && !s.disabled && s.value);
            q.disabled = !on;
            q.style.display = on ? '' : 'none';
            if (!on) q.selectedIndex = 0;
        });
    }
    document.querySelectorAll('#bkComboCards .nb-combo-card').forEach(card => card.addEventListener('click', () => {
        if ($('bkComboId')) { $('bkComboId').value = card.dataset.comboPick || ''; syncBkComboBoxes(); }
    }));
    document.querySelectorAll('#bkMenuModal select.bk-swap-sel').forEach(s => s.addEventListener('change', syncBkComboBoxes));
    if ($('bkScriptId')) {
        const updScript = () => {
            const o = $('bkScriptId').selectedOptions[0];
            const steps = o ? (o.dataset.steps || '').trim() : '';
            if ($('bkScriptPreview')) {
                $('bkScriptPreview').textContent = steps;
                $('bkScriptPreview').style.display = steps ? '' : 'none';
            }
        };
        $('bkScriptId').addEventListener('change', updScript);
        updScript();
    }
    if ($('bkDecorForm')) $('bkDecorForm').addEventListener('submit', e => { e.preventDefault(); submitPopupForm('saveDecorPopup', e.target, 'bkDecorModal'); });
    if ($('bkCakeForm')) $('bkCakeForm').addEventListener('submit', e => { e.preventDefault(); submitPopupForm('saveCakePopup', e.target, 'bkCakeModal'); });
    if ($('bkGiftForm')) $('bkGiftForm').addEventListener('submit', e => { e.preventDefault(); submitPopupForm('saveGiftPopup', e.target, 'bkGiftModal'); });
    if ($('bkMenuForm')) $('bkMenuForm').addEventListener('submit', e => { e.preventDefault(); submitPopupForm('saveMenuPopup', e.target, 'bkMenuModal'); });
    if ($('bkSurpriseForm')) $('bkSurpriseForm').addEventListener('submit', e => { e.preventDefault(); submitPopupForm('saveSurprisePopup', e.target, 'bkSurpriseModal'); });

    /* An/hien tuy chon co bo hoa (chi ap dung cho FLOWER_BOUQUET / ROSE_BOX) va kiem tra co banh */
    /** Cac co cua mau ("16cm, 18cm") -> khoa bang phu thu, giong CakeGiftOptions.cakeSizes */
    function popupCakeSizes(s) {
        const out = [];
        String(s || '').split(',').forEach(function (p) {
            const v = p.toLowerCase().replace(/ /g, '');
            const k = (v.indexOf('2tầng') >= 0 || v.indexOf('2tang') >= 0) ? '2 tầng' : (['14cm', '16cm', '18cm'].find(function (x) { return v.indexOf(x) >= 0; }) || null);
            if (k && out.indexOf(k) < 0) out.push(k);
        });
        return out;
    }
    function syncPopupCakeGiftOpts() {
        const gSel = $('bkGiftId'), gGrp = $('bkGiftSizeGroup'), gSz = $('bkGiftSize');
        if (gSel && gGrp && gSz) {
            const gOpt = gSel.selectedOptions[0];
            const cat = gOpt && gOpt.value ? (gOpt.dataset.category || '').toUpperCase() : '';
            const resizable = cat === 'FLOWER_BOUQUET' || cat === 'ROSE_BOX';
            gGrp.style.display = resizable ? '' : 'none';
            gSz.disabled = !resizable;
            if (!resizable) gSz.selectedIndex = 0;
        }
        const cSel = $('bkCakeId'), cSz = $('bkCakeSize'), cHint = $('bkCakeSizeHint');
        if (cSel && cSz) {
            const cOpt = cSel.selectedOptions[0];
            const picked = cOpt && cOpt.value;
            const allowed = picked ? popupCakeSizes(cOpt.dataset.size) : [];
            const canResize = allowed.length > 1;
            cSz.disabled = !canResize;
            Array.from(cSz.options).forEach(function (o) { if (o.value) { o.disabled = picked && allowed.indexOf(o.value) < 0; o.hidden = o.disabled; } });
            if (cSz.value && (!canResize || allowed.indexOf(cSz.value) < 0)) cSz.value = '';
            if (cHint) cHint.textContent = picked && !canResize ? ('Mẫu này chỉ có cỡ "' + (cOpt.dataset.size || '') + '"; muốn cỡ khác hãy đặt bánh thiết kế riêng.') : '';
        }
    }
    if ($('bkGiftId')) $('bkGiftId').addEventListener('change', syncPopupCakeGiftOpts);
    if ($('bkCakeId')) $('bkCakeId').addEventListener('change', syncPopupCakeGiftOpts);
    syncPopupCakeGiftOpts();

    /* Gio len banh, trao hoa/qua, hoan tat trang tri, phat nhac phai nam trong khung gio dat ban */
    (function () {
        const fields = [
            { el: $('bkSetupTime'), hint: $('bkSetupTimeHint'), label: 'Giờ hoàn tất trang trí' },
            { el: $('bkCakeTime'), hint: $('bkCakeTimeHint'), label: 'Giờ mang bánh' },
            { el: $('bkGiftTime'), hint: $('bkGiftTimeHint'), label: 'Giờ trao hoa / quà' },
            { el: $('bkPlayTime'), hint: $('bkPlayTimeHint'), label: 'Giờ thực hiện' }
        ].filter(f => f.el);
        const pad = n => (n < 10 ? '0' : '') + n;
        const hm = m => { m = ((m % 1440) + 1440) % 1440; return pad(Math.floor(m / 60)) + ':' + pad(m % 60); };
        function syncStayBounds() {
            const t = $('bkTime') ? $('bkTime').value : '';
            if (!/^[0-2][0-9]:[0-5][0-9]/.test(t || '')) {
                fields.forEach(f => {
                    f.el.removeAttribute('min');
                    f.el.removeAttribute('max');
                    if (f.hint) f.hint.textContent = 'Phải nằm trong khung giờ ngồi tại bàn.';
                });
                return;
            }
            const start = parseInt(t.slice(0, 2), 10) * 60 + parseInt(t.slice(3, 5), 10);
            const mins = Math.round((parseFloat($('bkDuration') && $('bkDuration').value) || FREE_STAY_HOURS || 2) * 60);
            const lo = hm(start), hi = hm(start + mins);
            const a = start % 1440, b = (start + mins) % 1440;
            fields.forEach(f => {
                f.el.min = lo;
                f.el.max = hi;
                if (f.hint) f.hint.textContent = 'Trong khung giờ đặt bàn: ' + lo + ' – ' + hi;
                if (f.el.value) {
                    const v = parseInt(f.el.value.slice(0, 2), 10) * 60 + parseInt(f.el.value.slice(3, 5), 10);
                    const ok = a <= b ? (v >= a && v <= b) : (v >= a || v <= b);
                    if (!ok) {
                        f.el.value = '';
                        if (typeof App !== 'undefined' && App.toast) App.toast(f.label + ' phải nằm trong khung ' + lo + ' – ' + hi + '.', 'warning');
                    }
                }
            });
        }
        window.syncPopupStayBounds = syncStayBounds;
        if ($('bkTime')) { $('bkTime').addEventListener('change', syncStayBounds); $('bkTime').addEventListener('input', syncStayBounds); }
        if ($('bkDuration')) $('bkDuration').addEventListener('change', syncStayBounds);
        fields.forEach(f => f.el.addEventListener('change', syncStayBounds));
        syncStayBounds();
    })();

    $('masterBookingForm').addEventListener('submit', function (e) {
        if (!validateStep(4)) { e.preventDefault(); return; }
        $('submitBookingBtn').disabled = true;
        clearBookingStorage();
        // Giu ten / SĐT vua nhap: neu may chu tu choi, trang quay ve #step-review va dien lai (lan mo trang moi thi khong dien)
        rememberContact();
    });

    // Ngay luu tu lan truoc da qua -> dua ve hom nay, khong cho chon ngay qua khu
    if ($('bkDate').value && $('bkDate').value < TODAY) { $('bkDate').value = TODAY; }
    applyTableFilter();
    refreshLiveTables(); // ve so do ban theo tang ngay khi mo trang (chua chon gio / gio da qua -> khoa chon ban)
    // De trang mo lau ma gio den troi qua thi chi khoa khi dang o buoc 1-2 (tranh mat gio khi khach dang dien thong tin o buoc 3-4)
    setInterval(function () {
        if (currentStep >= 3) return;
        const issue = arrivalIssue();
        if (issue && issue !== tableLockReason) lockAllTables(issue);
    }, 30000);
    let start = 1;
    if (location.hash === '#step-review') {
        start = 4;
    } else if (canResume) {
        try { start = Number(sessionStorage.getItem('bk_step') || 1); } catch (e) {}
    }
    try { sessionStorage.removeItem('bk_step'); } catch (e) {}
    showStep(start >= 1 && start <= 4 ? start : 1);
});
</script>
</c:if>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
