<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%-- Hoa don gop cho nhom ban lien ket: 1 to hoa don, chia muc rieng tung ban (don goc / khach den them / ban tach) --%>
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
        .invoice-sheet { max-width: 860px; margin: 0 auto; background: #FFF; padding: 36px 40px; border-radius: 14px; box-shadow: 0 12px 32px rgba(58,13,29,0.08); }
        .inv-header { display: flex; justify-content: space-between; align-items: flex-start; gap: 18px; border-bottom: 2px solid #7B1E3B; padding-bottom: 18px; margin-bottom: 22px; }
        .inv-brand { font-size: 1.6rem; font-weight: 800; color: #7B1E3B; letter-spacing: 0.5px; }
        .inv-meta { text-align: right; font-size: 0.9rem; line-height: 1.55; }
        .inv-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 18px; margin-bottom: 24px; font-size: 0.92rem; }
        .inv-box { background: #FAF7F5; padding: 14px 16px; border-radius: 10px; border: 1px solid #ECE2DD; }
        .inv-box-title { font-weight: 700; color: #7B1E3B; margin-bottom: 6px; }
        table { width: 100%; border-collapse: collapse; font-size: 0.92rem; }
        th, td { padding: 9px 12px; border-bottom: 1px solid #EAE2DE; text-align: left; vertical-align: top; }
        th { background: #FAF3F5; color: #5C162C; font-weight: 700; }
        .num { text-align: right; white-space: nowrap; }

        .tbl-section { border: 1px solid #E8DCD6; border-radius: 12px; margin-bottom: 18px; overflow: hidden; }
        .tbl-head { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; padding: 12px 16px; background: #FBF5F2; border-bottom: 1px solid #E8DCD6; }
        .tbl-name { font-size: 1.05rem; font-weight: 800; color: #3A0D1D; }
        .tbl-name .tag { display: inline-block; margin-left: 8px; padding: 2px 9px; border-radius: 999px; font-size: 0.72rem; font-weight: 700; vertical-align: middle; }
        .tag-root { background: #7B1E3B; color: #FFF; }
        .tag-companion { background: #E7F1FB; color: #1F5C99; }
        .tag-split { background: #FFF2DD; color: #8A5300; }
        .tbl-info { font-size: 0.84rem; color: #6B5B57; }
        .tbl-section table th { background: #FFF; color: #8A7069; font-size: 0.78rem; text-transform: uppercase; letter-spacing: .4px; }
        .tbl-section table tr:last-child td { border-bottom: 0; }
        .tbl-foot { display: flex; justify-content: flex-end; gap: 22px; flex-wrap: wrap; padding: 10px 16px; background: #FCFAF9; border-top: 1px solid #EFE6E2; font-size: 0.88rem; }
        .tbl-foot strong { color: #3A0D1D; }
        .muted, .gb-muted { color: #8A7F7B; }
        .inv-staff { margin: -8px 0 20px; padding: 10px 14px; border-radius: 10px; background: #F6F8FB; border: 1px solid #E3E8F0; font-size: 0.9rem; display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }
        .inv-staff .muted { font-size: 0.85em; }
        .pay-detail { font-size: 0.84rem; color: #555; }
        .gb-note { font-size: 0.82em; color: #6B5B57; margin-top: 2px; }
        .gb-sub td { font-size: 0.86em; color: #555; padding-top: 6px; padding-bottom: 6px; }
        .gb-sub td:first-child { padding-left: 26px; }
        .gb-sub2 td:first-child { padding-left: 42px; }

        .totals { max-width: 380px; margin-left: auto; margin-top: 8px; font-size: 0.95rem; }
        .totals-row { display: flex; justify-content: space-between; padding: 6px 0; }
        .totals-grand { border-top: 2px solid #7B1E3B; margin-top: 6px; padding-top: 10px; font-size: 1.2rem; font-weight: 800; color: #7B1E3B; }
        .recap { margin: 6px 0 4px; }
        .recap td { padding: 6px 12px; font-size: 0.88rem; }

        .print-bar { max-width: 860px; margin: 0 auto 14px; display: flex; justify-content: space-between; gap: 10px; flex-wrap: wrap; }
        .btn-p { padding: 9px 16px; border-radius: 8px; border: 1px solid #7B1E3B; background: #7B1E3B; color: #FFF; font-weight: 600; cursor: pointer; text-decoration: none; font-size: 0.9rem; }
        .btn-p.outline { background: #FFF; color: #7B1E3B; }
        .btn-p[disabled] { opacity: .65; cursor: wait; }
        .print-actions { display: flex; gap: 8px; flex-wrap: wrap; }
        .invoice-sheet.pdf-mode { box-shadow: none; border-radius: 0; max-width: none; padding: 18px 22px; }
        .invoice-sheet.pdf-mode tr, .invoice-sheet.pdf-mode .inv-box, .invoice-sheet.pdf-mode .totals, .invoice-sheet.pdf-mode .tbl-head { page-break-inside: avoid; }
        @media print {
            body { background: #FFF; padding: 0; }
            .print-bar { display: none; }
            .invoice-sheet { box-shadow: none; padding: 12px; border-radius: 0; }
            .tbl-section { page-break-inside: avoid; }
        }
        @media (max-width: 640px) {
            body { padding: 10px; }
            .invoice-sheet { padding: 20px 16px; }
            .inv-header { flex-direction: column; }
            .inv-meta { text-align: left; }
            .inv-grid { grid-template-columns: 1fr; }
        }
    </style>
</head>
<body>
<c:set var="root" value="${groupSections[0].booking}"/>
<div class="print-bar">
    <c:choose>
        <c:when test="${param.portal == 'staff'}"><c:set var="backUrl" value="${ctx}/staff/bookings/detail?id=${booking.bookingId}"/></c:when>
        <c:when test="${param.portal == 'admin'}"><c:set var="backUrl" value="${ctx}/admin/bookings/detail?id=${booking.bookingId}"/></c:when>
        <c:otherwise><c:set var="backUrl" value="${ctx}/booking/detail?id=${booking.bookingId}"/></c:otherwise>
    </c:choose>
    <a href="${backUrl}" class="btn-p outline">
        <i class="fa-solid fa-arrow-left"></i> Quay lại chi tiết đơn
    </a>
    <div class="print-actions">
        <a href="${ctx}/booking/invoice?id=${booking.bookingId}&portal=${param.portal}" class="btn-p outline">
            <i class="fa-solid fa-file-lines"></i> Chỉ hóa đơn bàn <c:out value="${booking.tableNumber}"/>
        </a>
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
            <div style="font-size: 0.85rem; margin-top: 6px;"><strong><c:out value="${root.restaurantName}"/></strong></div>
            <div style="font-size: 0.82rem; color: #666;"><c:out value="${root.restaurantAddress}"/></div>
        </div>
        <div class="inv-meta">
            <div style="font-size: 1.2rem; font-weight: 800; color: #3A0D1D;">${provisional ? 'PHIẾU TẠM TÍNH (nhóm bàn)' : 'Hóa đơn gộp nhóm bàn'}</div>
            <div>Mã nhóm: <strong><c:out value="${root.bookingCode}"/></strong></div>
            <div>Ngày hẹn: <strong><c:out value="${root.bookingDate}"/></strong></div>
            <div>Gồm <strong>${groupTotals.count} bàn</strong> · <strong>${groupTotals.guests} khách</strong></div>
        </div>
    </div>

    <div class="inv-staff">
        <i class="fa-solid fa-user-tie"></i> <strong>Nhân viên phục vụ:</strong>
        <c:choose>
            <c:when test="${not empty servingStaff}">
                <c:forEach var="sv" items="${servingStaff}" varStatus="svs">
                    <span><c:out value="${sv.staffName}"/> <span class="muted">(<c:out value="${sv.assignedRoleLabel}"/>)</span></span><c:if test="${not svs.last}"> · </c:if>
                </c:forEach>
            </c:when>
            <c:otherwise><span class="muted">Chưa phân công</span></c:otherwise>
        </c:choose>
    </div>

    <div class="inv-grid">
        <div class="inv-box">
            <div class="inv-box-title">Thông tin khách hàng</div>
            <div>Người đặt: <strong><c:out value="${root.bookerName}"/></strong></div>
            <div>Điện thoại: <c:out value="${root.bookerPhone}"/></div>
            <c:if test="${not empty root.customerEmail}"><div>Email: <c:out value="${root.customerEmail}"/></div></c:if>
            <c:if test="${not empty root.partnerName}"><div>Người thương: <c:out value="${root.partnerName}"/></div></c:if>
        </div>
        <div class="inv-box">
            <div class="inv-box-title">Các bàn trong nhóm</div>
            <div>Bàn: <strong><c:out value="${groupTotals.tables}"/></strong></div>
            <div>Giờ đến: <strong><c:out value="${root.displayTime}"/></strong> · <c:out value="${root.durationHours}"/> giờ</div>
            <div class="muted" style="font-size: 0.84rem; margin-top: 4px;">Các bàn dưới đây là cùng một nhóm khách, gộp chung một hóa đơn.</div>
        </div>
    </div>

    <c:forEach var="sec" items="${groupSections}" varStatus="st">
        <c:set var="bk" value="${sec.booking}"/>
        <c:set var="bl" value="${sec.bill}"/>
        <c:set var="sv" value="${sec.linkedServices}"/>
        <div class="tbl-section">
            <div class="tbl-head">
                <div class="tbl-name">
                    ${st.index + 1}. Bàn <c:out value="${bk.tableNumber}"/><c:forEach var="et" items="${sec.extraTables}"> + <c:out value="${et.tableNumber}"/></c:forEach>
                    <c:choose>
                        <c:when test="${empty sec.parentId}"><span class="tag tag-root">Đơn gốc</span></c:when>
                        <c:when test="${sec.linkType == 'COMPANION'}"><span class="tag tag-companion">Khách đến thêm</span></c:when>
                        <c:otherwise><span class="tag tag-split">Bàn tách</span></c:otherwise>
                    </c:choose>
                </div>
                <div class="tbl-info">
                    <c:out value="${bk.bookingCode}"/>
                    <c:if test="${not empty sec.floorName}"> · <c:out value="${sec.floorName}"/></c:if>
                    <c:if test="${not empty bk.areaName}"> · <c:out value="${bk.areaName}"/></c:if>
                    · ${bk.guestCount} khách · Vào <c:out value="${bk.checkInDisplay}"/><c:if test="${not empty bk.checkOutDisplay}"> · Ra <c:out value="${bk.checkOutDisplay}"/></c:if>
                    <c:if test="${not empty sec.parentCode}"> · từ <c:out value="${sec.parentCode}"/></c:if>
                    <c:if test="${not empty bk.bookerName and bk.bookerName != groupTotals.rootBooker and bk.bookerName != 'bạn'}"> · khách: <c:out value="${bk.bookerName}"/></c:if>
                </div>
            </div>
            <%@ include file="/WEB-INF/views/booking/group-table-detail.jspf" %>
            <div class="tbl-foot">
                <c:if test="${bl.discountAmount > 0}">
                    <span style="color: #1A7F37;">Giảm giá: <strong style="color: #1A7F37;">-<fmt:formatNumber value="${bl.discountAmount}" type="number" groupingUsed="true"/> đ</strong></span>
                </c:if>
                <span>Tổng bàn: <strong><fmt:formatNumber value="${bl.totalAmount}" type="number" groupingUsed="true"/> đ</strong></span>
                <span>Đã trả: <strong style="color: #1A7F37;"><fmt:formatNumber value="${bk.totalPaid}" type="number" groupingUsed="true"/> đ</strong></span>
                <span>Còn lại: <strong><fmt:formatNumber value="${bl.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></span>
            </div>
        </div>
    </c:forEach>

    <h4 style="margin: 24px 0 8px; color: #5C162C;">Tổng hợp theo bàn</h4>
    <table class="recap">
        <thead>
            <tr><th>Bàn</th><th>Mã đơn</th><th class="num">Khách</th><th class="num">Tổng bàn</th><th class="num">Đã trả</th><th class="num">Còn lại</th></tr>
        </thead>
        <tbody>
            <c:forEach var="sec" items="${groupSections}">
                <tr>
                    <td><strong><c:out value="${sec.booking.tableNumber}"/></strong></td>
                    <td><c:out value="${sec.booking.bookingCode}"/></td>
                    <td class="num">${sec.booking.guestCount}</td>
                    <td class="num"><fmt:formatNumber value="${sec.bill.totalAmount}" type="number" groupingUsed="true"/></td>
                    <td class="num"><fmt:formatNumber value="${sec.booking.totalPaid}" type="number" groupingUsed="true"/></td>
                    <td class="num"><fmt:formatNumber value="${sec.bill.remainingAmount}" type="number" groupingUsed="true"/></td>
                </tr>
            </c:forEach>
        </tbody>
    </table>

    <div class="totals">
        <div class="totals-row">
            <span>Tạm tính cả nhóm:</span>
            <strong><fmt:formatNumber value="${groupTotals.subtotal}" type="number" groupingUsed="true"/> đ</strong>
        </div>
        <c:if test="${groupTotals.overtime > 0}">
            <div class="totals-row muted" style="font-size: 0.88em;">
                <span>trong đó phụ phí ngồi quá giờ:</span>
                <span><fmt:formatNumber value="${groupTotals.overtime}" type="number" groupingUsed="true"/> đ</span>
            </div>
        </c:if>
        <c:if test="${groupTotals.discount > 0}">
            <div class="totals-row" style="color: #1A7F37;">
                <span>Giảm giá:</span>
                <strong>-<fmt:formatNumber value="${groupTotals.discount}" type="number" groupingUsed="true"/> đ</strong>
            </div>
        </c:if>
        <div class="totals-row totals-grand">
            <span>Tổng thanh toán:</span>
            <span><fmt:formatNumber value="${groupTotals.total}" type="number" groupingUsed="true"/> đ</span>
        </div>
        <div class="totals-row">
            <span>Đã thanh toán:</span>
            <strong style="color: #1A7F37;"><fmt:formatNumber value="${groupTotals.paid}" type="number" groupingUsed="true"/> đ</strong>
        </div>
        <div class="totals-row">
            <span>Còn lại cần thanh toán:</span>
            <strong><fmt:formatNumber value="${groupTotals.remaining}" type="number" groupingUsed="true"/> đ</strong>
        </div>
    </div>
    <c:if test="${paySplit.deposit > 0}">
        <div class="totals" style="margin-top: 0; font-size: 0.88rem;">
            <div class="totals-row" style="color: #555;"><span>trong đó tiền cọc đã trả:</span><span><fmt:formatNumber value="${paySplit.deposit}" type="number" groupingUsed="true"/> đ</span></div>
        </div>
    </c:if>
    <%@ include file="/WEB-INF/views/booking/_pay-split-qr.jspf" %>

    <c:set var="anyPay" value="false"/>
    <c:forEach var="sec" items="${groupSections}"><c:if test="${not empty sec.payments}"><c:set var="anyPay" value="true"/></c:if></c:forEach>
    <c:if test="${anyPay}">
        <h4 style="margin-top: 26px; margin-bottom: 8px; color: #5C162C;">Lịch sử giao dịch thanh toán</h4>
        <table>
            <thead>
                <tr>
                    <th>Bàn</th>
                    <th>Mã giao dịch</th>
                    <th>Loại</th>
                    <th>Phương thức</th>
                    <th>Trạng thái</th>
                    <th>Khách trả thế nào</th>
                    <th class="num">Số tiền (VNĐ)</th>
                </tr>
            </thead>
            <tbody>
                <c:forEach var="sec" items="${groupSections}">
                    <c:forEach var="p" items="${sec.payments}">
                        <tr>
                            <td><strong><c:out value="${sec.booking.tableNumber}"/></strong></td>
                            <td><code><c:out value="${p.transactionCode}"/></code></td>
                            <td><c:choose><c:when test="${p.paymentType == 'DEPOSIT'}">Tiền cọc</c:when><c:when test="${p.paymentType == 'REMAINING_AT_STORE'}">Thanh toán tại quầy</c:when><c:when test="${p.paymentType == 'FULL_PREPAY'}">Thanh toán trước toàn bộ</c:when><c:otherwise><c:out value="${p.paymentType}"/></c:otherwise></c:choose></td>
                            <td><c:choose><c:when test="${p.paymentMethod == 'CASH'}">Tiền mặt</c:when><c:when test="${p.paymentMethod == 'QR'}">Chuyển khoản QR</c:when><c:otherwise><c:out value="${p.paymentMethod}"/></c:otherwise></c:choose></td>
                            <td><c:choose><c:when test="${p.paymentStatus == 'PAID'}">Đã thanh toán</c:when><c:when test="${p.paymentStatus == 'PENDING'}">Đang chờ</c:when><c:when test="${p.paymentStatus == 'FAILED'}">Thất bại</c:when><c:when test="${p.paymentStatus == 'REFUNDED'}">Đã hoàn tiền</c:when><c:otherwise><c:out value="${p.paymentStatus}"/></c:otherwise></c:choose></td>
                            <td class="pay-detail"><div><c:out value="${p.settleNote}"/></div><c:if test="${not empty p.collectedByName}"><div class="muted">Thu ngân: <c:out value="${p.collectedByName}"/></div></c:if></td>
                            <td class="num"><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/></td>
                        </tr>
                    </c:forEach>
                </c:forEach>
            </tbody>
        </table>
    </c:if>

    <c:if test="${not empty reviewLink}">
        <div style="margin-top: 22px; display: flex; gap: 16px; align-items: center; border: 1px dashed #E5C9D3; border-radius: 12px; padding: 12px 16px; page-break-inside: avoid;">
            <img src="${reviewQrUrl}" alt="Mã QR đánh giá" width="110" height="110" style="flex: 0 0 auto;">
            <div style="font-size: 0.86rem; color: #444;">
                <div style="font-weight: 700; color: #881337; font-size: 0.95rem;">Đánh giá bữa ăn của bạn</div>
                <div>Quét mã QR, nhập số điện thoại đã dùng khi đặt bàn / gọi món để chấm sao và nhận xét. Không cần tạo tài khoản.</div>
                <div style="margin-top: 4px; color: #777; word-break: break-all;">Hoặc mở: <c:out value="${reviewLink}"/> · Mã đơn: <strong><c:out value="${booking.bookingCode}"/></strong></div>
            </div>
        </div>
    </c:if>

    <div style="margin-top: 28px; text-align: center; color: #777; font-size: 0.82rem; border-top: 1px solid #EEE; padding-top: 14px;">
        Cảm ơn quý khách đã chọn <strong>L'Amour Dining</strong>!
    </div>
</div>
<script src="https://cdnjs.cloudflare.com/ajax/libs/html2pdf.js/0.10.1/html2pdf.bundle.min.js"></script>
<script>
/* Xuat hoa don gop ra PDF (A4). Khong tai duoc thu vien -> dung hop thoai In / Luu PDF cua trinh duyet. */
(function () {
    const btn = document.getElementById('btnPdf');
    const fileName = '${provisional ? 'PhieuTamTinh' : 'HoaDon'}Gop-<c:out value="${root.bookingCode}"/>.pdf';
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
    if (new URLSearchParams(location.search).get('download') === 'pdf') window.addEventListener('load', () => setTimeout(exportPdf, 300));
})();
</script>
</body>
</html>
