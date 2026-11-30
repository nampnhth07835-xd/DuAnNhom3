<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<c:set var="pageTitle" value="404 — Không tìm thấy trang | L'Amour Dining"/>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>
<main class="error-shell">
    <div class="error-box">
        <div class="error-code">404</div>
        <h2>Không tìm thấy trang yêu cầu</h2>
        <p class="text-muted mb-3">Đường dẫn bạn truy cập không tồn tại hoặc chức năng này thuộc các giai đoạn tiếp theo.</p>
        <div class="flex-center flex-wrap gap-sm">
            <a href="${ctx}/home" class="btn btn-primary"><i class="fa-solid fa-house"></i> Về trang chủ</a>
            <button type="button" onclick="history.back()" class="btn btn-ghost"><i class="fa-solid fa-arrow-left"></i> Quay lại</button>
        </div>
    </div>
</main>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
