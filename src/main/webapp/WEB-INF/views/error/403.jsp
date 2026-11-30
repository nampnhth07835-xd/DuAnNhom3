<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<c:set var="pageTitle" value="403 — Không có quyền truy cập | L'Amour Dining"/>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>
<main class="error-shell">
    <div class="error-box">
        <div class="error-code">403</div>
        <h2>Khu vực giới hạn quyền truy cập</h2>
        <p class="text-muted mb-3"><c:out value="${not empty errorMessage ? errorMessage : 'Tài khoản hiện tại của bạn không được cấp quyền truy cập vào trang này.'}"/></p>
        <div class="flex-center flex-wrap gap-sm">
            <a href="${ctx}/home" class="btn btn-primary"><i class="fa-solid fa-house"></i> Về trang chủ</a>
            <a href="${ctx}/auth/login" class="btn btn-outline"><i class="fa-solid fa-right-to-bracket"></i> Đổi tài khoản</a>
        </div>
    </div>
</main>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
