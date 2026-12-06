<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content${readOnly ? ' is-readonly' : ''}">
        <c:if test="${readOnly}">
            <div class="readonly-banner">
                <span><i class="fa-regular fa-eye"></i> Bạn đang <strong>xem</strong> đơn này từ Quản lý đặt bàn. Có thể đánh dấu đã lên món / dịch vụ ngay tại đây; các thao tác khác (check-in, gọi món, thanh toán, gộp / tách bàn, hủy đơn) nằm ở Check-in &amp; đặt bàn.</span>
                <a href="${ctx}/admin/checkin/detail?id=${booking.bookingId}" class="btn btn-primary btn-sm"><i class="fa-solid fa-bell-concierge"></i> Thao tác đơn này</a>
            </div>
        </c:if>
        <div class="flex-between flex-wrap gap-sm mb-3">
            <a href="${ctx}${bookingListPath}" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Danh sách đặt bàn
            </a>
            <div class="flex flex-wrap gap-sm">
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-print"></i> In hóa đơn
                </a>
                <c:if test="${booking.bookingStatus == 'PENDING' and not booking.awaitingDeposit}">
                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="detail">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="CONFIRMED">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-check"></i> Xác nhận đơn</button>
                    </form>
                </c:if>
                <c:if test="${booking.bookingStatus == 'CONFIRMED'}">
                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="detail">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="ARRIVED">
                        <input type="tel" name="confirmPhone" class="form-control" required placeholder="Nhập SĐT khách để check-in"
                               style="width: 190px; padding: 4px 8px; font-size: 0.85rem;">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-door-open"></i> Check-in</button>
                    </form>
                </c:if>
                <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="resendEmail">
                        <input type="hidden" name="returnTo" value="detail">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <button type="submit" class="btn btn-ghost btn-sm"><i class="fa-regular fa-envelope"></i> Gửi lại email</button>
                    </form>
                </c:if>
                <c:if test="${booking.bookingStatus == 'ARRIVED'}">
                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="detail">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="COMPLETED">
                        <button type="submit" class="btn btn-success btn-sm"><i class="fa-solid fa-flag-checkered"></i> Hoàn tất đơn</button>
                    </form>
                </c:if>
                <c:if test="${booking.modifiable and portal == 'admin' and not readOnly}">
                    <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="App.openModal('adminCancelModal')">
                        <i class="fa-solid fa-ban"></i> Hủy đơn &amp; hoàn cọc
                    </button>
                </c:if>
            </div>
        </div>

        <div style="display: grid; grid-template-columns: 1.35fr 0.85fr; gap: 20px; align-items: start;" class="hero-grid">
            <!-- LEFT: CUSTOMER INFO, LINKED SERVICES & TIMELINE -->
            <div style="display: grid; gap: 18px;">
                <div class="card">
                    <div class="card-header">
                        <h3 class="mb-0">Thông tin đặt bàn <c:out value="${booking.bookingCode}"/></h3>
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
                        <div><span class="text-muted">SĐT / email:</span> <strong><c:out value="${booking.bookerPhone}"/></strong> · <c:out value="${booking.customerEmail}"/></div>
                        <div><span class="text-muted">Người thương:</span> <strong><c:out value="${not empty booking.partnerName ? booking.partnerName : '—'}"/></strong></div>
                        <div><span class="text-muted">Nhà hàng:</span> <strong><c:out value="${booking.restaurantName}"/></strong></div>
                        <div><span class="text-muted">Bàn / khu vực:</span> <strong>Bàn <c:out value="${booking.tableNumber}"/></strong> · <c:out value="${booking.areaName}"/> (${booking.guestCount} khách)</div>
                        <div><span class="text-muted">Ngày / giờ:</span> <strong><c:out value="${booking.bookingDate}"/> · <c:out value="${booking.displayTime}"/></strong> (${booking.durationHours} giờ)</div>
                        <div><span class="text-muted">Kênh đặt:</span> <strong><c:out value="${booking.bookingChannelLabel}"/></strong></div>
                        <c:if test="${not empty extraTables}">
                            <div style="grid-column: 1 / -1;"><span class="text-muted">Bàn gộp thêm:</span>
                                <c:forEach var="et" items="${extraTables}" varStatus="es">
                                    <strong>Bàn <c:out value="${et.tableNumber}"/></strong> (<c:out value="${et.floorName}"/><c:if test="${not empty et.sourceCode}">, từ đơn <c:out value="${et.sourceCode}"/></c:if>)<c:if test="${not es.last}">, </c:if>
                                </c:forEach>
                            </div>
                        </c:if>
                        <c:if test="${not empty booking.specialNotes}">
                            <div style="grid-column: 1 / -1; padding: 10px 12px; background: var(--color-bg); border-radius: 8px;">
                                <strong>Ghi chú của khách:</strong> <c:out value="${booking.specialNotes}"/>
                            </div>
                        </c:if>
                    </div>
                </div>

                <!-- Linked Services -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">5 Phân hệ dịch vụ đã liên kết</h3></div>
                    <div class="card-body" style="display: grid; gap: 10px; font-size: 0.88rem;">
                        <c:if test="${not empty linkedServices.decor}">
                            <c:set var="dc" value="${linkedServices.decor}"/>
                            <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 8px;">
                                <div class="flex-between" style="gap: 8px; flex-wrap: wrap;">
                                <span>
                                <strong><i class="fa-solid fa-palette"></i> Trang trí:</strong> <c:out value="${dc.themeName}"/>
                                <c:if test="${not empty dc.colorTone}"> · Tông: <c:out value="${dc.colorTone}"/></c:if>
                                <c:choose>
                                    <c:when test="${dc.status == 'APPROVED'}"><span class="badge badge-success">Mẫu đã duyệt</span></c:when>
                                    <c:when test="${dc.status == 'REJECTED'}"><span class="badge badge-danger">Mẫu bị từ chối</span></c:when>
                                    <c:otherwise><span class="badge badge-warning">Mẫu chờ duyệt</span></c:otherwise>
                                </c:choose>
                                <c:if test="${dc.keepSecret}"> <span class="badge badge-primary">Giữ bí mật</span></c:if>
                                </span>
                                <c:if test="${dc.status == 'PENDING' and portal != 'staff' and booking.bookingStatus != 'CANCELLED'}">
                                    <form method="post" action="${ctx}/admin/decor/requests" style="display: inline;">
                                        <input type="hidden" name="action" value="reviewRequest">
                                        <input type="hidden" name="decorRequestId" value="${dc.decorRequestId}">
                                        <input type="hidden" name="status" value="APPROVED">
                                        <input type="hidden" name="returnBookingId" value="${booking.bookingId}">
                                        <button type="submit" class="btn btn-outline btn-sm" style="padding: 2px 10px;"><i class="fa-solid fa-check"></i> Duyệt mẫu</button>
                                    </form>
                                </c:if>
                                </div>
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
                                <strong><i class="fa-solid fa-gift"></i> Hoa &amp; quà:</strong> <c:out value="${gf.giftName}"/> (<c:out value="${gf.category}"/>)
                                · Trao lúc: <c:out value="${gf.deliveryTime}"/> · <strong><fmt:formatNumber value="${gf.price}" type="number" groupingUsed="true"/> đ</strong>
                                <c:if test="${not empty gf.cardMessage}"><div class="text-muted">Thiệp: <c:out value="${gf.cardMessage}"/></div></c:if>
                            </div>
                        </c:if>
                        <c:if test="${not empty linkedServices.menu}">
                            <c:set var="mn" value="${linkedServices.menu}"/>
                            <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 8px;">
                                <strong><i class="fa-solid fa-utensils"></i> Thực đơn:</strong> <c:out value="${not empty mn.comboName ? mn.comboName : 'Món lẻ đặt trước'}"/>
                                · <strong><fmt:formatNumber value="${mn.totalMenuPrice}" type="number" groupingUsed="true"/> đ</strong>
                                <c:if test="${not empty mn.foodAllergies}"><div style="color: var(--color-danger);"><strong>Cảnh báo dị ứng:</strong> <c:out value="${mn.foodAllergies}"/></div></c:if>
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
                                <c:if test="${not empty sp.photoServiceType}"><div class="text-muted">Quay/chụp: <c:out value="${sp.photoServiceType}"/> (${sp.photoDuration}p)</div></c:if>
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
                        <div class="card-header"><h3 class="mb-0">Nhật ký tiến độ sự kiện</h3></div>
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
                    <div class="card-header"><h3 class="mb-0">Tài chính &amp; hóa đơn</h3></div>
                    <div class="card-body" style="display: grid; gap: 7px; font-size: 0.9rem;">
                        <c:if test="${not empty bill}">
                            <div class="flex-between"><span class="text-muted">Phụ thu bàn/slot</span><strong><fmt:formatNumber value="${bill.tableSurcharge}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Trang trí</span><strong><fmt:formatNumber value="${bill.decorCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Bánh</span><strong><fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Hoa &amp; quà</span><strong><fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Thực đơn</span><strong><fmt:formatNumber value="${bill.menuCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><span class="text-muted">Nhiếp ảnh</span><strong><fmt:formatNumber value="${bill.photographyCost}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Giảm giá coupon</span><strong>-<fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 4px 0;">
                            <div class="flex-between" style="font-size: 1.1rem;"><strong>Tổng cộng</strong><strong style="color: var(--color-primary);"><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Đã thu</span><strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><strong>Còn lại phải thu</strong><strong style="color: #8A5A00;"><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                        </c:if>
                    </div>
                </div>

                <!-- Thanh toan tai quay -->
                <c:if test="${not readOnly and booking.bookingStatus != 'CANCELLED' and not empty bill and bill.remainingAmount > 0}">
                    <div class="card">
                        <div class="card-body" style="display: grid; gap: 10px;">
                            <div class="flex-between"><span class="text-muted">Còn phải thu</span>
                                <strong style="font-size: 1.3rem; color: var(--color-primary);"><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <a href="${ctx}${portalBase}/bookings/checkout?id=${booking.bookingId}" class="btn btn-success w-full">
                                <i class="fa-solid fa-cash-register"></i> Thanh toán
                            </a>
                        </div>
                    </div>
                </c:if>
                <!-- Len mon / len dich vu cho khach -->
                <c:if test="${not empty checklists and booking.bookingStatus != 'CANCELLED'}">
                    <div class="card" id="service-checklist" style="${pendingChecklist > 0 and booking.remainingAmount <= 0 ? 'border: 2px solid var(--color-danger);' : ''}">
                        <div class="card-header flex-between">
                            <h3 class="mb-0"><i class="fa-solid fa-bell-concierge"></i> Dịch vụ cho khách</h3>
                            <c:choose>
                                <c:when test="${pendingChecklist > 0}"><span class="badge badge-warning">Còn ${pendingChecklist} việc</span></c:when>
                                <c:otherwise><span class="badge badge-success">Đã xong</span></c:otherwise>
                            </c:choose>
                        </div>
                        <div class="card-body" style="display: grid; gap: 8px; font-size: 0.86rem;">
                            <c:if test="${pendingChecklist > 0 and booking.remainingAmount <= 0}">
                                <div class="alert alert-danger mb-0" style="font-size: 0.84rem;">
                                    <i class="fa-solid fa-bell"></i> Khách đã thanh toán đủ, cần ưu tiên hoàn tất ngay các dịch vụ còn lại.
                                </div>
                            </c:if>
                            <c:forEach var="ck" items="${checklists}">
                                <div class="flex-between" style="gap: 8px;">
                                    <span>
                                        <i class="fa-${ck.completed ? 'solid fa-circle-check' : 'regular fa-circle'}" style="color: ${ck.completed ? 'var(--color-success)' : 'var(--color-text-muted, #999)'};"></i>
                                        <c:out value="${ck.itemName}"/>
                                    </span>
                                    <c:choose>
                                        <c:when test="${ck.completed}">
                                            <span class="text-muted" style="font-size: 0.78rem;"><c:out value="${ck.completedByStaffName}"/></span>
                                        </c:when>
                                        <c:otherwise>
                                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;" class="ro-allow">
                                                <input type="hidden" name="action" value="completeService">
                                                <input type="hidden" name="returnTo" value="${readOnly ? 'view' : 'detail'}">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="checklistId" value="${ck.checklistId}">
                                                <button type="submit" class="btn btn-outline btn-sm" style="padding: 2px 10px;">Đã lên</button>
                                            </form>
                                        </c:otherwise>
                                    </c:choose>
                                </div>
                            </c:forEach>
                            <c:if test="${pendingChecklist > 0}">
                                <form method="post" action="${ctx}${portalBase}/bookings" class="mt-1 ro-allow">
                                    <input type="hidden" name="action" value="completeAllServices">
                                    <input type="hidden" name="returnTo" value="${readOnly ? 'view' : 'detail'}">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <button type="submit" class="btn btn-primary w-full"><i class="fa-solid fa-utensils"></i> Lên đồ &amp; hoàn thành tất cả dịch vụ</button>
                                </form>
                            </c:if>
                        </div>
                    </div>
                </c:if>
                <c:if test="${booking.bookingStatus == 'COMPLETED'}">
                    <div class="alert alert-success" style="font-size: 0.88rem;">
                        <i class="fa-solid fa-flag-checkered"></i> Đơn đã hoàn tất.
                        <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}" target="_blank" style="font-weight: 700;">In hóa đơn chi tiết</a>
                    </div>
                </c:if>

                <!-- Goi mon tai ban -->
                <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED' or not empty menuLines}">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-utensils"></i> Món đã gọi</h3></div>
                        <div class="card-body" style="display: grid; gap: 8px; font-size: 0.86rem;">
                            <c:if test="${empty menuLines}"><p class="text-muted mb-0">Chưa gọi món.</p></c:if>
                            <c:forEach var="ml" items="${menuLines}">
                                <div class="flex-between" style="gap: 8px;">
                                    <span>${ml.quantity} × <c:out value="${ml.itemName}"/>
                                        <c:if test="${ml.prepStatus != 'PENDING'}"><span class="badge badge-success" style="font-size: 0.68rem;">Đã lên bếp</span></c:if>
                                    </span>
                                    <span style="display: flex; gap: 6px; align-items: center;">
                                        <strong><fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ</strong>
                                        <c:if test="${ml.itemSource == 'EXTRA_ITEM' and ml.prepStatus == 'PENDING' and (booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED')}">
                                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;" class="ro-allow">
                                                <input type="hidden" name="action" value="removeMenuItem">
                                                <input type="hidden" name="returnTo" value="detail">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="detailId" value="${ml.detailId}">
                                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger); padding: 2px 6px;" title="Xóa món"><i class="fa-solid fa-xmark"></i></button>
                                            </form>
                                        </c:if>
                                    </span>
                                </div>
                            </c:forEach>
                            <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
                                <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; grid-template-columns: 1fr 70px auto; gap: 6px; margin-top: 6px;">
                                    <input type="hidden" name="action" value="addMenuItem">
                                    <input type="hidden" name="returnTo" value="detail">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <select name="itemId" class="form-select" required>
                                        <option value="">-- Chọn món --</option>
                                        <c:forEach var="mi" items="${menuItems}">
                                            <option value="${mi.itemId}"><c:out value="${mi.itemName}"/> · <fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</option>
                                        </c:forEach>
                                    </select>
                                    <input type="number" name="quantity" min="1" max="50" value="1" class="form-control">
                                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-plus"></i> Gọi</button>
                                </form>
                            </c:if>
                        </div>
                    </div>
                </c:if>

                <!-- Gop / tach ban: hoa don cac don lien quan tu dong tinh lai -->
                <c:if test="${not readOnly and (booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED')}">
                    <div class="card" id="table-ops">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-object-group"></i> Gộp / tách bàn</h3></div>
                        <div class="card-body" style="display: grid; gap: 14px; font-size: 0.86rem;">
                            <c:forEach var="et" items="${extraTables}">
                                <form method="post" action="${ctx}${portalBase}/bookings" class="flex-between" style="gap: 8px;"
                                      onsubmit="return confirm('Trả lại bàn ${et.tableNumber}? Phụ phí bàn sẽ bị trừ khỏi hóa đơn.');">
                                    <input type="hidden" name="action" value="removeExtraTable">
                                    <input type="hidden" name="returnTo" value="detail">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <input type="hidden" name="tableId" value="${et.tableId}">
                                    <span>Bàn gộp <strong><c:out value="${et.tableNumber}"/></strong> · <c:out value="${et.floorName}"/> · phụ phí <fmt:formatNumber value="${et.surcharge}" type="number" groupingUsed="true"/> đ</span>
                                    <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Trả bàn</button>
                                </form>
                            </c:forEach>

                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; gap: 6px;">
                                <input type="hidden" name="action" value="addExtraTable">
                                <input type="hidden" name="returnTo" value="detail">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <label class="form-label mb-0"><strong>Gộp thêm bàn trống</strong> (khách đông hơn, ghép bàn)</label>
                                <div style="display: grid; grid-template-columns: 1fr auto; gap: 6px;">
                                    <select name="tableId" class="form-select" required>
                                        <option value="">-- Chọn bàn trống cùng ca --</option>
                                        <c:forEach var="ft" items="${freeTables}">
                                            <option value="${ft.tableId}">Bàn <c:out value="${ft.tableNumber}"/> · <c:out value="${ft.floorName}"/> · ${ft.capacity} chỗ · +<fmt:formatNumber value="${ft.surcharge}" type="number" groupingUsed="true"/>đ</option>
                                        </c:forEach>
                                    </select>
                                    <button type="submit" class="btn btn-outline btn-sm">Gộp bàn</button>
                                </div>
                            </form>

                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; gap: 6px;"
                                  onsubmit="return confirm('Gộp đơn đã chọn vào đơn này? Món, dịch vụ và tiền đã trả sẽ chuyển về một hóa đơn chung, đơn kia sẽ đóng lại.');">
                                <input type="hidden" name="action" value="mergeBooking">
                                <input type="hidden" name="returnTo" value="detail">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <label class="form-label mb-0"><strong>Gộp đơn khác vào đơn này</strong> (gộp bàn + gộp hóa đơn)</label>
                                <div style="display: grid; grid-template-columns: 1fr auto; gap: 6px;">
                                    <select name="sourceBookingId" class="form-select" required>
                                        <option value="">-- Chọn đơn cùng ngày --</option>
                                        <c:forEach var="mc" items="${mergeCandidates}">
                                            <option value="${mc.bookingId}">Bàn <c:out value="${mc.tableNumber}"/> · <c:out value="${mc.bookingCode}"/> · <c:out value="${mc.bookerName}"/> (${mc.guestCount} khách, <fmt:formatNumber value="${mc.total}" type="number" groupingUsed="true"/>đ)</option>
                                        </c:forEach>
                                    </select>
                                    <button type="submit" class="btn btn-outline btn-sm">Gộp đơn</button>
                                </div>
                            </form>

                            <c:if test="${booking.guestCount > 1}">
                                <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; gap: 6px; border-top: 1px dashed var(--color-border); padding-top: 12px;"
                                      onsubmit="return confirm('Tách khách và các món đã chọn sang bàn mới với hóa đơn riêng?');">
                                    <input type="hidden" name="action" value="splitBooking">
                                    <input type="hidden" name="returnTo" value="detail">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <label class="form-label mb-0"><strong>Tách bàn</strong> (tách khách + món gọi thêm sang bàn khác, hóa đơn riêng)</label>
                                    <div style="display: grid; grid-template-columns: 1fr 90px; gap: 6px;">
                                        <select name="tableId" class="form-select" required>
                                            <option value="">-- Bàn tách sang --</option>
                                            <c:forEach var="et" items="${extraTables}">
                                                <option value="${et.tableId}">Bàn gộp <c:out value="${et.tableNumber}"/> · <c:out value="${et.floorName}"/></option>
                                            </c:forEach>
                                            <c:forEach var="ft" items="${freeTables}">
                                                <option value="${ft.tableId}">Bàn <c:out value="${ft.tableNumber}"/> · <c:out value="${ft.floorName}"/> · ${ft.capacity} chỗ</option>
                                            </c:forEach>
                                        </select>
                                        <input type="number" name="guestCount" min="1" max="${booking.guestCount - 1}" value="1" class="form-control" title="Số khách tách sang" required>
                                    </div>
                                    <c:set var="hasExtraLine" value="false"/>
                                    <c:forEach var="ml" items="${menuLines}">
                                        <c:if test="${ml.itemSource == 'EXTRA_ITEM'}">
                                            <c:set var="hasExtraLine" value="true"/>
                                            <div class="flex-between" style="gap: 8px;">
                                                <span><c:out value="${ml.itemName}"/> <span class="text-muted">(đã gọi ${ml.quantity})</span></span>
                                                <span>
                                                    <input type="hidden" name="detailId" value="${ml.detailId}">
                                                    <input type="number" name="moveQty" min="0" max="${ml.quantity}" value="0" class="form-control" style="width: 70px; padding: 4px 6px;" title="Số lượng chuyển sang bàn mới">
                                                </span>
                                            </div>
                                        </c:if>
                                    </c:forEach>
                                    <c:if test="${not hasExtraLine}">
                                        <div class="text-muted" style="font-size: 0.8rem;">Không có món gọi thêm để chia; bàn mới chỉ tính phụ phí bàn. Món trong combo luôn tính cho bàn gốc.</div>
                                    </c:if>
                                    <button type="submit" class="btn btn-outline btn-sm">Tách bàn &amp; tạo hóa đơn riêng</button>
                                </form>
                            </c:if>
                        </div>
                    </div>
                </c:if>

                <!-- Payments Log -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Giao dịch thanh toán</h3></div>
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
                        <div class="card-header"><h3 class="mb-0">Phiếu hoàn cọc</h3></div>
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
<c:if test="${booking.modifiable and portal == 'admin' and not readOnly}">
<div id="adminCancelModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0" style="color: var(--color-danger);">Hủy đơn đặt bàn &amp; tạo phiếu hoàn cọc</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}${portalBase}/bookings">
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
                <button type="submit" class="btn btn-danger">Xác nhận hủy &amp; giải phóng bàn</button>
            </div>
        </form>
    </div>
</div>
</c:if>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
