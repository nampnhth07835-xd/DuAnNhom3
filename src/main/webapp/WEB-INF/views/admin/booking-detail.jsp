<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content" data-soft-region>
        <%-- Admin thao tac day du o ca /admin/bookings/detail va /admin/checkin/detail; rt = trang quay lai sau thao tac --%>
        <c:set var="rt" value="${empty detailReturn ? 'detail' : detailReturn}"/>
        <c:set var="bkRef" value="${fn:escapeXml(booking.bookingCode)} · Bàn ${fn:escapeXml(booking.tableNumber)} · ${fn:escapeXml(booking.bookerName)}"/>
        <c:set var="isArrived" value="${booking.bookingStatus == 'ARRIVED'}"/>
        <c:set var="isServiceOpen" value="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}"/>
        <%-- ============ Thanh tren: quay lai + thao tac phu (in, email, huy) ============ --%>
        <div class="flex-between flex-wrap gap-sm mb-3">
            <a href="${ctx}${bookingListPath}" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Danh sách đặt bàn
            </a>
            <div class="flex flex-wrap gap-sm">
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}&download=pdf" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-print"></i> In hóa đơn
                </a>
                <c:if test="${isArrived and not empty bill and bill.remainingAmount > 0}">
                    <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}&provisional=1" target="_blank" class="btn btn-outline btn-sm" title="Phiếu tạm tính kèm mã QR chuyển khoản, đưa khách kiểm tra trước khi thanh toán">
                        <i class="fa-solid fa-file-invoice"></i> Phiếu tạm tính
                    </a>
                </c:if>
                <c:if test="${isArrived and not empty tableQrToken}">
                    <a href="${ctx}${portalBase}/table-qr/print?id=${booking.bookingId}" target="_blank" class="btn btn-outline btn-sm" title="Mở / in mã QR đặt trên bàn cho khách tự gọi món, gọi nhân viên">
                        <i class="fa-solid fa-qrcode"></i> Mã QR tại bàn
                    </a>
                </c:if>
                <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;">
                        <input type="hidden" name="action" value="resendEmail">
                        <input type="hidden" name="returnTo" value="${rt}">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <button type="submit" class="btn btn-ghost btn-sm"><i class="fa-regular fa-envelope"></i> Gửi lại email</button>
                    </form>
                </c:if>
                <c:if test="${booking.modifiable and portal == 'admin'}">
                    <button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="App.openModal('adminCancelModal')">
                        <i class="fa-solid fa-ban"></i> Hủy đơn &amp; hoàn cọc
                    </button>
                </c:if>
            </div>
        </div>

        <c:if test="${booking.customerLocked and booking.bookingStatus != 'CANCELLED' and booking.bookingStatus != 'COMPLETED'}">
            <div class="alert alert-warning mb-3">
                <i class="fa-solid fa-user-lock"></i> <div><strong>Tài khoản của khách đã bị khóa.</strong>
                Đơn vẫn được giữ: khách nhận bàn bằng mã đơn <strong><c:out value="${booking.bookingCode}"/></strong> hoặc số điện thoại đặt bàn,
                phục vụ và thanh toán tại quầy như bình thường. Khách không tự sửa / hủy đơn online được.
                <c:if test="${portal == 'admin'}">Nếu không phục vụ được, dùng "Hủy đơn &amp; hoàn cọc", chọn <em>Nhà hàng hủy</em> để hoàn 100%.</c:if></div>
            </div>
        </c:if>

        <%-- ============ Tom tat don + cac buoc + viec can lam tiep ============ --%>
        <c:choose>
            <c:when test="${booking.bookingStatus == 'COMPLETED'}"><c:set var="stepNo" value="4"/></c:when>
            <c:when test="${booking.bookingStatus == 'ARRIVED'}"><c:set var="stepNo" value="3"/></c:when>
            <c:when test="${booking.bookingStatus == 'CONFIRMED'}"><c:set var="stepNo" value="2"/></c:when>
            <c:otherwise><c:set var="stepNo" value="1"/></c:otherwise>
        </c:choose>
        <c:set var="isCancelled" value="${booking.bookingStatus == 'CANCELLED'}"/>
        <div class="card mb-3 bd-hero">
            <div class="card-body">
                <div class="bd-hero-top">
                    <div>
                        <div class="bd-code">
                            Đơn <c:out value="${booking.bookingCode}"/>
                            <c:choose>
                                <c:when test="${booking.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info"><i class="fa-solid fa-check"></i> Đã xác nhận</span></c:when>
                                <c:when test="${booking.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold"><i class="fa-solid fa-utensils"></i> Đang phục vụ</span></c:when>
                                <c:when test="${booking.bookingStatus == 'COMPLETED'}"><span class="badge badge-success"><i class="fa-solid fa-flag-checkered"></i> Hoàn tất</span></c:when>
                                <c:when test="${isCancelled}"><span class="badge badge-danger"><i class="fa-solid fa-ban"></i> <c:out value="${booking.cancelTypeLabel}"/></span></c:when>
                                <c:when test="${booking.awaitingDeposit}"><span class="badge badge-warning"><i class="fa-solid fa-hourglass-half"></i> Chờ cọc</span></c:when>
                                <c:otherwise><span class="badge badge-warning"><i class="fa-regular fa-clock"></i> Chờ xác nhận</span></c:otherwise>
                            </c:choose>
                            <c:if test="${booking.customerLocked}"><span class="badge badge-danger" title="Tài khoản khách đã bị khóa. Đơn vẫn được giữ: nhận bàn theo mã đơn / số điện thoại."><i class="fa-solid fa-user-lock"></i> Tài khoản đã khóa</span></c:if>
                        </div>
                        <div class="bd-facts">
                            <span data-cust-uid="${booking.proxyBooking ? '' : booking.userId}"><i class="fa-regular fa-user"></i> <strong><c:out value="${booking.bookerName}"/></strong></span>
                            <c:if test="${booking.proxyBooking}"><span class="badge badge-gold" title="Đơn do tài khoản này đặt hộ người khác"><i class="fa-solid fa-user-pen"></i> Đặt hộ bởi <strong data-cust-uid="${booking.userId}"><c:out value="${booking.accountFullName}"/></strong></span></c:if>
                            <span><i class="fa-solid fa-chair"></i> Bàn <strong><c:out value="${booking.tableNumber}"/></strong><c:forEach var="et" items="${extraTables}"> + <c:out value="${et.tableNumber}"/></c:forEach></span>
                            <span><i class="fa-regular fa-calendar"></i> <strong><c:out value="${booking.bookingDate}"/> · <c:out value="${booking.displayTime}"/></strong></span>
                            <span><i class="fa-solid fa-user-group"></i> ${booking.guestCount} khách</span>
                        </div>
                    </div>
                    <c:if test="${not empty bill}">
                        <div class="bd-money">
                            <div><span>Tổng hóa đơn</span><strong><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div><span>Đã thu</span><strong style="color: var(--color-success);"><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div><span>Còn phải thu</span><strong style="color: ${isCancelled or bill.remainingAmount <= 0 ? 'var(--color-text-muted)' : '#8A5A00'};"><fmt:formatNumber value="${isCancelled ? 0 : bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                        </div>
                    </c:if>
                </div>

                <c:if test="${not isCancelled}">
                    <ol class="bd-steps">
                        <li class="${stepNo > 1 ? 'done' : 'current'}"><span>1</span> Đặt bàn &amp; cọc</li>
                        <li class="${stepNo > 2 ? 'done' : (stepNo == 2 ? 'current' : '')}"><span>2</span> Đã xác nhận</li>
                        <li class="${stepNo > 3 ? 'done' : (stepNo == 3 ? 'current' : '')}"><span>3</span> Khách đến · phục vụ</li>
                        <li class="${stepNo == 4 ? 'done' : ''}"><span>4</span> Thanh toán &amp; hoàn tất</li>
                    </ol>
                </c:if>

                <%-- ============ Thoi gian dung bua: vao ban luc nao, het gio luc nao (khong thu phu phi qua gio) ============ --%>
                <c:if test="${not empty stayInfo}">
                    <c:set var="stayOver" value="${stayInfo.overMinutes > 0}"/>
                    <div class="bd-stay ${stayOver ? 'is-over' : ''}" id="bdStay"
                         data-live="${stayInfo.live}" data-checkin="${stayInfo.checkInIso}" data-booked="${stayInfo.bookedMinutes}"
                         data-grace="0">
                        <div class="bd-stay-title"><i class="fa-regular fa-clock"></i> Thời gian dùng bữa
                            <c:if test="${stayInfo.live}"><span class="bd-stay-live"><span></span> Đang tính giờ</span></c:if>
                        </div>
                        <div class="bd-stay-grid">
                            <div><span>Vào bàn lúc</span><strong>${stayInfo.checkInText}</strong></div>
                            <div><span>Thời gian đã đặt</span><strong>${stayInfo.bookedLabel}</strong></div>
                            <div><span>Hết giờ quy định</span><strong>${stayInfo.plannedEndText}</strong></div>
                            <div><span>${stayInfo.live ? 'Đã ngồi' : 'Tổng thời gian ngồi'}</span><strong id="bdStayElapsed">${stayInfo.stayedLabel}</strong>
                                <c:if test="${not stayInfo.live and not empty stayInfo.endText}"><small>Giờ ra ${stayInfo.endText}</small></c:if></div>
                            <div><span id="bdStayLeftLabel">${stayOver ? 'Hết giờ' : 'Còn lại'}</span>
                                <strong id="bdStayLeft" class="${stayOver ? 'is-over' : ''}">${stayOver ? stayInfo.overLabel : stayInfo.remainingLabel}</strong></div>
                        </div>
                        <div class="bd-stay-bar"><span id="bdStayBar" style="width: ${stayInfo.bookedMinutes > 0 ? (stayInfo.stayedMinutes * 100 / stayInfo.bookedMinutes > 100 ? 100 : stayInfo.stayedMinutes * 100 / stayInfo.bookedMinutes) : 0}%;"></span></div>
                        <div class="bd-stay-rule">
                            <i class="fa-solid fa-circle-info"></i>
                            Hết thời lượng quy định, hệ thống tự động giải phóng bàn và chuyển sang dọn dẹp. Giờ ra được tự động ghi nhận khi thanh toán.
                        </div>
                    </div>
                </c:if>

                <div class="bd-next ${isCancelled ? 'is-cancelled' : (stepNo == 4 ? 'is-done' : '')}">
                    <div class="bd-next-label"><c:choose><c:when test="${stepNo == 4}"><i class="fa-solid fa-circle-check"></i> Đã xong</c:when><c:when test="${isCancelled}"><i class="fa-solid fa-ban"></i> Đơn đã hủy</c:when><c:otherwise><i class="fa-solid fa-hand-point-right"></i> Việc cần làm tiếp</c:otherwise></c:choose></div>
                    <c:choose>
                        <c:when test="${isCancelled}">
                            <div>Đơn đã hủy, bàn đã được giải phóng. Xem phiếu hoàn cọc ở cột bên phải (nếu có).</div>
                        </c:when>
                        <c:when test="${booking.bookingStatus == 'PENDING' and booking.awaitingDeposit}">
                            <div>Khách đang chuyển khoản tiền cọc. Đơn sẽ <strong>tự xác nhận</strong> khi nhận đủ cọc.</div>
                        </c:when>
                        <c:when test="${booking.bookingStatus == 'PENDING'}">
                            <div class="bd-next-row">
                                <span>Kiểm tra thông tin rồi xác nhận đơn để giữ bàn cho khách.</span>
                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;"
                          data-confirm="Xác nhận đơn ${bkRef}?">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="${rt}">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="CONFIRMED">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-check"></i> Xác nhận đơn</button>
                    </form>
                            </div>
                        </c:when>
                        <c:when test="${booking.bookingStatus == 'CONFIRMED'}">
                            <div class="bd-next-row">
                                <span>Khi khách tới: hỏi <strong>SĐT</strong> để đối chiếu, chọn bàn (có thể đổi sang bàn trống khác) rồi bấm Check-in.</span>
                    <form method="post" action="${ctx}${portalBase}/bookings" class="ck-checkin"
                          data-checkin-guest="${fn:escapeXml(booking.bookerName)}" data-checkin-code="${fn:escapeXml(booking.bookingCode)}" data-checkin-table="${fn:escapeXml(booking.tableNumber)}"
                          data-confirm="Check-in khách ${fn:escapeXml(booking.bookerName)} vào Bàn ${fn:escapeXml(booking.tableNumber)} (đơn ${fn:escapeXml(booking.bookingCode)})?">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="${rt}">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="ARRIVED">
                        <c:if test="${empty extraTables}">
                            <c:set var="ckBooking" value="${booking}"/>
                            <c:set var="ckTables" value="${checkinTables}"/>
                            <%@ include file="/WEB-INF/views/admin/_checkin-table-select.jspf" %>
                        </c:if>
                        <input type="tel" name="confirmPhone" class="form-control" required placeholder="SĐT khách để đối chiếu"
                               style="width: 200px;" inputmode="tel" title="Hỏi số điện thoại của khách để đối chiếu với đơn">
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-door-open"></i> Check-in khách</button>
                    </form>
                            </div>
                        </c:when>
                        <c:when test="${booking.bookingStatus == 'ARRIVED'}">
                            <div class="bd-next-row">
                                <span>
                                    Khách đang ngồi. Lên đủ dịch vụ / món<c:if test="${pendingChecklist > 0}"> (còn <strong>${pendingChecklist}</strong> dịch vụ chưa lên)</c:if>,
                                    <c:choose><c:when test="${bill.remainingAmount > 0}">thu nốt tiền rồi hoàn tất đơn.</c:when><c:otherwise>khách đã trả đủ, có thể hoàn tất đơn.</c:otherwise></c:choose>
                                </span>
                                <span class="flex flex-wrap gap-sm">
                                    <c:if test="${not empty bill and bill.remainingAmount > 0}">
                                        <a href="${ctx}${portalBase}/bookings/checkout?id=${booking.bookingId}" class="btn btn-success btn-sm">
                                            <i class="fa-solid fa-cash-register"></i> Thanh toán <fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ
                                        </a>
                                    </c:if>
                    <%-- Con dich vu chua len -> canh bao ro & gui kem co xac nhan (server chan neu thieu) --%>
                    <c:choose>
                        <c:when test="${pendingChecklist > 0}"><c:set var="completeMsg">CẢNH BÁO: đơn còn ${pendingChecklist} dịch vụ CHƯA lên cho khách! Vẫn hoàn tất đơn ${bkRef} và trả bàn?</c:set></c:when>
                        <c:otherwise><c:set var="completeMsg">Hoàn tất đơn ${bkRef} và trả bàn?</c:set></c:otherwise>
                    </c:choose>
                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;" data-confirm="${completeMsg}">
                        <input type="hidden" name="action" value="updateStatus">
                        <input type="hidden" name="returnTo" value="${rt}">
                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                        <input type="hidden" name="bookingStatus" value="COMPLETED">
                        <c:if test="${pendingChecklist > 0}"><input type="hidden" name="confirmPendingServices" value="1"></c:if>
                        <button type="submit" class="btn btn-success btn-sm"><i class="fa-solid fa-flag-checkered"></i> Hoàn tất đơn</button>
                    </form>
                                </span>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <div><strong>Đơn đã thanh toán đủ, hoàn tất và trả bàn</strong> — không cần xác nhận gì thêm.
                                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}&download=pdf" target="_blank" style="font-weight: 700;"><i class="fa-solid fa-file-pdf"></i> In hóa đơn PDF</a></div>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>
        </div>

        <div class="bd-grid">
            <%-- ============ COT TRAI: thong tin khach, dich vu da dat, phuc vu tai ban ============ --%>
            <div class="bd-col">
                <%@ include file="/WEB-INF/views/admin/_qr-requests.jspf" %>
                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-regular fa-address-card"></i> Thông tin khách &amp; đặt bàn</h3></div>
                    <div class="card-body grid grid-2" style="gap: 12px; font-size: 0.9rem;">
                        <div><span class="text-muted">Người đặt:</span> <strong><c:out value="${booking.bookerName}"/></strong></div>
                        <div><span class="text-muted">SĐT / email:</span> <strong><c:out value="${booking.bookerPhone}"/></strong><c:if test="${not booking.proxyBooking}"> · <c:out value="${booking.customerEmail}"/></c:if></div>
                        <c:if test="${booking.proxyBooking}">
                            <div style="grid-column: 1 / -1;"><span class="text-muted">Tài khoản đặt hộ:</span>
                                <strong data-cust-uid="${booking.userId}"><c:out value="${booking.accountFullName}"/></strong>
                                · <c:out value="${booking.accountPhone}"/> · <c:out value="${booking.customerEmail}"/>
                                <span class="text-muted">(tiền cọc, voucher và quyền theo dõi đơn thuộc tài khoản này)</span></div>
                        </c:if>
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

                <%-- Goi them banh / hoa & qua / trang tri khi don da xac nhan hoac khach dang ngoi: cong thang vao hoa don --%>
                <c:set var="canAddCake" value="${empty linkedServices.cake and not empty addCakes}"/>
                <c:set var="canAddGift" value="${empty linkedServices.gift and not empty addGifts}"/>
                <c:set var="canAddDecor" value="${empty linkedServices.decor and (not empty addThemes or not empty addDecorStyles)}"/>
                <c:set var="hasExtraServicesModal" value="${isServiceOpen and (canAddCake or canAddGift or canAddDecor)}"/>
                <div class="card">
                    <div class="card-header flex-between flex-wrap gap-sm"><h3 class="mb-0"><i class="fa-solid fa-gift"></i> Dịch vụ khách đã đặt</h3>
                        <c:if test="${hasExtraServicesModal}">
                            <button type="button" class="btn btn-outline btn-sm" onclick="App.openModal('bdAddSvcModal')"><i class="fa-solid fa-wand-magic-sparkles"></i> Thêm dịch vụ</button>
                        </c:if>
                    </div>
                    <div class="card-body" style="display: grid; gap: 10px; font-size: 0.88rem; align-content: start;">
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
                                <%-- Bang ke tien trang tri: chu de + phong cach + tung mon trang tri them --%>
                                <div class="text-muted" style="margin-top: 4px; font-size: 0.82rem;">
                                    Chủ đề <fmt:formatNumber value="${dc.themePrice}" type="number" groupingUsed="true"/> đ
                                    <c:if test="${dc.styleFee > 0}"> · Phong cách <c:out value="${dc.styleName}"/> <fmt:formatNumber value="${dc.styleFee}" type="number" groupingUsed="true"/> đ</c:if>
                                    <c:forEach var="it" items="${dc.items}"> · <c:out value="${it.name}"/> × ${it.quantity} = <fmt:formatNumber value="${it.lineTotal}" type="number" groupingUsed="true"/> đ</c:forEach>
                                    · <strong>Tổng <fmt:formatNumber value="${dc.decorTotal}" type="number" groupingUsed="true"/> đ</strong>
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
                                <strong><i class="fa-solid fa-gift"></i> Hoa &amp; quà:</strong> <c:out value="${gf.giftName}"/> (<c:out value="${CodeLabels.of(gf.category)}"/>)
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
                                <c:if test="${not empty sp.songTitle}"><div class="text-muted">Nhạc: <c:out value="${sp.songTitle}"/><c:if test="${not empty sp.artistName}"> (<c:out value="${sp.artistName}"/>)</c:if></div></c:if>
                                <c:if test="${not empty sp.playTimeSpot or sp.useProjector}"><div class="text-muted">
                                    <c:if test="${not empty sp.playTimeSpot}"><i class="fa-regular fa-clock"></i> Thực hiện lúc <strong><c:out value="${fn:substring(sp.playTimeSpot, 0, 5)}"/></strong></c:if>
                                    <c:if test="${sp.useProjector}"> · <i class="fa-solid fa-video"></i> Cần máy chiếu</c:if></div></c:if>
                                <c:if test="${not empty sp.photoServiceType}"><div class="text-muted"><i class="fa-solid fa-camera"></i>
                                    <c:choose><c:when test="${sp.photoServiceType == 'STAFF_TAKE_PHOTO'}">Nhân viên hỗ trợ chụp</c:when><c:when test="${sp.photoServiceType == 'PRO_PHOTOGRAPHER'}">Nhiếp ảnh gia chuyên nghiệp</c:when><c:when test="${sp.photoServiceType == 'PRO_VIDEOGRAPHER'}">Quay phim chuyên nghiệp</c:when><c:otherwise><c:out value="${sp.photoServiceType}"/></c:otherwise></c:choose>
                                    · ${sp.photoDuration} phút<c:if test="${sp.photoFee > 0}"> · <fmt:formatNumber value="${sp.photoFee}" type="number" groupingUsed="true"/> đ</c:if></div></c:if>
                            </div>
                        </c:if>
                        <c:if test="${empty linkedServices.decor and empty linkedServices.cake and empty linkedServices.gift and empty linkedServices.menu and empty linkedServices.surprise}">
                            <p class="text-muted mb-0">Đơn chỉ đặt bàn tiêu chuẩn.</p>
                        </c:if>
                    </div>
                </div>


                <c:if test="${booking.bookingStatus != 'CANCELLED'}">
                    <div class="card" id="staff-assign">
                        <div class="card-header flex-between flex-wrap gap-sm">
                            <h3 class="mb-0"><i class="fa-solid fa-user-check"></i> Phân công nhân viên phụ trách</h3>
                            <span class="badge ${not empty assignments ? 'badge-success' : 'badge-neutral'}">
                                ${not empty assignments ? fn:length(assignments) : 0} nhân sự
                            </span>
                        </div>
                        <div class="card-body" style="display: grid; gap: 10px; font-size: 0.86rem;">
                            <c:if test="${not canAssignStaff and not empty assignmentBlockReason and booking.bookingStatus != 'COMPLETED'}">
                                <div class="text-muted"><i class="fa-solid fa-lock"></i> <c:out value="${assignmentBlockReason}"/></div>
                            </c:if>
                            <c:if test="${portal == 'admin' and canAssignStaff}">
                                <form method="post" action="${ctx}${portalBase}/bookings" class="flex flex-wrap gap-sm" style="align-items: flex-end;">
                                    <input type="hidden" name="action" value="assignStaff">
                                    <input type="hidden" name="returnTo" value="${rt}">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <div style="flex: 1; min-width: 190px;">
                                        <label class="form-label" style="font-size: 0.78rem;">Nhân viên</label>
                                        <select name="staffId" class="form-select" required>
                                            <option value="">-- Chọn nhân viên --</option>
                                            <c:forEach var="st" items="${staffList}">
                                                <option value="${st.userId}"><c:out value="${st.fullName}"/> (<c:out value="${st.email}"/>)</option>
                                            </c:forEach>
                                        </select>
                                    </div>
                                    <div style="width: 175px;">
                                        <label class="form-label" style="font-size: 0.78rem;">Vai trò</label>
                                        <select name="assignedRole" class="form-select" required>
                                            <option value="EVENT_LEAD">Phụ trách chính</option>
                                            <option value="TABLE_SERVER">Nhân viên hỗ trợ</option>
                                        </select>
                                    </div>
                                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-user-plus"></i> Phân công</button>
                                </form>
                            </c:if>
                            <c:choose>
                                <c:when test="${empty assignments}">
                                    <div class="text-muted">Chưa phân công nhân viên cho đơn này.</div>
                                </c:when>
                                <c:otherwise>
                                    <div style="display: grid; gap: 6px;">
                                        <c:forEach var="a" items="${assignments}">
                                            <div class="flex-between" style="padding: 8px 10px; border: 1px solid var(--color-border); border-radius: 8px;">
                                                <div>
                                                    <strong><c:out value="${a.staffName}"/></strong>
                                                    <span class="badge badge-info"><c:out value="${a.assignedRoleLabel}"/></span>
                                                    <c:if test="${a.completed}"><span class="badge badge-success"><i class="fa-solid fa-flag-checkered"></i> Hoàn tất</span></c:if>
                                                </div>
                                                <c:if test="${portal == 'admin'}">
                                                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;" data-confirm="Gỡ phân công <c:out value='${a.staffName}'/>?">
                                                        <input type="hidden" name="action" value="removeAssignment">
                                                        <input type="hidden" name="returnTo" value="${rt}">
                                                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                        <input type="hidden" name="assignmentId" value="${a.assignmentId}">
                                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" title="Gỡ phân công"><i class="fa-solid fa-xmark"></i></button>
                                                    </form>
                                                </c:if>
                                            </div>
                                        </c:forEach>
                                    </div>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </div>
                </c:if>

                <c:if test="${not empty checklists and booking.bookingStatus != 'CANCELLED'}">
                    <div class="card" id="service-checklist" style="${pendingChecklist > 0 and booking.remainingAmount <= 0 ? 'border: 2px solid var(--color-danger);' : ''}">
                        <c:set var="svcTotal" value="${fn:length(checklists)}"/>
                        <c:set var="svcDone" value="${svcTotal - pendingChecklist}"/>
                        <div class="card-header flex-between">
                            <h3 class="mb-0"><i class="fa-solid fa-bell-concierge"></i> Tiến độ lên dịch vụ</h3>
                            <span class="badge ${pendingChecklist > 0 ? 'badge-warning' : 'badge-success'}">${svcDone}/${svcTotal} dịch vụ đã lên</span>
                        </div>
                        <div class="card-body" style="display: grid; gap: 8px; font-size: 0.86rem;">
                            <div class="svc-progress" title="${svcDone}/${svcTotal} dịch vụ đã lên">
                                <span style="width: ${svcTotal > 0 ? (svcDone * 100 / svcTotal) : 0}%;"></span>
                            </div>
                            <c:if test="${booking.bookingStatus == 'PENDING'}">
                                <div class="svc-note"><i class="fa-solid fa-lock"></i> Đơn chưa xác nhận.</div>
                            </c:if>
                            <c:if test="${pendingChecklist > 0 and isArrived and booking.remainingAmount <= 0}">
                                <div class="alert alert-danger mb-0" style="font-size: 0.84rem;">
                                    <i class="fa-solid fa-bell"></i> Khách đã thanh toán đủ, cần ưu tiên hoàn tất ngay các dịch vụ còn lại.
                                </div>
                            </c:if>
                            <c:forEach var="ck" items="${checklists}">
                                <div class="svc-item ${ck.completed ? 'is-done' : ''}">
                                    <span class="svc-name">
                                        <i class="fa-${ck.completed ? 'solid fa-circle-check' : 'regular fa-circle'}"></i>
                                        <span>
                                            <c:out value="${ck.itemName}"/>
                                            <c:if test="${ck.completed}">
                                                <small class="svc-meta"><i class="fa-regular fa-user"></i> <c:out value="${not empty ck.completedByStaffName ? ck.completedByStaffName : 'Nhân viên'}"/>
                                                    <c:if test="${not empty ck.completedAtText}"> · <i class="fa-regular fa-clock"></i> ${ck.completedAtText}</c:if></small>
                                            </c:if>
                                        </span>
                                    </span>
                                    <c:if test="${isServiceOpen}">
                                        <c:set var="ckName" value="${fn:escapeXml(ck.itemName)}"/>
                                        <c:choose>
                                            <c:when test="${ck.completed}"><c:set var="ckMsg">Hoàn tác dịch vụ “${ckName}” về CHƯA LÊN?</c:set></c:when>
                                            <c:when test="${isArrived}"><c:set var="ckMsg">Xác nhận đã lên “${ckName}” cho khách Bàn ${fn:escapeXml(booking.tableNumber)}?</c:set></c:when>
                                            <c:otherwise><c:set var="ckMsg">Đánh dấu đã chuẩn bị xong “${ckName}” cho đơn ${fn:escapeXml(booking.bookingCode)}?</c:set></c:otherwise>
                                        </c:choose>
                                        <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;" data-confirm="${ckMsg}">
                                            <input type="hidden" name="action" value="${ck.completed ? 'undoService' : 'completeService'}">
                                            <input type="hidden" name="returnTo" value="${rt}">
                                            <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                            <input type="hidden" name="checklistId" value="${ck.checklistId}">
                                            <c:choose>
                                                <c:when test="${ck.completed}">
                                                    <button type="submit" class="btn btn-ghost btn-sm svc-undo" title="Bấm nhầm? Đưa mục này về chưa lên"><i class="fa-solid fa-rotate-left"></i> Hoàn tác</button>
                                                </c:when>
                                                <c:when test="${isArrived}">
                                                    <button type="submit" class="btn btn-outline btn-sm" style="padding: 2px 10px;"><i class="fa-solid fa-check"></i> Đã lên</button>
                                                </c:when>
                                                <c:otherwise>
                                                    <button type="submit" class="btn btn-ghost btn-sm" style="padding: 2px 10px;" title="Khách chưa check-in: chỉ đánh dấu đã chuẩn bị"><i class="fa-regular fa-square-check"></i> Đã chuẩn bị</button>
                                                </c:otherwise>
                                            </c:choose>
                                        </form>
                                    </c:if>
                                </div>
                            </c:forEach>
                            <c:if test="${pendingChecklist > 0}">
                                <c:choose>
                                    <c:when test="${isArrived}">
                                        <form method="post" action="${ctx}${portalBase}/bookings" class="mt-1"
                                              data-confirm="Lên đồ &amp; hoàn thành tất cả ${pendingChecklist} dịch vụ còn lại cho Bàn ${fn:escapeXml(booking.tableNumber)} (đơn ${fn:escapeXml(booking.bookingCode)})? Mọi món chưa lên cũng được đánh dấu đã lên.">
                                            <input type="hidden" name="action" value="completeAllServices">
                                            <input type="hidden" name="returnTo" value="${rt}">
                                            <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                            <button type="submit" class="btn btn-primary w-full"><i class="fa-solid fa-utensils"></i> Lên đồ &amp; hoàn thành tất cả dịch vụ</button>
                                        </form>
                                    </c:when>
                                    <c:when test="${booking.bookingStatus == 'CONFIRMED'}">
                                        <button type="button" class="btn btn-outline w-full mt-1" disabled title="Chỉ lên đồ sau khi khách check-in">
                                            <i class="fa-solid fa-hourglass-half"></i> Chờ khách check-in mới lên đồ
                                        </button>
                                    </c:when>
                                </c:choose>
                            </c:if>
                        </div>
                    </div>
                </c:if>

                <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED' or not empty menuLines}">
                    <div class="card">
                        <div class="card-header flex-between flex-wrap gap-sm">
                            <h3 class="mb-0"><i class="fa-solid fa-utensils"></i> Món đã gọi</h3>
                            <div class="flex gap-sm" style="align-items: center;">
                                <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
                                    <button type="button" class="btn btn-primary btn-sm" onclick="openBdOrderModal()"><i class="fa-solid fa-plus"></i> Gọi thêm món</button>
                                </c:if>
                            </div>
                        </div>
                        <div class="card-body" style="display: grid; gap: 8px; font-size: 0.86rem;">
                            <c:if test="${empty menuLines}"><p class="text-muted mb-0">Chưa gọi món.</p></c:if>
                            <c:forEach var="ml" items="${menuLines}">
                                <c:set var="mlEditable" value="${ml.itemSource == 'EXTRA_ITEM' and ml.prepStatus == 'PENDING' and isServiceOpen}"/>
                                <c:set var="mlName" value="${fn:escapeXml(ml.itemName)}"/>
                                <div class="ml-row">
                                    <span class="ml-name">
                                        <c:if test="${not mlEditable}"><strong>${ml.quantity} ×</strong></c:if>
                                        <c:out value="${ml.itemName}"/>
                                        <c:if test="${ml.comboExtra}"><span class="badge badge-gold ml-tag" title="Combo gọi thêm tại bàn"><i class="fa-solid fa-layer-group"></i> Combo thêm · <c:out value="${ml.extraComboName}"/></span></c:if>
                                        <c:if test="${ml.itemSource != 'EXTRA_ITEM' and not ml.comboExtra}"><span class="badge badge-info ml-tag" title="Món nằm trong Combo, không sửa / hủy riêng">Thuộc Combo</span></c:if>
                                        <%-- Tien do tu dong: chua check-in = Cho lam, khach dang ngoi = Dang lam, da len = Da xong --%>
                                        <c:set var="mlDone" value="${ml.prepStatus == 'COMPLETED' or booking.bookingStatus == 'COMPLETED'}"/>
                                        <c:choose>
                                            <c:when test="${mlDone}"><span class="badge badge-success ml-tag"><i class="fa-solid fa-circle-check"></i> Đã xong</span></c:when>
                                            <c:when test="${isArrived}"><span class="badge badge-warning ml-tag" title="Khách đang ngồi, bếp đang làm món"><i class="fa-solid fa-fire-burner"></i> Đang làm</span></c:when>
                                            <c:otherwise><span class="badge badge-neutral ml-tag" title="Khách chưa check-in"><i class="fa-regular fa-clock"></i> Chờ làm</span></c:otherwise>
                                        </c:choose>
                                        <c:if test="${not empty ml.optionNote}">
                                            <span class="badge badge-neutral ml-tag" style="background: #FFF6E6; color: #8A5A00;"><i class="fa-solid fa-sliders"></i> <c:out value="${ml.optionNote}"/></span>
                                        </c:if>
                                    </span>
                                    <span class="ml-actions">
                                        <c:if test="${isArrived}">
                                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;"
                                                  data-confirm="${mlDone ? 'Hoàn tác: '.concat(mlName).concat(' quay lại Đang làm?') : 'Xác nhận đã lên '.concat(mlName).concat(' cho khách?')}">
                                                <input type="hidden" name="action" value="${mlDone ? 'unserveMenuItem' : 'serveMenuItem'}">
                                                <input type="hidden" name="returnTo" value="${rt}">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="detailId" value="${ml.detailId}">
                                                <c:choose>
                                                    <c:when test="${mlDone}"><button type="submit" class="btn btn-ghost btn-sm svc-undo" title="Bấm nhầm? Đưa món về Đang làm"><i class="fa-solid fa-rotate-left"></i></button></c:when>
                                                    <c:otherwise><button type="submit" class="btn btn-outline btn-sm" style="padding: 2px 10px;"><i class="fa-solid fa-bell-concierge"></i> Lên món</button></c:otherwise>
                                                </c:choose>
                                            </form>
                                        </c:if>
                                        <c:if test="${mlEditable}">
                                            <%-- [-] SL [+] chuan iPOS: moi lan bam doi 1 phan; bot ve 0 = huy mon (hoi xac nhan) --%>
                                            <form method="post" action="${ctx}${portalBase}/bookings" class="qty-stepper" title="Tăng / giảm số phần">
                                                <input type="hidden" name="action" value="updateMenuItemQty">
                                                <input type="hidden" name="returnTo" value="${rt}">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="detailId" value="${ml.detailId}">
                                                <button type="submit" name="delta" value="-1" class="qs-btn" aria-label="Giảm 1 phần"
                                                        <c:if test="${ml.quantity <= 1}">data-confirm="Món ${mlName} đang còn 1 phần. Giảm nữa sẽ HỦY món khỏi đơn và trừ tiền trên hóa đơn. Tiếp tục?"</c:if>><i class="fa-solid fa-minus"></i></button>
                                                <span class="qs-val">${ml.quantity}</span>
                                                <button type="submit" name="delta" value="1" class="qs-btn" aria-label="Tăng 1 phần"
                                                        <c:if test="${ml.quantity >= 50}">disabled</c:if>><i class="fa-solid fa-plus"></i></button>
                                            </form>
                                        </c:if>
                                        <c:choose>
                                            <c:when test="${ml.comboExtra and ml.lineTotal > 0}"><span class="text-muted" style="font-size: 0.82rem;">giá combo <strong><fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ</strong></span></c:when>
                                            <c:when test="${ml.comboExtra}"><span class="text-muted" style="font-size: 0.82rem;">trong combo thêm</span></c:when>
                                            <c:when test="${ml.inCombo and ml.lineTotal > 0}"><span class="text-muted" style="font-size: 0.82rem;" title="Đổi từ <c:out value='${ml.swappedFrom}'/>">trong combo · <strong>+<fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ</strong> đổi món</span></c:when>
                                            <c:when test="${ml.inCombo}"><span class="text-muted" style="font-size: 0.82rem;">trong combo</span></c:when>
                                            <c:when test="${ml.lineTotal == 0}"><span class="text-muted" style="font-size: 0.82rem;" title="Món của combo gộp từ bàn khác: giá đã tính chung vào dòng mang giá combo">tính chung combo gộp</span></c:when>
                                            <c:otherwise><strong><fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ</strong></c:otherwise>
                                        </c:choose>
                                        <c:if test="${mlEditable}">
                                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;"
                                                  data-confirm="Hủy toàn bộ ${ml.quantity} × ${mlName} khỏi đơn và trừ tiền trên hóa đơn?">
                                                <input type="hidden" name="action" value="removeMenuItem">
                                                <input type="hidden" name="returnTo" value="${rt}">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="detailId" value="${ml.detailId}">
                                                <button type="submit" class="btn btn-ghost btn-sm ml-remove" title="Hủy cả dòng món (${ml.quantity} phần) và trừ tiền trên hóa đơn" aria-label="Hủy cả dòng món"><i class="fa-solid fa-xmark"></i></button>
                                            </form>
                                        </c:if>
                                        <c:if test="${ml.comboExtra and ml.detailId == ml.extraComboBatch and isServiceOpen and ml.prepStatus != 'COMPLETED'}">
                                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: inline;"
                                                  data-confirm="Hủy cả combo ${fn:escapeXml(ml.extraComboName)} gọi thêm (mọi món của combo này) và trừ tiền trên hóa đơn?">
                                                <input type="hidden" name="action" value="removeExtraCombo">
                                                <input type="hidden" name="returnTo" value="${rt}">
                                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                                <input type="hidden" name="detailId" value="${ml.detailId}">
                                                <button type="submit" class="btn btn-ghost btn-sm ml-remove" title="Hủy cả combo gọi thêm (khi chưa món nào lên)" aria-label="Hủy combo gọi thêm"><i class="fa-solid fa-xmark"></i></button>
                                            </form>
                                        </c:if>
                                    </span>
                                </div>
                            </c:forEach>
                            <c:set var="mlPending" value="0"/>
                            <c:forEach var="ml" items="${menuLines}"><c:if test="${ml.prepStatus != 'COMPLETED'}"><c:set var="mlPending" value="${mlPending + 1}"/></c:if></c:forEach>
                            <c:if test="${isArrived and mlPending > 0}">
                                <form method="post" action="${ctx}${portalBase}/bookings"
                                      data-confirm="Lên tất cả ${mlPending} món chưa lên cho Bàn ${fn:escapeXml(booking.tableNumber)}?">
                                    <input type="hidden" name="action" value="serveAllMenuItems">
                                    <input type="hidden" name="returnTo" value="${rt}">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <button type="submit" class="btn btn-primary btn-sm w-full"><i class="fa-solid fa-bell-concierge"></i> Lên tất cả món (${mlPending})</button>
                                </form>
                            </c:if>
                            <c:if test="${not empty menuLines and isServiceOpen}">
                                <div class="text-muted" style="font-size: 0.76rem;">
                                    <i class="fa-solid fa-circle-info"></i> <strong>−/+</strong> đổi từng phần · <strong>×</strong> hủy cả dòng món. Chỉ sửa được món gọi thêm chưa lên bếp.
                                    Gọi trùng món chưa lên bếp sẽ tự cộng dồn số lượng.
                                </div>
                            </c:if>
                        </div>
                    </div>
                </c:if>

                <c:if test="${not empty linkedBookings}">
                    <div class="card" id="linked-tables" style="border-left: 4px solid var(--color-primary);">
                        <div class="card-header" style="gap: 10px; flex-wrap: wrap;">
                            <div>
                                <h3 class="mb-0"><i class="fa-solid fa-link"></i> Bàn liên kết</h3>
                                <span class="text-muted" style="font-size: 0.78rem;">Các bàn cùng một nhóm · khi bấm Thanh toán hoặc In hóa đơn sẽ tự động tính tổng toàn bộ tất cả các bàn trong 1 hóa đơn duy nhất</span>
                            </div>
                        </div>
                        <div class="card-body" style="display: grid; gap: 10px; font-size: 0.85rem;">
                            <c:forEach var="lk" items="${linkedBookings}">
                                <div style="border: 1px solid var(--color-border); border-radius: 10px; padding: 10px 12px; margin-left: ${lk.depth * 18}px; ${lk.current ? 'background: rgba(200,80,110,0.07); border-color: var(--color-primary);' : ''}">
                                    <div class="flex-between" style="gap: 8px; flex-wrap: wrap;">
                                        <span>
                                            <c:if test="${lk.depth > 0}">↳ </c:if>
                                            <strong>Bàn <c:out value="${lk.tableNumber}"/></strong>
                                            <c:if test="${not empty lk.floorName}"><span class="text-muted">· <c:out value="${lk.floorName}"/></span></c:if>
                                            · <c:out value="${lk.bookingCode}"/>
                                            <span class="badge ${lk.linkType == 'COMPANION' ? 'badge-info' : (lk.depth == 0 ? 'badge-success' : 'badge-warning')}" style="margin-left: 4px;"><c:out value="${lk.linkLabel}"/></span>
                                            <c:if test="${not empty lk.parentCode}"><span class="text-muted" style="font-size: 0.76rem;"><i class="fa-solid fa-link"></i> nối đơn <c:out value="${lk.parentCode}"/></span></c:if>
                                            <c:if test="${lk.current}"><span class="text-muted" style="font-size: 0.76rem;">(đang xem)</span></c:if>
                                        </span>
                                        <span>${lk.guestCount} khách ·
                                            <c:choose>
                                                <c:when test="${lk.status == 'ARRIVED'}"><span class="badge badge-success">Đang ngồi</span></c:when>
                                                <c:when test="${lk.status == 'CONFIRMED'}"><span class="badge badge-info">Đã xác nhận</span></c:when>
                                                <c:when test="${lk.status == 'COMPLETED'}"><span class="badge badge-neutral">Đã hoàn tất</span></c:when>
                                                <c:when test="${lk.status == 'PENDING' or lk.status == 'PENDING_DEPOSIT'}"><span class="badge badge-warning">Chờ cọc</span></c:when>
                                                <c:when test="${lk.status == 'CANCELLED'}"><span class="badge badge-danger">Đã hủy</span></c:when>
                                                <c:when test="${lk.status == 'NO_SHOW'}"><span class="badge badge-danger">Không đến</span></c:when>
                                                <c:otherwise><c:out value="${lk.status}"/></c:otherwise>
                                            </c:choose>
                                        </span>
                                    </div>
                                    <div style="margin-top: 4px; display: grid; gap: 2px;">
                                        <div><span class="text-muted">Món:</span> <c:out value="${empty lk.menuSummary ? 'chưa có món' : lk.menuSummary}"/></div>
                                        <c:if test="${not empty lk.cakeName or not empty lk.giftName}">
                                            <div><span class="text-muted">Dịch vụ:</span>
                                                <c:if test="${not empty lk.cakeName}"><i class="fa-solid fa-cake-candles" style="color: var(--color-primary);"></i> <c:out value="${lk.cakeName}"/>&nbsp;&nbsp;</c:if>
                                                <c:if test="${not empty lk.giftName}"><i class="fa-solid fa-gift" style="color: var(--color-primary);"></i> <c:out value="${lk.giftName}"/></c:if>
                                            </div>
                                        </c:if>
                                        <div class="flex-between" style="gap: 8px; flex-wrap: wrap;">
                                            <span><span class="text-muted">Hóa đơn:</span> <strong><fmt:formatNumber value="${lk.total}" type="number" groupingUsed="true"/> đ</strong>
                                                <span class="text-muted">(còn lại <fmt:formatNumber value="${lk.remaining}" type="number" groupingUsed="true"/> đ)</span></span>
                                            <c:if test="${not lk.current}">
                                                <span style="display: inline-flex; gap: 6px; flex-wrap: wrap;">
                                                    <c:if test="${(booking.bookingStatus == 'ARRIVED' or booking.bookingStatus == 'CONFIRMED') and (lk.status == 'ARRIVED' or lk.status == 'CONFIRMED')}">
                                                        <button type="button" class="btn btn-outline btn-sm js-gm-pick" data-target="${lk.bookingId}"><i class="fa-solid fa-right-left"></i> Chuyển khách / món sang bàn này</button>
                                                    </c:if>
                                                    <a class="btn btn-ghost btn-sm" href="${ctx}${bookingListPath}/detail?id=${lk.bookingId}"><i class="fa-solid fa-arrow-up-right-from-square"></i> Mở bàn này · gọi thêm</a>
                                                </span>
                                            </c:if>
                                        </div>
                                    </div>
                                </div>
                            </c:forEach>
                            <%-- Chuyen khach / mon / dich vu giua cac ban trong nhom --%>
                            <c:set var="gmTargets" value="0"/>
                            <c:forEach var="lk" items="${linkedBookings}"><c:if test="${not lk.current and (lk.status == 'ARRIVED' or lk.status == 'CONFIRMED')}"><c:set var="gmTargets" value="${gmTargets + 1}"/></c:if></c:forEach>
                            <c:if test="${gmTargets > 0 and (booking.bookingStatus == 'ARRIVED' or booking.bookingStatus == 'CONFIRMED')}">
                                <details id="groupMoveBox" class="bd-collapse" style="border: 1px dashed var(--color-border); border-radius: 10px;">
                                    <summary style="padding: 10px 12px; cursor: pointer; font-weight: 700;"><i class="fa-solid fa-right-left"></i> Chuyển khách / món từ bàn <c:out value="${booking.tableNumber}"/> sang bàn khác trong nhóm</summary>
                                    <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; gap: 8px; padding: 0 12px 12px;"
                                          data-confirm="Chuyển khách / món / dịch vụ đã chọn sang bàn kia? Hóa đơn hai bàn sẽ được tính lại.">
                                        <input type="hidden" name="action" value="groupMove">
                                        <input type="hidden" name="returnTo" value="${rt}">
                                        <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 6px;">
                                            <label style="font-size: 0.8rem;">Chuyển sang bàn
                                                <select name="targetBookingId" id="gmTarget" class="form-select" required>
                                                    <c:forEach var="lk" items="${linkedBookings}">
                                                        <c:if test="${not lk.current and (lk.status == 'ARRIVED' or lk.status == 'CONFIRMED')}">
                                                            <option value="${lk.bookingId}">Bàn <c:out value="${lk.tableNumber}"/> · <c:out value="${lk.bookingCode}"/> · <c:out value="${lk.linkLabel}"/> (${lk.guestCount} khách)</option>
                                                        </c:if>
                                                    </c:forEach>
                                                </select>
                                            </label>
                                            <label style="font-size: 0.8rem;">Số khách chuyển sang (0 = chỉ chuyển món)
                                                <input type="number" name="moveGuests" id="gmGuests" min="0" max="${booking.guestCount}" value="0" class="form-control">
                                            </label>
                                        </div>
                                        <div id="gmAllNote" class="alert alert-info" style="display: none; font-size: 0.8rem; margin: 0;">
                                            Chuyển <strong>hết ${booking.guestCount} khách</strong>: toàn bộ món, dịch vụ và tiền đã trả của bàn <c:out value="${booking.tableNumber}"/> gộp vào bàn kia, bàn <c:out value="${booking.tableNumber}"/> được trả lại (không cần chọn món bên dưới).
                                            <label style="display: block; margin-top: 4px;"><input type="checkbox" name="waiveTable" value="1" checked> Miễn phụ thu bàn <c:out value="${booking.tableNumber}"/> vì khách đã trả bàn</label>
                                        </div>
                                        <div id="gmItems" style="display: grid; gap: 6px;">
                                            <c:set var="gmHasExtra" value="false"/>
                                            <c:set var="gmHasCombo" value="false"/>
                                            <c:forEach var="ml" items="${menuLines}">
                                                <c:choose>
                                                    <c:when test="${ml.itemSource == 'EXTRA_ITEM'}">
                                                        <c:if test="${not gmHasExtra}"><div style="font-size: 0.8rem; font-weight: 600;">Món gọi thêm chuyển sang (số lượng):</div></c:if>
                                                        <c:set var="gmHasExtra" value="true"/>
                                                        <div class="flex-between" style="gap: 8px;">
                                                            <span><c:out value="${ml.itemName}"/> <span class="text-muted">(đã gọi ${ml.quantity})</span></span>
                                                            <span>
                                                                <input type="hidden" name="detailId" value="${ml.detailId}">
                                                                <input type="number" name="moveQty" min="0" max="${ml.quantity}" value="0" class="form-control" style="width: 70px; padding: 4px 6px;">
                                                            </span>
                                                        </div>
                                                    </c:when>
                                                    <c:otherwise><c:set var="gmHasCombo" value="true"/></c:otherwise>
                                                </c:choose>
                                            </c:forEach>
                                            <c:if test="${gmHasCombo}">
                                                <label style="font-size: 0.82rem;"><input type="checkbox" name="moveCombo" value="1"> Chuyển <strong>cả combo</strong> (mọi món ghi "combo") sang bàn kia, tiền combo tính theo bàn kia</label>
                                            </c:if>
                                            <c:if test="${not empty bill and bill.cakeCost > 0}">
                                                <label style="font-size: 0.82rem;"><input type="checkbox" name="moveCake" value="1"> Bánh (<fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ) phục vụ ở bàn kia</label>
                                            </c:if>
                                            <c:if test="${not empty bill and bill.giftCost > 0}">
                                                <label style="font-size: 0.82rem;"><input type="checkbox" name="moveGift" value="1"> Hoa &amp; quà (<fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ) trao ở bàn kia</label>
                                            </c:if>
                                            <c:if test="${not gmHasExtra and not gmHasCombo}">
                                                <div class="text-muted" style="font-size: 0.8rem;">Bàn này chưa có món để chuyển.</div>
                                            </c:if>
                                        </div>
                                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-right-left"></i> Chuyển sang bàn đã chọn</button>
                                    </form>
                                </details>
                                <script>
                                (function () {
                                    var box = document.getElementById('groupMoveBox'), sel = document.getElementById('gmTarget'),
                                        g = document.getElementById('gmGuests'), all = document.getElementById('gmAllNote'),
                                        items = document.getElementById('gmItems'), total = ${booking.guestCount};
                                    if (!box) return;
                                    function upd() {
                                        var isAll = (parseInt(g.value, 10) || 0) >= total;
                                        all.style.display = isAll ? 'block' : 'none';
                                        items.style.display = isAll ? 'none' : 'grid';
                                    }
                                    g.addEventListener('input', upd);
                                    upd();
                                    Array.prototype.forEach.call(document.querySelectorAll('.js-gm-pick'), function (b) {
                                        b.addEventListener('click', function () {
                                            sel.value = b.getAttribute('data-target');
                                            box.open = true;
                                            box.scrollIntoView({ behavior: 'smooth', block: 'center' });
                                        });
                                    });
                                })();
                                </script>
                            </c:if>
                        </div>
                    </div>
                </c:if>

                <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
                    <div class="card" id="companion-guests">
                        <details class="bd-collapse" ${param.companion == '1' ? 'open' : ''}><summary class="card-header"><h3 class="mb-0"><i class="fa-solid fa-user-plus"></i> Khách đến thêm &amp; Gộp bàn</h3><span class="text-muted" style="font-size: 0.78rem;">Ghép bàn trống cùng tầng hoặc mở bàn mới · bấm để mở <i class="fa-solid fa-chevron-down"></i></span></summary>
                        <div class="card-body" style="font-size: 0.86rem; display: grid; gap: 10px;">
                            <%@ include file="_seat-status.jspf" %>
                            <c:if test="${not empty extraTables}">
                                <div style="display: grid; gap: 6px; padding-bottom: 10px; border-bottom: 1px dashed var(--color-border);">
                                    <div class="text-muted" style="font-size: 0.78rem; font-weight: 600;">Bàn đang gộp cùng đơn này:</div>
                                    <c:forEach var="et" items="${extraTables}">
                                        <form method="post" action="${ctx}${portalBase}/bookings" class="flex-between" style="gap: 8px;"
                                              data-confirm="Trả lại bàn ${et.tableNumber}? Phụ phí bàn sẽ bị trừ khỏi hóa đơn.">
                                            <input type="hidden" name="action" value="removeExtraTable">
                                            <input type="hidden" name="returnTo" value="${rt}">
                                            <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                            <input type="hidden" name="tableId" value="${et.tableId}">
                                            <span>Bàn gộp <strong><c:out value="${et.tableNumber}"/></strong> · <c:out value="${et.floorName}"/> · ${et.capacity} chỗ · +<fmt:formatNumber value="${et.surcharge}" type="number" groupingUsed="true"/> đ</span>
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Trả bàn</button>
                                        </form>
                                    </c:forEach>
                                </div>
                            </c:if>
                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; gap: 8px;"
                                  data-confirm="Xác nhận xếp chỗ cho khách đến thêm của đơn ${bkRef}?">
                                <input type="hidden" name="action" value="companionGuests">
                                <input type="hidden" name="returnTo" value="${rt}">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 6px;">
                                    <label style="font-size: 0.8rem;">Số khách đến thêm
                                        <input type="number" name="extraGuests" id="cgGuests" min="1" max="30" value="1" class="form-control" required>
                                    </label>
                                    <label style="font-size: 0.8rem;">Tên người đại diện (tùy chọn)
                                        <input type="text" name="representativeName" maxlength="100" class="form-control" placeholder="VD: bạn của khách">
                                    </label>
                                </div>
                                <label style="display: flex; gap: 8px; align-items: flex-start;">
                                    <input type="radio" name="companionMode" value="JOIN" checked>
                                    <span><strong>Gộp chung vào đơn này</strong> (ngồi cùng bàn).
                                        <span class="text-muted" id="cgJoinInfo" style="display: block; font-size: 0.78rem;"></span></span>
                                </label>
                                <label style="display: flex; gap: 8px; align-items: flex-start;">
                                    <input type="radio" name="companionMode" value="MERGE_TABLE">
                                    <span><strong>Gộp thêm bàn trống cùng tầng</strong> <i class="fa-solid fa-object-group"></i> (ghép bàn cho đủ chỗ, chung 1 đơn &amp; 1 hóa đơn).
                                        <span class="text-muted" id="cgMergeSub" style="display: block; font-size: 0.78rem;"></span></span>
                                </label>
                                <div id="cgMergeBox" style="display: none; gap: 4px; padding-left: 22px;">
                                    <div class="text-muted" style="font-size: 0.78rem;">Tích các bàn trống cùng tầng, cùng khu vực (<c:out value="${booking.areaName}"/>) để ghép cho đủ chỗ:</div>
                                    <div id="cgMergeList" style="display: grid; grid-template-columns: repeat(auto-fill, minmax(190px, 1fr)); gap: 4px;">
                                        <c:forEach var="ft" items="${freeTables}">
                                            <c:if test="${ft.sameFloor and ft.sameArea}">
                                                <label style="display: flex; gap: 6px; align-items: center; font-size: 0.8rem;">
                                                    <input type="checkbox" name="mergeTableIds" value="${ft.tableId}" data-cap="${ft.capacity}">
                                                    <span>Bàn <c:out value="${ft.tableNumber}"/> · ${ft.capacity} chỗ · trống (0 khách)<c:if test="${ft.surcharge > 0}"> · +<fmt:formatNumber value="${ft.surcharge}" type="number" groupingUsed="true"/>đ</c:if></span>
                                                </label>
                                            </c:if>
                                        </c:forEach>
                                    </div>
                                    <div class="text-muted" id="cgMergeHint" style="font-size: 0.78rem;"></div>
                                </div>
                                <label style="display: flex; gap: 8px; align-items: flex-start;">
                                    <input type="radio" name="companionMode" value="NEW_TABLE">
                                    <span><strong>Mở bàn mới liên kết</strong> <i class="fa-solid fa-link"></i> (gọi món riêng theo bàn, chung 1 hóa đơn tổng).</span>
                                </label>
                                <div id="cgTableBox" style="display: none; gap: 4px; padding-left: 22px;">
                                    <select name="tableId" id="cgTable" class="form-select">
                                        <option value="">-- Chọn bàn trống cho khách đến thêm --</option>
                                        <c:forEach var="ft" items="${freeTables}">
                                            <option value="${ft.tableId}" data-cap="${ft.capacity}">Bàn <c:out value="${ft.tableNumber}"/> · <c:out value="${ft.floorName}"/> · ${ft.capacity} chỗ<c:if test="${ft.surcharge > 0}"> · +<fmt:formatNumber value="${ft.surcharge}" type="number" groupingUsed="true"/>đ</c:if></option>
                                        </c:forEach>
                                    </select>
                                    <div class="text-muted" id="cgHint" style="font-size: 0.78rem;"></div>
                                </div>
                                <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-user-plus"></i> Xếp chỗ cho khách đến thêm</button>
                            </form>
                            <script>
                            (function () {
                                var cur = ${booking.guestCount}, seats = ${empty seatCapacity ? 0 : seatCapacity};
                                var g = document.getElementById('cgGuests'),
                                    box = document.getElementById('cgTableBox'), sel = document.getElementById('cgTable'), hint = document.getElementById('cgHint'),
                                    mBox = document.getElementById('cgMergeBox'), mHint = document.getElementById('cgMergeHint'), mSub = document.getElementById('cgMergeSub'),
                                    join = document.getElementById('cgJoinInfo');
                                var mChecks = Array.prototype.slice.call(document.querySelectorAll('#cgMergeList input[name=mergeTableIds]'));
                                var rMerge = document.querySelector('input[name=companionMode][value=MERGE_TABLE]');
                                var baseNew = {}, mTouched = false;
                                Array.prototype.forEach.call(sel.options, function (o) { baseNew[o.value] = o.text; });
                                function capOf(o) { return parseInt(o.getAttribute('data-cap'), 10) || 0; }
                                function mode() { var r = document.querySelector('input[name=companionMode]:checked'); return r ? r.value : 'JOIN'; }
                                // Toi da khach den them = so cho con xep duoc nhieu nhat: ngoi chung / gop ban trong cung khu / mo 1 ban moi
                                (function () {
                                    var left = Math.max(0, seats - cur);
                                    var mergeMax = left + mChecks.reduce(function (s2, c) { return s2 + capOf(c); }, 0);
                                    var newMax = Array.prototype.reduce.call(sel.options, function (m, o) { return Math.max(m, capOf(o)); }, 0);
                                    var max = Math.max(left, mergeMax, newMax);
                                    g.max = String(Math.max(1, max));
                                    if ((parseInt(g.value, 10) || 0) > max) g.value = String(Math.max(1, max));
                                    g.title = 'Tối đa ' + max + ' khách (số chỗ còn xếp được)';
                                })();
                                // Goi y it ban nhat: 1 ban vua du nho nhat, neu khong co thi lay ban lon truoc cho den khi du cho
                                function suggestMerge(need) {
                                    if (need <= 0) return [];
                                    var one = mChecks.filter(function (c) { return capOf(c) >= need; }).sort(function (x, y) { return capOf(x) - capOf(y); })[0];
                                    if (one) return [one];
                                    var pick = [], sum = 0;
                                    mChecks.slice().sort(function (x, y) { return capOf(y) - capOf(x); }).forEach(function (c) { if (sum < need) { pick.push(c); sum += capOf(c); } });
                                    return sum >= need ? pick : null;
                                }
                                function upd(fromGuests) {
                                    var n = parseInt(g.value, 10) || 0, total = cur + n, need = Math.max(0, total - seats);
                                    if (seats > 0) {
                                        if (total <= seats) {
                                            join.textContent = 'Sau khi gộp: ' + total + ' khách / ' + seats + ' chỗ — đủ chỗ.';
                                            join.style.color = 'var(--color-success)';
                                        } else {
                                            join.textContent = 'Sau khi gộp: ' + total + ' khách / ' + seats + ' chỗ — KHÔNG ĐỦ CHỖ, cần gộp thêm bàn trống cùng khu vực hoặc mở bàn mới.';
                                            join.style.color = 'var(--color-danger)';
                                            if (fromGuests && mode() === 'JOIN' && rMerge && mChecks.length) rMerge.checked = true;
                                        }
                                    }
                                    if (!mTouched) {
                                        var sug = suggestMerge(need) || mChecks;
                                        mChecks.forEach(function (c) { c.checked = sug.indexOf(c) >= 0; });
                                    }
                                    var picked = mChecks.filter(function (c) { return c.checked; });
                                    var addCap = picked.reduce(function (s2, c) { return s2 + capOf(c); }, 0);
                                    var msg;
                                    if (!mChecks.length) msg = 'Không còn bàn trống cùng tầng, cùng khu vực trong khung giờ này.';
                                    else if (!picked.length) msg = 'Chưa tích bàn nào để gộp.';
                                    else msg = 'Đã chọn ' + picked.length + ' bàn (+' + addCap + ' chỗ) → tổng ' + (seats + addCap) + ' chỗ / ' + total + ' khách'
                                        + (seats + addCap >= total ? ' — đủ chỗ.' : ' — còn thiếu ' + (total - seats - addCap) + ' chỗ, tích thêm bàn.');
                                    mHint.textContent = msg;
                                    mHint.style.color = picked.length && seats + addCap >= total ? 'var(--color-success)' : 'var(--color-danger)';
                                    if (mSub) mSub.textContent = msg;
                                    if (mChecks[0]) mChecks[0].setCustomValidity(mode() === 'MERGE_TABLE' && (!picked.length || seats + addCap < total) ? msg : '');

                                    var curMode = mode();
                                    var isMerge = curMode === 'MERGE_TABLE';
                                    var isNew = curMode === 'NEW_TABLE';
                                    mBox.style.display = isMerge ? 'grid' : 'none';
                                    box.style.display = isNew ? 'grid' : 'none';
                                    sel.required = isNew;

                                    var bestNew = null;
                                    Array.prototype.forEach.call(sel.options, function (o) {
                                        if (!o.value) return;
                                        o.text = baseNew[o.value];
                                        var c = parseInt(o.getAttribute('data-cap'), 10) || 0;
                                        if (c >= n && (!bestNew || c < (parseInt(bestNew.getAttribute('data-cap'), 10) || 0))) bestNew = o;
                                    });
                                    if (bestNew) {
                                        bestNew.text = '★ Gợi ý · ' + baseNew[bestNew.value];
                                        if (!sel.dataset.touched) sel.value = bestNew.value;
                                        hint.textContent = 'Gợi ý bàn vừa đủ ' + n + ' chỗ: ' + baseNew[bestNew.value] + '.';
                                    } else {
                                        hint.textContent = sel.options.length > 1 ? 'Không còn bàn trống đủ ' + n + ' chỗ.' : 'Không còn bàn trống trong khung giờ này.';
                                    }
                                }
                                sel.addEventListener('change', function () { sel.dataset.touched = '1'; });
                                mChecks.forEach(function (c) { c.addEventListener('change', function () { mTouched = true; upd(false); }); });
                                g.addEventListener('input', function () { mTouched = false; sel.dataset.touched = ''; upd(true); });
                                document.querySelectorAll('input[name=companionMode]').forEach(function (r) { r.addEventListener('change', function () { upd(false); }); });
                                upd(false);
                            })();
                            </script>
                        </div>
                        </details>
                    </div>
                </c:if>

                <%-- ============ DOI BAN (cung tang, cung khu vuc) ============ --%>
                <c:if test="${booking.bookingStatus == 'ARRIVED'}">
                    <div class="card" id="move-table-box">
                        <details class="bd-collapse"><summary class="card-header"><h3 class="mb-0"><i class="fa-solid fa-arrows-left-right"></i> Đổi bàn</h3><span class="text-muted" style="font-size: 0.78rem;">Đổi sang bàn trống cùng tầng, cùng khu vực · bấm để mở <i class="fa-solid fa-chevron-down"></i></span></summary>
                        <div class="card-body" style="display: grid; gap: 10px; font-size: 0.86rem;">
                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; gap: 8px;"
                                  data-confirm="Đổi khách từ Bàn ${fn:escapeXml(booking.tableNumber)} sang bàn đã chọn? Bàn cũ sẽ chuyển sang trạng thái đang dọn.">
                                <input type="hidden" name="action" value="moveTable">
                                <input type="hidden" name="returnTo" value="${rt}">
                                <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                <c:set var="hasSameAreaFree" value="false"/>
                                <c:forEach var="ft" items="${freeTables}"><c:if test="${ft.sameFloor and ft.sameArea}"><c:set var="hasSameAreaFree" value="true"/></c:if></c:forEach>
                                <label class="form-label mb-0"><strong>Chọn bàn trống cùng tầng, cùng khu vực</strong></label>
                                <div style="display: grid; grid-template-columns: 1fr auto; gap: 6px;">
                                    <select name="targetTableId" class="form-select" required>
                                        <option value="">${hasSameAreaFree ? '-- Chọn bàn trống cùng tầng, cùng khu vực --' : '-- Không còn bàn trống cùng tầng, cùng khu vực --'}</option>
                                        <c:forEach var="ft" items="${freeTables}">
                                            <c:if test="${ft.sameFloor and ft.sameArea}">
                                                <option value="${ft.tableId}">Bàn <c:out value="${ft.tableNumber}"/> · <c:out value="${ft.floorName}"/> · <c:out value="${ft.areaName}"/> · ${ft.capacity} chỗ<c:if test="${ft.surcharge > 0}"> · +<fmt:formatNumber value="${ft.surcharge}" type="number" groupingUsed="true"/>đ</c:if></option>
                                            </c:if>
                                        </c:forEach>
                                    </select>
                                    <button type="submit" class="btn btn-primary btn-sm" ${hasSameAreaFree ? '' : 'disabled'}>Đổi bàn</button>
                                </div>
                            </form>
                        </div>
                        </details>
                    </div>
                </c:if>

                <%-- ============ TACH BAN (rieng biet; Gop ban da tich hop truc tiep vao Khach den them) ============ --%>
                <c:if test="${(booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED')}">
                    <div class="card" id="split-table-box">
                        <details class="bd-collapse"><summary class="card-header"><h3 class="mb-0"><i class="fa-solid fa-table-columns"></i> Tách bàn</h3><span class="text-muted" style="font-size: 0.78rem;">Tách khách &amp; món sang bàn mới (chung 1 hóa đơn tổng) · bấm để mở <i class="fa-solid fa-chevron-down"></i></span></summary>
                        <div class="card-body" style="display: grid; gap: 12px; font-size: 0.86rem;">
                            <c:choose>
                                <c:when test="${booking.guestCount <= splitMinGuests}">
                                    <div class="text-muted" style="font-size: 0.82rem;">
                                        <i class="fa-solid fa-circle-info"></i> <strong>Tách bàn</strong>: đơn có ${booking.guestCount} khách. Chỉ tách được khi đơn có từ <strong>${splitMinGuests + 1} khách</strong> trở lên.
                                    </div>
                                </c:when>
                                <c:otherwise>
                                <%@ include file="_seat-status.jspf" %>
                                <form method="post" action="${ctx}${portalBase}/bookings" id="splitForm" style="display: grid; gap: 8px;"
                                      data-confirm="Tách khách và các món / dịch vụ đã chọn sang bàn mới? Tất cả vẫn tính chung trong 1 hóa đơn tổng duy nhất.">
                                    <input type="hidden" name="action" value="splitBooking">
                                    <input type="hidden" name="returnTo" value="${rt}">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 6px;">
                                        <label style="font-size: 0.8rem;">Số khách tách sang
                                            <input type="number" name="guestCount" id="splitGuests" min="1" max="${booking.guestCount - 1}" value="${booking.guestCount > 3 ? 2 : 1}" class="form-control" required>
                                            <span class="text-muted" id="splitRemain" style="font-size: 0.76rem;"></span>
                                        </label>
                                        <label style="font-size: 0.8rem;">Tên người đại diện bàn mới (tùy chọn)
                                            <input type="text" name="representativeName" maxlength="100" class="form-control" placeholder="Để trống = tên người đặt">
                                        </label>
                                    </div>
                                    <select name="tableId" id="splitTable" class="form-select" required>
                                        <option value="">-- Bàn tách sang --</option>
                                        <c:forEach var="et" items="${extraTables}">
                                            <option value="${et.tableId}" data-cap="${et.capacity}">Bàn gộp <c:out value="${et.tableNumber}"/> · <c:out value="${et.floorName}"/> · ${et.capacity} chỗ · đang ngồi chung ${booking.guestCount} khách</option>
                                        </c:forEach>
                                        <c:forEach var="ft" items="${freeTables}">
                                            <option value="${ft.tableId}" data-cap="${ft.capacity}">Bàn <c:out value="${ft.tableNumber}"/> · <c:out value="${ft.floorName}"/> · ${ft.capacity} chỗ · trống (0 khách)</option>
                                        </c:forEach>
                                    </select>
                                    <div class="text-muted" id="splitHint" style="font-size: 0.78rem;"></div>
                                    <c:set var="hasExtraLine" value="false"/>
                                    <c:forEach var="ml" items="${menuLines}">
                                        <c:if test="${ml.itemSource == 'EXTRA_ITEM'}">
                                            <c:if test="${not hasExtraLine}"><div style="font-size: 0.8rem; font-weight: 600;">Món gọi thêm chuyển sang bàn mới:</div></c:if>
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
                                        <div class="text-muted" style="font-size: 0.8rem;">Không có món gọi thêm để chia. Món trong combo luôn tính cho bàn gốc.</div>
                                    </c:if>
                                    <c:if test="${not empty bill and (bill.cakeCost > 0 or bill.giftCost > 0)}">
                                        <div style="font-size: 0.8rem; font-weight: 600;">Dịch vụ chuyển theo bàn mới:</div>
                                        <c:if test="${not empty bill and bill.cakeCost > 0}">
                                            <label style="font-size: 0.82rem;"><input type="checkbox" name="moveCake" value="1"> Bánh sự kiện (<fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ) phục vụ ở bàn mới</label>
                                        </c:if>
                                        <c:if test="${not empty bill and bill.giftCost > 0}">
                                            <label style="font-size: 0.82rem;"><input type="checkbox" name="moveGift" value="1"> Hoa &amp; quà (<fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ) trao ở bàn mới</label>
                                        </c:if>
                                    </c:if>
                                    <button type="submit" class="btn btn-outline btn-sm">Tách bàn</button>
                                </form>
                                <script>
                                (function () {
                                    var total = ${booking.guestCount};
                                    var g = document.getElementById('splitGuests'), sel = document.getElementById('splitTable'),
                                        hint = document.getElementById('splitHint'), remain = document.getElementById('splitRemain');
                                    if (!g || !sel) return;
                                    var base = {};
                                    Array.prototype.forEach.call(sel.options, function (o) { base[o.value] = o.text; });
                                    function suggest() {
                                        var n = parseInt(g.value, 10) || 0, best = null;
                                        remain.textContent = n > 0 && n < total ? ('Bàn gốc còn ' + (total - n) + ' khách') : '';
                                        Array.prototype.forEach.call(sel.options, function (o) {
                                            if (!o.value) return;
                                            o.text = base[o.value];
                                            var c = parseInt(o.getAttribute('data-cap'), 10) || 0;
                                            if (c >= n && (!best || c < (parseInt(best.getAttribute('data-cap'), 10) || 0))) best = o;
                                        });
                                        if (best) {
                                            best.text = '★ Gợi ý · ' + base[best.value];
                                            if (!sel.dataset.touched) sel.value = best.value;
                                            hint.textContent = 'Gợi ý bàn vừa đủ chỗ cho ' + n + ' khách: ' + base[best.value] + '.';
                                        } else {
                                            hint.textContent = n > 0 ? 'Không còn bàn trống đủ ' + n + ' chỗ, hãy ghép thêm bàn.' : '';
                                        }
                                    }
                                    sel.addEventListener('change', function () { sel.dataset.touched = '1'; });
                                    g.addEventListener('input', suggest);
                                    suggest();
                                })();
                                </script>
                                </c:otherwise>
                            </c:choose>
                        </div>
                        </details>
                    </div>
                </c:if>
            </div>

            <%-- ============ COT PHAI: thanh toan (tom tat), giao dich, hoan coc. Chi tiet tung khoan nam o trang hoa don ============ --%>
            <div class="bd-col">
                <c:set var="bdCash" value="${0}"/><c:set var="bdTransfer" value="${0}"/><c:set var="bdCashGiven" value="${0}"/><c:set var="bdChange" value="${0}"/>
                <c:forEach var="p" items="${payments}">
                    <c:if test="${p.paymentStatus == 'PAID'}">
                        <c:choose>
                            <c:when test="${p.paymentMethod == 'CASH'}">
                                <c:set var="bdCash" value="${bdCash + p.amount}"/>
                                <c:set var="bdCashGiven" value="${bdCashGiven + (not empty p.cashReceived ? p.cashReceived : p.amount)}"/>
                                <c:set var="bdChange" value="${bdChange + (not empty p.changeAmount ? p.changeAmount : 0)}"/>
                            </c:when>
                            <c:otherwise><c:set var="bdTransfer" value="${bdTransfer + p.amount}"/></c:otherwise>
                        </c:choose>
                    </c:if>
                </c:forEach>
                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-receipt"></i> Thanh toán</h3></div>
                    <div class="card-body bd-pay-sum">
                        <c:if test="${empty bill}"><p class="text-muted mb-0">Chưa có hóa đơn.</p></c:if>
                        <c:if test="${not empty bill}">
                            <c:choose>
                                <c:when test="${isCancelled}">
                                    <div class="flex-between"><span class="text-muted">Khách đã thanh toán</span><strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                                    <c:set var="bdRf" value="${null}"/>
                                    <c:forEach var="rfx" items="${refunds}"><c:set var="bdRf" value="${rfx}"/></c:forEach>
                                    <div class="flex-between" style="color: var(--color-danger);"><span>Nhà hàng giữ lại</span><strong><fmt:formatNumber value="${not empty bdRf ? bdRf.cancellationFee : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                                    <div class="flex-between" style="color: var(--color-success);"><span>Hoàn lại khách</span><strong><fmt:formatNumber value="${not empty bdRf ? bdRf.refundAmount : 0}" type="number" groupingUsed="true"/> đ</strong></div>
                                </c:when>
                                <c:otherwise>
                                    <div class="flex-between" style="font-size: 1.05rem;"><strong>Tổng hóa đơn</strong><strong style="color: var(--color-primary);"><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                                    <div class="flex-between" style="color: var(--color-success);"><span>Khách đã trả</span><strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                                    <c:if test="${bdCash > 0}">
                                        <div class="bd-pay-sub"><span><i class="fa-solid fa-money-bill-wave"></i> Tiền mặt <fmt:formatNumber value="${bdCash}" type="number" groupingUsed="true"/> đ</span><span>khách đưa <fmt:formatNumber value="${bdCashGiven}" type="number" groupingUsed="true"/> đ · thối <fmt:formatNumber value="${bdChange}" type="number" groupingUsed="true"/> đ</span></div>
                                    </c:if>
                                    <c:if test="${bdTransfer > 0}">
                                        <div class="bd-pay-sub"><span><i class="fa-solid fa-building-columns"></i> Chuyển khoản</span><span><fmt:formatNumber value="${bdTransfer}" type="number" groupingUsed="true"/> đ</span></div>
                                    </c:if>
                                    <div class="flex-between"><strong>Còn phải thu</strong><strong style="color: ${bill.remainingAmount > 0 ? '#8A5A00' : 'var(--color-success)'};"><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                                </c:otherwise>
                            </c:choose>
                            <div class="bd-pay-actions">
                                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}" target="_blank" class="btn btn-outline btn-sm">
                                    <i class="fa-solid fa-file-invoice"></i> ${isCancelled ? 'Xem hóa đơn hủy' : 'Xem chi tiết hóa đơn'}
                                </a>
                                <c:set var="anyGroupDue" value="${bill.remainingAmount}"/>
                                <c:forEach var="lk" items="${linkedBookings}"><c:if test="${lk.status != 'CANCELLED'}"><c:set var="anyGroupDue" value="${anyGroupDue + (lk.current ? 0 : lk.remaining)}"/></c:if></c:forEach>
                                <c:if test="${not isCancelled and anyGroupDue > 0}">
                                    <a href="${ctx}${portalBase}/bookings/checkout?id=${booking.bookingId}" class="btn btn-success btn-sm">
                                        <i class="fa-solid fa-cash-register"></i> Thanh toán
                                    </a>
                                </c:if>
                            </div>
                        </c:if>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-money-check-dollar"></i> Giao dịch thanh toán</h3></div>
                    <div class="card-body bd-tx-list">
                        <c:choose>
                            <c:when test="${empty payments}"><p class="text-muted mb-0">Chưa có giao dịch.</p></c:when>
                            <c:otherwise>
                                <c:forEach var="p" items="${payments}">
                                    <div class="bd-tx ${p.paymentStatus == 'FAILED' ? 'is-failed' : ''}">
                                        <span class="bd-tx-icon ${p.paymentMethod == 'CASH' ? 'is-cash' : 'is-bank'}"><i class="fa-solid ${p.paymentMethod == 'CASH' ? 'fa-money-bill-wave' : 'fa-qrcode'}"></i></span>
                                        <div class="bd-tx-main">
                                            <div class="bd-tx-top">
                                                <strong><c:out value="${p.paymentTypeLabel}"/></strong>
                                                <strong class="bd-tx-amt"><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/> đ</strong>
                                            </div>
                                            <div class="bd-tx-note"><c:out value="${p.settleNote}"/></div>
                                            <div class="bd-tx-meta">
                                                <span class="badge ${p.paymentStatus == 'PAID' ? 'badge-success' : (p.paymentStatus == 'FAILED' ? 'badge-danger' : 'badge-warning')}"><c:choose><c:when test="${p.paymentStatus == 'PAID'}">Đã thanh toán</c:when><c:when test="${p.paymentStatus == 'FAILED'}">Đã hủy</c:when><c:when test="${p.paymentStatus == 'PENDING'}">Chờ xác nhận</c:when><c:when test="${p.paymentStatus == 'REFUNDED'}">Đã hoàn</c:when><c:otherwise><c:out value="${p.paymentStatus}"/></c:otherwise></c:choose></span>
                                                <c:if test="${not empty p.paidAtLabel}"><span><c:out value="${p.paidAtLabel}"/></span></c:if>
                                                <c:if test="${not empty p.collectedByName}"><span>Thu ngân: <c:out value="${p.collectedByName}"/></span></c:if>
                                                <code title="Mã giao dịch"><c:out value="${p.transactionCode}"/></code>
                                            </div>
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
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-rotate-left"></i> Phiếu hoàn cọc</h3>
                            <c:if test="${isCancelled}"><span class="badge badge-danger"><c:out value="${booking.cancelTypeLabel}"/></span></c:if></div>
                        <div class="card-body bd-tx-list">
                            <c:forEach var="rf" items="${refunds}">
                                <div style="padding: 10px 12px; background: #FFF5F5; border: 1px solid #F5C2C7; border-radius: 8px; display: grid; gap: 4px;">
                                    <div class="flex-between">
                                        <strong>Phiếu #${rf.refundId}</strong>
                                        <span class="badge ${rf.refundAmount <= 0 ? 'badge-neutral' : (rf.refundStatus == 'PROCESSED' ? 'badge-success' : 'badge-warning')}"><c:choose><c:when test="${rf.refundAmount <= 0}">Không hoàn tiền</c:when><c:when test="${rf.refundStatus == 'PROCESSED'}">Đã hoàn tiền</c:when><c:when test="${rf.refundStatus == 'REJECTED'}">Từ chối</c:when><c:otherwise>Chờ hoàn tiền</c:otherwise></c:choose></span>
                                    </div>
                                    <div>Lý do: <c:out value="${rf.cancellationReason}"/></div>
                                    <div>Giữ lại: <fmt:formatNumber value="${rf.cancellationFee}" type="number" groupingUsed="true"/> đ · Hoàn: <strong><fmt:formatNumber value="${rf.refundAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                                    <c:if test="${not empty booking.cancelledAtLabel}"><div class="text-muted" style="font-size: 0.8rem;">Hủy lúc <c:out value="${booking.cancelledAtLabel}"/><c:if test="${rf.refundAmount > 0 and not empty rf.processedAtLabel}"> · hoàn lúc <c:out value="${rf.processedAtLabel}"/></c:if></div></c:if>
                                </div>
                            </c:forEach>
                        </div>
                    </div>
                </c:if>
            </div>
        </div>

