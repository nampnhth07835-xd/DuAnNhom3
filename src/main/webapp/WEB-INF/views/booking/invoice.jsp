<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <c:set var="ctx" value="${pageContext.request.contextPath}"/>
    <title><c:out value="${pageTitle}"/></title>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
    <style>
        body { font-family: 'Segoe UI', Arial, sans-serif; color: #222; background: #F7F4F2; margin: 0; padding: 24px; }
        .invoice-sheet { max-width: 820px; margin: 0 auto; background: #FFF; padding: 36px 40px; border-radius: 14px; box-shadow: 0 12px 32px rgba(58,13,29,0.08); }
        .inv-header { display: flex; justify-content: space-between; align-items: flex-start; border-bottom: 2px solid #7B1E3B; padding-bottom: 18px; margin-bottom: 22px; }
        .inv-brand { font-size: 1.6rem; font-weight: 800; color: #7B1E3B; letter-spacing: 0.5px; }
        .inv-meta { text-align: right; font-size: 0.9rem; line-height: 1.5; }
        .inv-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 18px; margin-bottom: 22px; font-size: 0.92rem; }
        .inv-box { background: #FAF7F5; padding: 14px 16px; border-radius: 10px; border: 1px solid #ECE2DD; }
        table { width: 100%; border-collapse: collapse; margin-bottom: 18px; font-size: 0.92rem; }
        th, td { padding: 10px 12px; border-bottom: 1px solid #EAE2DE; text-align: left; }
        th { background: #FAF3F5; color: #5C162C; font-weight: 700; }
        .num { text-align: right; white-space: nowrap; }
        .totals { max-width: 360px; margin-left: auto; font-size: 0.95rem; }
        .totals-row { display: flex; justify-content: space-between; padding: 6px 0; }
        .inv-staff { margin: -8px 0 20px; padding: 10px 14px; border-radius: 10px; background: #F6F8FB; border: 1px solid #E3E8F0; font-size: 0.9rem; display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }
        .muted { color: #8A7F7B; font-size: 0.85em; }
        .inv-done { margin-left: auto; color: #1A7F37; font-weight: 700; font-size: 0.85rem; }
        .inv-cancel { border: 2px solid #F5C2C7; background: #FFF7F7; border-radius: 12px; padding: 16px 18px; margin-bottom: 22px; font-size: 0.92rem; page-break-inside: avoid; }
        .inv-cancel h4 { margin: 0 0 10px; color: #B42318; font-size: 1.02rem; }
        .inv-cancel-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 4px 24px; }
        .inv-cancel-grid > div { display: flex; justify-content: space-between; gap: 10px; border-bottom: 1px dashed #F0D5D8; padding: 5px 0; }
        .inv-cancel-grid > div.full { grid-column: 1 / -1; display: block; }
        .inv-cancel-policy { margin-top: 10px; color: #6B5B57; font-size: 0.82rem; line-height: 1.6; }
        .pay-detail { font-size: 0.84rem; color: #555; }
        .totals-grand { border-top: 2px solid #7B1E3B; margin-top: 6px; padding-top: 10px; font-size: 1.2rem; font-weight: 800; color: #7B1E3B; }
        .print-bar { max-width: 820px; margin: 0 auto 14px; display: flex; justify-content: space-between; }
        .btn-p { padding: 9px 16px; border-radius: 8px; border: 1px solid #7B1E3B; background: #7B1E3B; color: #FFF; font-weight: 600; cursor: pointer; text-decoration: none; font-size: 0.9rem; }
        .btn-p.outline { background: #FFF; color: #7B1E3B; }
        .btn-p[disabled] { opacity: .65; cursor: wait; }
        .print-actions { display: flex; gap: 8px; flex-wrap: wrap; }
        /* Che do xuat PDF: bo bong / bo goc cho trang A4 gon gang */
        .invoice-sheet.pdf-mode { box-shadow: none; border-radius: 0; max-width: none; padding: 18px 22px; }
        .invoice-sheet.pdf-mode tr, .invoice-sheet.pdf-mode .inv-box, .invoice-sheet.pdf-mode .totals { page-break-inside: avoid; }
        @media print {
            body { background: #FFF; padding: 0; }
            .print-bar { display: none; }
            .invoice-sheet { box-shadow: none; padding: 12px; border-radius: 0; }
        }
    </style>
</head>
<body>
<div class="print-bar">
    <%-- Mo tu cong nhan vien / admin (?portal=staff|admin) thi quay ve chi tiet don cua cong do, khong ve trang khach --%>
    <c:choose>
        <c:when test="${param.portal == 'staff'}"><c:set var="backUrl" value="${ctx}/staff/bookings/detail?id=${booking.bookingId}"/></c:when>
        <c:when test="${param.portal == 'admin'}"><c:set var="backUrl" value="${ctx}/admin/bookings/detail?id=${booking.bookingId}"/></c:when>
        <c:otherwise><c:set var="backUrl" value="${ctx}/booking/detail?id=${booking.bookingId}"/></c:otherwise>
    </c:choose>
    <a href="${backUrl}" class="btn-p outline">
        <i class="fa-solid fa-arrow-left"></i> Quay lại chi tiết đơn
    </a>
    <div class="print-actions">
        <button type="button" class="btn-p outline" onclick="window.print()">
            <i class="fa-solid fa-print"></i> In ${provisional ? 'phiếu tạm tính' : 'hóa đơn'}
        </button>
        <button type="button" class="btn-p" id="btnPdf">
            <i class="fa-solid fa-file-pdf"></i> Tải ${provisional ? 'phiếu tạm tính' : 'hóa đơn'} PDF
        </button>
    </div>
</div>

<div class="invoice-sheet">
    <div class="inv-header">
        <div>
            <div class="inv-brand">L'Amour Dining</div>
            <div style="color: #666; font-size: 0.88rem; margin-top: 4px;">Hệ thống nhà hàng hẹn hò &amp; kỷ niệm cặp đôi</div>
            <div style="font-size: 0.85rem; margin-top: 6px;"><strong><c:out value="${booking.restaurantName}"/></strong></div>
            <div style="font-size: 0.82rem; color: #666;"><c:out value="${booking.restaurantAddress}"/></div>
        </div>
        <div class="inv-meta">
            <c:set var="invCancelled" value="${booking.bookingStatus == 'CANCELLED'}"/>
            <div style="font-size: 1.2rem; font-weight: 800; color: ${invCancelled ? '#B42318' : '#3A0D1D'};">${provisional ? 'PHIẾU TẠM TÍNH' : (invCancelled ? 'HÓA ĐƠN HỦY ĐẶT BÀN' : 'Hóa đơn đặt bàn')}</div>
            <div>Mã đơn: <strong><c:out value="${booking.bookingCode}"/></strong></div>
            <div>Trạng thái: <strong style="${invCancelled ? 'color: #B42318;' : ''}"><c:out value="${invCancelled ? booking.cancelTypeLabel : CodeLabels.of(booking.bookingStatus)}"/></strong></div>
            <div>Ngày hẹn: <strong><c:out value="${booking.bookingDate}"/></strong></div>
            <c:set var="cashierName" value=""/>
            <c:forEach var="p" items="${payments}">
                <c:if test="${p.paymentStatus == 'PAID' and not empty p.collectedByName}">
                    <c:set var="cashierName" value="${p.collectedByName}"/>
                </c:if>
            </c:forEach>
            <c:if test="${not empty cashierName}">
                <div>Thu ngân: <strong><c:out value="${cashierName}"/></strong></div>
            </c:if>
        </div>
    </div>

    <%-- Nhan vien phuc vu: nhan su duoc phan cong cho don (Phu trach chinh / Ho tro) --%>
    <div class="inv-staff">
        <i class="fa-solid fa-user-tie"></i> <strong>Nhân viên phục vụ:</strong>
        <c:choose>
            <c:when test="${not empty servingStaff}">
                <c:forEach var="sv" items="${servingStaff}" varStatus="svs">
                    <span><c:out value="${sv.staffName}"/> <span class="muted">(<c:out value="${sv.assignedRoleLabel}"/>)</span></span><c:if test="${not svs.last}"> · </c:if>
                </c:forEach>
                <c:set var="allDone" value="true"/>
                <c:forEach var="sv" items="${servingStaff}"><c:if test="${not sv.completed}"><c:set var="allDone" value="false"/></c:if></c:forEach>
                <c:if test="${allDone and booking.bookingStatus == 'COMPLETED'}"><span class="inv-done"><i class="fa-solid fa-flag-checkered"></i> Đã hoàn tất phục vụ</span></c:if>
            </c:when>
            <c:when test="${not empty cashierName}"><span><c:out value="${cashierName}"/> <span class="muted">(thu ngân)</span></span></c:when>
            <c:otherwise><span class="muted">Chưa phân công</span></c:otherwise>
        </c:choose>
    </div>

    <div class="inv-grid">
        <div class="inv-box">
            <div style="font-weight: 700; color: #7B1E3B; margin-bottom: 6px;">Thông tin khách hàng</div>
            <div>Người đặt: <strong><c:out value="${booking.bookerName}"/></strong></div>
            <div>Điện thoại: <c:out value="${booking.bookerPhone}"/></div>
            <div>Email: <c:out value="${booking.customerEmail}"/></div>
            <c:if test="${not empty booking.partnerName}">
                <div>Người thương: <c:out value="${booking.partnerName}"/></div>
            </c:if>
        </div>
        <div class="inv-box">
            <div style="font-weight: 700; color: #7B1E3B; margin-bottom: 6px;">Chi tiết không gian &amp; giờ</div>
            <div>Khu vực: <strong><c:out value="${booking.areaName}"/></strong></div>
            <div>Bàn số: <strong><c:out value="${booking.tableNumber}"/><c:forEach var="et" items="${extraTables}"> + <c:out value="${et.tableNumber}"/></c:forEach></strong> (${booking.guestCount} khách)<c:if test="${not empty extraTables}"> <span style="font-size: 0.8em;">· gộp bàn</span></c:if></div>
            <div>Giờ vào: <strong><c:out value="${booking.checkInDisplay}"/></strong></div>
            <div>Giờ ra:
                <c:choose>
                    <c:when test="${not empty booking.checkOutDisplay}"><strong><c:out value="${booking.checkOutDisplay}"/></strong></c:when>
                    <c:when test="${booking.bookingStatus == 'ARRIVED'}"><span style="color: #8A5A00;">Đang phục vụ (tự cập nhật khi thanh toán xong)</span></c:when>
                    <c:otherwise><span class="muted">—</span></c:otherwise>
                </c:choose>
            </div>
            <div>Thời lượng: <c:out value="${booking.actualStayDisplay}"/></div>
        </div>
    </div>

    <%@ include file="/WEB-INF/views/booking/_cancel-summary.jspf" %>
    <c:if test="${invCancelled}">
        <h4 style="margin: 0 0 8px; color: #5C162C;">Dịch vụ khách đã đặt <span class="muted">(đơn đã hủy, không thu tiền các dịch vụ này)</span></h4>
    </c:if>

    <table>
        <thead>
            <tr>
                <th>Hạng mục dịch vụ</th>
                <th>Mô tả chi tiết</th>
                <th class="num">Thành tiền (VNĐ)</th>
            </tr>
        </thead>
        <tbody>
            <tr>
                <td><strong>Phụ thu bàn &amp; khung giờ</strong></td>
                <td>Bàn <c:out value="${booking.tableNumber}"/> · <c:out value="${booking.displayTime}"/></td>
                <td class="num"><fmt:formatNumber value="${bill.tableSurcharge}" type="number" groupingUsed="true"/></td>
            </tr>
            <tr>
                <td><strong>Chủ đề &amp; trang trí</strong></td>
                <td>
                    <c:choose>
                        <c:when test="${not empty linkedServices.decor}">
                            <c:set var="ivd" value="${linkedServices.decor}"/>
                            <c:out value="${ivd.themeName}"/> (<fmt:formatNumber value="${ivd.themePrice}" type="number" groupingUsed="true"/>)
                            <c:if test="${ivd.styleFee > 0}"><br>+ Phong cách <c:out value="${ivd.styleName}"/> (<fmt:formatNumber value="${ivd.styleFee}" type="number" groupingUsed="true"/>)</c:if>
                            <c:forEach var="it" items="${ivd.items}"><br>+ <c:out value="${it.name}"/> × ${it.quantity} (<fmt:formatNumber value="${it.lineTotal}" type="number" groupingUsed="true"/>)</c:forEach>
                        </c:when>
                        <c:otherwise>Không sử dụng</c:otherwise>
                    </c:choose>
                </td>
                <td class="num"><fmt:formatNumber value="${bill.decorCost}" type="number" groupingUsed="true"/></td>
            </tr>
            <tr>
                <td><strong>Bánh sự kiện</strong></td>
                <td>
                    <c:choose>
                        <c:when test="${not empty linkedServices.cake}"><c:out value="${linkedServices.cake.cakeName}"/></c:when>
                        <c:otherwise>Không sử dụng</c:otherwise>
                    </c:choose>
                </td>
                <td class="num"><fmt:formatNumber value="${bill.cakeCost}" type="number" groupingUsed="true"/></td>
            </tr>
            <tr>
                <td><strong>Hoa tươi &amp; quà tặng</strong></td>
                <td>
                    <c:choose>
                        <c:when test="${not empty linkedServices.gift}"><c:out value="${linkedServices.gift.giftName}"/></c:when>
                        <c:otherwise>Không sử dụng</c:otherwise>
                    </c:choose>
                </td>
                <td class="num"><fmt:formatNumber value="${bill.giftCost}" type="number" groupingUsed="true"/></td>
            </tr>
            <tr>
                <td><strong>Thực đơn &amp; combo cặp đôi</strong></td>
                <td>
                    <c:choose>
                        <c:when test="${not empty linkedServices.menu}"><c:out value="${not empty linkedServices.menu.comboName ? linkedServices.menu.comboName : 'Món lẻ đặt trước'}"/></c:when>
                        <c:otherwise>Gọi món tại nhà hàng</c:otherwise>
                    </c:choose>
                </td>
                <td class="num"><fmt:formatNumber value="${bill.menuCost}" type="number" groupingUsed="true"/></td>
            </tr>
            <%-- Chi tiet tung mon: mon trong combo da nam trong gia combo, chi mon goi them moi tinh tien rieng --%>
            <c:set var="extraSum" value="${0}"/>
            <c:set var="swapSum" value="${0}"/>
            <c:set var="hasComboLine" value="false"/>
            <c:forEach var="ml" items="${menuLines}">
                <c:choose>
                    <c:when test="${ml.inCombo}"><c:set var="hasComboLine" value="true"/><c:set var="swapSum" value="${swapSum + ml.lineTotal}"/></c:when>
                    <c:otherwise><c:set var="extraSum" value="${extraSum + ml.lineTotal}"/></c:otherwise>
                </c:choose>
            </c:forEach>
            <c:if test="${hasComboLine}">
                <tr style="font-size: 0.88em;">
                    <td style="padding-left: 22px;">Giá combo</td>
                    <td><c:out value="${not empty linkedServices.menu.comboName ? linkedServices.menu.comboName : 'Combo'}"/></td>
                    <td class="num"><fmt:formatNumber value="${bill.menuCost - extraSum - swapSum}" type="number" groupingUsed="true"/></td>
                </tr>
                <c:forEach var="ml" items="${menuLines}">
                    <c:if test="${ml.inCombo}">
                        <tr style="font-size: 0.86em; color: #555;">
                            <td style="padding-left: 36px;">${ml.quantity} ×</td>
                            <td><c:out value="${ml.itemName}"/><c:if test="${not empty ml.swappedFrom}"> (đổi từ <c:out value="${ml.swappedFrom}"/>)</c:if></td>
                            <td class="num" style="color: #8A7F7B;"><c:choose><c:when test="${ml.lineTotal > 0}">+<fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/> phụ thu đổi món</c:when><c:otherwise>trong combo</c:otherwise></c:choose></td>
                        </tr>
                    </c:if>
                </c:forEach>
            </c:if>
            <c:if test="${hasComboLine and extraSum > 0}">
                <tr style="font-size: 0.88em;">
                    <td style="padding-left: 22px;" colspan="3">Món gọi thêm</td>
                </tr>
            </c:if>
            <c:forEach var="ml" items="${menuLines}">
                <c:if test="${not ml.inCombo}">
                    <tr style="font-size: 0.86em; color: #555;">
                        <td style="padding-left: 36px;">${ml.quantity} ×</td>
                        <td><c:out value="${ml.itemName}"/></td>
                        <td class="num"><c:choose><c:when test="${ml.lineTotal == 0}"><span style="color: #8A7F7B; font-size: 0.85em;">tính chung combo gộp</span></c:when><c:otherwise><fmt:formatNumber value="${ml.lineTotal}" type="number" groupingUsed="true"/></c:otherwise></c:choose></td>
                    </tr>
                </c:if>
            </c:forEach>
            <tr>
                <td><strong>Kịch bản &amp; nhiếp ảnh</strong></td>
                <td>
                    <c:choose>
                        <c:when test="${not empty linkedServices.surprise}"><c:out value="${not empty linkedServices.surprise.photoServiceType ? linkedServices.surprise.photoServiceType : linkedServices.surprise.scriptTitle}"/></c:when>
                        <c:otherwise>Không sử dụng</c:otherwise>
                    </c:choose>
                </td>
                <td class="num"><fmt:formatNumber value="${bill.photographyCost}" type="number" groupingUsed="true"/></td>
            </tr>
        </tbody>
    </table>

    <c:if test="${not invCancelled}">
    <div class="totals">
        <div class="totals-row">
            <span>Tạm tính:</span>
            <strong><fmt:formatNumber value="${bill.subtotalBeforeDiscount}" type="number" groupingUsed="true"/> đ</strong>
        </div>
        <div class="totals-row" style="color: #1A7F37;">
            <span>Giảm giá coupon:</span>
            <strong>-<fmt:formatNumber value="${bill.discountAmount}" type="number" groupingUsed="true"/> đ</strong>
        </div>
        <div class="totals-row totals-grand">
            <span>Tổng thanh toán:</span>
            <span><fmt:formatNumber value="${bill.totalAmount}" type="number" groupingUsed="true"/> đ</span>
        </div>
        <div class="totals-row">
            <span>Đã thanh toán:</span>
            <strong style="color: #1A7F37;"><fmt:formatNumber value="${booking.totalPaid}" type="number" groupingUsed="true"/> đ</strong>
        </div>
        <div class="totals-row">
            <span>Còn lại cần thanh toán:</span>
            <strong><fmt:formatNumber value="${bill.remainingAmount}" type="number" groupingUsed="true"/> đ</strong>
        </div>
    </div>
    <c:if test="${paySplit.deposit > 0}">
        <div class="totals" style="margin-top: 0; font-size: 0.88rem;">
            <div class="totals-row" style="color: #555;"><span>trong đó tiền cọc đã trả:</span><span><fmt:formatNumber value="${paySplit.deposit}" type="number" groupingUsed="true"/> đ</span></div>
        </div>
    </c:if>
    <%@ include file="/WEB-INF/views/booking/_pay-split-qr.jspf" %>
    </c:if>

    <c:if test="${not empty payments}">
        <h4 style="margin-top: 26px; margin-bottom: 8px; color: #5C162C;">Lịch sử giao dịch thanh toán</h4>
        <table>
            <thead>
                <tr>
                    <th>Mã giao dịch</th>
                    <th>Loại</th>
                    <th>Phương thức</th>
                    <th>Trạng thái</th>
                    <th>Khách trả thế nào</th>
                    <th class="num">Số tiền (VNĐ)</th>
                </tr>
            </thead>
            <tbody>
                <c:forEach var="p" items="${payments}">
                    <tr>
                        <td><code><c:out value="${p.transactionCode}"/></code></td>
                        <td><c:choose><c:when test="${p.paymentType == 'DEPOSIT'}">Tiền cọc</c:when><c:when test="${p.paymentType == 'REMAINING_AT_STORE'}">Thanh toán tại quầy</c:when><c:when test="${p.paymentType == 'FULL_PREPAY'}">Thanh toán trước toàn bộ</c:when><c:otherwise><c:out value="${p.paymentType}"/></c:otherwise></c:choose></td>
                        <td><c:choose><c:when test="${p.paymentMethod == 'CASH'}">Tiền mặt</c:when><c:when test="${p.paymentMethod == 'QR'}">Chuyển khoản QR</c:when><c:otherwise><c:out value="${p.paymentMethod}"/></c:otherwise></c:choose></td>
                        <td><c:choose><c:when test="${p.paymentStatus == 'PAID'}">Đã thanh toán</c:when><c:when test="${p.paymentStatus == 'PENDING'}">Đang chờ</c:when><c:when test="${p.paymentStatus == 'FAILED'}">Thất bại</c:when><c:when test="${p.paymentStatus == 'REFUNDED'}">Đã hoàn tiền</c:when><c:otherwise><c:out value="${p.paymentStatus}"/></c:otherwise></c:choose></td>
                        <td class="pay-detail">
                            <div><c:out value="${p.settleNote}"/></div>
                            <c:if test="${not empty p.collectedByName}"><div class="muted">Thu ngân: <c:out value="${p.collectedByName}"/></div></c:if>
                            <c:if test="${p.paymentStatus == 'PAID' and not empty p.paidAtLabel}"><div class="muted"><c:out value="${p.paidAtLabel}"/></div></c:if>
                        </td>
                        <td class="num"><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/></td>
                    </tr>
                </c:forEach>
            </tbody>
        </table>
    </c:if>

    <c:if test="${not empty reviewLink}">
        <div class="inv-review" style="margin-top: 22px; display: flex; gap: 16px; align-items: center; border: 1px dashed #E5C9D3; border-radius: 12px; padding: 12px 16px; page-break-inside: avoid;">
            <img src="${reviewQrUrl}" alt="Mã QR đánh giá" width="110" height="110" style="flex: 0 0 auto;">
            <div style="font-size: 0.86rem; color: #444;">
                <div style="font-weight: 700; color: #881337; font-size: 0.95rem;">Đánh giá bữa ăn của bạn</div>
                <div>Quét mã QR, nhập số điện thoại đã dùng khi đặt bàn / gọi món để chấm sao và nhận xét. Không cần tạo tài khoản.</div>
                <div style="margin-top: 4px; color: #777; word-break: break-all;">Hoặc mở: <c:out value="${reviewLink}"/> · Mã đơn: <strong><c:out value="${booking.bookingCode}"/></strong></div>
            </div>
        </div>
    </c:if>

    <div style="margin-top: 28px; text-align: center; color: #777; font-size: 0.82rem; border-top: 1px solid #EEE; padding-top: 14px;">
        Cảm ơn quý khách đã chọn <strong>L'Amour Dining</strong> cho khoảnh khắc lãng mạn của hai bạn!
    </div>
</div>
<script src="https://cdnjs.cloudflare.com/ajax/libs/html2pdf.js/0.10.1/html2pdf.bundle.min.js"></script>
<script>
/* Xuat hoa don ra file PDF (A4, giu nguyen tieng Viet co dau). Khong tai duoc thu vien -> dung hop thoai In / Luu PDF cua trinh duyet. */
(function () {
    const btn = document.getElementById('btnPdf');
    const fileName = '${provisional ? 'PhieuTamTinh' : 'HoaDon'}-<c:out value="${booking.bookingCode}"/>.pdf';
    function exportPdf() {
        if (!window.html2pdf) { window.print(); return; }
        const sheet = document.querySelector('.invoice-sheet');
        const old = btn.innerHTML;
        btn.disabled = true;
        btn.innerHTML = '<i class="fa-solid fa-spinner fa-spin"></i> Đang tạo PDF...';
        sheet.classList.add('pdf-mode');
        const done = () => { sheet.classList.remove('pdf-mode'); btn.disabled = false; btn.innerHTML = old; };
        html2pdf().set({
            margin: [8, 8, 10, 8],
            filename: fileName,
            image: { type: 'jpeg', quality: 0.98 },
            html2canvas: { scale: 2, useCORS: true, backgroundColor: '#FFFFFF' },
            jsPDF: { unit: 'mm', format: 'a4', orientation: 'portrait' },
            pagebreak: { mode: ['css', 'legacy'] }
        }).from(sheet).save().then(done).catch(() => { done(); window.print(); });
    }
    btn.addEventListener('click', exportPdf);
    // Mo tu nut "Tai PDF" (?download=pdf) -> tu tai file
    if (new URLSearchParams(location.search).get('download') === 'pdf') window.addEventListener('load', () => setTimeout(exportPdf, 300));
})();
</script>
</body>
</html>
