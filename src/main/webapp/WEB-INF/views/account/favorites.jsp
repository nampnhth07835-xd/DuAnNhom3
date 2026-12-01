<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 24px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-heart"></i> Bộ sưu tập cá nhân</div>
                <h1 class="section-title mb-0">Combo &amp; Thực đơn Yêu thích</h1>
                <p class="section-subtitle">Lưu nhanh các combo và món ăn ưng ý cho các dịp kỷ niệm sắp tới.</p>
            </div>
            <div class="flex gap-sm">
                <a href="${ctx}/restaurants" class="btn btn-outline btn-sm">Xem Sơ đồ bàn</a>
                <a href="${ctx}/menu" class="btn btn-primary btn-sm">Xem Thực đơn &amp; Combo</a>
            </div>
        </div>

        <!-- Favorite Combos & Menu Items -->
        <h2 class="mb-2" style="font-size: 1.4rem;">Combo &amp; Món ăn Yêu thích (${favoriteMenus.size()})</h2>
        <c:choose>
            <c:when test="${empty favoriteMenus}">
                <div class="card"><div class="card-body text-muted text-center">Chưa lưu Combo hoặc Món ăn yêu thích nào.</div></div>
            </c:when>
            <c:otherwise>
                <div class="grid grid-3">
                    <c:forEach var="fm" items="${favoriteMenus}">
                        <div class="card">
                            <div class="card-body">
                                <div class="flex-between mb-1">
                                    <span class="badge ${not empty fm.comboId ? 'badge-gold' : 'badge-info'}">
                                        ${not empty fm.comboId ? 'COMBO CẶP ĐÔI' : fm.itemCategory}
                                    </span>
                                    <form method="post" action="${ctx}/favorites">
                                        <input type="hidden" name="target" value="menu">
                                        <c:if test="${not empty fm.comboId}"><input type="hidden" name="comboId" value="${fm.comboId}"></c:if>
                                        <c:if test="${not empty fm.itemId}"><input type="hidden" name="itemId" value="${fm.itemId}"></c:if>
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">&times; Bỏ lưu</button>
                                    </form>
                                </div>
                                <h4 class="mb-1"><c:out value="${not empty fm.comboName ? fm.comboName : fm.itemName}"/></h4>
                                <strong style="color: var(--color-primary);">
                                    <fmt:formatNumber value="${not empty fm.comboPrice ? fm.comboPrice : fm.itemPrice}" type="number" groupingUsed="true"/> đ
                                </strong>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