<!-- Admin Cancel Modal -->
<c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
<div id="bdOrderModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 1040px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-utensils" style="color: var(--color-primary);"></i> Gọi thêm món · Bàn <c:out value="${booking.tableNumber}"/></h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}${portalBase}/bookings" id="bdOrderForm">
            <input type="hidden" name="action" value="addMenuItem">
            <input type="hidden" name="returnTo" value="${rt}">
            <input type="hidden" name="bookingId" value="${booking.bookingId}">
            <div class="modal-body" style="padding: 14px 18px;">
                <c:if test="${not empty orderCombos}">
                    <details class="mb-2" id="bdComboBox" style="border: 1px solid var(--color-border); border-radius: 10px; padding: 8px 10px;">
                        <summary style="cursor: pointer; font-weight: 600;"><i class="fa-solid fa-layer-group"></i> Gọi thêm combo (chọn được nhiều combo) <span class="text-muted" id="bdComboSum" style="font-weight: 400;"></span></summary>
                        <div style="display: grid; gap: 6px; margin-top: 8px;">
                            <c:forEach var="cb" items="${orderCombos}">
                                <div style="display: grid; grid-template-columns: minmax(0, 1fr) auto 90px; gap: 8px; align-items: center; font-size: 0.86rem;">
                                    <span><strong><c:out value="${cb.comboName}"/></strong></span>
                                    <span class="text-muted"><fmt:formatNumber value="${cb.effectivePrice}" type="number" groupingUsed="true"/>đ / suất</span>
                                    <span>
                                        <input type="hidden" name="comboId" value="${cb.comboId}">
                                        <input type="number" name="comboQty" min="0" max="20" value="0" class="form-control bd-combo-qty" data-price="${cb.effectivePrice}" aria-label="Số suất combo">
                                    </span>
                                </div>
                            </c:forEach>
                        </div>
                    </details>
                </c:if>
                <div class="menu-picker mp-pos" data-menu-picker data-ctx="${ctx}" id="bdMenuPicker">
                    <div class="mp-head">
                        <div>
                            <label class="form-label mb-0">Thực đơn gọi món &amp; tùy chọn</label>
                            <div class="mp-picked" data-mp-picked>Chưa chọn món nào</div>
                        </div>
                        <div class="mp-search">
                            <i class="fa-solid fa-magnifying-glass"></i>
                            <input type="search" class="form-control" placeholder="Tìm món..." autocomplete="off">
                        </div>
                    </div>
                    <div class="mp-tabs" data-mp-tabs></div>
                    <div class="mp-list" data-mp-list>
                        <c:forEach var="mi" items="${menuItems}">
                            <div class="mp-row" data-name="<c:out value='${mi.itemName}'/>" data-cat="<c:out value='${mi.category}'/>" data-img="<c:out value='${mi.imageUrl}'/>">
                                <span class="mp-name"><c:out value="${mi.itemName}"/><c:if test="${mi.vegetarian}"> <i class="fa-solid fa-leaf mp-veg" title="Món chay"></i></c:if></span>
                                <span class="mp-price"><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</span>
                                <span class="mp-qty">
                                    <input type="hidden" name="menuItemId" value="${mi.itemId}">
                                    <button type="button" class="mp-step" data-step="-1" aria-label="Bớt"><i class="fa-solid fa-minus"></i></button>
                                    <input type="number" name="menuItemQty" min="0" max="50" value="0" class="form-control js-qty" data-price="${mi.unitPrice}" aria-label="Số lượng">
                                    <button type="button" class="mp-step" data-step="1" aria-label="Thêm"><i class="fa-solid fa-plus"></i></button>
                                </span>
                            </div>
                        </c:forEach>
                        <c:if test="${empty menuItems}"><div class="mp-empty">Chưa có món ăn.</div></c:if>
                    </div>
                    <div class="mp-foot">
                        <span style="font-size: 0.84rem;">Cộng thêm: <strong data-mp-total>0 đ</strong></span>
                        <button type="submit" class="btn btn-primary btn-sm" data-mp-submit disabled><i class="fa-solid fa-plus"></i> Gọi các món đã chọn</button>
                    </div>
                </div>
            </div>
        </form>
    </div>
