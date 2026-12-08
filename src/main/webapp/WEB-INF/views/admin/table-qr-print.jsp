<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title><c:out value="${pageTitle}"/></title>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css" crossorigin="anonymous" referrerpolicy="no-referrer">
    <style>
        body { font-family: "Be Vietnam Pro", Arial, sans-serif; background: #F4EEE9; margin: 0; padding: 24px; color: #2B1D22; }
        .qr-card { width: 360px; margin: 0 auto; background: #fff; border-radius: 20px; padding: 26px 24px; text-align: center; border: 2px solid #7B1E3B; }
        .qr-brand { color: #7B1E3B; font-weight: 800; letter-spacing: .5px; }
        .qr-table { font-size: 2.6rem; font-weight: 900; color: #7B1E3B; margin: 6px 0 2px; }
        .qr-card img { width: 260px; height: 260px; margin: 12px 0; }
        .qr-steps { text-align: left; font-size: .86rem; line-height: 1.6; background: #FBF4E8; border-radius: 12px; padding: 10px 14px; }
        .qr-meta { font-size: .74rem; color: #8A7A72; margin-top: 10px; word-break: break-all; }
        .qr-toolbar { text-align: center; margin-bottom: 16px; }
        .qr-toolbar button, .qr-toolbar a { border: 0; background: #7B1E3B; color: #fff; padding: 10px 18px; border-radius: 10px; font-weight: 700; cursor: pointer; text-decoration: none; margin: 0 4px; font-size: .9rem; }
        .qr-toolbar a { background: #fff; color: #7B1E3B; border: 1px solid #7B1E3B; }
        @media print { body { background: #fff; padding: 0; } .qr-toolbar { display: none; } .qr-card { border-width: 3px; } }
    </style>
</head>
<body>
<div class="qr-toolbar">
    <button type="button" onclick="window.print()"><i class="fa-solid fa-print"></i> In mã QR</button>
    <a href="${fn:escapeXml(tableQrUrl)}" target="_blank" rel="noopener"><i class="fa-solid fa-arrow-up-right-from-square"></i> Mở thử trang khách</a>
</div>
<div class="qr-card">
    <div class="qr-brand"><i class="fa-solid fa-champagne-glasses"></i> <c:choose><c:when test="${not empty brandName}"><c:out value="${brandName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose></div>
    <div class="qr-table">Bàn <c:out value="${booking.tableNumber}"/></div>
    <div style="font-size: .9rem;">Xin chào <strong><c:out value="${booking.bookerName}"/></strong></div>
    <img src="${fn:escapeXml(tableQrImage)}" alt="Mã QR tại bàn">
    <div class="qr-steps">
        <strong>Quét mã bằng camera điện thoại để:</strong><br>
        <i class="fa-solid fa-utensils"></i> Xem món &amp; tiến độ lên món<br>
        <i class="fa-solid fa-plus"></i> Gọi thêm món<br>
        <i class="fa-solid fa-bell-concierge"></i> Gọi nhân viên (nước, chụp ảnh, nến...)<br>
        <i class="fa-solid fa-receipt"></i> Yêu cầu thanh toán
    </div>
    <div class="qr-meta">Đơn <c:out value="${booking.bookingCode}"/> · mã chỉ dùng trong lượt dùng bữa này<br><c:out value="${tableQrUrl}"/></div>
</div>
</body>
</html>
