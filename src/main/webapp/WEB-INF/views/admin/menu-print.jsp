<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%-- ==============================================================================
     [VŨ - R212] BẢN IN PDF BẢNG GIÁ THỰC ĐƠN & COMBO CẶP ĐÔI (tiếng Việt có dấu)
     Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3) — Được gọi từ AdminMenuComboServlet (?action=printMenu)
     Hoạt động: Render bảng giá Combo & Món lẻ theo layout @media print để Admin in hoặc lưu PDF trực tiếp từ trình duyệt.
     ============================================================================== --%>
<c:set var="ctx" value="${pageContext.request.contextPath}"/>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <title>Bảng giá thực đơn &amp; combo cặp đôi | L'Amour Dining</title>
    <style>
        body { font-family: 'Segoe UI', Arial, sans-serif; color: #261C20; margin: 24px; background: #fff; }
        .hdr { background: #7B1E3B; color: #fff; padding: 18px 24px; border-radius: 10px; display: flex; justify-content: space-between; align-items: center; }
        .hdr h1 { margin: 0; font-size: 20px; }
        .hdr small { color: #F5DFC2; }
        .actions { margin: 14px 0; display: flex; gap: 10px; }
        .btn { padding: 8px 16px; border-radius: 6px; border: 1px solid #7B1E3B; cursor: pointer; text-decoration: none; font-size: 13px; font-weight: 600; }
        .btn-primary { background: #7B1E3B; color: #fff; }
        .btn-outline { background: #fff; color: #7B1E3B; }
        h2 { color: #7B1E3B; border-bottom: 2px solid #C8A26A; padding-bottom: 4px; margin-top: 24px; font-size: 16px; }
        table { width: 100%; border-collapse: collapse; margin-top: 8px; font-size: 12.5px; }
        th { background: #3A222B; color: #fff; text-align: left; padding: 8px; }
        td { padding: 7px 8px; border-bottom: 1px solid #E8DFE2; }
        tr:nth-child(even) { background: #FAF7F8; }
        .price { text-align: right; font-weight: 600; white-space: nowrap; }
        @media print { .no-print { display: none !important; } body { margin: 10px; } }
    </style>
</head>
<body>
<div class="hdr">
    <div>
        <h1>Bảng giá thực đơn &amp; combo cặp đôi — L'Amour Dining</h1>
        <small>Ngày xuất bảng giá: <c:out value="${printedDate}"/> · Hỗ trợ in trực tiếp sang PDF tiếng Việt có dấu</small>
    </div>
    <div class="no-print">
        <button type="button" class="btn btn-outline" onclick="window.print()">In / lưu PDF</button>
    </div>
</div>

<div class="actions no-print">
    <a href="${ctx}/admin/menu" class="btn btn-outline">&larr; Quay lại quản lý thực đơn</a>
    <a href="${ctx}/admin/menu?action=exportPdf<c:if test='${not empty restaurantId}'>&amp;restaurantId=${restaurantId}</c:if>" class="btn btn-primary">Tải file PDF (.pdf)</a>
    <a href="${ctx}/admin/menu?action=exportExcel<c:if test='${not empty restaurantId}'>&amp;restaurantId=${restaurantId}</c:if>" class="btn btn-outline">Tải file Excel (.xlsx)</a>
</div>

<h2>1. Bảng giá combo cặp đôi</h2>
<table>
    <thead>
        <tr>
            <th>#</th>
            <th>Nhà hàng</th>
            <th>Tên combo</th>
            <th>Loại</th>
            <th>Dịp &amp; khung giờ</th>
            <th>Món trong combo</th>
            <th style="text-align: right;">Giá gốc</th>
            <th style="text-align: right;">Giá ưu đãi</th>
            <th>Trạng thái</th>
        </tr>
    </thead>
    <tbody>
        <c:forEach var="c" items="${combos}">
            <tr>
                <td>#${c.comboId}</td>
                <td><c:out value="${c.restaurantName}"/></td>
                <td><strong><c:out value="${c.comboName}"/></strong></td>
                <td><c:out value="${CodeLabels.of(c.comboType)}"/></td>
                <td><c:out value="${not empty c.occasionTag ? c.occasionTag : '—'}"/> <c:if test="${not empty c.applicableSlotName}">(<c:out value="${c.applicableSlotName}"/>)</c:if></td>
                <td>
                    <c:forEach var="d" items="${c.details}" varStatus="st">
                        ${d.quantity}x <c:out value="${d.itemName}"/><c:if test="${!st.last}">, </c:if>
                    </c:forEach>
                </td>
                <td class="price"><fmt:formatNumber value="${c.comboPrice}" type="number" groupingUsed="true"/> đ</td>
                <td class="price">
                    <c:choose>
                        <c:when test="${not empty c.promotionalPrice}"><fmt:formatNumber value="${c.promotionalPrice}" type="number" groupingUsed="true"/> đ</c:when>
                        <c:otherwise>—</c:otherwise>
                    </c:choose>
                </td>
                <td><c:out value="${c.status}"/></td>
            </tr>
        </c:forEach>
    </tbody>
</table>

<h2>2. Danh mục thực đơn món lẻ</h2>
<table>
    <thead>
        <tr>
            <th>#</th>
            <th>Nhà hàng</th>
            <th>Tên món ăn</th>
            <th>Nhóm món</th>
            <th>Chế độ</th>
            <th>Thành phần dị ứng</th>
            <th style="text-align: right;">Đơn giá</th>
            <th>Trạng thái kho</th>
        </tr>
    </thead>
    <tbody>
        <c:forEach var="m" items="${menuItems}">
            <tr>
                <td>#${m.itemId}</td>
                <td><c:out value="${m.restaurantName}"/></td>
                <td><strong><c:out value="${m.itemName}"/></strong></td>
                <td><c:out value="${m.category}"/></td>
                <td>${m.vegetarian ? 'Món chay' : 'Món mặn'}</td>
                <td><c:out value="${not empty m.allergenIngredients ? m.allergenIngredients : '—'}"/></td>
                <td class="price"><fmt:formatNumber value="${m.unitPrice}" type="number" groupingUsed="true"/> đ</td>
                <td><c:out value="${m.status}"/></td>
            </tr>
        </c:forEach>
    </tbody>
</table>
</body>
</html>