</div>
<script src="${ctx}/assets/js/menu-picker.js?v=20261215l"></script>
<script>
function openBdOrderModal() {
    var picker = document.getElementById('bdMenuPicker');
    if (window.MenuPicker) window.MenuPicker.init();
    if (picker) {
        picker.querySelectorAll('.js-qty').forEach(function (inp) {
            inp.value = '0';
            inp.dispatchEvent(new Event('input', { bubbles: true }));
        });
        picker.querySelectorAll('.mp-opt-note').forEach(function (n) { n.value = ''; });
        picker.querySelectorAll('.mp-opt-chip.is-on').forEach(function (c) { c.classList.remove('is-on'); });
    }
    document.querySelectorAll('#bdOrderForm .bd-combo-qty').forEach(function (inp) { inp.value = '0'; });
    bdSyncCombos();
    App.openModal('bdOrderModal');
}
// Combo goi them: bat nut gui khi co combo (ke ca chua chon mon le), hien tong tien combo
function bdSyncCombos() {
    var form = document.getElementById('bdOrderForm');
    if (!form) return;
    var n = 0, sum = 0;
    form.querySelectorAll('.bd-combo-qty').forEach(function (inp) {
        var q = Math.max(0, parseInt(inp.value, 10) || 0);
        n += q;
        sum += q * (Number(inp.getAttribute('data-price')) || 0);
    });
    var dishes = 0;
    form.querySelectorAll('#bdMenuPicker .js-qty').forEach(function (inp) { dishes += Math.max(0, parseInt(inp.value, 10) || 0); });
    var btn = form.querySelector('[data-mp-submit]');
    if (btn) btn.disabled = dishes === 0 && n === 0;
    var lbl = document.getElementById('bdComboSum');
    if (lbl) lbl.textContent = n ? '· ' + n + ' suất, ' + sum.toLocaleString('vi-VN') + ' đ' : '';
}
(function () {
    var form = document.getElementById('bdOrderForm');
    if (form) { form.addEventListener('input', bdSyncCombos); form.addEventListener('click', function () { setTimeout(bdSyncCombos, 0); }); }
})();
</script>
</c:if>

