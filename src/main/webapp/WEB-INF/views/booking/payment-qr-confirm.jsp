<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Xác nhận thanh toán QR</title>
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css">
    <style>
        body { font-family: system-ui, -apple-system, sans-serif; background: #FDF8F5; color: #2B1B21; margin: 0; padding: 20px; display: flex; justify-content: center; align-items: center; min-height: 100vh; }
        .card { background: #FFF; border: 1px solid #EBDAD2; border-radius: 18px; padding: 28px 22px; max-width: 400px; width: 100%; text-align: center; box-shadow: 0 12px 30px rgba(123, 30, 59, 0.12); }
        .amount { font-size: 2rem; font-weight: 800; color: #7B1E3B; margin: 12px 0; }
        .btn-confirm { width: 100%; padding: 14px 18px; border: none; border-radius: 12px; background: linear-gradient(135deg, #7B1E3B, #A43054); color: #FFF; font-size: 1rem; font-weight: 700; cursor: pointer; }
        .ok-box { background: #ECFDF5; color: #065F46; border: 1px solid #A7F3D0; border-radius: 12px; padding: 16px; font-weight: 600; }
        .err-box { background: #FEF2F2; color: #991B1B; border: 1px solid #FECACA; border-radius: 12px; padding: 16px; font-weight: 600; }
    </style>
</head>
<body>
<div class="card">
    <c:choose>
        <c:when test="${not empty errorMessage}">
            <div class="err-box"><i class="fa-solid fa-circle-exclamation"></i> <c:out value="${errorMessage}"/></div>
        </c:when>
        <c:when test="${empty payment}">
            <div class="err-box">Không tìm thấy giao dịch thanh toán hợp lệ.</div>
        </c:when>
        <c:when test="${payment.paymentStatus == 'PAID'}">
            <div style="font-size: 3rem; color: #059669; margin-bottom: 10px;"><i class="fa-solid fa-circle-check"></i></div>
            <h2 style="margin: 0 0 8px;">Thanh toán thành công!</h2>
            <div class="ok-box">
                Đã xác nhận thanh toán <strong><fmt:formatNumber value="${payment.amount}" type="number" groupingUsed="true"/> đ</strong> cho đơn <strong><c:out value="${payment.bookingCode}"/></strong>.<br>
                Bạn có thể đóng trang này và xem trên màn hình máy tính.
            </div>
        </c:when>
        <c:otherwise>
            <div style="font-size: 2.4rem; color: #7B1E3B; margin-bottom: 8px;"><i class="fa-solid fa-shield-halved"></i></div>
            <h2 style="margin: 0 0 6px;">Xác nhận thanh toán</h2>
            <div style="color: #6B575E; font-size: 0.9rem;">
                Đơn: <strong><c:out value="${payment.bookingCode}"/></strong> · <c:out value="${payment.paymentMethod}"/>
            </div>
            <div class="amount"><fmt:formatNumber value="${payment.amount}" type="number" groupingUsed="true"/> đ</div>
            <div style="color: #6B575E; font-size: 0.82rem; margin-bottom: 18px;">Mã giao dịch: <c:out value="${payment.transactionCode}"/></div>
            <form method="post" action="${pageContext.request.contextPath}/payments/qr-confirm">
                <input type="hidden" name="_csrf" value="<c:out value='${sessionScope.csrfToken}'/>">
                <input type="hidden" name="code" value="<c:out value='${payment.transactionCode}'/>">
                <button type="submit" class="btn-confirm">
                    <i class="fa-solid fa-check"></i> Xác nhận đã thanh toán
                </button>
            </form>
        </c:otherwise>
    </c:choose>
</div>
</body>
</html>
