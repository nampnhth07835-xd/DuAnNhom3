<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <div>
                <a href="${ctx}/booking/my-bookings" class="btn btn-ghost btn-sm mb-1">
                    <i class="fa-solid fa-arrow-left"></i> Danh sách đơn của tôi
                </a>
                <h1 class="mb-0" style="font-size: 1.9rem;">
                    Đơn đặt bàn <span style="color: var(--color-primary);"><c:out value="${booking.bookingCode}"/></span>
                </h1>
                <div class="text-muted" style="font-size: 0.9rem;">
                    <c:out value="${booking.restaurantName}"/> · Bàn <c:out value="${booking.tableNumber}"/> (<c:out value="${booking.areaName}"/>)
                </div>
            </div>
            <div class="flex flex-wrap gap-sm">
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-print"></i> ${booking.bookingStatus == 'CANCELLED' ? 'In hóa đơn hủy' : 'In hóa đơn'}
                </a>
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&download=pdf" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-file-pdf"></i> Tải PDF
                </a>
                <c:if test="${booking.modifiable}">
                    <button type="button" class="btn btn-outline btn-sm" onclick="App.openModal('rescheduleModal')">
                        <i class="fa-regular fa-calendar-days"></i> Đổi lịch / đổi bàn
                    </button>
                    <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="App.openModal('cancelModal')">
                        <i class="fa-solid fa-ban"></i> Hủy đặt bàn
                    </button>
                </c:if>
                <c:if test="${booking.reviewable and empty myReview}">
                    <a href="${ctx}/booking_reviews_client/hien-thi?bookingId=${booking.bookingId}" class="btn btn-primary btn-sm">
                        <i class="fa-solid fa-star"></i> Đánh giá đơn này
                    </a>
                </c:if>
                <c:if test="${booking.bookingStatus == 'PENDING' or booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
                    <a href="${ctx}/booking_cake_order/hien-thi?bookingId=${booking.bookingId}" class="btn btn-outline btn-sm">
                        <i class="fa-solid fa-cake-candles"></i> Thêm bánh
                    </a>
                    <a href="${ctx}/booking_gift_orders/hien-thi?bookingId=${booking.bookingId}" class="btn btn-outline btn-sm">
                        <i class="fa-solid fa-gift"></i> Thêm hoa / quà
                    </a>
                </c:if>
                <a href="${ctx}/complaints/create?bookingId=${booking.bookingId}" class="btn btn-ghost btn-sm">
                    <i class="fa-solid fa-headset"></i> Khiếu nại / hỗ trợ
                </a>
            </div>
        </div>

        <c:if test="${not empty myReview}">
            <!-- Danh gia cua khach cho don nay + phan hoi cua nha hang -->
            <div class="card mb-3">
                <div class="card-body">
                    <div class="flex-between flex-wrap gap-sm">
                        <h3 class="mb-0" style="font-size: 1.05rem;"><i class="fa-solid fa-star" style="color: #C9A227;"></i> Đánh giá của bạn</h3>
                        <strong style="color: #881337;"><fmt:formatNumber value="${myReview.averageRating}" maxFractionDigits="1"/> / 5</strong>
                    </div>
                    <div class="text-muted" style="font-size: 0.8rem; margin-top: 4px;">
                        Tổng thể ${myReview.overallRating} · Riêng tư ${myReview.privacyRating} · Món ăn ${myReview.foodRating} · Trang trí ${myReview.decorRating} · Phục vụ ${myReview.serviceRating}
                    </div>
                    <c:if test="${not empty myReview.comment}"><p style="margin: 8px 0 0; white-space: pre-wrap;"><c:out value="${myReview.comment}"/></p></c:if>
                    <c:choose>
                        <c:when test="${not empty myReview.reviewResponse}">
                            <div style="margin-top: 10px; padding: 10px 12px; border-left: 3px solid #881337; background: #FFF5F7; border-radius: 8px; font-size: 0.9rem;">
                                <strong><i class="fa-solid fa-reply"></i> Phản hồi từ nhà hàng:</strong>
                                <div style="white-space: pre-wrap; margin-top: 4px;"><c:out value="${myReview.reviewResponse}"/></div>
                            </div>
                        </c:when>
                        <c:otherwise><div class="text-muted" style="font-size: 0.82rem; margin-top: 8px;"><i class="fa-regular fa-clock"></i> Nhà hàng chưa phản hồi, phản hồi sẽ hiện tại đây.</div></c:otherwise>
                    </c:choose>
                </div>
            </div>
        </c:if>

        <!-- Status Stepper -->
        <div class="card mb-3">
            <div class="card-body">
                <div class="flex-between flex-wrap gap-sm">
                    <div>
                        <span class="text-muted" style="font-size: 0.82rem;">Trạng thái hiện tại:</span>
                        <c:choose>
                            <c:when test="${booking.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info">Đã xác nhận giữ bàn</span></c:when>
                            <c:when test="${booking.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold">Đã check-in</span></c:when>
                            <c:when test="${booking.bookingStatus == 'COMPLETED'}"><span class="badge badge-success">Hoàn tất</span></c:when>
                            <c:when test="${booking.bookingStatus == 'CANCELLED'}"><span class="badge badge-danger"><c:out value="${booking.cancelTypeLabel}"/></span></c:when>
                            <c:otherwise><span class="badge badge-warning">Chờ xác nhận</span></c:otherwise>
                        </c:choose>
                    </div>
                    <div class="flex flex-wrap gap-sm" style="font-size: 0.85rem;">
                        <span><i class="fa-regular fa-calendar"></i> <strong><c:out value="${booking.bookingDate}"/></strong></span>
                        <span><i class="fa-regular fa-clock"></i> <strong><c:out value="${booking.displayTime}"/></strong> (${booking.durationHours} giờ)</span>
                        <span><i class="fa-solid fa-users"></i> <strong>${booking.guestCount} khách</strong></span>
                    </div>
                </div>
            </div>
        </div>

        <div style="display: grid; grid-template-columns: 1.3fr 0.9fr; gap: 22px; align-items: start;" class="hero-grid">
            <!-- LEFT: BOOKING DETAILS, 5 LINKED SERVICES, PROOF PHOTOS & TIMELINE -->
            <div style="display: grid; gap: 18px;">
                <!-- Booking & Couple Contact -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Thông tin đặt bàn &amp; liên hệ</h3></div>
                    <div class="card-body grid grid-2" style="gap: 12px; font-size: 0.92rem;">
                        <div><span class="text-muted">Người đặt:</span> <strong><c:out value="${booking.bookerName}"/></strong></div>
                        <div><span class="text-muted">Điện thoại:</span> <strong><c:out value="${booking.bookerPhone}"/></strong></div>
                        <div><span class="text-muted">Người thương:</span> <strong><c:out value="${not empty booking.partnerName ? booking.partnerName : '—'}"/></strong></div>
                        <div><span class="text-muted">Thời lượng:</span> <strong><c:out value="${booking.durationHours}"/> giờ</strong></div>
                        <div style="grid-column: 1 / -1;">
                            <span class="text-muted">Địa chỉ nhà hàng:</span> <c:out value="${booking.restaurantAddress}"/>
                        </div>
                        <c:if test="${not empty booking.specialNotes}">
                            <div style="grid-column: 1 / -1; padding: 10px 12px; background: var(--color-bg); border-radius: 8px;">
                                <span class="text-muted">Ghi chú đặc biệt:</span> <c:out value="${booking.specialNotes}"/>
                            </div>
                        </c:if>
                    </div>
                </div>

                <!-- 5 Linked Services Summary -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Dịch vụ hẹn hò đã liên kết</h3></div>
                    <div class="card-body" style="display: grid; gap: 12px; font-size: 0.9rem; align-content: start;">
                        <!-- Decor -->
                        <c:if test="${not empty linkedServices.decor}">
                            <c:set var="dc" value="${linkedServices.decor}"/>
                            <div style="padding: 12px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div class="flex-between mb-1">
                                    <strong><i class="fa-solid fa-palette" style="color: var(--color-primary);"></i> Trang trí: <c:out value="${dc.themeName}"/></strong>
                                    <strong><fmt:formatNumber value="${dc.decorTotal}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="text-muted" style="display: flex; flex-wrap: wrap; gap: 6px; align-items: center;">
                                    <span class="badge ${dc.status == 'APPROVED' ? 'badge-success' : (dc.status == 'REJECTED' ? 'badge-danger' : 'badge-warning')}">${dc.status == 'APPROVED' ? 'Mẫu đã duyệt' : (dc.status == 'REJECTED' ? 'Mẫu cần chỉnh lại' : 'Đang chờ duyệt mẫu')}</span>
                                    <c:if test="${not empty dc.colorTone}"><span>Tông màu: <c:out value="${dc.colorTone}"/></span></c:if>
                                    <c:if test="${dc.keepSecret}"><span class="badge badge-warning">Giữ bí mật tuyệt đối</span></c:if>
                                </div>
                                <%-- Bang ke: vi sao tien trang tri bang tong nay --%>
                                <table style="width: 100%; margin-top: 8px; border-collapse: collapse; font-size: 0.84rem;">
                                    <tr style="border-top: 1px dashed var(--color-border);"><td style="padding: 4px 0;">Chủ đề <c:out value="${dc.themeName}"/></td><td style="padding: 4px 0; text-align: right; white-space: nowrap;"><fmt:formatNumber value="${dc.themePrice}" type="number" groupingUsed="true"/> đ</td></tr>
                                    <c:if test="${not empty dc.styleName or dc.styleFee > 0}">
                                        <tr style="border-top: 1px dashed var(--color-border);"><td style="padding: 4px 0;">Phong cách: <c:out value="${not empty dc.styleName ? dc.styleName : dc.tableStyle}"/></td><td style="padding: 4px 0; text-align: right; white-space: nowrap;"><fmt:formatNumber value="${dc.styleFee}" type="number" groupingUsed="true"/> đ</td></tr>
                                    </c:if>
                                    <c:forEach var="it" items="${dc.items}">
                                        <tr style="border-top: 1px dashed var(--color-border);"><td style="padding: 4px 0;"><c:out value="${it.name}"/> × ${it.quantity} <span class="text-muted">(<fmt:formatNumber value="${it.unitPrice}" type="number" groupingUsed="true"/> đ/cái)</span></td><td style="padding: 4px 0; text-align: right; white-space: nowrap;"><fmt:formatNumber value="${it.lineTotal}" type="number" groupingUsed="true"/> đ</td></tr>
                                    </c:forEach>
                                </table>
                                <c:if test="${not empty dc.customText}">
                                    <div class="mt-1">Lời chúc: &ldquo;<c:out value="${dc.customText}"/>&rdquo;</div>
                                </c:if>
                            </div>
                        </c:if>

                        <!-- Cake -->
                        <c:if test="${not empty linkedServices.cake}">
                            <c:set var="ck" value="${linkedServices.cake}"/>
                            <div style="padding: 12px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div class="flex-between mb-1">
                                    <strong><i class="fa-solid fa-cake-candles" style="color: var(--color-primary);"></i> Bánh: <c:out value="${ck.cakeName}"/></strong>
                                    <strong><fmt:formatNumber value="${ck.price}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="text-muted">
                                    Hương vị: <c:out value="${ck.flavor}"/> · Kích cỡ: <c:out value="${ck.size}"/>
                                    <c:if test="${not empty ck.candleType}"> · Nến: <c:out value="${ck.candleType}"/></c:if>
                                    <c:if test="${not empty ck.servingTime}"> · Mang ra lúc: <c:out value="${ck.servingTime}"/></c:if>
                                </div>
                                <c:if test="${not empty ck.writtenText}">
                                    <div class="mt-1">Chữ trên bánh: &ldquo;<c:out value="${ck.writtenText}"/>&rdquo;</div>
                                </c:if>
                            </div>
                        </c:if>

                        <!-- Gift -->
                        <c:if test="${not empty linkedServices.gift}">
                            <c:set var="gf" value="${linkedServices.gift}"/>
                            <div style="padding: 12px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div class="flex-between mb-1">
                                    <strong><i class="fa-solid fa-gift" style="color: var(--color-primary);"></i> Quà tặng: <c:out value="${gf.giftName}"/></strong>
                                    <strong><fmt:formatNumber value="${gf.price}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <div class="text-muted">
                                    Danh mục: <c:out value="${CodeLabels.of(gf.category)}"/>
                                    <c:if test="${not empty gf.deliveryTime}"> · Trao lúc: <c:out value="${gf.deliveryTime}"/></c:if>
                                </div>
                                <c:if test="${not empty gf.cardMessage}">
                                    <div class="mt-1">Nội dung thiệp: &ldquo;<c:out value="${gf.cardMessage}"/>&rdquo;</div>
                                </c:if>
                            </div>
                        </c:if>

                        <!-- Menu & Dietary -->
                        <c:if test="${not empty linkedServices.menu}">
                            <c:set var="mn" value="${linkedServices.menu}"/>
                            <div style="padding: 12px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div class="flex-between mb-1">
                                    <strong><i class="fa-solid fa-wine-glass" style="color: var(--color-primary);"></i> Thực đơn: <c:out value="${not empty mn.comboName ? mn.comboName : 'Món lẻ đặt trước'}"/></strong>
                                    <strong><fmt:formatNumber value="${mn.totalMenuPrice}" type="number" groupingUsed="true"/> đ</strong>
                                </div>
                                <c:if test="${not empty mn.servingNote}"><div class="text-muted">Lịch lên món: <c:out value="${mn.servingNote}"/></div></c:if>
                                <c:if test="${not empty mn.foodAllergies}">
                                    <div class="mt-1" style="color: var(--color-danger);"><i class="fa-solid fa-triangle-exclamation"></i> Dị ứng thực phẩm: <c:out value="${mn.foodAllergies}"/></div>
                                </c:if>
                                <c:if test="${mn.vegetarian}"><span class="badge badge-success mt-1">Chế độ chay</span></c:if>
                                <c:if test="${not empty mn.seasoningRequest}"><div class="text-muted">Khẩu vị: <c:out value="${mn.seasoningRequest}"/></div></c:if>
                            </div>
                        </c:if>

                        <!-- Surprise Execution -->
                        <c:if test="${not empty linkedServices.surprise}">
                            <c:set var="sp" value="${linkedServices.surprise}"/>
                            <div style="padding: 12px; border: 1px solid var(--color-border); border-radius: 10px;">
                                <div class="flex-between mb-1">
                                    <strong><i class="fa-solid fa-heart" style="color: var(--color-primary);"></i> Kịch bản bất ngờ: <c:out value="${not empty sp.scriptTitle ? sp.scriptTitle : 'Tự thiết kế'}"/></strong>
                                    <span class="badge ${sp.approved ? 'badge-success' : 'badge-warning'}">${sp.approved ? 'NHÀ HÀNG ĐÃ DUYỆT' : 'CHỜ DUYỆT'}</span>
                                </div>
                                <c:if test="${not empty sp.secretPasscode}">
                                    <div class="mb-1">Mật mã bí mật cho nhân viên: <span class="badge badge-primary"><code><c:out value="${sp.secretPasscode}"/></code></span></div>
                                </c:if>
                                <c:if test="${not empty sp.songTitle}">
                                    <div class="text-muted"><i class="fa-solid fa-music"></i> <c:out value="${sp.songTitle}"/> (<c:out value="${sp.artistName}"/>) · Giờ phát: <c:out value="${sp.playTimeSpot}"/></div>
                                </c:if>
                                <c:if test="${not empty sp.photoServiceType}">
                                    <div class="text-muted"><i class="fa-solid fa-camera"></i> Dịch vụ ảnh/phim: <strong><c:out value="${CodeLabels.of(sp.photoServiceType)}"/></strong> (${sp.photoDuration} phút) · <fmt:formatNumber value="${sp.photoFee}" type="number" groupingUsed="true"/> đ</div>
                                </c:if>
                            </div>
                        </c:if>

                        <c:if test="${empty linkedServices.decor and empty linkedServices.cake and empty linkedServices.gift and empty linkedServices.menu and empty linkedServices.surprise}">
                            <p class="text-muted mb-0">Đơn đặt bàn tiêu chuẩn (không kèm gói dịch vụ bổ trợ đặt trước).</p>
                        </c:if>
                    </div>
                </div>

                <!-- Setup Proof Photos (when uploaded by staff) -->
                <c:if test="${not empty linkedServices.proofPhotos}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-camera-retro"></i> Ảnh nghiệm thu chuẩn bị bàn</h3></div>
                        <div class="card-body grid grid-3" style="gap: 10px;">
                            <c:forEach var="photo" items="${linkedServices.proofPhotos}">
                                <img src="${ctx}${photo}" alt="Ảnh nghiệm thu bàn" style="width: 100%; height: 150px; object-fit: cover; border-radius: 10px; border: 1px solid var(--color-border);">
                            </c:forEach>
                        </div>
                    </div>
                </c:if>

            </div>

            <!-- RIGHT: BILL SUMMARY, ONLINE PAYMENT FORM, PAYMENTS & REFUNDS LOG -->
            <div style="display: grid; gap: 18px;">
                <div class="card">
                    <div class="card-header" style="background: linear-gradient(135deg, #3A0D1D, #7B1E3B); color: #FFF;">
                        <h3 class="mb-0" style="color: #FFF;"><i class="fa-solid fa-receipt"></i> Chi tiết hóa đơn</h3>
                    </div>
                    <div class="card-body" style="display: grid; gap: 8px; font-size: 0.92rem;">
                        <c:if test="${not empty bill}">
                            <div class="flex-between"><span class="text-muted">Phụ thu bàn &amp; khung giờ</span><strong><fmt:formatNumber value="${bill.tableSurcharge}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Trang trí &amp; chủ đề</span><strong><fmt:formatNumber value="${bill.decorCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Bánh sự kiện</span><strong><fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Hoa &amp; quà tặng</span><strong><fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Thực đơn &amp; combo</span><strong><fmt:formatNumber value="${bill.menuCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Chụp ảnh / quay phim</span><strong><fmt:formatNumber value="${bill.photographyCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Giảm giá<c:if test="${not empty appliedCouponCode}"> (mã <c:out value="${appliedCouponCode}"/>)</c:if></span><strong>-<fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 6px 0;">
                            <div class="flex-between" style="font-size: 1.15rem;"><strong>Tổng cộng</strong><strong style="color: var(--color-primary);"><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Tiền cọc quy định</span><strong><fmt:formatNumber value="${bill.depositAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Đã thanh toán</span><strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="font-size: 1.05rem;"><strong>Còn lại cần thanh toán</strong><strong style="color: #8A5A00;"><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                        </c:if>
                    </div>
                </div>

                <!-- Online Payment Action Box (if modifiable & remaining > 0) -->
                <c:if test="${booking.modifiable and not empty bill and bill.remainingAmount > 0}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-wallet" style="color: var(--color-primary);"></i> Thanh toán trực tuyến</h3></div>
                        <div class="card-body">
                            <form method="post" action="${ctx}/payments/process">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <div class="form-group">
                                    <label class="form-label">Khoản thanh toán</label>
                                    <select id="onlinePaymentType" name="paymentType" class="form-select">
                                        <c:if test="${booking.totalPaid < bill.depositAmount}">
                                            <option value="DEPOSIT">Thanh toán tiền cọc giữ bàn (<fmt:formatNumber value="${bill.depositAmount}" type="number" groupingUsed="true"/> đ)</option>
                                        </c:if>
                                        <option value="FULL_PREPAY">Thanh toán toàn bộ phần còn lại (<fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ)</option>
                                    </select>
                                </div>
                                <c:if test="${bill.discountAmount > 0 and not empty appliedCouponCode}">
                                    <div class="text-muted mb-2" style="font-size: 0.82rem;"><i class="fa-solid fa-ticket"></i> Đơn đang dùng mã <strong><c:out value="${appliedCouponCode}"/></strong>. Muốn đổi sang mã khác (vd. gọi thêm món), hãy báo nhân viên khi thanh toán tại quán.</div>
                                </c:if>
                                <c:if test="${bill.discountAmount <= 0}">
                                    <div id="payCouponBox" class="form-group" style="padding: 10px 12px; border: 1px dashed var(--color-border); border-radius: 10px; background: var(--color-bg);">
                                        <label class="form-label mb-1" for="onlineCouponCode"><i class="fa-solid fa-ticket"></i> Mã giảm giá (chỉ áp dụng khi thanh toán toàn bộ)</label>
                                        <input id="onlineCouponCode" name="couponCode" type="text" class="form-control mb-2"
                                               placeholder="Nhập mã hoặc chọn bên dưới" style="text-transform: uppercase;">
                                        <c:choose>
                                            <c:when test="${not empty walletCoupons}">
                                                <div class="flex flex-wrap gap-sm">
                                                    <c:forEach var="cp" items="${walletCoupons}" end="5">
                                                        <button type="button" class="badge ${cp.estimatedDiscount > 0 ? 'badge-gold' : 'badge-neutral'}"
                                                                title="<c:out value='${cp.discountLabel}'/> · HSD ${cp.endDateText} · bạn còn dùng ${cp.userRemainingUses} lần${cp.estimatedDiscount > 0 ? '' : ' · đơn chưa đủ mức tối thiểu'}"
                                                                style="cursor: pointer; border: 1px dashed var(--color-accent);"
                                                                onclick="document.getElementById('onlineCouponCode').value='<c:out value='${cp.code}'/>';">
                                                            <i class="fa-solid fa-ticket"></i> <c:out value="${cp.code}"/>
                                                            <c:if test="${cp.estimatedDiscount > 0}"> (-<fmt:formatNumber value="${cp.estimatedDiscount}" type="number" groupingUsed="true"/>đ)</c:if>
                                                        </button>
                                                    </c:forEach>
                                                </div>
                                                <div class="text-muted mt-1" style="font-size: 0.76rem;">
                                                    <c:if test="${walletCoupons.size() > 6}">Hiện 6 mã giảm nhiều nhất · </c:if>
                                                    Mỗi đơn dùng 1 mã, trừ vào khoản trả toàn bộ (không trừ tiền cọc). <a href="${ctx}/account/vouchers">Xem kho voucher</a>
                                                </div>
                                            </c:when>
                                            <c:otherwise>
                                                <div class="text-muted" style="font-size: 0.78rem;">
                                                    Kho voucher của bạn chưa có mã nào. <a href="${ctx}/account/vouchers">Nhập mã nhận ưu đãi</a>
                                                </div>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>
                                    <div id="payCouponDepositHint" class="text-muted mb-2" style="font-size: 0.78rem; display: none;">
                                        <i class="fa-solid fa-ticket"></i> Đặt cọc chưa áp dụng mã giảm giá (đề phòng gọi thêm món); mã sẽ dùng khi thanh toán toàn bộ hoặc tại quán.
                                    </div>
                                    <script>
                                    (function () {
                                        const sel = document.getElementById('onlinePaymentType');
                                        const box = document.getElementById('payCouponBox');
                                        const hint = document.getElementById('payCouponDepositHint');
                                        const inp = document.getElementById('onlineCouponCode');
                                        function sync() {
                                            const full = sel && sel.value === 'FULL_PREPAY';
                                            if (box) box.style.display = full ? '' : 'none';
                                            if (hint) hint.style.display = full ? 'none' : '';
                                            if (inp) inp.disabled = !full;
                                        }
                                        if (sel) { sel.addEventListener('change', sync); sync(); }
                                    })();
                                    </script>
                                </c:if>
                                <input type="hidden" name="paymentMethod" value="QR">
                                <c:if test="${booking.awaitingDeposit}">
                                    <div class="alert alert-warning mb-2" style="font-size: 0.85rem;">
                                        <i class="fa-regular fa-clock"></i> Vui lòng chuyển khoản tiền cọc trước
                                        <strong id="depositDeadlineLabel"></strong>, quá hạn đơn sẽ tự hủy.
                                    </div>
                                    <script>
                                        (function () {
                                            const d = new Date(${booking.paymentDeadlineEpochMs});
                                            document.getElementById('depositDeadlineLabel').textContent =
                                                String(d.getHours()).padStart(2, '0') + ':' + String(d.getMinutes()).padStart(2, '0');
                                        })();
                                    </script>
                                </c:if>
                                <button type="submit" class="btn btn-primary w-full">
                                    <i class="fa-solid fa-qrcode"></i> Chuyển khoản bằng mã QR
                                </button>
                            </form>
                        </div>
                    </div>
                </c:if>

                <!-- Payment History -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Lịch sử thanh toán</h3></div>
                    <div class="card-body" style="display: grid; gap: 10px;">
                        <c:choose>
                            <c:when test="${empty payments}">
                                <p class="text-muted mb-0" style="font-size: 0.88rem;">Chưa có giao dịch thanh toán nào.</p>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="p" items="${payments}">
                                    <div style="padding: 10px; border: 1px solid var(--color-border); border-radius: 8px; font-size: 0.85rem;">
                                        <div class="flex-between">
                                            <strong><span data-status-code><c:out value="${p.paymentMethod}"/></span> · <span data-status-code><c:out value="${p.paymentType}"/></span></strong>
                                            <span class="badge ${p.paymentStatus == 'PAID' ? 'badge-success' : (p.paymentStatus == 'FAILED' ? 'badge-danger' : 'badge-warning')}"><c:out value="${p.paymentStatus}"/></span>
                                        </div>
                                        <div class="flex-between mt-1">
                                            <code class="text-muted"><c:out value="${p.transactionCode}"/></code>
                                            <strong style="color: var(--color-primary);"><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/> đ</strong>
                                        </div>
                                    </div>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <!-- Refunds (if cancelled) -->
                <c:if test="${not empty refunds}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0">Thông tin hủy &amp; hoàn cọc</h3>
                            <c:if test="${booking.bookingStatus == 'CANCELLED'}"><span class="badge badge-danger"><c:out value="${booking.cancelTypeLabel}"/></span></c:if></div>
                        <div class="card-body" style="display: grid; gap: 10px; font-size: 0.88rem; align-content: start;">
                            <c:forEach var="rf" items="${refunds}">
                                <div style="padding: 10px; background: #FFF5F5; border: 1px solid #F5C2C7; border-radius: 8px; display: grid; gap: 3px;">
                                    <div class="flex-between mb-1">
                                        <strong>Phiếu hoàn #${rf.refundId}</strong>
                                        <span class="badge ${rf.refundAmount <= 0 ? 'badge-danger' : (rf.refundStatus == 'PROCESSED' ? 'badge-success' : 'badge-warning')}"><c:choose><c:when test="${rf.refundAmount <= 0}">Không hoàn tiền</c:when><c:when test="${rf.refundStatus == 'PROCESSED'}">Đã hoàn tiền</c:when><c:when test="${rf.refundStatus == 'REJECTED'}">Từ chối hoàn</c:when><c:otherwise>Chờ hoàn tiền</c:otherwise></c:choose></span>
                                    </div>
                                    <c:if test="${not empty booking.cancelledAtLabel}"><div>Thời điểm hủy: <strong><c:out value="${booking.cancelledAtLabel}"/></strong></div></c:if>
                                    <div>Lý do hủy: <c:out value="${rf.cancellationReason}"/></div>
                                    <div>Đã thanh toán: <strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong> · Nhà hàng giữ lại: <strong><fmt:formatNumber value="${rf.cancellationFee}" type="number" groupingUsed="true"/> đ</strong></div>
                                    <div>Số tiền hoàn lại: <strong style="color: var(--color-success);"><fmt:formatNumber value="${rf.refundAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                                </div>
                            </c:forEach>
                            <a href="${ctx}/booking/invoice?id=${booking.bookingId}" target="_blank" class="btn btn-outline btn-sm"><i class="fa-solid fa-file-invoice"></i> Xem hóa đơn hủy</a>
                        </div>
                    </div>
                </c:if>
            </div>
        </div>
    </div>
</main>

<!-- Reschedule Modal -->
<c:if test="${booking.modifiable}">
<div id="rescheduleModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Đổi lịch hẹn / vị trí bàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/booking/reschedule">
            <input type="hidden" name="bookingId" value="${booking.bookingId}">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label" for="rsDate">Ngày hẹn mới</label>
                    <input id="rsDate" name="newDate" type="date" class="form-control" required
                           min="<c:out value='${todayDate}'/>" max="<c:out value='${maxDate}'/>" value="<c:out value='${booking.bookingDate}'/>"
                           onchange="if (this.value && this.value < this.min) { App.toast('Ngày hẹn mới không được là ngày trong quá khứ.', 'error'); this.value = this.min; } else if (this.max && this.value > this.max) { App.toast('Chỉ được dời lịch tối đa đến ' + this.max + '.', 'error'); this.value = this.max; } reloadRescheduleTables()">
                </div>
                <div class="form-group">
                    <label class="form-label" for="rsSlot">Khung giờ mới</label>
                    <select id="rsSlot" name="newSlotId" class="form-select" required onchange="reloadRescheduleTables()">
                        <c:forEach var="ts" items="${restaurantSlots}">
                            <option value="${ts.slotId}" ${booking.slotId == ts.slotId ? 'selected' : ''}>
                                <c:out value="${ts.slotName}"/> (<c:out value="${ts.timeRangeLabel}"/>)
                            </option>
                        </c:forEach>
                    </select>
                </div>
                <div class="form-group">
                    <label class="form-label" for="rsTable">Bàn mới</label>
                    <select id="rsTable" name="newTableId" class="form-select" required>
                        <c:forEach var="t" items="${restaurantTables}">
                            <c:set var="locked" value="${(t.currentSlotStatus == 'BOOKED' or t.currentSlotStatus == 'BLOCKED') and t.tableId != booking.tableId}"/>
                            <option value="${t.tableId}" ${booking.tableId == t.tableId ? 'selected' : ''} ${locked ? 'disabled' : ''}>
                                Bàn <c:out value="${t.tableNumber}"/> - <c:out value="${t.areaName}"/> (${t.capacity} khách)
                                <c:if test="${t.tableId == booking.tableId}"> [Bàn hiện tại]</c:if>
                                <c:if test="${locked}"> [Đã kín]</c:if>
                            </option>
                        </c:forEach>
                    </select>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label" for="rsGuests">Số lượng khách</label>
                    <input id="rsGuests" name="newGuestCount" type="number" min="1" max="20" class="form-control" value="${booking.guestCount}">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                <button type="submit" class="btn btn-primary">Xác nhận đổi lịch</button>
            </div>
        </form>
    </div>
</div>

<!-- Cancel & Refund Modal -->
<div id="cancelModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0" style="color: var(--color-danger);">Hủy đơn đặt bàn &amp; tính hoàn cọc</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/booking/cancel">
            <input type="hidden" name="bookingId" value="${booking.bookingId}">
            <div class="modal-body">
                <c:if test="${not empty restaurantPolicy}">
                    <div class="alert alert-info mb-2" style="font-size: 0.86rem;">
                        <strong>Chính sách hoàn cọc của nhà hàng:</strong><br>
                        Hủy trước ít nhất <strong>${restaurantPolicy.cancellationLeadHours} giờ</strong> so với giờ hẹn sẽ được hoàn <strong><fmt:formatNumber value="${restaurantPolicy.refundPercentage}" maxFractionDigits="0"/>%</strong> số tiền đã thanh toán. Hủy sát giờ sẽ áp dụng phí hủy theo quy định.
                    </div>
                </c:if>
                <div class="form-group mb-0">
                    <label class="form-label" for="cancelReason">Lý do hủy bàn <span class="required">*</span></label>
                    <textarea id="cancelReason" name="cancellationReason" rows="3" class="form-textarea" required
                              placeholder="Vui lòng cho nhà hàng biết lý do hủy để hỗ trợ hoàn cọc nhanh nhất..."></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Quay lại</button>
                <button type="submit" class="btn btn-danger">Xác nhận hủy đặt bàn</button>
            </div>
        </form>
    </div>
</div>

<script>
const CTX = '${ctx}';
const BOOKING_REST_ID = '${booking.restaurantId}';
const CURRENT_TABLE_ID = '${booking.tableId}';

async function reloadRescheduleTables() {
    const dateVal = document.getElementById('rsDate').value;
    const slotId = document.getElementById('rsSlot').value;
    const sel = document.getElementById('rsTable');
    if (!dateVal || !slotId) return;

    try {
        const res = await fetch(CTX + '/api/tables/availability?restaurantId=' + encodeURIComponent(BOOKING_REST_ID)
            + '&bookingDate=' + encodeURIComponent(dateVal)
            + '&slotId=' + encodeURIComponent(slotId));
        const json = await res.json();
        if (!json.success || !json.data) return;

        sel.innerHTML = '';
        (json.data.tables || []).forEach(function(t) {
            const opt = document.createElement('option');
            opt.value = t.tableId;
            const locked = (t.currentSlotStatus === 'BOOKED' || t.currentSlotStatus === 'BLOCKED') && String(t.tableId) !== String(CURRENT_TABLE_ID);
            opt.disabled = locked;
            let text = 'Bàn ' + t.tableNumber + ' - ' + (t.areaName || '') + ' (' + t.capacity + ' khách)';
            if (locked) text += ' [Đã kín]';
            opt.textContent = text;
            if (!locked && String(t.tableId) === String(CURRENT_TABLE_ID)) opt.selected = true;
            sel.appendChild(opt);
        });
    } catch (e) {}
}
</script>
</c:if>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