<c:if test="${hasExtraServicesModal}">
<div id="bdAddSvcModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 980px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-circle-plus" style="color: var(--color-primary);"></i> Gọi thêm dịch vụ · Bàn <c:out value="${booking.tableNumber}"/></h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}${portalBase}/bookings" id="bdAddSvc"
              data-confirm="Thêm dịch vụ đã chọn vào đơn ${fn:escapeXml(booking.bookingCode)}? Tiền sẽ cộng vào hóa đơn, thu khi khách thanh toán.">
            <input type="hidden" name="action" value="addServices">
            <input type="hidden" name="returnTo" value="${rt}">
            <input type="hidden" name="bookingId" value="${booking.bookingId}">
            <div class="modal-body bd-addsvc" style="display: grid; gap: 14px; max-height: 76vh; overflow-y: auto;">
                <c:if test="${canAddCake}">
                    <div class="bd-addsvc-row">
                        <label class="form-label"><i class="fa-solid fa-cake-candles"></i> Bánh</label>
                        <select name="cakeId" class="form-select" data-addsvc data-card-picker data-ctx="${ctx}" data-icon="fa-cake-candles" data-none="Không thêm bánh">
                            <option value="">Không thêm bánh</option>
                            <c:forEach var="ac" items="${addCakes}">
                                <option value="${ac.cakeId}" data-price="${ac.basePrice}" data-img="<c:out value='${ac.imageUrl}'/>"><c:out value="${ac.cakeName}"/> · <fmt:formatNumber value="${ac.basePrice}" type="number" groupingUsed="true"/>đ</option>
                            </c:forEach>
                        </select>
                        <input type="text" name="cakeWrittenText" class="form-control mt-2" maxlength="100" placeholder="Chữ viết trên bánh (không bắt buộc)">
                    </div>
                </c:if>
                <c:if test="${canAddGift}">
                    <div class="bd-addsvc-row">
                        <label class="form-label"><i class="fa-solid fa-gift"></i> Hoa &amp; quà</label>
                        <select name="giftId" class="form-select" data-addsvc data-card-picker data-ctx="${ctx}" data-icon="fa-gift" data-none="Không thêm hoa / quà">
                            <option value="">Không thêm quà</option>
                            <c:forEach var="ag" items="${addGifts}">
                                <option value="${ag.giftId}" data-price="${ag.price}" data-img="<c:out value='${ag.imageUrl}'/>"><c:out value="${ag.giftName}"/> · <fmt:formatNumber value="${ag.price}" type="number" groupingUsed="true"/>đ</option>
                            </c:forEach>
                        </select>
                        <input type="text" name="giftCardMessage" class="form-control mt-2" maxlength="200" placeholder="Lời nhắn trên thiệp (không bắt buộc)">
                    </div>
                </c:if>
                <c:if test="${canAddDecor}">
                    <div class="bd-addsvc-row">
                        <label class="form-label"><i class="fa-solid fa-wand-magic-sparkles"></i> Chủ đề &amp; Kiểu bày bàn</label>
                        <select name="themeId" class="form-select" data-addsvc data-card-picker data-ctx="${ctx}" data-icon="fa-wand-magic-sparkles" data-none="Không thêm chủ đề">
                            <option value="">Không thêm chủ đề</option>
                            <c:forEach var="at" items="${addThemes}">
                                <option value="${at.themeId}" data-price="${at.basePrice}" data-img="<c:out value='${at.coverImageUrl}'/>"><c:out value="${at.themeName}"/> · <fmt:formatNumber value="${at.basePrice}" type="number" groupingUsed="true"/>đ</option>
                            </c:forEach>
                        </select>
                        <div class="mt-2">
                            <select name="decorStyleId" class="form-select" data-addsvc data-card-picker data-ctx="${ctx}" data-icon="fa-chair" data-none="Không thêm kiểu bày bàn">
                                <option value="">Không thêm kiểu bày bàn</option>
                                <c:forEach var="ad" items="${addDecorStyles}">
                                    <option value="${ad.styleId}" data-price="${ad.surchargePrice}" data-img="<c:out value='${ad.previewImageUrl}'/>"><c:out value="${ad.styleName}"/> · +<fmt:formatNumber value="${ad.surchargePrice}" type="number" groupingUsed="true"/>đ</option>
                                </c:forEach>
                            </select>
                        </div>
                        <input type="text" name="decorText" class="form-control mt-2" maxlength="200" placeholder="Lời chúc / chữ trang trí (không bắt buộc)">
                    </div>
                </c:if>
            </div>
            <div class="modal-footer flex-between" style="width: 100%;">
                <span>Cộng thêm: <strong id="bdAddSvcTotal">0 đ</strong></span>
                <div class="flex gap-sm">
                    <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                    <button type="submit" class="btn btn-primary btn-sm" id="bdAddSvcBtn" disabled><i class="fa-solid fa-plus"></i> Thêm vào đơn</button>
                </div>
            </div>
        </form>
    </div>
