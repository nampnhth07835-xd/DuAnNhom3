<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <div>
                <span class="badge badge-gold mb-1"><i class="fa-solid fa-ring"></i> Master Booking Flow</span>
                <h1 class="mb-0" style="font-size: 2rem;">Hoàn tất Đặt bàn &amp; Dịch vụ Hẹn hò</h1>
                <p class="text-muted mb-0">Liên kết đồng bộ bàn trống, trang trí, bánh, hoa quà, thực đơn &amp; kịch bản bất ngờ trong một hóa đơn duy nhất.</p>
            </div>
            <a href="${ctx}/booking/my-bookings" class="btn btn-outline btn-sm">
                <i class="fa-solid fa-receipt"></i> Đơn đặt bàn của tôi
            </a>
        </div>

        <form id="masterBookingForm" method="post" action="${ctx}/booking/create" data-validate="true" novalidate>
            <div style="display: grid; grid-template-columns: 1.35fr 0.85fr; gap: 24px; align-items: start;" class="hero-grid">
                <!-- LEFT COLUMN: SPACE, SERVICES SUMMARY, CONTACT & PAYMENT -->
                <div style="display: grid; gap: 20px;">

                    <!-- STEP 1: RESTAURANT, DATE, SLOT & TABLE -->
                    <div class="card">
                        <div class="card-header">
                            <h3 class="mb-0"><i class="fa-solid fa-utensils" style="color: var(--color-primary);"></i> 1. Chọn Nhà hàng, Khung giờ &amp; Bàn</h3>
                            <span class="badge badge-info">Khóa bàn tự động (Transaction)</span>
                        </div>
                        <div class="card-body">
                            <div class="grid grid-2" style="gap: 14px;">
                                <div class="form-group">
                                    <label class="form-label">Nhà hàng</label>
                                    <input type="hidden" id="bkRestaurant" name="restaurantId" value="${restaurants[0].restaurantId}">
                                    <div class="form-control" style="background: var(--color-bg-soft); display: flex; align-items: center; gap: 8px; font-weight: 600;">
                                        <i class="fa-solid fa-store" style="color: var(--color-primary);"></i>
                                        <span><c:out value="${restaurants[0].restaurantName}"/> <c:if test="${not empty restaurants[0].district}">(<c:out value="${restaurants[0].district}"/>)</c:if></span>
                                    </div>
                                </div>

                                <div class="form-group">
                                    <label class="form-label" for="bkDate">Ngày hẹn hò <span class="required">*</span></label>
                                    <input id="bkDate" name="bookingDate" type="date" class="form-control" required
                                           min="<c:out value='${todayDate}'/>" max="<c:out value='${maxDate}'/>" value="<c:out value='${draft.bookingDate}'/>"
                                           onchange="refreshLiveTables()">
                                </div>

                                <div class="form-group">
                                    <label class="form-label" for="bkSlot">Khung giờ / Ca phục vụ <span class="required">*</span></label>
                                    <select id="bkSlot" name="slotId" class="form-select" required onchange="refreshLiveTables()">
                                        <c:forEach var="ts" items="${timeSlots}">
                                            <option value="${ts.slotId}" data-surcharge="${ts.slotSurcharge}" ${draft.slotId == ts.slotId ? 'selected' : ''}>
                                                <c:out value="${ts.slotName}"/> (<c:out value="${ts.timeRangeLabel}"/>)
                                                <c:if test="${ts.slotSurcharge > 0}"> · +<fmt:formatNumber value="${ts.slotSurcharge}" type="number" groupingUsed="true"/>đ</c:if>
                                            </option>
                                        </c:forEach>
                                    </select>
                                </div>

                                <div class="form-group">
                                    <label class="form-label" for="bkTable">Vị trí bàn <span class="required">*</span></label>
                                    <select id="bkTable" name="tableId" class="form-select" required onchange="recalcBillSummary()">
                                        <option value="" data-surcharge="0">-- Chọn bàn còn trống --</option>
                                        <c:forEach var="t" items="${tables}">
                                            <c:set var="isBookedOrBlocked" value="${t.currentSlotStatus == 'BOOKED' or t.currentSlotStatus == 'BLOCKED' or t.status != 'AVAILABLE'}"/>
                                            <option value="${t.tableId}" data-surcharge="${t.surcharge}"
                                                    ${draft.tableId == t.tableId ? 'selected' : ''}
                                                    ${isBookedOrBlocked ? 'disabled' : ''}>
                                                Bàn <c:out value="${t.tableNumber}"/> - <c:out value="${t.areaName}"/> (${t.capacity} khách)
                                                <c:if test="${t.surcharge > 0}"> · +<fmt:formatNumber value="${t.surcharge}" type="number" groupingUsed="true"/>đ</c:if>
                                                <c:choose>
                                                    <c:when test="${t.currentSlotStatus == 'HOLD_TEMPORARY'}"> [ĐANG GIỮ CHỖ]</c:when>
                                                    <c:when test="${isBookedOrBlocked}"> [ĐÃ ĐẶT / KÍN]</c:when>
                                                </c:choose>
                                            </option>
                                        </c:forEach>
                                    </select>
                                    <div id="liveTableStatusHint" class="text-muted mt-1" style="font-size: 0.78rem;">
                                        Bạn cũng có thể chọn trực quan trên <a href="${ctx}/restaurants/detail?id=${draft.restaurantId}">Sơ đồ bàn nhà hàng</a>.
                                    </div>
                                </div>

                                <div class="form-group mb-0">
                                    <label class="form-label" for="bkGuests">Số lượng khách</label>
                                    <input id="bkGuests" name="guestCount" type="number" min="1" max="20" class="form-control"
                                           value="${draft.guestCount > 0 ? draft.guestCount : 2}">
                                </div>

                                <div class="form-group mb-0">
                                    <label class="form-label" for="bkDuration">Thời lượng dự kiến (giờ)</label>
                                    <input id="bkDuration" name="durationHours" type="number" step="0.5" min="1" max="6" class="form-control"
                                           value="${not empty draft.durationHours ? draft.durationHours : '2.0'}">
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- STEP 2: ALL 5 LINKED ROMANTIC SERVICES FROM DRAFT -->
                    <div class="card">
                        <div class="card-header">
                            <h3 class="mb-0"><i class="fa-solid fa-wand-magic-sparkles" style="color: var(--color-primary);"></i> 2. Dịch vụ Hẹn hò đi kèm (Liên kết Booking)</h3>
                            <span class="badge badge-gold">Tùy chọn linh hoạt</span>
                        </div>
                        <div class="card-body" style="display: grid; gap: 12px;">
                            <!-- 2.1 Theme & Decor -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-palette" style="color: var(--color-primary);"></i> Chủ đề &amp; Trang trí bàn</strong>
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
                                        <a href="${ctx}/themes" class="btn btn-ghost btn-sm">${draft.hasDecorSelection() ? 'Chỉnh sửa' : '+ Chọn trang trí'}</a>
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
                                        <a href="${ctx}/cakes-gifts" class="btn btn-ghost btn-sm">${draft.hasCakeSelection() ? 'Chỉnh sửa' : '+ Chọn bánh'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.3 Flowers & Gifts -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-gift" style="color: var(--color-primary);"></i> Hoa tươi &amp; Quà tặng</strong>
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
                                        <a href="${ctx}/cakes-gifts" class="btn btn-ghost btn-sm">${draft.hasGiftSelection() ? 'Chỉnh sửa' : '+ Chọn hoa/quà'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.4 Menu, Combo & Dietary -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-wine-glass" style="color: var(--color-primary);"></i> Thực đơn, Combo Cặp đôi &amp; Dị ứng</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasMenuSelection()}">
                                                    <c:if test="${not empty draft.comboName}">Combo: <strong><c:out value="${draft.comboName}"/></strong> · </c:if>
                                                    <c:if test="${not empty draft.extraMenuItemQuantities}">+${draft.extraMenuItemQuantities.size()} món gọi thêm</c:if>
                                                    <c:if test="${not empty draft.foodAllergies}">
                                                        <div class="mt-1" style="color: var(--color-danger);"><i class="fa-solid fa-triangle-exclamation"></i> Dị ứng: <c:out value="${draft.foodAllergies}"/></div>
                                                    </c:if>
                                                    <c:if test="${draft.vegetarian}"><span class="badge badge-success">Thực đơn Chay</span></c:if>
                                                </c:when>
                                                <c:otherwise>Chưa đặt trước combo/món lẻ (có thể gọi món tại quán).</c:otherwise>
                                            </c:choose>
                                        </div>
                                    </div>
                                    <div style="text-align: right;">
                                        <div style="font-weight: 700; color: var(--color-primary);">
                                            <fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ
                                        </div>
                                        <a href="${ctx}/menu" class="btn btn-ghost btn-sm">${draft.hasMenuSelection() ? 'Chỉnh sửa' : '+ Chọn thực đơn'}</a>
                                    </div>
                                </div>
                            </div>

                            <!-- 2.5 Surprise Script, Media & Photography -->
                            <div style="padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                <div class="flex-between flex-wrap gap-sm">
                                    <div>
                                        <strong><i class="fa-solid fa-heart" style="color: var(--color-primary);"></i> Kịch bản Bất ngờ, Nhạc/Video &amp; Chụp ảnh</strong>
                                        <div class="text-muted" style="font-size: 0.84rem;">
                                            <c:choose>
                                                <c:when test="${draft.hasSurpriseSelection()}">
                                                    <c:if test="${not empty draft.scriptTitle}">Kịch bản: <strong><c:out value="${draft.scriptTitle}"/></strong></c:if>
                                                    <c:if test="${not empty draft.songTitle}"> · Nhạc: <c:out value="${draft.songTitle}"/></c:if>
                                                    <c:if test="${not empty draft.photoServiceType}"> · Quay/Chụp: <span class="badge badge-info"><c:out value="${draft.photoServiceType}"/></span></c:if>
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
                                        <a href="${ctx}/surprises" class="btn btn-ghost btn-sm">${draft.hasSurpriseSelection() ? 'Chỉnh sửa' : '+ Lên kịch bản'}</a>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- STEP 3: BOOKER & PARTNER INFORMATION -->
                    <div class="card">
                        <div class="card-header">
                            <h3 class="mb-0"><i class="fa-regular fa-address-card" style="color: var(--color-primary);"></i> 3. Thông tin Người đặt &amp; Người thương</h3>
                        </div>
                        <div class="card-body">
                            <div class="grid grid-2" style="gap: 14px;">
                                <div class="form-group">
                                    <label class="form-label" for="bookerName">Họ tên người đặt <span class="required">*</span></label>
                                    <input id="bookerName" name="bookerName" type="text" class="form-control" data-rules="required"
                                           value="<c:out value='${currentUser.fullName}'/>" placeholder="Nguyễn Văn A">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="bookerPhone">Số điện thoại liên hệ <span class="required">*</span></label>
                                    <input id="bookerPhone" name="bookerPhone" type="tel" class="form-control" data-rules="required|phone"
                                           value="<c:out value='${currentUser.phoneNumber}'/>" placeholder="090xxxxxxx">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="partnerName">Tên người thương (tùy chọn)</label>
                                    <input id="partnerName" name="partnerName" type="text" class="form-control"
                                           placeholder="Dùng để chào đón, ghi thiệp hoặc giữ bí mật">
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="budgetLimitInput">Ngân sách dự kiến của bạn (VNĐ - cảnh báo nhanh)</label>
                                    <input id="budgetLimitInput" type="number" min="0" step="100000" class="form-control"
                                           placeholder="VD: 3000000" oninput="checkBudgetWarning()">
                                </div>
                            </div>
                            <div class="form-group mb-0">
                                <label class="form-label" for="specialNotes">Ghi chú đặc biệt cho nhà hàng</label>
                                <textarea id="specialNotes" name="specialNotes" rows="3" class="form-textarea"
                                          placeholder="VD: Không gọi điện xác nhận vào buổi tối để giữ bí mật cầu hôn, ưu tiên ánh nến ấm..."></textarea>
                            </div>
                        </div>
                    </div>

                    <!-- STEP 4: INITIAL PAYMENT PREFERENCE -->
                    <div class="card">
                        <div class="card-header">
                            <h3 class="mb-0"><i class="fa-solid fa-credit-card" style="color: var(--color-primary);"></i> 4. Thanh toán Cọc &amp; Xác nhận đơn</h3>
                        </div>
                        <div class="card-body">
                            <div class="grid grid-2" style="gap: 14px;">
                                <div class="form-group mb-0">
                                    <label class="form-label" for="initialPaymentType">Hình thức thanh toán ngay</label>
                                    <select id="initialPaymentType" name="initialPaymentType" class="form-select" onchange="togglePaymentMethodBox()">
                                        <option value="DEPOSIT">Thanh toán tiền cọc ngay (Xác nhận CONFIRMED lập tức)</option>
                                        <option value="FULL_PREPAY">Thanh toán toàn bộ 100% trước</option>
                                        <option value="NONE">Tạo đơn giữ bàn trước, thanh toán sau (PENDING)</option>
                                    </select>
                                </div>
                                <div id="paymentMethodWrap" class="form-group mb-0">
                                    <label class="form-label" for="initialPaymentMethod">Cổng thanh toán</label>
                                    <select id="initialPaymentMethod" name="initialPaymentMethod" class="form-select">
                                        <option value="VNPAY">VNPAY QR / Ngân hàng nội địa</option>
                                        <option value="MOMO">Ví điện tử MoMo</option>
                                        <option value="ZALOPAY">Ví điện tử ZaloPay</option>
                                        <option value="CREDIT_CARD">Thẻ quốc tế Visa / Mastercard</option>
                                        <option value="CASH">Tiền mặt (Đăng ký thanh toán trực tiếp)</option>
                                    </select>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- RIGHT COLUMN: STICKY BILL SUMMARY & COUPON -->
                <aside style="position: sticky; top: 88px;">
                    <div class="card">
                        <div class="card-header" style="background: linear-gradient(135deg, #3A0D1D, #7B1E3B); color: #FFF;">
                            <h3 class="mb-0" style="color: #FFF;"><i class="fa-solid fa-file-invoice-dollar"></i> Tóm tắt Hóa đơn</h3>
                        </div>
                        <div class="card-body">
                            <!-- Coupon Input -->
                            <div class="form-group">
                                <label class="form-label" for="couponCodeInput">Mã giảm giá (Coupon Cặp đôi)</label>
                                <div style="display: flex; gap: 8px;">
                                    <input id="couponCodeInput" name="couponCode" type="text" class="form-control"
                                           placeholder="VD: LOVE2026" style="text-transform: uppercase;">
                                    <button type="button" class="btn btn-outline btn-sm" onclick="applyCouponAjax()" style="white-space: nowrap;">
                                        Áp dụng
                                    </button>
                                </div>
                                <div id="couponFeedback" class="mt-1" style="font-size: 0.82rem;"></div>

                                <c:if test="${not empty activeCoupons}">
                                    <div class="flex flex-wrap gap-sm mt-2">
                                        <c:forEach var="cp" items="${activeCoupons}">
                                            <button type="button" class="badge badge-gold" style="border: 1px dashed var(--color-accent); cursor: pointer;"
                                                    data-code="<c:out value='${cp.code}'/>" onclick="pickCouponFromBadge(this)">
                                                <i class="fa-solid fa-ticket"></i> <c:out value="${cp.code}"/>
                                                (<c:choose>
                                                    <c:when test="${cp.discountType == 'PERCENT'}">-<fmt:formatNumber value="${cp.discountValue}" maxFractionDigits="0"/>%</c:when>
                                                    <c:otherwise>-<fmt:formatNumber value="${cp.discountValue}" type="number" groupingUsed="true"/>đ</c:otherwise>
                                                </c:choose>)
                                            </button>
                                        </c:forEach>
                                    </div>
                                </c:if>
                            </div>

                            <hr style="border: 0; border-top: 1px solid var(--color-border); margin: 14px 0;">

                            <!-- Itemized Bill Lines -->
                            <div style="display: grid; gap: 9px; font-size: 0.92rem;">
                                <div class="flex-between">
                                    <span class="text-muted">Phụ thu bàn &amp; khung giờ</span>
                                    <strong id="billTableSurcharge">0 đ</strong>
                                </div>
                                <div class="flex-between">
                                    <span class="text-muted">Trang trí &amp; Chủ đề</span>
                                    <strong><fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="flex-between">
                                    <span class="text-muted">Bánh sự kiện</span>
                                    <strong><fmt:formatNumber value="${draft.cakePrice}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="flex-between">
                                    <span class="text-muted">Hoa &amp; Quà tặng</span>
                                    <strong><fmt:formatNumber value="${draft.giftPrice}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="flex-between">
                                    <span class="text-muted">Thực đơn &amp; Combo</span>
                                    <strong><fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="flex-between">
                                    <span class="text-muted">Nhiếp ảnh / Quay phim</span>
                                    <strong><fmt:formatNumber value="${draft.photographyFee}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="flex-between" style="color: var(--color-success);">
                                    <span>Giảm giá Coupon</span>
                                    <strong id="billDiscount">-0 đ</strong>
                                </div>
                            </div>

                            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 14px 0;">

                            <div class="flex-between mb-2" style="font-size: 1.15rem;">
                                <strong>Tổng thanh toán</strong>
                                <strong id="billGrandTotal" style="color: var(--color-primary); font-size: 1.3rem;">0 đ</strong>
                            </div>
                            <div class="flex-between mb-1" style="font-size: 0.88rem;">
                                <span class="text-muted">Tiền cọc giữ bàn (<c:out value="${not empty policy ? policy.depositRequirementPercent : 30}"/>%)</span>
                                <strong id="billDeposit" style="color: #8A5A00;">0 đ</strong>
                            </div>
                            <div class="flex-between mb-2" style="font-size: 0.88rem;">
                                <span class="text-muted">Còn lại thanh toán tại quán</span>
                                <strong id="billRemaining">0 đ</strong>
                            </div>

                            <div id="budgetAlertBox" class="alert alert-warning mb-2" style="display: none; font-size: 0.82rem; padding: 10px 12px;">
                                <i class="fa-solid fa-triangle-exclamation"></i> Tổng hóa đơn hiện vượt quá ngân sách dự kiến của bạn!
                            </div>

                            <c:if test="${not empty policy}">
                                <div class="mb-3" style="padding: 10px 12px; background: var(--color-bg); border-radius: 10px; font-size: 0.8rem; color: var(--color-text-light);">
                                    <div><i class="fa-solid fa-shield-halved" style="color: var(--color-primary);"></i> <strong>Chính sách hủy &amp; hoàn cọc:</strong></div>
                                    <div>Hủy trước <strong>${policy.cancellationLeadHours} giờ</strong> được hoàn <strong><fmt:formatNumber value="${policy.refundPercentage}" maxFractionDigits="0"/>%</strong> tiền cọc đã thanh toán.</div>
                                </div>
                            </c:if>

                            <button type="submit" class="btn btn-primary w-full" style="padding: 13px 18px; font-size: 1rem;">
                                <i class="fa-solid fa-check-double"></i> Xác nhận Đặt bàn Hẹn hò
                            </button>
                        </div>
                    </div>
                </aside>
            </div>
        </form>
    </div>
</main>

<script>
const CTX = '${ctx}';
const DRAFT_DECOR = Number('${draft.estimatedDecorCost != null ? draft.estimatedDecorCost : 0}');
const DRAFT_CAKE = Number('${draft.cakePrice != null ? draft.cakePrice : 0}');
const DRAFT_GIFT = Number('${draft.giftPrice != null ? draft.giftPrice : 0}');
const DRAFT_MENU = Number('${draft.estimatedMenuCost != null ? draft.estimatedMenuCost : 0}');
const DRAFT_PHOTO = Number('${draft.photographyFee != null ? draft.photographyFee : 0}');
const DEPOSIT_PERCENT = Number('${not empty policy ? policy.depositRequirementPercent : 30}');
let appliedDiscount = 0;

function fmtVnd(n) {
    return Math.round(n).toLocaleString('vi-VN') + ' đ';
}

function getCurrentSubtotal() {
    const slotSel = document.getElementById('bkSlot');
    const tableSel = document.getElementById('bkTable');
    const slotFee = slotSel && slotSel.selectedOptions[0] ? Number(slotSel.selectedOptions[0].dataset.surcharge || 0) : 0;
    const tableFee = tableSel && tableSel.selectedOptions[0] ? Number(tableSel.selectedOptions[0].dataset.surcharge || 0) : 0;
    return slotFee + tableFee + DRAFT_DECOR + DRAFT_CAKE + DRAFT_GIFT + DRAFT_MENU + DRAFT_PHOTO;
}

function recalcBillSummary() {
    const slotSel = document.getElementById('bkSlot');
    const tableSel = document.getElementById('bkTable');
    const slotFee = slotSel && slotSel.selectedOptions[0] ? Number(slotSel.selectedOptions[0].dataset.surcharge || 0) : 0;
    const tableFee = tableSel && tableSel.selectedOptions[0] ? Number(tableSel.selectedOptions[0].dataset.surcharge || 0) : 0;
    const subtotal = slotFee + tableFee + DRAFT_DECOR + DRAFT_CAKE + DRAFT_GIFT + DRAFT_MENU + DRAFT_PHOTO;
    const total = Math.max(0, subtotal - appliedDiscount);
    const deposit = Math.round(total * (DEPOSIT_PERCENT / 100));
    const remaining = Math.max(0, total - deposit);

    document.getElementById('billTableSurcharge').textContent = fmtVnd(slotFee + tableFee);
    document.getElementById('billDiscount').textContent = '-' + fmtVnd(appliedDiscount);
    document.getElementById('billGrandTotal').textContent = fmtVnd(total);
    document.getElementById('billDeposit').textContent = fmtVnd(deposit);
    document.getElementById('billRemaining').textContent = fmtVnd(remaining);
    checkBudgetWarning(total);
}

function checkBudgetWarning(totalArg) {
    const limitVal = Number(document.getElementById('budgetLimitInput').value || 0);
    const total = typeof totalArg === 'number' ? totalArg : Math.max(0, getCurrentSubtotal() - appliedDiscount);
    const box = document.getElementById('budgetAlertBox');
    box.style.display = (limitVal > 0 && total > limitVal) ? 'block' : 'none';
}

function togglePaymentMethodBox() {
    const t = document.getElementById('initialPaymentType').value;
    document.getElementById('paymentMethodWrap').style.opacity = (t === 'NONE') ? '0.45' : '1';
    document.getElementById('initialPaymentMethod').disabled = (t === 'NONE');
}

function reloadBookingContext() {
    const restId = document.getElementById('bkRestaurant').value;
    const dateVal = document.getElementById('bkDate').value;
    window.location.href = CTX + '/booking/create?restaurantId=' + encodeURIComponent(restId)
        + '&bookingDate=' + encodeURIComponent(dateVal);
}

async function refreshLiveTables() {
    const restId = document.getElementById('bkRestaurant').value;
    const dateVal = document.getElementById('bkDate').value;
    const slotId = document.getElementById('bkSlot').value;
    const tableSel = document.getElementById('bkTable');
    const prevSelected = tableSel.value;

    if (!restId || !dateVal || !slotId) {
        recalcBillSummary();
        return;
    }

    try {
        const url = CTX + '/api/tables/availability?restaurantId=' + encodeURIComponent(restId)
            + '&bookingDate=' + encodeURIComponent(dateVal)
            + '&slotId=' + encodeURIComponent(slotId);
        const res = await fetch(url);
        const json = await res.json();
        if (!json.success || !json.data) return;

        tableSel.innerHTML = '<option value="" data-surcharge="0">-- Chọn bàn còn trống --</option>';
        const list = json.data.tables || [];
        list.forEach(function(t) {
            const opt = document.createElement('option');
            opt.value = t.tableId;
            opt.dataset.surcharge = t.surcharge || 0;
            const locked = (t.currentSlotStatus === 'BOOKED' || t.currentSlotStatus === 'BLOCKED' || t.status !== 'AVAILABLE');
            opt.disabled = locked;
            let label = 'Bàn ' + t.tableNumber + ' - ' + (t.areaName || '') + ' (' + t.capacity + ' khách)';
            if (Number(t.surcharge) > 0) label += ' · +' + fmtVnd(Number(t.surcharge));
            if (t.currentSlotStatus === 'HOLD_TEMPORARY') label += ' [ĐANG GIỮ CHỖ]';
            else if (locked) label += ' [ĐÃ ĐẶT / KÍN]';
            opt.textContent = label;
            if (!locked && String(t.tableId) === String(prevSelected)) opt.selected = true;
            tableSel.appendChild(opt);
        });
        document.getElementById('liveTableStatusHint').textContent = 'Hiện còn ' + json.data.availableCount + ' bàn sẵn sàng trong khung giờ này.';
        recalcBillSummary();
    } catch (e) {
        recalcBillSummary();
    }
}

function pickCouponFromBadge(btn) {
    document.getElementById('couponCodeInput').value = btn.dataset.code || '';
    applyCouponAjax();
}

async function applyCouponAjax() {
    const code = (document.getElementById('couponCodeInput').value || '').trim();
    const feedback = document.getElementById('couponFeedback');
    if (!code) {
        appliedDiscount = 0;
        feedback.innerHTML = '';
        recalcBillSummary();
        return;
    }
    const subtotal = getCurrentSubtotal();
    try {
        const res = await fetch(CTX + '/api/coupons/validate?code=' + encodeURIComponent(code) + '&subtotal=' + encodeURIComponent(subtotal));
        const json = await res.json();
        if (json.success && json.data) {
            appliedDiscount = Number(json.data.discountAmount || 0);
            feedback.style.color = 'var(--color-success)';
            feedback.textContent = 'Áp dụng thành công mã ' + json.data.code + ': giảm ' + fmtVnd(appliedDiscount);
        } else {
            appliedDiscount = 0;
            feedback.style.color = 'var(--color-danger)';
            feedback.textContent = json.message || 'Mã giảm giá không hợp lệ.';
        }
    } catch (err) {
        appliedDiscount = 0;
        feedback.style.color = 'var(--color-danger)';
        feedback.textContent = 'Không thể kiểm tra mã giảm giá lúc này.';
    }
    recalcBillSummary();
}

document.addEventListener('DOMContentLoaded', function() {
    togglePaymentMethodBox();
    recalcBillSummary();
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
