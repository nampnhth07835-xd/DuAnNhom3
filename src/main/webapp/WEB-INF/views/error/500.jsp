<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" isErrorPage="true" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<c:set var="pageTitle" value="500 — Đã xảy ra sự cố | L'Amour Dining"/>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>
<main class="error-shell">
    <div class="error-box">
        <div class="error-code">500</div>
        <h2>Hệ thống đang gặp sự cố tạm thời</h2>
        <p class="text-muted mb-3">Rất tiếc đã xảy ra lỗi trong quá trình xử lý yêu cầu của bạn. Vui lòng thử lại sau ít phút.</p>
        <div class="flex-center flex-wrap gap-sm">
            <c:set var="errUri" value="${requestScope['jakarta.servlet.error.request_uri']}"/>
            <c:choose>
                <c:when test="${not empty errUri and errUri.contains('/admin')}">
                    <a href="${ctx}/admin/analytics" class="btn btn-primary"><i class="fa-solid fa-gauge"></i> Về trang quản lý</a>
                    <a href="${ctx}/admin/bookings" class="btn btn-outline"><i class="fa-solid fa-calendar-check"></i> Quản lý đặt bàn</a>
                </c:when>
                <c:when test="${not empty errUri and errUri.contains('/staff')}">
                    <a href="${ctx}/staff/checkin" class="btn btn-primary"><i class="fa-solid fa-clipboard-user"></i> Về quầy nhân viên</a>
                </c:when>
                <c:otherwise>
                    <a href="${ctx}/home" class="btn btn-primary"><i class="fa-solid fa-house"></i> Về trang chủ</a>
                </c:otherwise>
            </c:choose>
            <button type="button" onclick="location.reload()" class="btn btn-outline"><i class="fa-solid fa-rotate-right"></i> Tải lại trang</button>
        </div>
    </div>
</main>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