</div>
<script>
(function () {
    var f = document.getElementById('bdAddSvc');
    if (!f) return;
    var out = document.getElementById('bdAddSvcTotal'), btn = document.getElementById('bdAddSvcBtn');
    function calc() {
        var sum = 0, any = false;
        f.querySelectorAll('select[data-addsvc]').forEach(function (s) {
            var o = s.options[s.selectedIndex];
            if (o && o.value) { any = true; sum += parseFloat(o.getAttribute('data-price') || '0') || 0; }
        });
        out.textContent = Math.round(sum).toLocaleString('vi-VN') + ' đ';
        btn.disabled = !any;
    }
    f.addEventListener('change', calc);
    calc();
})();
</script>
</c:if>

<c:if test="${booking.modifiable and portal == 'admin'}">
<div id="adminCancelModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0" style="color: var(--color-danger);">Hủy đơn đặt bàn &amp; tạo phiếu hoàn cọc</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}${portalBase}/bookings"
              data-confirm="HỦY đơn ${bkRef}, giải phóng bàn và tạo phiếu hoàn cọc? Thao tác này không thể hoàn tác.">
            <input type="hidden" name="action" value="cancelWithRefund">
            <input type="hidden" name="returnTo" value="${rt}">
            <input type="hidden" name="bookingId" value="${booking.bookingId}">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Bên hủy đơn <span class="required">*</span></label>
                    <label style="display: flex; gap: 6px; align-items: flex-start; font-size: 0.88rem; margin-bottom: 4px;">
                        <input type="radio" name="cancelSide" value="CUSTOMER" checked> <span>Khách yêu cầu hủy: hoàn cọc theo chính sách (hủy muộn có thể mất cọc)</span></label>
                    <label style="display: flex; gap: 6px; align-items: flex-start; font-size: 0.88rem;">
                        <input type="radio" name="cancelSide" value="RESTAURANT"> <span>Nhà hàng hủy (sự cố, hết bàn, sai sót...): <strong>hoàn 100%</strong> số khách đã trả</span></label>
                </div>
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

