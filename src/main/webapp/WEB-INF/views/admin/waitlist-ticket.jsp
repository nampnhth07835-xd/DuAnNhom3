<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%-- Phieu cho ban (kho giay 80mm): so thu tu, so nguoi dang cho truoc, ma QR xem thuc don trong luc cho --%>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><c:out value="${pageTitle}"/></title>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css" crossorigin="anonymous" referrerpolicy="no-referrer">
    <style>
        body { font-family: "Be Vietnam Pro", Arial, sans-serif; background: #F4EEE9; margin: 0; padding: 24px; color: #2B1D22; }
        .tk { width: 300px; margin: 0 auto; background: #fff; border-radius: 14px; padding: 20px 18px; text-align: center; border: 2px dashed #7B1E3B; }
        .tk-brand { color: #7B1E3B; font-weight: 800; letter-spacing: .5px; }
        .tk-label { font-size: .8rem; color: #8A7A72; margin-top: 10px; text-transform: uppercase; letter-spacing: 1px; }
        .tk-code { font-size: 3.4rem; font-weight: 900; color: #7B1E3B; line-height: 1.05; }
        .tk-code.prio { color: #B7791F; }
        .tk-info { font-size: .9rem; line-height: 1.6; margin-top: 6px; }
        .tk img { width: 170px; height: 170px; margin: 10px 0 4px; }
        .tk-small { font-size: .74rem; color: #8A7A72; }
        .tk-toolbar { text-align: center; margin-bottom: 16px; }
        .tk-toolbar button { border: 0; background: #7B1E3B; color: #fff; padding: 10px 18px; border-radius: 10px; font-weight: 700; cursor: pointer; margin: 0 4px; font-size: .9rem; }
        .tk-toolbar button.outline { background: #fff; color: #7B1E3B; border: 1px solid #7B1E3B; }
        @media print { body { background: #fff; padding: 0; } .tk-toolbar { display: none; } .tk { border-style: solid; } }
    </style>
</head>
<body>
<div class="tk-toolbar">
    <button type="button" onclick="window.print()"><i class="fa-solid fa-print"></i> In phiếu</button>
    <button type="button" class="outline" id="btnPdf"><i class="fa-solid fa-file-pdf"></i> Tải PDF</button>
</div>
<div class="tk" id="ticket">
    <div class="tk-brand"><i class="fa-solid fa-champagne-glasses"></i> L'Amour Dining</div>
    <div class="tk-label">Số thứ tự chờ bàn</div>
    <div class="tk-code ${ticket.priority ? 'prio' : ''}"><c:if test="${ticket.priority}">★</c:if><c:out value="${ticket.ticketCode}"/></div>
    <div class="tk-info">
        <strong><c:out value="${ticket.customerName}"/></strong> · ${ticket.guestCount} khách<br>
        Lấy số lúc ${ticket.createdAtText}
        <c:if test="${ticket.status == 'WAITING'}"><br>Đang có <strong>${aheadCount}</strong> lượt chờ trước quý khách</c:if>
        <c:if test="${ticket.priority}"><br><span class="tk-small">Khách đặt trước <c:out value="${ticket.priorityBookingCode}"/> · được ưu tiên</span></c:if>
    </div>
    <img src="${fn:escapeXml(menuQrImage)}" alt="Mã QR gọi món trong lúc chờ" crossorigin="anonymous">
    <div class="tk-small">Quét mã để xem số thứ tự và gọi món trước trong lúc chờ<br>(món gọi trước tính vào hóa đơn khi vào bàn).<br>Nhân viên sẽ gọi số của quý khách khi có bàn.</div>
</div>
<script src="https://cdnjs.cloudflare.com/ajax/libs/html2pdf.js/0.10.1/html2pdf.bundle.min.js"></script>
<script>
(function () {
    var btn = document.getElementById('btnPdf');
    btn.addEventListener('click', function () {
        if (!window.html2pdf) { window.print(); return; }
        html2pdf().set({
            margin: 4,
            filename: 'PhieuCho-<c:out value="${ticket.ticketCode}"/>.pdf',
            image: { type: 'jpeg', quality: 0.98 },
            html2canvas: { scale: 2, useCORS: true, backgroundColor: '#FFFFFF' },
            jsPDF: { unit: 'mm', format: [80, 130], orientation: 'portrait' }
        }).from(document.getElementById('ticket')).save().catch(function () { window.print(); });
    });
})();
</script>
</body>
</html>
