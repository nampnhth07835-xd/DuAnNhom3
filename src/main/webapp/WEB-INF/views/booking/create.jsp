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
                                        <input id="bkGuests" name="guestCount" type="number" min="1" max="${maxOnlineGuests}" class="form-control" data-no-hint
                                               value="${draft.guestCount > 0 ? draft.guestCount : 2}">
                                        <div class="fc-chips" id="guestQuickChips">
                                            <button type="button" class="fc-chip" data-guests="2">2 người</button>
                                            <button type="button" class="fc-chip" data-guests="4">4 người</button>
                                            <button type="button" class="fc-chip" data-guests="6">6 người</button>
                                            <button type="button" class="fc-chip" data-guests="8">8 người</button>
                                        </div>
                                        <div class="fe-hint">Tối đa <strong>${maxOnlineGuests} người</strong> online. Đoàn đông hơn gọi 1900 6868.</div>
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
                                            <c:if test="${minLeadMinutes > 0}">
                                                <div><i class="fa-regular fa-clock"></i>
                                                    <c:if test="${not empty leadReason}"><c:out value="${leadReason}"/>: </c:if>đặt trước ít nhất <strong><c:out value="${leadLabel}"/></strong><c:if test="${not empty leadReason}"> để nhà hàng kịp chuẩn bị</c:if>.
                                                </div>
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
                                        <div class="bk-addon-price">
                                            <fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/themes" class="btn btn-ghost btn-sm js-service-link">${draft.hasDecorSelection() ? 'Chỉnh sửa' : '+ Chọn trang trí'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.2 Cake -->
                            <div class="bk-addon-row">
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
                                        <div class="bk-addon-price">
                                            <fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/cakes-gifts?tab=cakes" class="btn btn-ghost btn-sm js-service-link">${draft.hasCakeSelection() ? 'Chỉnh sửa' : '+ Chọn bánh'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.3 Flowers & Gifts -->
                            <div class="bk-addon-row">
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
                                        <div class="bk-addon-price">
                                            <fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/cakes-gifts?tab=gifts" class="btn btn-ghost btn-sm js-service-link">${draft.hasGiftSelection() ? 'Chỉnh sửa' : '+ Chọn hoa/quà'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.4 Menu, Combo & Dietary -->
                            <div class="bk-addon-row">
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
                                        <div class="bk-addon-price">
                                            <fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/menu" class="btn btn-ghost btn-sm js-service-link">${draft.hasMenuSelection() ? 'Chỉnh sửa' : '+ Chọn thực đơn'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.5 Surprise Script, Media & Photography -->
                            <div class="bk-addon-row">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-heart" style="color: var(--color-primary);"></i> Kịch bản bất ngờ, nhạc/video &amp; chụp ảnh</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasSurpriseSelection()}">
                                                    <c:if test="${not empty draft.scriptTitle}">Kịch bản: <strong><c:out value="${draft.scriptTitle}"/></strong></c:if>
                                                    <c:if test="${not empty draft.songTitle}"> · Nhạc: <c:out value="${draft.songTitle}"/></c:if>
                                                    <c:if test="${not empty draft.photoServiceType}"> · Quay/chụp: <span class="badge badge-info"><c:out value="${CodeLabels.of(draft.photoServiceType)}"/></span></c:if>
                                                    <c:if test="${not empty draft.secretPasscode}"> · Mật mã bí mật: <code><c:out value="${draft.secretPasscode}"/></code></c:if>
                                                </c:when>
                                                <c:otherwise>Chưa đăng ký kịch bản bất ngờ / nhiếp ảnh.</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div class="bk-addon-price">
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
                                <c:if test="${not empty openBookings}">
                                    <div class="alert ${fn:length(openBookings) >= maxOpenBookings ? 'alert-danger' : 'alert-info'} mb-3" style="display: block; font-size: 0.86rem;">
                                        <i class="fa-solid fa-user-group"></i>
                                        Tài khoản của bạn đang có ${fn:length(openBookings)} đơn chưa hoàn tất:
                                        <c:forEach var="ob" items="${openBookings}" varStatus="st"><a href="${ctx}/booking/detail?id=${ob.bookingId}"><strong><c:out value="${ob.bookingCode}"/></strong></a> (<c:out value="${ob.bookerName}"/>)<c:if test="${!st.last}">, </c:if></c:forEach>.
                                        <c:choose>
                                            <c:when test="${fn:length(openBookings) >= maxOpenBookings}">
                                                <div class="mt-1">Mỗi tài khoản giữ tối đa <strong>${maxOpenBookings} đơn</strong> cùng lúc. Hãy hoàn tất hoặc hủy bớt một đơn trước khi đặt thêm.</div>
                                            </c:when>
                                            <c:otherwise>
                                                <div class="mt-1">Đơn này sẽ là <strong>đặt hộ</strong>: nhập <strong>họ tên và số điện thoại của người dùng bữa</strong> (khác các đơn trên).
                                                    Đơn đặt hộ không được trùng giờ với đơn đứng tên bạn. Tối đa ${maxOpenBookings} đơn cùng lúc.</div>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>
                                </c:if>
                                <c:set var="ownPhoneUsed" value="false"/>
                                <c:forEach var="ob" items="${openBookings}"><c:if test="${not empty currentUser.phoneNumber and ob.bookerPhone == currentUser.phoneNumber}"><c:set var="ownPhoneUsed" value="true"/></c:if></c:forEach>
                                <div class="grid grid-2" style="gap: 14px;">
                                    <div class="form-group">
                                        <label class="form-label" for="bookerName">Họ tên <span class="required">*</span></label>
                                        <input id="bookerName" name="bookerName" type="text" class="form-control js-remember"
                                               value="<c:if test='${not ownPhoneUsed}'><c:out value='${currentUser.fullName}'/></c:if>" placeholder="${ownPhoneUsed ? 'Họ tên người dùng bữa' : 'Nguyễn Văn A'}">
                                    </div>
                                    <div class="form-group">
                                        <label class="form-label" for="bookerPhone">Số điện thoại <span class="required">*</span></label>
                                        <input id="bookerPhone" name="bookerPhone" type="tel" class="form-control js-remember"
                                               value="<c:if test='${not ownPhoneUsed}'><c:out value='${currentUser.phoneNumber}'/></c:if>" placeholder="${ownPhoneUsed ? 'SĐT người dùng bữa' : '090xxxxxxx'}">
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
                    <div class="card">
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
                                    Xem vị trí trên <a href="${ctx}/restaurants/detail?id=${draft.restaurantId}" class="js-service-link">sơ đồ bàn</a>.
                                </div>
                            </div>
                            <div class="bk-summary-nums" style="display: grid; gap: 10px; font-size: 0.92rem;">
                                <div class="flex-between"><span class="text-muted">Phụ thu bàn &amp; giờ ngồi thêm</span><strong id="billTableSurcharge">0 đ</strong></div>
                                <c:if test="${draft.estimatedDecorCost > 0}"><div class="flex-between"><span class="text-muted">Trang trí</span><strong><fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.cakePrice > 0}"><div class="flex-between"><span class="text-muted">Bánh</span><strong><fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.giftPrice > 0}"><div class="flex-between"><span class="text-muted">Hoa &amp; quà</span><strong><fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.estimatedMenuCost > 0}"><div class="flex-between"><span class="text-muted">Thực đơn</span><strong><fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                                <c:if test="${draft.photographyFee > 0}"><div class="flex-between"><span class="text-muted">Chụp ảnh / quay phim</span><strong><fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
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

