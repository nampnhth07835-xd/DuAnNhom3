<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <a href="${ctx}/admin/bookings" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Danh sách Đặt bàn
            </a>
            <div class="flex flex-wrap gap-sm">
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-print"></i> In Hóa đơn
                </a>
                <c:if test="${booking.bookingStatus == 'PENDING'}">
                    <form method="post" action="${ctx}/admin/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="detail">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="CONFIRMED">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-check"></i> Xác nhận (CONFIRMED)</button>
                    </form>
                </c:if>
                <c:if test="${booking.bookingStatus == 'CONFIRMED'}">
                    <form method="post" action="${ctx}/admin/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="detail">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="ARRIVED">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-door-open"></i> Khách đã đến (ARRIVED)</button>
                    </form>
                </c:if>
                <c:if test="${booking.bookingStatus == 'ARRIVED'}">
                    <form method="post" action="${ctx}/admin/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="detail">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="COMPLETED">
                        <button type="submit" class="btn btn-success btn-sm"><i class="fa-solid fa-flag-checkered"></i> Hoàn tất (COMPLETED)</button>
                    </form>
                </c:if>
                <c:if test="${booking.modifiable}">
                    <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="App.openModal('adminCancelModal')">
                        <i class="fa-solid fa-ban"></i> Hủy đơn &amp; Hoàn cọc
                    </button>
                </c:if>
            </div>
        </div>

        <div style="display: grid; grid-template-columns: 1.35fr 0.85fr; gap: 20px; align-items: start;" class="hero-grid">
            <!-- LEFT: CUSTOMER INFO, LINKED SERVICES & TIMELINE -->
            <div style="display: grid; gap: 18px;">
                <div class="card">
                    <div class="card-header">
                        <h3 class="mb-0">Thông tin Đặt bàn <c:out value="${booking.bookingCode}"/></h3>
                        <c:choose>
                            <c:when test="${booking.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info">CONFIRMED</span></c:when>
                            <c:when test="${booking.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold">ARRIVED</span></c:when>
                            <c:when test="${booking.bookingStatus == 'COMPLETED'}"><span class="badge badge-success">COMPLETED</span></c:when>
                            <c:when test="${booking.bookingStatus == 'CANCELLED'}"><span class="badge badge-danger">CANCELLED</span></c:when>
                            <c:otherwise><span class="badge badge-warning">PENDING</span></c:otherwise>
                        </c:choose>
                    </div>
                    <div class="card-body grid grid-2" style="gap: 12px; font-size: 0.9rem;">
                        <div><span class="text-muted">Người đặt:</span> <strong><c:out value="${booking.bookerName}"/></strong></div>
                        <div><span class="text-muted">SĐT / Email:</span> <strong><c:out value="${booking.bookerPhone}"/></strong> · <c:out value="${booking.customerEmail}"/></div>
                        <div><span class="text-muted">Người thương:</span> <strong><c:out value="${not empty booking.partnerName ? booking.partnerName : '—'}"/></strong></div>
                        <div><span class="text-muted">Nhà hàng:</span> <strong><c:out value="${booking.restaurantName}"/></strong></div>
                        <div><span class="text-muted">Bàn / Khu vực:</span> <strong>Bàn <c:out value="${booking.tableNumber}"/></strong> · <c:out value="${booking.areaName}"/> (${booking.guestCount} khách)</div>
                        <div><span class="text-muted">Ngày / Ca:</span> <strong><c:out value="${booking.bookingDate}"/></strong> · <c:out value="${booking.slotName}"/> (<c:out value="${booking.slotStartTime}"/> - <c:out value="${booking.slotEndTime}"/>)</div>
                        <c:if test="${not empty booking.specialNotes}">
                            <div style="grid-column: 1 / -1; padding: 10px 12px; background: var(--color-bg); border-radius: 8px;">
                                <strong>Ghi chú của khách:</strong> <c:out value="${booking.specialNotes}"/>
                            </div>
                        </c:if>
                    </div>
                </div>

                <!-- Linked Services -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">5 Phân hệ Dịch vụ đã liên kết</h3></div>
                    <div class="card-body" style="display: grid; gap: 10px; font-size: 0.88rem;">
                        <c:if test="${not empty linkedServices.decor}">
                            <c:set var="dc" value="${linkedServices.decor}"/>
                            <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 8px;">
                                <strong><i class="fa-solid fa-palette"></i> Trang trí:</strong> <c:out value="${dc.themeName}"/>
                                · Tông: <c:out value="${dc.colorTone}"/> · <span class="badge badge-info"><c:out value="${dc.status}"/></span>
                                <c:if test="${dc.keepSecret}"> <span class="badge badge-warning">GIỮ BÍ MẬT</span></c:if>
                                <c:if test="${not empty dc.customText}"><div class="text-muted">Lời chúc: <c:out value="${dc.customText}"/></div></c:if>
                            </div>
                        </c:if>
                        <c:if test="${not empty linkedServices.cake}">
                            <c:set var="ck" value="${linkedServices.cake}"/>
                            <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 8px;">
                                <strong><i class="fa-solid fa-cake-candles"></i> Bánh:</strong> <c:out value="${ck.cakeName}"/> (<c:out value="${ck.flavor}"/>, <c:out value="${ck.size}"/>)
                                · Ra bánh: <c:out value="${ck.servingTime}"/> · <strong><fmt:formatNumber value="${ck.price}" type="number" groupingUsed="true"/> đ</strong>
                                <c:if test="${not empty ck.writtenText}"><div class="text-muted">Chữ viết: <c:out value="${ck.writtenText}"/> · Nến: <c:out value="${ck.candleType}"/></div></c:if>
                            </div>
                        </c:if>
                        <c:if test="${not empty linkedServices.gift}">
                            <c:set var="gf" value="${linkedServices.gift}"/>
                            <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 8px;">
                                <strong><i class="fa-solid fa-gift"></i> Hoa &amp; Quà:</strong> <c:out value="${gf.giftName}"/> (<c:out value="${gf.category}"/>)
                                · Trao lúc: <c:out value="${gf.deliveryTime}"/> · <strong><fmt:formatNumber value="${gf.price}" type="number" groupingUsed="true"/> đ</strong>
                                <c:if test="${not empty gf.cardMessage}"><div class="text-muted">Thiệp: <c:out value="${gf.cardMessage}"/></div></c:if>
                            </div>
                        </c:if>
                        <c:if test="${not empty linkedServices.menu}">
                            <c:set var="mn" value="${linkedServices.menu}"/>
                            <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 8px;">
                                <strong><i class="fa-solid fa-utensils"></i> Thực đơn:</strong> <c:out value="${not empty mn.comboName ? mn.comboName : 'Món lẻ đặt trước'}"/>
                                · <strong><fmt:formatNumber value="${mn.totalMenuPrice}" type="number" groupingUsed="true"/> đ</strong>
                                <c:if test="${not empty mn.foodAllergies}"><div style="color: var(--color-danger);"><strong>CẢNH BÁO DỊ ỨNG:</strong> <c:out value="${mn.foodAllergies}"/></div></c:if>
                                <c:if test="${mn.vegetarian}"><span class="badge badge-success">Chay</span></c:if>
                                <c:if test="${not empty mn.seasoningRequest}"><div class="text-muted">Khẩu vị: <c:out value="${mn.seasoningRequest}"/></div></c:if>
                            </div>
                        </c:if>
                        <c:if test="${not empty linkedServices.surprise}">
                            <c:set var="sp" value="${linkedServices.surprise}"/>
                            <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 8px;">
                                <strong><i class="fa-solid fa-heart"></i> Bất ngờ:</strong> <c:out value="${not empty sp.scriptTitle ? sp.scriptTitle : 'Tự thiết kế'}"/>
                                <c:if test="${not empty sp.secretPasscode}"> · Mật mã: <span class="badge badge-primary"><code><c:out value="${sp.secretPasscode}"/></code></span></c:if>
                                <c:if test="${not empty sp.songTitle}"><div class="text-muted">Nhạc: <c:out value="${sp.songTitle}"/> (<c:out value="${sp.artistName}"/>) · Giờ phát: <c:out value="${sp.playTimeSpot}"/></div></c:if>
                                <c:if test="${not empty sp.photoServiceType}"><div class="text-muted">Quay/Chụp: <c:out value="${sp.photoServiceType}"/> (${sp.photoDuration}p)</div></c:if>
                            </div>
                        </c:if>
                        <c:if test="${empty linkedServices.decor and empty linkedServices.cake and empty linkedServices.gift and empty linkedServices.menu and empty linkedServices.surprise}">
                            <p class="text-muted mb-0">Đơn chỉ đặt bàn tiêu chuẩn.</p>
                        </c:if>
                    </div>
                </div>

                <!-- Event Progress Timeline -->
                <c:if test="${not empty linkedServices.timeline}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0">Nhật ký Tiến độ Sự kiện</h3></div>
                        <div class="card-body" style="display: grid; gap: 8px; font-size: 0.85rem;">
                            <c:forEach var="ev" items="${linkedServices.timeline}">
                                <div class="flex-between" style="border-bottom: 1px solid var(--color-border); padding-bottom: 8px;">
                                    <div><span class="badge badge-neutral"><c:out value="${ev.statusStep}"/></span> <c:out value="${ev.note}"/></div>
                                    <span class="text-muted" style="white-space: nowrap;"><c:out value="${ev.loggedAt}"/></span>
                                </div>
                            </c:forEach>
                        </div>
                    </div>
                </c:if>
            </div>

            <!-- RIGHT: BILL, RECORD AT-STORE PAYMENT, PAYMENTS & REFUNDS -->
            <div style="display: grid; gap: 18px;">
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Tài chính &amp; Hóa đơn</h3></div>
                    <div class="card-body" style="display: grid; gap: 7px; font-size: 0.9rem;">
                        <c:if test="${not empty bill}">
                            <div class="flex-between"><span class="text-muted">Phụ thu bàn/slot</span><strong><fmt:formatNumber value="${bill.tableSurcharge}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Trang trí</span><strong><fmt:formatNumber value="${bill.decorCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Bánh</span><strong><fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Hoa &amp; Quà</span><strong><fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Thực đơn</span><strong><fmt:formatNumber value="${bill.menuCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Nhiếp ảnh</span><strong><fmt:formatNumber value="${bill.photographyCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Giảm giá Coupon</span><strong>-<fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 4px 0;">
                            <div class="flex-between" style="font-size: 1.1rem;"><strong>Tổng cộng</strong><strong style="color: var(--color-primary);"><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Đã thu (PAID)</span><strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><strong>Còn lại phải thu</strong><strong style="color: #8A5A00;"><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                        </c:if>
                    </div>
                </div>

                <!-- Record At-Store Payment Form -->
                <c:if test="${booking.bookingStatus != 'CANCELLED' and not empty bill and bill.remainingAmount > 0}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0">Thu tiền trực tiếp tại Quán</h3></div>
                        <div class="card-body">
                            <form method="post" action="${ctx}/admin/bookings">
                                <input type="hidden" name="action" value="recordStorePayment">
                                <input type="hidden" name="returnTo" value="detail">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <div class="form-group">
                                    <label class="form-label">Số tiền thực thu (VNĐ)</label>
                                    <input name="amount" type="number" min="1000" step="1000" class="form-control" required
                                           value="<fmt:formatNumber value='${bill.remainingAmount}' groupingUsed='false' maxFractionDigits='0'/>">
                                </div>
                                <div class="form-group">
                                    <label class="form-label">Phương thức</label>
                                    <select name="paymentMethod" class="form-select">
                                        <option value="CASH">Tiền mặt tại quầy (CASH)</option>
                                        <option value="CREDIT_CARD">Quẹt thẻ POS (CREDIT_CARD)</option>
                                        <option value="VNPAY">Chuyển khoản / VNPAY QR</option>
                                        <option value="MOMO">Ví MoMo</option>
                                        <option value="ZALOPAY">Ví ZaloPay</option>
                                    </select>
                                </div>
                                <button type="submit" class="btn btn-success w-full">
                                    <i class="fa-solid fa-cash-register"></i> Ghi nhận Đã thu tiền
                                </button>
                            </form>
                        </div>
                    </div>
                </c:if>

                <!-- Payments Log -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Giao dịch Thanh toán (${payments.size()})</h3></div>
                    <div class="card-body" style="display: grid; gap: 8px; font-size: 0.84rem;">
                        <c:choose>
                            <c:when test="${empty payments}"><p class="text-muted mb-0">Chưa có giao dịch.</p></c:when>
                            <c:otherwise>
                                <c:forEach var="p" items="${payments}">
                                    <div style="padding: 8px 10px; border: 1px solid var(--color-border); border-radius: 8px;">
                                        <div class="flex-between">
                                            <strong><c:out value="${p.paymentMethod}"/> · <c:out value="${p.paymentType}"/></strong>
                                            <span class="badge ${p.paymentStatus == 'PAID' ? 'badge-success' : (p.paymentStatus == 'FAILED' ? 'badge-danger' : 'badge-warning')}"><c:out value="${p.paymentStatus}"/></span>
                                        </div>
                                        <div class="flex-between mt-1">
                                            <code><c:out value="${p.transactionCode}"/></code>
                                            <strong><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/> đ</strong>
                                        </div>
                                    </div>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <!-- Refunds -->
                <c:if test="${not empty refunds}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0">Phiếu Hoàn cọc</h3></div>
                        <div class="card-body" style="display: grid; gap: 8px; font-size: 0.85rem;">
                            <c:forEach var="rf" items="${refunds}">
                                <div style="padding: 10px; background: #FFF5F5; border: 1px solid #F5C2C7; border-radius: 8px;">
                                    <div class="flex-between">
                                        <strong>#${rf.refundId}</strong>
                                        <span class="badge ${rf.refundStatus == 'PROCESSED' ? 'badge-success' : 'badge-warning'}"><c:out value="${rf.refundStatus}"/></span>
                                    </div>
                                    <div>Lý do: <c:out value="${rf.cancellationReason}"/></div>
                                    <div>Phí hủy: <fmt:formatNumber value="${rf.cancellationFee}" type="number" groupingUsed="true"/> đ · Hoàn: <strong><fmt:formatNumber value="${rf.refundAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                                </div>
                            </c:forEach>
                        </div>
                    </div>
                </c:if>
            </div>
        </div>
    </main>
</div>

<!-- Admin Cancel Modal -->
<c:if test="${booking.modifiable}">
<div id="adminCancelModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0" style="color: var(--color-danger);">Hủy đơn đặt bàn &amp; Tạo phiếu hoàn cọc</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/bookings">
            <input type="hidden" name="action" value="cancelWithRefund">
            <input type="hidden" name="returnTo" value="detail">
            <input type="hidden" name="bookingId" value="${booking.bookingId}">
            <div class="modal-body">
                <div class="form-group mb-0">
                    <label class="form-label">Lý do hủy đơn <span class="required">*</span></label>
                    <textarea name="cancellationReason" rows="3" class="form-textarea" required placeholder="Ghi rõ lý do hủy theo yêu cầu khách hàng hoặc vận hành..."></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                <button type="submit" class="btn btn-danger">Xác nhận Hủy &amp; Giải phóng bàn</button>
            </div>
        </form>
    </div>
</div>
</c:if>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
