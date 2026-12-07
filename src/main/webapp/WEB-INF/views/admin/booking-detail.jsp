<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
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
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-print"></i> In hóa đơn
                </a>
                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}&download=pdf" target="_blank" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-file-pdf"></i> Tải PDF
                </a>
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
                                <c:when test="${isCancelled}"><span class="badge badge-danger"><i class="fa-solid fa-ban"></i> Đã hủy</span></c:when>
                                <c:when test="${booking.awaitingDeposit}"><span class="badge badge-warning"><i class="fa-solid fa-hourglass-half"></i> Chờ cọc</span></c:when>
                                <c:otherwise><span class="badge badge-warning"><i class="fa-regular fa-clock"></i> Chờ xác nhận</span></c:otherwise>
                            </c:choose>
                        </div>
                        <div class="bd-facts">
                            <span><i class="fa-regular fa-user"></i> <strong><c:out value="${booking.bookerName}"/></strong></span>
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

                <%-- ============ Thoi gian dung bua: vao ban luc nao, het gio luc nao, da ngoi bao lau, phu phi qua gio ============ --%>
                <c:if test="${not empty stayInfo}">
                    <c:set var="stayOver" value="${stayInfo.overMinutes > 0}"/>
                    <c:set var="stayCharged" value="${stayInfo.extraFee > 0}"/>
                    <div class="bd-stay ${stayCharged ? 'is-charged' : (stayOver ? 'is-over' : '')}" id="bdStay"
                         data-live="${stayInfo.live}" data-checkin="${stayInfo.checkInIso}" data-booked="${stayInfo.bookedMinutes}"
                         data-grace="${stayInfo.graceMinutes}">
                        <div class="bd-stay-title"><i class="fa-regular fa-clock"></i> Thời gian dùng bữa
                            <c:if test="${stayInfo.live}"><span class="bd-stay-live"><span></span> Đang tính giờ</span></c:if>
                        </div>
                        <div class="bd-stay-grid">
                            <div><span>Vào bàn lúc</span><strong>${stayInfo.checkInText}</strong></div>
                            <div><span>Thời gian đã đặt</span><strong>${stayInfo.bookedLabel}</strong></div>
                            <div><span>Hết giờ dự kiến</span><strong>${stayInfo.plannedEndText}</strong></div>
                            <div><span>${stayInfo.live ? 'Đã ngồi' : 'Tổng thời gian ngồi'}</span><strong id="bdStayElapsed">${stayInfo.stayedLabel}</strong>
                                <c:if test="${not stayInfo.live and not empty stayInfo.endText}"><small>Rời bàn ${stayInfo.endText}</small></c:if></div>
                            <div><span id="bdStayLeftLabel">${stayOver ? 'Quá giờ' : 'Còn lại'}</span>
                                <strong id="bdStayLeft" class="${stayOver ? 'is-over' : ''}">${stayOver ? stayInfo.overLabel : stayInfo.remainingLabel}</strong></div>
                            <div><span>Phụ phí quá giờ</span><strong class="${stayCharged ? 'is-over' : ''}"><fmt:formatNumber value="${stayInfo.extraFee}" type="number" groupingUsed="true"/> đ</strong></div>
                        </div>
                        <div class="bd-stay-bar"><span id="bdStayBar" style="width: ${stayInfo.bookedMinutes > 0 ? (stayInfo.stayedMinutes * 100 / stayInfo.bookedMinutes > 100 ? 100 : stayInfo.stayedMinutes * 100 / stayInfo.bookedMinutes) : 0}%;"></span></div>
                        <div class="bd-stay-rule">
                            <i class="fa-solid fa-circle-info"></i>
                            Ngồi quá giờ đã đặt hơn <strong>${stayInfo.graceMinutes} phút</strong> (và quá ${stayInfo.freeStayHours} giờ miễn phí) sẽ tính phụ phí
                            <strong><fmt:formatNumber value="${stayInfo.extraHourFee / 2}" type="number" groupingUsed="true" maxFractionDigits="0"/> đ mỗi 30 phút</strong>
                            (<fmt:formatNumber value="${stayInfo.extraHourFee}" type="number" groupingUsed="true"/> đ/giờ, chưa đủ 30 phút tính tròn 30 phút), tự cộng vào hóa đơn.
                            <c:if test="${stayInfo.live}"><span id="bdStayReload" hidden> · <a href="javascript:location.reload()">Tải lại để cập nhật phí</a></span></c:if>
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
                                <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${portal}" target="_blank" style="font-weight: 700;">In hóa đơn chi tiết</a></div>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>
        </div>

        <div class="bd-grid">
            <%-- ============ COT TRAI: thong tin khach, dich vu da dat, phuc vu tai ban ============ --%>
            <div class="bd-col">
                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-regular fa-address-card"></i> Thông tin khách &amp; đặt bàn</h3></div>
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

                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-gift"></i> Dịch vụ khách đã đặt</h3></div>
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

                <%-- Goi them banh / hoa & qua / trang tri khi don da xac nhan hoac khach dang ngoi: cong thang vao hoa don --%>
                <c:set var="canAddCake" value="${empty linkedServices.cake and not empty addCakes}"/>
                <c:set var="canAddGift" value="${empty linkedServices.gift and not empty addGifts}"/>
                <c:set var="canAddDecor" value="${empty linkedServices.decor and (not empty addThemes or not empty addDecorStyles)}"/>
                <c:if test="${isServiceOpen and (canAddCake or canAddGift or canAddDecor)}">
                    <div class="card">
                        <details class="bd-collapse" ${isArrived ? 'open' : ''}><summary class="card-header"><h3 class="mb-0"><i class="fa-solid fa-circle-plus"></i> Gọi thêm dịch vụ</h3><span class="text-muted" style="font-size: 0.78rem;">Bánh, hoa &amp; quà, trang trí · cộng vào hóa đơn <i class="fa-solid fa-chevron-down"></i></span></summary>
                        <form method="post" action="${ctx}${portalBase}/bookings" class="card-body bd-addsvc" id="bdAddSvc"
                              data-confirm="Thêm dịch vụ đã chọn vào đơn ${fn:escapeXml(booking.bookingCode)}? Tiền sẽ cộng vào hóa đơn, thu khi khách thanh toán.">
                            <input type="hidden" name="action" value="addServices">
                            <input type="hidden" name="returnTo" value="${rt}">
                            <input type="hidden" name="bookingId" value="${booking.bookingId}">
                            <c:if test="${canAddCake}">
                                <div class="bd-addsvc-row">
                                    <label class="form-label"><i class="fa-solid fa-cake-candles"></i> Bánh</label>
                                    <select name="cakeId" class="form-select" data-addsvc>
                                        <option value="">Không thêm bánh</option>
                                        <c:forEach var="ac" items="${addCakes}">
                                            <option value="${ac.cakeId}" data-price="${ac.basePrice}"><c:out value="${ac.cakeName}"/> · <fmt:formatNumber value="${ac.basePrice}" type="number" groupingUsed="true"/>đ</option>
                                        </c:forEach>
                                    </select>
                                    <input type="text" name="cakeWrittenText" class="form-control" maxlength="100" placeholder="Chữ viết trên bánh (không bắt buộc)">
                                </div>
                            </c:if>
                            <c:if test="${canAddGift}">
                                <div class="bd-addsvc-row">
                                    <label class="form-label"><i class="fa-solid fa-gift"></i> Hoa &amp; quà</label>
                                    <select name="giftId" class="form-select" data-addsvc>
                                        <option value="">Không thêm quà</option>
                                        <c:forEach var="ag" items="${addGifts}">
                                            <option value="${ag.giftId}" data-price="${ag.price}"><c:out value="${ag.giftName}"/> · <fmt:formatNumber value="${ag.price}" type="number" groupingUsed="true"/>đ</option>
                                        </c:forEach>
                                    </select>
                                    <input type="text" name="giftCardMessage" class="form-control" maxlength="200" placeholder="Lời nhắn trên thiệp (không bắt buộc)">
                                </div>
                            </c:if>
                            <c:if test="${canAddDecor}">
                                <div class="bd-addsvc-row">
                                    <label class="form-label"><i class="fa-solid fa-wand-magic-sparkles"></i> Trang trí</label>
                                    <select name="themeId" class="form-select" data-addsvc>
                                        <option value="">Không thêm chủ đề</option>
                                        <c:forEach var="at" items="${addThemes}">
                                            <option value="${at.themeId}" data-price="${at.basePrice}"><c:out value="${at.themeName}"/> · <fmt:formatNumber value="${at.basePrice}" type="number" groupingUsed="true"/>đ</option>
                                        </c:forEach>
                                    </select>
                                    <select name="decorStyleId" class="form-select" data-addsvc>
                                        <option value="">Không thêm kiểu bày bàn</option>
                                        <c:forEach var="ad" items="${addDecorStyles}">
                                            <option value="${ad.styleId}" data-price="${ad.surchargePrice}"><c:out value="${ad.styleName}"/> · +<fmt:formatNumber value="${ad.surchargePrice}" type="number" groupingUsed="true"/>đ</option>
                                        </c:forEach>
                                    </select>
                                    <input type="text" name="decorText" class="form-control" maxlength="200" placeholder="Lời chúc / chữ trang trí (không bắt buộc)">
                                </div>
                            </c:if>
                            <div class="bd-addsvc-foot">
                                <span>Cộng thêm vào hóa đơn: <strong id="bdAddSvcTotal">0 đ</strong></span>
                                <button type="submit" class="btn btn-primary btn-sm" id="bdAddSvcBtn" disabled><i class="fa-solid fa-plus"></i> Thêm vào đơn</button>
                            </div>
                            <p class="text-muted mb-0" style="font-size: 0.76rem;"><i class="fa-solid fa-circle-info"></i>
                                Mỗi đơn có 1 bánh, 1 phần hoa &amp; quà, 1 gói trang trí; loại nào đơn đã có thì không hiện ở đây.
                                Dịch vụ mới sẽ hiện trong "Tiến độ lên dịch vụ" để nhân viên chuẩn bị và lên cho khách.</p>
                        </form>
                        </details>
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
                            <c:choose>
                                <c:when test="${booking.bookingStatus == 'PENDING'}">
                                    <div class="svc-note"><i class="fa-solid fa-lock"></i> Đơn chưa được xác nhận, chưa thể chuẩn bị hay lên dịch vụ.</div>
                                </c:when>
                                <c:when test="${booking.bookingStatus == 'CONFIRMED'}">
                                    <div class="svc-note"><i class="fa-solid fa-hourglass-half"></i> <strong>Chờ khách check-in mới lên đồ.</strong>
                                        Trước giờ hẹn chỉ đánh dấu <em>chuẩn bị trước</em> (trang trí bàn, bánh, hoa &amp; quà...).</div>
                                </c:when>
                            </c:choose>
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
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-utensils"></i> Món đã gọi</h3><span class="text-muted" style="font-size: 0.78rem;">Gọi thêm món tại bàn</span></div>
                        <div class="card-body" style="display: grid; gap: 8px; font-size: 0.86rem;">
                            <c:if test="${empty menuLines}"><p class="text-muted mb-0">Chưa gọi món.</p></c:if>
                            <c:forEach var="ml" items="${menuLines}">
                                <c:set var="mlEditable" value="${ml.itemSource == 'EXTRA_ITEM' and ml.prepStatus == 'PENDING' and isServiceOpen}"/>
                                <c:set var="mlName" value="${fn:escapeXml(ml.itemName)}"/>
                                <div class="ml-row">
                                    <span class="ml-name">
                                        <c:if test="${not mlEditable}"><strong>${ml.quantity} ×</strong></c:if>
                                        <c:out value="${ml.itemName}"/>
                                        <c:if test="${ml.itemSource != 'EXTRA_ITEM'}"><span class="badge badge-info ml-tag" title="Món nằm trong Combo, không sửa / hủy riêng">Thuộc Combo</span></c:if>
                                        <c:if test="${ml.prepStatus != 'PENDING'}"><span class="badge badge-success ml-tag" title="Bếp đã nhận / đã làm món này, không thể sửa số lượng hay hủy">Đã lên bếp</span></c:if>
                                    </span>
                                    <span class="ml-actions">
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
                                        <strong><fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> đ</strong>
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
                                    </span>
                                </div>
                            </c:forEach>
                            <c:if test="${not empty menuLines and isServiceOpen}">
                                <div class="text-muted" style="font-size: 0.76rem;">
                                    <i class="fa-solid fa-circle-info"></i> <strong>−/+</strong> đổi từng phần · <strong>×</strong> hủy cả dòng món. Chỉ sửa được món gọi thêm chưa lên bếp.
                                    Gọi trùng món chưa lên bếp sẽ tự cộng dồn số lượng.
                                </div>
                            </c:if>
                            <c:if test="${booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED'}">
                                <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; grid-template-columns: 1fr 70px auto; gap: 6px; margin-top: 6px;">
                                    <input type="hidden" name="action" value="addMenuItem">
                                    <input type="hidden" name="returnTo" value="${rt}">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <select name="itemId" class="form-select" required>
                                        <option value="">-- Chọn món --</option>
                                        <c:forEach var="cg" items="APPETIZER:Khai vị,MAIN_COURSE:Món chính,DESSERT:Tráng miệng,DRINK:Đồ uống,WINE:Rượu vang">
                                            <c:set var="cgKey" value="${fn:substringBefore(cg, ':')}"/>
                                            <c:set var="cgHas" value="false"/>
                                            <c:forEach var="mi" items="${menuItems}"><c:if test="${mi.category == cgKey}"><c:set var="cgHas" value="true"/></c:if></c:forEach>
                                            <c:if test="${cgHas}">
                                                <optgroup label="${fn:substringAfter(cg, ':')}">
                                                    <c:forEach var="mi" items="${menuItems}"><c:if test="${mi.category == cgKey}">
                                                        <option value="${mi.itemId}"><c:out value="${mi.itemName}"/> · <fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</option>
                                                    </c:if></c:forEach>
                                                </optgroup>
                                            </c:if>
                                        </c:forEach>
                                        <c:forEach var="mi" items="${menuItems}">
                                            <c:if test="${not fn:contains('APPETIZER,MAIN_COURSE,DESSERT,DRINK,WINE', mi.category)}">
                                                <option value="${mi.itemId}"><c:out value="${mi.itemName}"/> · <fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</option>
                                            </c:if>
                                        </c:forEach>
                                    </select>
                                    <input type="number" name="quantity" min="1" max="50" value="1" class="form-control">
                                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-plus"></i> Gọi</button>
                                </form>
                            </c:if>
                        </div>
                    </div>
                </c:if>

                <c:if test="${(booking.bookingStatus == 'CONFIRMED' or booking.bookingStatus == 'ARRIVED')}">
                    <div class="card" id="table-ops">
                        <details class="bd-collapse"><summary class="card-header"><h3 class="mb-0"><i class="fa-solid fa-object-group"></i> Gộp / tách bàn</h3><span class="text-muted" style="font-size: 0.78rem;">Khách đông hơn hoặc muốn tách hóa đơn · bấm để mở <i class="fa-solid fa-chevron-down"></i></span></summary>
                        <div class="card-body" style="display: grid; gap: 14px; font-size: 0.86rem;">
                            <c:forEach var="et" items="${extraTables}">
                                <form method="post" action="${ctx}${portalBase}/bookings" class="flex-between" style="gap: 8px;"
                                      onsubmit="return confirm('Trả lại bàn ${et.tableNumber}? Phụ phí bàn sẽ bị trừ khỏi hóa đơn.');">
                                    <input type="hidden" name="action" value="removeExtraTable">
                                    <input type="hidden" name="returnTo" value="${rt}">
                                    <input type="hidden" name="bookingId" value="${booking.bookingId}">
                                    <input type="hidden" name="tableId" value="${et.tableId}">
                                    <span>Bàn gộp <strong><c:out value="${et.tableNumber}"/></strong> · <c:out value="${et.floorName}"/> · phụ phí <fmt:formatNumber value="${et.surcharge}" type="number" groupingUsed="true"/> đ</span>
                                    <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Trả bàn</button>
                                </form>
                            </c:forEach>

                            <form method="post" action="${ctx}${portalBase}/bookings" style="display: grid; gap: 6px;"
                                  data-confirm="Gộp thêm bàn đã chọn vào đơn ${bkRef}? Phụ phí bàn sẽ được cộng vào hóa đơn.">
                                <input type="hidden" name="action" value="addExtraTable">
                                <input type="hidden" name="returnTo" value="${rt}">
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
                                <input type="hidden" name="returnTo" value="${rt}">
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
                                    <input type="hidden" name="returnTo" value="${rt}">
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
                        </details>
                    </div>
                </c:if>
            </div>

            <%-- ============ COT PHAI: hoa don, giao dich, hoan coc ============ --%>
            <div class="bd-col">
                <div class="card">
                    <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-receipt"></i> Hóa đơn</h3></div>
                    <div class="card-body" style="display: grid; gap: 7px; font-size: 0.9rem;">
                        <c:if test="${empty bill}"><p class="text-muted mb-0">Chưa có hóa đơn.</p></c:if>
                        <c:if test="${not empty bill}">
                            <c:set var="stayFee" value="${not empty stayInfo and stayInfo.extraFee > 0 ? stayInfo.extraFee : 0}"/>
                            <div class="flex-between"><span class="text-muted">Phụ thu bàn</span><strong><fmt:formatNumber value="${bill.tableSurcharge - stayFee}" type="number" groupingUsed="true"/> đ</strong></div>
                            <c:if test="${stayFee > 0}"><div class="flex-between" style="color: #B45309;"><span>Phụ phí ngồi quá giờ (${stayInfo.overLabel})</span><strong><fmt:formatNumber value="${stayFee}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                            <c:if test="${bill.menuCost > 0}"><div class="flex-between"><span class="text-muted">Thực đơn &amp; món gọi thêm</span><strong><fmt:formatNumber value="${bill.menuCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                            <c:if test="${bill.decorCost > 0}"><div class="flex-between"><span class="text-muted">Trang trí</span><strong><fmt:formatNumber value="${bill.decorCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                            <c:if test="${bill.cakeCost > 0}"><div class="flex-between"><span class="text-muted">Bánh</span><strong><fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                            <c:if test="${bill.giftCost > 0}"><div class="flex-between"><span class="text-muted">Hoa &amp; quà</span><strong><fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                            <c:if test="${bill.photographyCost > 0}"><div class="flex-between"><span class="text-muted">Chụp ảnh / quay phim</span><strong><fmt:formatNumber value="${bill.photographyCost}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                            <c:if test="${bill.discountAmount > 0}"><div class="flex-between" style="color: var(--color-success);"><span>Giảm giá</span><strong>-<fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</strong></div></c:if>
                            <hr style="border: 0; border-top: 1px dashed var(--color-border); margin: 4px 0;">
                            <div class="flex-between" style="font-size: 1.08rem;"><strong>Tổng cộng</strong><strong style="color: var(--color-primary);"><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between" style="color: var(--color-success);"><span>Đã thu</span><strong><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                            <div class="flex-between"><strong>Còn phải thu</strong><strong style="color: #8A5A00;"><fmt:formatNumber value="${isCancelled ? 0 : bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                            <c:if test="${not isCancelled and bill.remainingAmount > 0}">
                                <a href="${ctx}${portalBase}/bookings/checkout?id=${booking.bookingId}" class="btn btn-success w-full mt-1">
                                    <i class="fa-solid fa-cash-register"></i> Thanh toán
                                </a>
                            </c:if>
                        </c:if>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Giao dịch thanh toán</h3></div>
                    <div class="card-body" style="display: grid; gap: 8px; font-size: 0.84rem;">
                        <c:choose>
                            <c:when test="${empty payments}"><p class="text-muted mb-0">Chưa có giao dịch.</p></c:when>
                            <c:otherwise>
                                <c:forEach var="p" items="${payments}">
                                    <div style="padding: 8px 10px; border: 1px solid var(--color-border); border-radius: 8px;">
                                        <div class="flex-between">
                                            <strong><c:out value="${p.paymentMethodLabel}"/> · <c:out value="${p.paymentTypeLabel}"/></strong>
                                            <span class="badge ${p.paymentStatus == 'PAID' ? 'badge-success' : (p.paymentStatus == 'FAILED' ? 'badge-danger' : 'badge-warning')}"><c:choose><c:when test="${p.paymentStatus == 'PAID'}">Đã thanh toán</c:when><c:when test="${p.paymentStatus == 'FAILED'}">Thất bại</c:when><c:when test="${p.paymentStatus == 'PENDING'}">Chờ xác nhận</c:when><c:otherwise><c:out value="${p.paymentStatus}"/></c:otherwise></c:choose></span>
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
                                        <span class="badge ${rf.refundStatus == 'PROCESSED' ? 'badge-success' : 'badge-warning'}"><c:choose><c:when test="${rf.refundStatus == 'PROCESSED'}">Đã hoàn tiền</c:when><c:when test="${rf.refundStatus == 'REJECTED'}">Từ chối</c:when><c:when test="${rf.refundStatus == 'PENDING'}">Chờ xử lý</c:when><c:otherwise><c:out value="${rf.refundStatus}"/></c:otherwise></c:choose></span>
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
    setInterval(tick, 30000);
})();
</script>
<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