<div id="servicePickerModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 1120px; width: 95vw; height: 88vh; display: flex; flex-direction: column;">
        <div class="modal-header" style="padding: 12px 18px;">
            <h3 id="servicePickerTitle" class="mb-0"><i class="fa-solid fa-sparkles" style="color: var(--color-primary);"></i> Chọn dịch vụ</h3>
            <div class="flex gap-sm" style="align-items: center;">
                <button type="button" class="btn btn-primary btn-sm" onclick="closeServicePopup(true)">
                    <i class="fa-solid fa-check"></i> Hoàn tất &amp; cập nhật đơn
                </button>
                <button type="button" class="toast-close" onclick="closeServicePopup(true)" style="font-size: 1.4rem;">&times;</button>
            </div>
        </div>
        <div class="modal-body" style="padding: 0; flex: 1; min-height: 0; overflow: hidden;">
            <iframe id="servicePickerFrame" src="about:blank" style="width: 100%; height: 100%; border: 0; display: block;"></iframe>
        </div>
    </div>
</div>

<script src="${ctx}/assets/js/floor-map.js?v=20261214e"></script>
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
const MAX_GUESTS = Number('${maxOnlineGuests}') || 20;
const MIN_LEAD = Math.max(0, Number('${minLeadMinutes}') || 0);
// Don co trang tri / banh / qua can chuan bi -> thoi gian dat truoc dai hon (tinh o may chu)
const LEAD_LABEL = '${leadLabel}';
const LEAD_REASON = '${leadReason}';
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
const BK_UID = '${not empty currentUser ? currentUser.userId : 0}';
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
        if (isOvertime()) why.push('ngồi lâu hơn ' + durationLabel(FREE_STAY_HOURS) + ' miễn phí');
        // Tach tong tam tinh thanh tung khoan de khach thay vi sao tien coc lon hon phu thu ban
        const parts = [];
        if (selectedTableSurcharge() > 0) parts.push('phụ thu bàn ' + fmtVnd(selectedTableSurcharge()));
        if (overtimeFee() > 0) parts.push('phí giờ ngồi thêm ' + fmtVnd(overtimeFee()));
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
        if (!g || g < 1) return fail('Số người phải từ 1 trở lên.', 1, 'bkGuests');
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
        if (!/^0\d{9}$/.test($('bookerPhone').value.replace(/\s+/g, ''))) return fail('Số điện thoại không hợp lệ (VD: 0901234567).', 3, 'bookerPhone');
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
    if (canResume || location.hash === '#step-review') restoreContact();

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
    document.querySelectorAll('#guestQuickChips .fc-chip').forEach(ch => { if (Number(ch.dataset.guests) > MAX_GUESTS) ch.remove(); });
    syncGuestChips();
    $('bkGuests').addEventListener('input', function () { syncGuestChips(); applyTableFilter(); if (guestFloorMap) guestFloorMap.setGuestCount(Number($('bkGuests').value || 0)); });
    $('bkGuests').addEventListener('change', saveDraft);
    $('bkDuration').addEventListener('change', function () { refreshLiveTables(); recalcBillSummary(); saveDraft(); });
    $('bkTable').addEventListener('change', function () { if (this.value) $('tableDroppedNotice').style.display = 'none'; recalcBillSummary(); saveDraft(); if (guestFloorMap) guestFloorMap.select($('bkTable').value); });

    // Di chon dich vu: mo popup modal ngay tren trang dat ban (khi chon xong bam Hoan tat de cap nhat the 3 + Tam tinh)
    window.closeServicePopup = function (reloadNow) {
        App.closeModal('servicePickerModal');
        const fr = $('servicePickerFrame');
        if (fr) fr.src = 'about:blank';
        if (reloadNow) {
            try {
                sessionStorage.setItem('bk_step', String(currentStep >= 3 ? currentStep : 3));
                sessionStorage.setItem('bk_resume', '1');
            } catch (err) {}
            window.location.href = CTX + '/booking/create';
        }
    };
    const POPUP_TITLES = {
        '/themes': 'Chọn chủ đề hẹn hò',
        '/decor': 'Chọn dịch vụ trang trí',
        '/cakes-gifts': 'Chọn bánh sự kiện & hoa quà',
        '/menu': 'Chọn thực đơn & combo',
        '/surprises': 'Kịch bản bất ngờ & quay chụp'
    };
    document.querySelectorAll('.js-service-link').forEach(a => a.addEventListener('click', async function (e) {
        e.preventDefault();
        rememberContact();
        try {
            sessionStorage.setItem('bk_step', String(currentStep === 1 ? 1 : (currentStep === 2 ? 2 : 3)));
            sessionStorage.setItem('bk_resume', '1');
        } catch (err) {}
        await saveDraft();
        const path = this.getAttribute('href') || '';
        const matchKey = Object.keys(POPUP_TITLES).find(k => path.indexOf(k) >= 0);
        if (matchKey && $('servicePickerFrame')) {
            $('servicePickerTitle').innerHTML = '<i class="fa-solid fa-sparkles" style="color: var(--color-primary);"></i> ' + POPUP_TITLES[matchKey];
            $('servicePickerFrame').src = this.href;
            App.openModal('servicePickerModal');
            return;
        }
        window.location.href = this.href;
    }));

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