<script>
/* Dong ho thoi gian dung bua: cap nhat "Da ngoi / Con lai / Qua gio" moi 30 giay (phi tinh lai o may chu khi tai trang / thanh toan / hoan tat) */
(function () {
    const box = document.getElementById('bdStay');
    if (!box || box.dataset.live !== 'true') return;
    const checkIn = new Date(box.dataset.checkin);
    const booked = Number(box.dataset.booked) || 0;
    const grace = Number(box.dataset.grace) || 0;
    const label = (m) => { const h = Math.floor(m / 60), r = m % 60; return h ? h + ' giờ' + (r ? ' ' + r + ' phút' : '') : r + ' phút'; };
    function tick() {
        const stayed = Math.max(0, Math.floor((Date.now() - checkIn.getTime()) / 60000));
        const over = stayed - booked;
        document.getElementById('bdStayElapsed').textContent = label(stayed);
        document.getElementById('bdStayLeftLabel').textContent = over > 0 ? 'Quá giờ' : 'Còn lại';
        const left = document.getElementById('bdStayLeft');
        left.textContent = label(Math.abs(over));
        left.classList.toggle('is-over', over > 0);
        box.classList.toggle('is-over', over > 0);
        document.getElementById('bdStayBar').style.width = (booked > 0 ? Math.min(100, stayed * 100 / booked) : 0) + '%';
        // Vua vuot muc an han ma phi tren trang chua cap nhat -> nhac tai lai
        const rl = document.getElementById('bdStayReload');
        if (rl) rl.hidden = !(over > grace);
    }
    tick();
    if (window.__bdStayTimer) clearInterval(window.__bdStayTimer);
    window.__bdStayTimer = setInterval(tick, 30000);
})();
</script>
    </main>
</div>
<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
