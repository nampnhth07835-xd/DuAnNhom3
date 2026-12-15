<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%-- ==============================================================================
     [VŨ - GIAO DIỆN QUẢN LÝ THỰC ĐƠN, COMBO & BẾP (ADMIN)] URL: /admin/menu (AdminMenuComboServlet)
     Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3) — Gồm 9 chức năng (R207–R215):
       - [VŨ - R207] Quản lý danh mục món ăn lẻ (Thêm / Sửa / Xóa / Lọc)
       - [VŨ - R208] Quản lý Combo cặp đôi, chi tiết món trong Combo, cờ đổi món & Job bảo trì Combo
       - [VŨ - R209] Hàng đợi tiếp nhận & cập nhật tiến độ chế biến của Bếp (PENDING -> PREPARING -> COMPLETED)
       - [VŨ - R210] Quản lý Khung giờ phục vụ (Thêm / Sửa / Xóa khung giờ & phụ thu)
       - [VŨ - R211] Bật/Tắt nhanh trạng thái phục vụ món ăn (Đang phục vụ / Tạm ngưng) & Mở lại đầu ngày
       - [VŨ - R212] Xuất bảng giá Thực đơn & Combo ra Excel (.xlsx), PDF nhị phân (.pdf) và Bản in PDF
       - [VŨ - R213] Thiết lập giá khuyến mãi Combo theo Dịp đặc biệt, Khung giờ & ngày hiệu lực / Gỡ KM
       - [VŨ - R214] Bảng cảnh báo đỏ các Combo đang chứa món tạm ngưng & xử lý 1-click (Thay món / Mở bán / Ẩn Combo)
       - [VŨ - R215] Tải file mẫu Excel & Import hàng loạt Món ăn + Combo (Modal Import Excel)
     ============================================================================== --%>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Quick Ops KPIs -->
        <div class="grid grid-4 mb-3">
            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Tổng món thực đơn</div>
                    <div class="kpi-value">${not empty totalItemsCount ? totalItemsCount : menuItems.size()}</div>
                    <div class="text-muted" style="font-size: 0.76rem;">Combo cặp đôi: <strong>${combos.size()}</strong></div>
                </div>
                <span class="kpi-icon" style="background: var(--color-info-bg); color: var(--color-info);"><i class="fa-solid fa-utensils"></i></span>
            </div>
            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Món tạm ngưng phục vụ</div>
                    <div class="kpi-value" style="color: ${outOfStockCount > 0 ? 'var(--color-danger)' : 'var(--color-success)'};">${not empty outOfStockCount ? outOfStockCount : 0}</div>
                    <div class="text-muted" style="font-size: 0.76rem;">Combo bị ảnh hưởng: <strong>${affectedCombos.size()}</strong></div>
                </div>
                <span class="kpi-icon" style="background: #FDECEC; color: var(--color-danger);"><i class="fa-solid fa-triangle-exclamation"></i></span>
            </div>
            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Combo đang khuyến mãi</div>
                    <div class="kpi-value" style="color: var(--color-primary);">${not empty activePromoCount ? activePromoCount : 0}</div>
                    <div class="text-muted" style="font-size: 0.76rem;">Khung giờ phục vụ: <strong>${allTimeSlots.size()}</strong></div>
                </div>
                <span class="kpi-icon" style="background: var(--color-accent-soft); color: var(--color-accent-dark);"><i class="fa-solid fa-tags"></i></span>
            </div>
            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Món đang làm (khách đang ngồi)</div>
                    <div class="kpi-value">${not empty pendingKitchenCount ? pendingKitchenCount : 0}</div>
                    <div class="text-muted" style="font-size: 0.76rem;">Tổng hàng đợi bếp: <strong>${kitchenQueue.size()}</strong></div>
                </div>
                <span class="kpi-icon" style="background: var(--color-success-bg); color: var(--color-success);"><i class="fa-solid fa-fire-burner"></i></span>
            </div>
        </div>

        <%-- [VŨ - R214] Bảng cảnh báo các Combo đang ACTIVE có chứa món tạm ngưng phục vụ + 3 nút xử lý nhanh (Thay món / Mở bán lại / Ẩn Combo) --%>
        <c:if test="${not empty affectedCombos}">
            <div class="card mb-3" style="border: 2px solid var(--color-danger);">
                <div class="card-header flex-between" style="background: #FDECEC;">
                    <h4 class="mb-0" style="color: var(--color-danger);">
                        <i class="fa-solid fa-triangle-exclamation"></i> Cảnh báo combo đang có món tạm ngưng phục vụ (${affectedCombos.size()}) — Xử lý nhanh
                    </h4>
                    <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                        <input type="hidden" name="action" value="restoreAllStock">
                        <input type="hidden" name="restaurantId" value="${restaurantId}">
                        <button type="submit" class="btn btn-success btn-sm"><i class="fa-solid fa-rotate-left"></i> Bật phục vụ lại toàn bộ món</button>
                    </form>
                </div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Combo đang ACTIVE</th>
                                <th>Món đang tạm ngưng</th>
                                <th>Thay nhanh bằng món khác đang phục vụ</th>
                                <th style="text-align: right;">Xử lý nhanh</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:forEach var="ac" items="${affectedCombos}">
                                <tr>
                                    <td>
                                        <strong><c:out value="${ac.comboName}"/></strong>
                                    </td>
                                    <td>
                                        <span class="badge badge-danger"><c:out value="${ac.itemName}"/> (Tạm ngưng)</span>
                                    </td>
                                    <td>
                                        <form method="post" action="${ctx}/admin/menu" class="flex gap-sm">
                                            <input type="hidden" name="action" value="replaceComboItem">
                                            <input type="hidden" name="comboDetailId" value="${ac.comboDetailId}">
                                            <select name="newItemId" class="form-select" style="width: 210px; padding: 4px 8px; font-size: 0.8rem;">
                                                <c:forEach var="mi" items="${allMenuItems}">
                                                    <c:if test="${mi.status == 'AVAILABLE'}">
                                                        <option value="${mi.itemId}"><c:out value="${mi.itemName}"/></option>
                                                    </c:if>
                                                </c:forEach>
                                            </select>
                                            <button type="submit" class="btn btn-outline btn-sm">Thay món</button>
                                        </form>
                                    </td>
                                    <td style="text-align: right; white-space: nowrap;">
                                        <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                                            <input type="hidden" name="action" value="toggleStock">
                                            <input type="hidden" name="itemId" value="${ac.itemId}">
                                            <input type="hidden" name="status" value="AVAILABLE">
                                            <button type="submit" class="btn btn-success btn-sm">Mở bán lại</button>
                                        </form>
                                        <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                                            <input type="hidden" name="action" value="toggleComboStatus">
                                            <input type="hidden" name="comboId" value="${ac.comboId}">
                                            <input type="hidden" name="status" value="INACTIVE">
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Ẩn combo</button>
                                        </form>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>
        </c:if>

        <%-- [VŨ - R207, R208, R210, R211, R212, R213, R215] Thanh lọc tổng hợp & các nút thao tác nhanh (Thêm món, Tạo Combo, Thêm khung giờ, Reset đầu ngày, Job Combo, Xuất Excel/PDF, Import Excel) --%>
        <div class="card mb-3" style="overflow: visible;"><%-- visible: menu tha xuong "Xuat / nhap file" khong bi cat --%>
            <div class="card-body">
                <form method="get" action="${ctx}/admin/menu" class="flex flex-wrap gap-sm mb-2" style="align-items: center;">
                    <span class="badge badge-primary" style="padding: 8px 12px; font-size: 0.82rem;">
                        <i class="fa-solid fa-store"></i> <c:out value="${not empty primaryRestaurant ? primaryRestaurant.restaurantName : 'La Vie en Rose'}"/>
                    </span>
                    <input type="text" name="keyword" class="form-control" style="width: 190px;" value="<c:out value='${keyword}'/>" placeholder="Tìm món / combo...">
                    <select name="category" class="form-select" style="width: 155px;">
                        <option value="">Mọi nhóm món</option>
                        <option value="APPETIZER" ${categoryFilter == 'APPETIZER' ? 'selected' : ''}>Khai vị</option>
                        <option value="MAIN_COURSE" ${categoryFilter == 'MAIN_COURSE' ? 'selected' : ''}>Món chính</option>
                        <option value="DESSERT" ${categoryFilter == 'DESSERT' ? 'selected' : ''}>Tráng miệng</option>
                        <option value="DRINK" ${categoryFilter == 'DRINK' ? 'selected' : ''}>Đồ uống</option>
                        <option value="WINE" ${categoryFilter == 'WINE' ? 'selected' : ''}>Rượu vang</option>
                    </select>
                    <select name="stockStatus" class="form-select" style="width: 175px;">
                        <option value="">Mọi trạng thái phục vụ</option>
                        <option value="AVAILABLE" ${stockFilter == 'AVAILABLE' ? 'selected' : ''}>Đang phục vụ</option>
                        <option value="OUT_OF_STOCK" ${stockFilter == 'OUT_OF_STOCK' ? 'selected' : ''}>Tạm ngưng phục vụ</option>
                    </select>
                    <select name="promoStatus" class="form-select" style="width: 170px;">
                        <option value="">Mọi ưu đãi combo</option>
                        <option value="ACTIVE_PROMO" ${promoFilter == 'ACTIVE_PROMO' ? 'selected' : ''}>Đang khuyến mãi</option>
                        <option value="EXPIRED_PROMO" ${promoFilter == 'EXPIRED_PROMO' ? 'selected' : ''}>Ưu đãi hết hạn</option>
                        <option value="NO_PROMO" ${promoFilter == 'NO_PROMO' ? 'selected' : ''}>Chưa có ưu đãi</option>
                    </select>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-filter"></i> Lọc</button>
                    <a href="${ctx}/admin/menu" class="btn btn-ghost btn-sm">Đặt lại</a>
                </form>

                <div class="flex flex-wrap gap-sm" style="padding-top: 10px; border-top: 1px solid var(--color-border);">
                    <button type="button" class="btn btn-primary btn-sm" onclick="openMenuModal()"><i class="fa-solid fa-plus"></i> Thêm món ăn</button>
                    <button type="button" class="btn btn-gold btn-sm" onclick="openComboModal()"><i class="fa-solid fa-plus"></i> Tạo combo &amp; ưu đãi</button>

                    <!-- R211: Daily Bulk Availability Reset -->
                    <form method="post" action="${ctx}/admin/menu" style="display: inline;" data-confirm="Bật phục vụ lại cho toàn bộ món đang tạm ngưng vào đầu ngày mới?">
                        <input type="hidden" name="action" value="restoreAllStock">
                        <input type="hidden" name="restaurantId" value="${restaurantId}">
                        <button type="submit" class="btn btn-outline btn-sm"><i class="fa-solid fa-sun"></i> Bật phục vụ lại đầu ngày</button>
                    </form>

                    <!-- R208: Background Combo Maintenance Job Manual Trigger -->
                    <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                        <input type="hidden" name="action" value="runComboJob">
                        <button type="submit" class="btn btn-outline btn-sm" title="Gỡ ưu đãi quá hạn & kiểm tra trạng thái món trong Combo"><i class="fa-solid fa-robot"></i> Chạy job combo</button>
                    </form>

                    <!-- R212 + R215: Xuat Excel / PDF / Ban in + Nhap Excel thanh nut bam truc tiep gon gang (bo dropdown trong dropdown) -->
                    <a class="btn btn-outline btn-sm" href="${ctx}/admin/menu?action=exportExcel"><i class="fa-solid fa-file-excel" style="color: #15803D;"></i> Xuất Excel</a>
                    <a class="btn btn-outline btn-sm" href="${ctx}/admin/menu?action=exportPdf"><i class="fa-solid fa-file-pdf" style="color: #B91C1C;"></i> Xuất PDF</a>
                    <a class="btn btn-outline btn-sm" href="${ctx}/admin/menu?action=printMenu" target="_blank"><i class="fa-solid fa-print"></i> In</a>
                    <button type="button" class="btn btn-outline btn-sm" onclick="App.openModal('importExcelModal')"><i class="fa-solid fa-file-import"></i> Nhập Excel</button>
                </div>
            </div>
        </div>

        <%-- [VŨ - R207 & R211] Khu vực 1: Danh mục món ăn lẻ theo Nhóm cha -> Món con (mẫu DuAnNhom2) --%>
        <div class="card mb-3">
            <div class="card-header flex-between flex-wrap gap-sm">
                <h3 class="mb-0">1. Danh mục món ăn lẻ (Nhóm món &rarr; Món con)</h3>
                <span class="text-muted" style="font-size: 0.8rem;">Tổng ${fn:length(menuItems)} món · bấm trạng thái để bật/tắt nhanh</span>
            </div>
            <div class="card-body" style="display: grid; gap: 14px;">
                <c:if test="${empty menuItems}">
                    <div class="text-muted" style="text-align: center; padding: 20px;">Chưa có món ăn nào khớp bộ lọc.</div>
                </c:if>
                <c:forTokens var="courseSpec" items="APPETIZER|Khai vị|fa-leaf,MAIN_COURSE|Món chính|fa-utensils,DESSERT|Tráng miệng|fa-ice-cream,DRINK|Đồ uống|fa-martini-glass-citrus,WINE|Rượu vang|fa-wine-glass" delims=",">
                    <c:set var="cp" value="${fn:split(courseSpec, '|')}"/>
                    <c:set var="cCode" value="${cp[0]}"/>
                    <c:set var="cName" value="${cp[1]}"/>
                    <c:set var="cIcon" value="${cp[2]}"/>
                    <c:set var="cCount" value="0"/>
                    <c:forEach var="cm" items="${menuItems}">
                        <c:if test="${cm.category == cCode}"><c:set var="cCount" value="${cCount + 1}"/></c:if>
                    </c:forEach>
                    <c:if test="${cCount > 0 or empty categoryFilter}">
                        <details class="card" open style="border: 1px solid var(--color-border); box-shadow: none;">
                            <summary class="flex-between flex-wrap gap-sm" style="padding: 11px 16px; background: #FDF7F9; cursor: pointer; list-style: none;">
                                <div class="flex gap-sm" style="align-items: center;">
                                    <i class="fa-solid ${cIcon}" style="color: var(--color-primary);"></i>
                                    <strong><c:out value="${cName}"/></strong>
                                    <span class="badge badge-neutral">${cCount} món</span>
                                </div>
                                <button type="button" class="btn btn-primary btn-sm"
                                        onclick="event.stopPropagation(); openMenuModal('${cCode}')">
                                    <i class="fa-solid fa-plus"></i> Thêm vào <c:out value="${cName}"/>
                                </button>
                            </summary>
                            <div class="table-responsive">
                                <table class="data-table" data-pager="page_${cCode}">
                                    <thead>
                                        <tr>
                                            <th>Món con &amp; dị ứng</th>
                                            <th>Đơn giá</th>
                                            <th>Trạng thái phục vụ</th>
                                            <th style="text-align: right;">Thao tác</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <c:choose>
                                            <c:when test="${cCount == 0}">
                                                <tr><td colspan="4" class="text-muted" style="text-align: center; padding: 14px;">Nhóm <c:out value="${cName}"/> chưa có món nào.</td></tr>
                                            </c:when>
                                            <c:otherwise>
                                                <c:forEach var="m" items="${menuItems}">
                                                    <c:if test="${m.category == cCode}">
                                                        <tr>
                                                            <td>
                                                                <div class="flex gap-sm" style="align-items: center;">
                                                                    <div class="img-thumb-box">
                                                                        <c:choose>
                                                                            <c:when test="${not empty m.imageUrl}">
                                                                                <c:set var="mThumb" value="${fn:startsWith(m.imageUrl, 'http') or fn:startsWith(m.imageUrl, ctx) ? m.imageUrl : (fn:startsWith(m.imageUrl, '/') ? ctx.concat(m.imageUrl) : ctx.concat('/').concat(m.imageUrl))}"/>
                                                                                <img src="${mThumb}" alt="<c:out value='${m.itemName}'/>"
                                                                                     onerror="this.parentElement.innerHTML='<div class=\'img-placeholder is-sm\'><i class=\'fa-solid fa-utensils\'></i></div>';">
                                                                            </c:when>
                                                                            <c:otherwise>
                                                                                <div class="img-placeholder is-sm"><i class="fa-solid fa-utensils"></i></div>
                                                                            </c:otherwise>
                                                                        </c:choose>
                                                                    </div>
                                                                    <div>
                                                                        <strong><c:out value="${m.itemName}"/></strong>
                                                                        <c:if test="${m.vegetarian}"><span class="badge badge-success">Chay</span></c:if>
                                                                        <c:if test="${not empty m.allergenIngredients}">
                                                                            <div class="text-muted" style="font-size: 0.76rem;">Dị ứng: <c:out value="${m.allergenIngredients}"/></div>
                                                                        </c:if>
                                                                    </div>
                                                                </div>
                                                            </td>
                                                            <td style="white-space: nowrap;"><fmt:formatNumber value="${m.unitPrice}" type="number" groupingUsed="true"/> đ</td>
                                                            <td>
                                                                <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                                                                    <input type="hidden" name="action" value="toggleStock">
                                                                    <input type="hidden" name="itemId" value="${m.itemId}">
                                                                    <input type="hidden" name="status" value="${m.status == 'AVAILABLE' ? 'OUT_OF_STOCK' : 'AVAILABLE'}">
                                                                    <button type="submit" class="badge ${m.status == 'AVAILABLE' ? 'badge-success' : 'badge-danger'}" style="border: none; cursor: pointer;" title="Bấm để chuyển Đang phục vụ / Tạm ngưng">
                                                                        ${m.status == 'AVAILABLE' ? 'Đang phục vụ' : 'Tạm ngưng'}
                                                                    </button>
                                                                </form>
                                                            </td>
                                                            <td style="text-align: right; white-space: nowrap;">
                                                                <button type="button" class="btn btn-ghost btn-sm"
                                                                        data-id="${m.itemId}" data-rest="${m.restaurantId}" data-name="<c:out value='${m.itemName}'/>"
                                                                        data-cat="<c:out value='${m.category}'/>" data-price="${m.unitPrice}"
                                                                        data-veg="${m.vegetarian}" data-allergen="<c:out value='${m.allergenIngredients}'/>"
                                                                        data-status="<c:out value='${m.status}'/>" data-img="<c:out value='${m.imageUrl}'/>"
                                                                        onclick="editMenuFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                                                <form method="post" action="${ctx}/admin/menu" style="display: inline;" data-confirm="Xóa món này khỏi danh mục?">
                                                                    <input type="hidden" name="action" value="deleteMenuItem">
                                                                    <input type="hidden" name="itemId" value="${m.itemId}">
                                                                    <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                                                    <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                                                </form>
                                                            </td>
                                                        </tr>
                                                    </c:if>
                                                </c:forEach>
                                            </c:otherwise>
                                        </c:choose>
                                    </tbody>
                                </table>
                            </div>
                        </details>
                    </c:if>
                </c:forTokens>
            </div>
        </div>

        <%-- [VŨ - R208 & R213] Khu vực 2: Bảng Combo cặp đôi, thiết lập ưu đãi/khuyến mãi, quản lý món thành phần & bật/tắt quyền đổi món --%>
        <div class="card mb-3">
            <div class="card-header flex-between flex-wrap gap-sm">
                <h3 class="mb-0">2. Combo cặp đôi &amp; ưu đãi</h3>
                <span class="text-muted" style="font-size: 0.8rem;">Bấm nhãn món để bật/tắt đổi món · tải ảnh trực tiếp trong Sửa combo</span>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Combo, trạng thái &amp; dịp ưu đãi</th>
                            <th>Giá gốc / khuyến mãi &amp; khung giờ</th>
                            <th>Chi tiết món (bấm nhãn để bật/tắt đổi món)</th>
                            <th style="text-align: right;">Thêm món &amp; thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="cb" items="${combos}">
                            <tr>
                                <td>
                                    <div class="flex gap-sm" style="align-items: center;">
                                        <div class="img-thumb-box">
                                            <c:choose>
                                                <c:when test="${not empty cb.imageUrl}">
                                                    <c:set var="cThumb" value="${fn:startsWith(cb.imageUrl, 'http') or fn:startsWith(cb.imageUrl, ctx) ? cb.imageUrl : (fn:startsWith(cb.imageUrl, '/') ? ctx.concat(cb.imageUrl) : ctx.concat('/').concat(cb.imageUrl))}"/>
                                                    <img src="${cThumb}" alt="<c:out value='${cb.comboName}'/>"
                                                         onerror="this.parentElement.innerHTML='<div class=\'img-placeholder is-sm\'><i class=\'fa-solid fa-wine-glass\'></i></div>';">
                                                </c:when>
                                                <c:otherwise>
                                                    <div class="img-placeholder is-sm"><i class="fa-solid fa-wine-glass"></i></div>
                                                </c:otherwise>
                                            </c:choose>
                                        </div>
                                        <div>
                                            <div class="flex flex-wrap gap-sm" style="align-items: center;">
                                                <strong><c:out value="${cb.comboName}"/></strong>
                                                <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                                                    <input type="hidden" name="action" value="toggleComboStatus">
                                                    <input type="hidden" name="comboId" value="${cb.comboId}">
                                                    <input type="hidden" name="status" value="${cb.status == 'ACTIVE' ? 'INACTIVE' : 'ACTIVE'}">
                                                    <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                                    <button type="submit" class="badge ${cb.status == 'ACTIVE' ? 'badge-success' : 'badge-neutral'}" style="border: none; cursor: pointer;" title="Bấm để bật/tắt Combo">
                                                        <c:out value="${cb.status}"/>
                                                    </button>
                                                </form>
                                            </div>
                                            <div class="text-muted" style="font-size: 0.78rem; margin-top: 3px;">
                                                <c:out value="${cb.restaurantName}"/> · <span class="badge badge-gold"><c:out value="${CodeLabels.of(cb.comboType)}"/></span>
                                                <span class="badge badge-neutral">${cb.totalItemsCount} món</span>
                                                <c:if test="${not empty cb.occasionTag}"><span class="badge badge-primary"><c:out value="${cb.occasionTag}"/></span></c:if>
                                            </div>
                                        </div>
                                    </div>
                                    <c:if test="${cb.hasOutOfStockItem}">
                                        <span class="badge badge-danger mt-1">Có món đang tạm ngưng!</span>
                                    </c:if>
                                </td>
                                <td style="white-space: nowrap; font-size: 0.84rem;">
                                    <div>Gốc: <strong><fmt:formatNumber value="${cb.comboPrice}" type="number" groupingUsed="true"/> đ</strong></div>
                                    <c:if test="${not empty cb.promotionalPrice}">
                                        <div style="color: var(--color-primary); font-weight: 700;">
                                            KM: <fmt:formatNumber value="${cb.promotionalPrice}" type="number" groupingUsed="true"/> đ
                                            <c:if test="${cb.promoActiveNow}"><span class="badge badge-success" style="font-size: 0.65rem;">Đang chạy</span></c:if>
                                        </div>
                                        <c:if test="${not empty cb.promoStartDate or not empty cb.promoEndDate}">
                                            <div class="text-muted" style="font-size: 0.74rem;"><c:out value="${cb.promoStartDate}"/> &rarr; <c:out value="${cb.promoEndDate}"/></div>
                                        </c:if>
                                    </c:if>
                                    <c:if test="${not empty cb.applicableSlotName}">
                                        <div class="text-muted" style="font-size: 0.75rem;"><i class="fa-regular fa-clock"></i> <c:out value="${cb.applicableSlotName}"/></div>
                                    </c:if>
                                </td>
                                <td>
                                    <c:forEach var="cd" items="${cb.details}">
                                        <div style="font-size: 0.82rem; margin-bottom: 4px; display: flex; align-items: center; gap: 6px; flex-wrap: wrap;">
                                            <span>• ${cd.quantity}x <c:out value="${cd.itemName}"/></span>
                                            <c:if test="${cd.itemStatus == 'OUT_OF_STOCK'}"><span class="badge badge-danger" style="font-size: 0.65rem;">Tạm ngưng</span></c:if>
                                            <c:choose>
                                                <c:when test="${cd.itemCategory == 'MAIN_COURSE'}">
                                                    <span class="badge badge-neutral" style="font-size: 0.68rem;" title="Món chính trong combo luôn cố định, không cho phép đổi">Cố định · Món chính</span>
                                                </c:when>
                                                <c:otherwise>
                                                    <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                                                        <input type="hidden" name="action" value="toggleDetailSwap">
                                                        <input type="hidden" name="comboDetailId" value="${cd.comboDetailId}">
                                                        <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                                        <button type="submit" class="badge ${cd.optionalSwap ? 'badge-info' : 'badge-neutral'}" style="border: none; cursor: pointer; font-size: 0.68rem;" title="Bấm để bật/tắt cho phép khách đổi món">
                                                            ${cd.optionalSwap ? 'Đổi được' : 'Cố định'}
                                                        </button>
                                                    </form>
                                                </c:otherwise>
                                            </c:choose>
                                            <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                                                <input type="hidden" name="action" value="deleteComboDetail">
                                                <input type="hidden" name="comboDetailId" value="${cd.comboDetailId}">
                                                <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                                <button type="submit" style="border: none; background: none; color: var(--color-danger); cursor: pointer;" title="Gỡ món">&times;</button>
                                            </form>
                                        </div>
                                    </c:forEach>
                                </td>
                                <td style="text-align: right;">
                                    <div class="flex flex-wrap gap-sm mb-2" style="justify-content: flex-end;">
                                        <button type="button" class="btn btn-outline btn-sm"
                                                data-id="${cb.comboId}" data-rest="${cb.restaurantId}"
                                                data-name="<c:out value='${cb.comboName}'/>"
                                                data-type="<c:out value='${cb.comboType}'/>"
                                                data-count="${cb.totalItemsCount}"
                                                data-details="<c:forEach var="cd" items="${cb.details}" varStatus="ds">${cd.itemId}:${cd.quantity}:${cd.optionalSwap ? 1 : 0}${ds.last ? '' : ';'}</c:forEach>"
                                                data-price="${cb.comboPrice}"
                                                data-promo="${cb.promotionalPrice}"
                                                data-occasion="<c:out value='${cb.occasionTag}'/>"
                                                data-slot="${cb.applicableSlotId}"
                                                data-start="${cb.promoStartDate}"
                                                data-end="${cb.promoEndDate}"
                                                data-desc="<c:out value='${cb.description}'/>"
                                                data-status="<c:out value='${cb.status}'/>"
                                                data-img="<c:out value='${cb.imageUrl}'/>"
                                                onclick="editComboFromBtn(this)">
                                            <i class="fa-solid fa-pen"></i> Sửa / ưu đãi
                                        </button>
                                        <c:if test="${not empty cb.promotionalPrice}">
                                            <form method="post" action="${ctx}/admin/menu" style="display: inline;">
                                                <input type="hidden" name="action" value="clearPromo">
                                                <input type="hidden" name="comboId" value="${cb.comboId}">
                                                <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                                <button type="submit" class="btn btn-ghost btn-sm" title="Hủy khuyến mãi">Gỡ KM</button>
                                            </form>
                                        </c:if>
                                        <form method="post" action="${ctx}/admin/menu" style="display: inline;" data-confirm="Xóa Combo này?">
                                            <input type="hidden" name="action" value="deleteCombo">
                                            <input type="hidden" name="comboId" value="${cb.comboId}">
                                            <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                        </form>
                                    </div>
                                    <form method="post" action="${ctx}/admin/menu" class="flex flex-wrap gap-sm" style="justify-content: flex-end; align-items: center;">
                                        <input type="hidden" name="action" value="addComboDetail">
                                        <input type="hidden" name="comboId" value="${cb.comboId}">
                                        <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                        <select name="itemId" class="form-select" style="width: 175px; padding: 5px; font-size: 0.78rem;">
                                            <c:forTokens var="grpP" items="APPETIZER|Khai vị,MAIN_COURSE|Món chính,DESSERT|Tráng miệng,DRINK|Đồ uống,WINE|Rượu vang" delims=",">
                                                <c:set var="gp2" value="${fn:split(grpP, '|')}"/>
                                                <optgroup label="■ ${gp2[1]}">
                                                    <c:forEach var="mi" items="${allMenuItems}">
                                                        <c:if test="${mi.restaurantId == cb.restaurantId and mi.category == gp2[0]}">
                                                            <option value="${mi.itemId}">&nbsp;&nbsp;↳ <c:out value="${mi.itemName}"/></option>
                                                        </c:if>
                                                    </c:forEach>
                                                </optgroup>
                                            </c:forTokens>
                                        </select>
                                        <input type="number" name="quantity" min="1" value="1" class="form-control" style="width: 52px; padding: 5px;">
                                        <label style="font-size: 0.76rem;"><input type="checkbox" name="isOptionalSwap" value="1"> Đổi</label>
                                        <button type="submit" class="btn btn-outline btn-sm">+ Thêm món</button>
                                    </form>
                                </td>
                            </tr>
                        </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>

        <%-- [VŨ - R210] Khu vực 3: Bảng quản lý Khung giờ & phụ thu khung giờ phục vụ (Thêm/Sửa/Xóa trực tiếp) --%>
        <div class="card mb-3">
            <div class="card-header flex-between flex-wrap gap-sm">
                <h3 class="mb-0">3. Quản lý khung giờ &amp; thời gian phục vụ</h3>
                <div class="flex gap-sm">
                    <button type="button" class="btn btn-primary btn-sm" onclick="openSlotModal()"><i class="fa-solid fa-plus"></i> Thêm khung giờ</button>
                    <a href="${ctx}/admin/slots" class="btn btn-outline btn-sm"><i class="fa-solid fa-table-cells"></i> Ma trận lịch bàn trống</a>
                </div>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page2">
                    <thead>
                        <tr>
                            <th>Nhà hàng</th>
                            <th>Tên khung giờ</th>
                            <th>Giờ bắt đầu &ndash; kết thúc</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="ts" items="${allTimeSlots}">
                            <tr>
                                <td><c:out value="${ts.restaurantName}"/></td>
                                <td><strong><c:out value="${ts.slotName}"/></strong></td>
                                <td><span class="badge badge-info">${ts.startTime} &ndash; ${ts.endTime}</span></td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${ts.slotId}" data-rest="${ts.restaurantId}"
                                            data-name="<c:out value='${ts.slotName}'/>"
                                            data-start="${ts.startTime}" data-end="${ts.endTime}"
                                            data-surcharge="${ts.slotSurcharge}"
                                            onclick="editSlotFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                    <form method="post" action="${ctx}/admin/menu" style="display: inline;" data-confirm="Xóa khung giờ này?">
                                        <input type="hidden" name="action" value="deleteTimeSlot">
                                        <input type="hidden" name="slotId" value="${ts.slotId}">
                                        <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                    </form>
                                </td>
                            </tr>
                        </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>

        <%-- [VŨ - R209] Khu vực 4: Hàng đợi Tiếp nhận & Chế biến Bếp (lọc theo từ khóa/trạng thái, xem dị ứng khách & cập nhật PENDING/PREPARING/COMPLETED) --%>
        <div class="card">
            <div class="card-header flex-between flex-wrap gap-sm">
                <h3 class="mb-0">4. Hàng đợi tiếp nhận &amp; chế biến bếp</h3>
                <form method="get" action="${ctx}/admin/menu" class="flex flex-wrap gap-sm">
                    <c:if test="${not empty restaurantId}"><input type="hidden" name="restaurantId" value="${restaurantId}"></c:if>
                    <input type="text" name="kitchenKeyword" class="form-control" style="width: 190px; padding: 5px 10px; font-size: 0.82rem;"
                           value="<c:out value='${kitchenKeyword}'/>" placeholder="Mã booking, tên khách, món...">
                    <select name="prepStatus" class="form-select" style="width: 150px; padding: 5px 8px; font-size: 0.82rem;">
                        <option value="">Tất cả trạng thái</option>
                        <option value="PREPARING" ${prepFilter == 'PREPARING' ? 'selected' : ''}>Đang làm (khách đang ngồi)</option>
                        <option value="PENDING" ${prepFilter == 'PENDING' ? 'selected' : ''}>Chờ làm (chưa check-in)</option>
                        <option value="COMPLETED" ${prepFilter == 'COMPLETED' ? 'selected' : ''}>Đã xong</option>
                        <option value="CANCELLED" ${prepFilter == 'CANCELLED' ? 'selected' : ''}>Đơn đã hủy</option>
                    </select>
                    <button type="submit" class="btn btn-primary btn-sm">Lọc bếp</button>
                </form>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page3">
                    <thead>
                        <tr>
                            <th>Booking &amp; nhà hàng</th>
                            <th>Món ăn &amp; nguồn</th>
                            <th>Dị ứng / yêu cầu chế biến</th>
                            <th>Tiến độ bếp</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty kitchenQueue}">
                                <tr><td colspan="4" class="text-center text-muted" style="padding: 20px;">Không có món ăn nào trong hàng đợi bếp khớp bộ lọc.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="kq" items="${kitchenQueue}">
                                    <tr>
                                        <td>
                                            <strong><c:out value="${kq.bookingCode}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${kq.bookingDate}"/> · <c:out value="${kq.bookerName}"/></div>
                                            <div class="text-muted" style="font-size: 0.75rem;"><c:out value="${kq.restaurantName}"/></div>
                                        </td>
                                        <td>
                                            <strong>${kq.quantity}x <c:out value="${kq.itemName}"/></strong>
                                            <span class="badge ${kq.itemSource == 'EXTRA_ITEM' ? 'badge-gold' : (kq.itemSource == 'COMBO_SWAPPED' ? 'badge-info' : 'badge-neutral')}"><c:choose><c:when test="${kq.itemSource == 'EXTRA_ITEM'}">Gọi thêm</c:when><c:when test="${kq.itemSource == 'COMBO_SWAPPED'}">Đổi món trong combo</c:when><c:when test="${kq.itemSource == 'COMBO_DEFAULT'}">Món trong combo</c:when><c:otherwise><c:out value="${kq.itemSource}"/></c:otherwise></c:choose></span>
                                            <c:if test="${not empty kq.servingTimeNote}">
                                                <div class="text-muted" style="font-size: 0.78rem;"><i class="fa-regular fa-clock"></i> <c:out value="${kq.servingTimeNote}"/></div>
                                            </c:if>
                                        </td>
                                        <td style="font-size: 0.82rem;">
                                            <c:if test="${not empty kq.foodAllergies}"><span class="badge badge-danger">Khách dị ứng: <c:out value="${kq.foodAllergies}"/></span></c:if>
                                            <c:if test="${not empty kq.itemAllergens}"><span class="badge badge-warning">Món chứa: <c:out value="${kq.itemAllergens}"/></span></c:if>
                                            <c:if test="${kq.vegetarian}"><span class="badge badge-success">Ăn chay</span></c:if>
                                            <div><c:out value="${kq.excludedIngredients}"/> <c:out value="${kq.seasoningRequest}"/></div>
                                        </td>
                                        <%-- Tien do tu dong: chua check-in = Cho lam; khach ngoi vao ban = Dang lam; bam Len mon = Da xong --%>
                                        <td style="white-space: nowrap;">
                                            <c:choose>
                                                <c:when test="${kq.prepStatus == 'COMPLETED'}"><span class="badge badge-success"><i class="fa-solid fa-circle-check"></i> Đã xong</span></c:when>
                                                <c:when test="${kq.prepStatus == 'PREPARING'}"><span class="badge badge-warning"><i class="fa-solid fa-fire-burner"></i> Đang làm</span></c:when>
                                                <c:when test="${kq.prepStatus == 'CANCELLED'}"><span class="badge badge-neutral">Đơn đã hủy</span></c:when>
                                                <c:otherwise><span class="badge badge-neutral" title="Khách chưa check-in"><i class="fa-regular fa-clock"></i> Chờ làm</span></c:otherwise>
                                            </c:choose>
                                            <c:if test="${kq.bookingStatus == 'ARRIVED'}">
                                                <form method="post" action="${ctx}/admin/menu" style="display: inline;"
                                                      data-confirm="${kq.prepStatus == 'COMPLETED' ? 'Hoàn tác: món quay lại Đang làm?' : 'Xác nhận đã lên món cho khách?'}">
                                                    <input type="hidden" name="action" value="updatePrepStatus">
                                                    <input type="hidden" name="detailId" value="${kq.detailId}">
                                                    <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
                                                    <input type="hidden" name="prepStatus" value="${kq.prepStatus == 'COMPLETED' ? 'PENDING' : 'COMPLETED'}">
                                                    <c:choose>
                                                        <c:when test="${kq.prepStatus == 'COMPLETED'}"><button type="submit" class="btn btn-ghost btn-sm" title="Bấm nhầm? Đưa món về Đang làm"><i class="fa-solid fa-rotate-left"></i></button></c:when>
                                                        <c:otherwise><button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-bell-concierge"></i> Lên món</button></c:otherwise>
                                                    </c:choose>
                                                </form>
                                            </c:if>
                                        </td>
                                    </tr>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>
    </main>
</div>

<%-- [VŨ - R207] Modal Thêm mới / Cập nhật thông tin Món ăn lẻ --%>
<div id="menuModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="menuModalTitle" class="mb-0">Thêm món ăn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/menu" enctype="multipart/form-data" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveMenuItem">
            <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
            <input type="hidden" id="mItemId" name="itemId" value="0">
            <input type="hidden" id="mItemRest" name="restaurantId" value="${restaurantId}">
            <input type="hidden" id="mItemImg" name="imageUrl" value="">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Nhóm món</label>
                        <select id="mItemCat" name="category" class="form-select">
                            <option value="APPETIZER">Khai vị</option>
                            <option value="MAIN_COURSE">Món chính</option>
                            <option value="DESSERT">Tráng miệng</option>
                            <option value="DRINK">Đồ uống</option>
                            <option value="WINE">Rượu vang</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Trạng thái phục vụ</label>
                        <select id="mItemStatus" name="status" class="form-select">
                            <option value="AVAILABLE">Đang phục vụ</option>
                            <option value="OUT_OF_STOCK">Tạm ngưng</option>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tên món ăn <span class="required">*</span></label>
                    <input id="mItemName" name="itemName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="form-group">
                    <label class="form-label">Ảnh món ăn</label>
                    <div id="mItemImgPreview" class="img-preview-box"></div>
                    <div class="flex gap-sm" style="align-items: center;">
                        <input id="mItemImgFile" name="imageFile" type="file" accept="image/*" class="form-control" style="padding: 7px; flex: 1;"
                               onchange="previewMenuImg(this, 'mItemImgPreview', 'fa-utensils', 'Chưa có ảnh món ăn')">
                        <button type="button" class="btn btn-ghost btn-sm" onclick="clearMenuImg('mItemImg', 'mItemImgFile', 'mItemImgPreview', 'fa-utensils', 'Chưa có ảnh món ăn')">Xóa ảnh</button>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Đơn giá (VNĐ) <span class="required">*</span></label>
                    <input id="mItemPrice" name="unitPrice" type="number" step="1000" min="1000" max="50000000" class="form-control" data-rules="required|positive">
                </div>
                <div class="form-group">
                    <label class="form-label">Thành phần có thể gây dị ứng</label>
                    <input id="mItemAllergen" name="allergenIngredients" type="text" class="form-control" placeholder="VD: Hải sản, Sữa, Đậu phộng, Gluten">
                </div>
                <label><input type="checkbox" id="mItemVeg" name="isVegetarian" value="1"> Là món ăn chay</label>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu món ăn</button>
            </div>
        </form>
    </div>
</div>

<%-- [VŨ - R208 & R213] Modal Tạo mới / Cập nhật Combo cặp đôi & cấu hình Giá khuyến mãi, Dịp, Khung giờ, Ngày KM --%>
<div id="comboModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 620px;">
        <div class="modal-header">
            <h3 id="comboModalTitle" class="mb-0">Tạo combo cặp đôi mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/menu" enctype="multipart/form-data" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveCombo">
            <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
            <input type="hidden" id="cComboId" name="comboId" value="0">
            <input type="hidden" id="cRestId" name="restaurantId" value="${restaurantId}">
            <input type="hidden" id="cImgUrl" name="imageUrl" value="">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Phân loại combo</label>
                        <select id="cType" name="comboType" class="form-select">
                            <option value="BASIC">Tiết kiệm</option>
                            <option value="PREMIUM">Cao cấp</option>
                            <option value="PROPOSAL">Cầu hôn</option>
                            <option value="SPECIAL">Đặc biệt</option>
                            <option value="SEASONAL">Theo mùa</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Trạng thái</label>
                        <select id="cStatus" name="status" class="form-select">
                            <option value="ACTIVE">Đang bán</option>
                            <option value="INACTIVE">Ngừng bán</option>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tên combo <span class="required">*</span></label>
                    <input id="cName" name="comboName" type="text" class="form-control" data-rules="required">
                </div>
                <div class="form-group">
                    <label class="form-label">Ảnh đại diện combo</label>
                    <div id="cImgPreview" class="img-preview-box"></div>
                    <div class="flex gap-sm" style="align-items: center;">
                        <input id="cImgFile" name="imageFile" type="file" accept="image/*" class="form-control" style="padding: 7px; flex: 1;"
                               onchange="previewMenuImg(this, 'cImgPreview', 'fa-wine-glass', 'Chưa có ảnh combo')">
                        <button type="button" class="btn btn-ghost btn-sm" onclick="clearMenuImg('cImgUrl', 'cImgFile', 'cImgPreview', 'fa-wine-glass', 'Chưa có ảnh combo')">Xóa ảnh</button>
                    </div>
                </div>
                <div class="grid grid-3" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Giá gốc (VNĐ) <span class="required">*</span></label>
                        <input id="cPrice" name="comboPrice" type="number" step="1000" min="1000" max="100000000" class="form-control" data-rules="required|positive">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giá ưu đãi (VNĐ)</label>
                        <input id="cPromoPrice" name="promotionalPrice" type="number" step="1000" min="1000" max="100000000" class="form-control" placeholder="Nhỏ hơn giá gốc">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Tổng số món</label>
                        <input id="cItemsCount" name="totalItemsCount" type="number" min="1" max="10" value="4" class="form-control" title="Mỗi món là 1 ô trong danh sách chi tiết bên dưới (tối đa 10)">
                    </div>
                </div>
                <%-- Chi tiet mon: moi o = 1 mon (so o theo "Tong so mon", toi da 10); bam "Chon mon" -> danh sach mon le --%>
                <div class="form-group" id="cDetailBox">
                    <label class="form-label" style="display: flex; justify-content: space-between; align-items: center;">
                        <span>Danh sách chi tiết món</span>
                        <small class="text-muted" id="cDetailHint">Tăng "Tổng số món" để thêm ô · tối đa 10 món</small>
                    </label>
                    <input type="hidden" id="cSyncDetails" name="syncDetails" value="0">
                    <div id="cDetailRows" class="cd-rows"></div>
                    <div id="cPicker" class="cd-picker" hidden>
                        <div style="display: flex; gap: 6px; margin-bottom: 6px;">
                            <input id="cPickerSearch" type="search" class="form-control" placeholder="Tìm món lẻ..." style="min-height: 32px; padding: 4px 10px; font-size: .84rem;" data-no-hint>
                            <button type="button" class="btn btn-ghost btn-sm" onclick="comboPickerClose()">Đóng</button>
                        </div>
                        <div id="cPickerList" class="cd-picker-list">
                            <c:forEach var="mi" items="${allMenuItems}">
                                <button type="button" class="cd-pick" data-id="${mi.itemId}" data-rest="${mi.restaurantId}"
                                        data-cat="<c:out value='${mi.category}'/>"
                                        data-name="<c:out value='${mi.itemName}'/>" data-status="<c:out value='${mi.status}'/>">
                                    <span class="cd-pick-name"><c:out value="${mi.itemName}"/></span>
                                    <span class="cd-pick-meta"><c:out value="${CodeLabels.of(mi.category)}"/> · <fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/> đ<c:if test="${mi.status == 'OUT_OF_STOCK'}"> · <span style="color: var(--color-danger);">Tạm ngưng</span></c:if></span>
                                </button>
                            </c:forEach>
                        </div>
                    </div>
                </div>
                <style>
                    .cd-rows { display: grid; gap: 6px; }
                    .cd-row { display: grid; grid-template-columns: 26px 1fr 62px auto 28px; gap: 6px; align-items: center; padding: 6px 8px; border: 1px dashed var(--color-border); border-radius: 10px; }
                    .cd-row.filled { border-style: solid; background: var(--color-surface-alt, #FBF7F4); }
                    .cd-row .cd-no { font-size: .78rem; color: var(--color-text-muted, #888); text-align: center; }
                    .cd-row .cd-choose { justify-content: flex-start; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; text-align: left; }
                    .cd-row input[type=number] { min-height: 32px; padding: 4px 6px; }
                    .cd-row label { font-size: .74rem; white-space: nowrap; margin: 0; }
                    .cd-row .cd-del { border: 0; background: none; color: var(--color-danger); cursor: pointer; font-size: 1.1rem; }
                    .cd-picker { margin-top: 8px; padding: 8px; border: 1px solid var(--color-border); border-radius: 10px; box-shadow: 0 8px 22px rgba(0,0,0,.08); background: var(--color-surface, #fff); }
                    .cd-picker-list { max-height: 220px; overflow-y: auto; display: grid; gap: 4px; }
                    .cd-pick { display: flex; justify-content: space-between; gap: 8px; padding: 7px 10px; border: 1px solid transparent; border-radius: 8px; background: none; cursor: pointer; text-align: left; font-size: .84rem; }
                    .cd-pick:hover { background: var(--color-surface-alt, #FBF7F4); border-color: var(--color-border); }
                    .cd-pick[disabled] { opacity: .45; cursor: not-allowed; }
                    .cd-pick-meta { color: var(--color-text-muted, #888); font-size: .76rem; white-space: nowrap; }
                </style>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Dịp đặc biệt</label>
                        <input id="cOccasion" name="occasionTag" type="text" class="form-control" placeholder="Valentine, 8/3, Kỷ niệm, Cầu hôn...">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Khung giờ áp dụng</label>
                        <select id="cSlotId" name="applicableSlotId" class="form-select">
                            <option value="">Áp dụng mọi khung giờ</option>
                            <c:forEach var="ts" items="${allTimeSlots}">
                                <option value="${ts.slotId}">
                                    <c:out value="${ts.restaurantName}"/> · <c:out value="${ts.slotName}"/> (${ts.startTime}-${ts.endTime})
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Ưu đãi từ ngày</label>
                        <input id="cStartDate" name="promoStartDate" type="date" class="form-control" data-no-past>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Ưu đãi đến ngày</label>
                        <input id="cEndDate" name="promoEndDate" type="date" class="form-control" data-no-past data-after="#cStartDate">
                    </div>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Mô tả combo</label>
                    <textarea id="cDesc" name="description" rows="2" class="form-textarea"></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu combo &amp; ưu đãi</button>
            </div>
        </form>
    </div>
</div>

<%-- [VŨ - R210] Modal Thêm mới / Cập nhật Khung giờ phục vụ --%>
<div id="slotModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 480px;">
        <div class="modal-header">
            <h3 id="slotModalTitle" class="mb-0">Thêm khung giờ phục vụ</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/menu">
            <input type="hidden" name="action" value="saveTimeSlot">
            <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
            <input type="hidden" id="tsSlotId" name="slotId" value="0">
            <input type="hidden" id="tsRestId" name="restaurantId" value="${restaurantId}">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên khung giờ <span class="required">*</span></label>
                    <input id="tsName" name="slotName" type="text" class="form-control" required placeholder="VD: Ca tối Hoàng hôn (18:00 - 20:00)">
                </div>
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Giờ bắt đầu</label>
                        <input id="tsStart" name="startTime" type="time" class="form-control" required value="18:00">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giờ kết thúc</label>
                        <input id="tsEnd" name="endTime" type="time" class="form-control" required value="20:00">
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu khung giờ</button>
            </div>
        </form>
    </div>
</div>

<%-- [VŨ - R215] Modal tải file Excel mẫu (.xlsx) & tải lên file Excel để Import hàng loạt Món ăn + Combo --%>
<div id="importExcelModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 540px;">
        <div class="modal-header">
            <h3 class="mb-0">Nhập hàng loạt món ăn &amp; combo từ Excel</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/menu" enctype="multipart/form-data">
            <input type="hidden" name="action" value="importExcel">
            <input type="hidden" name="filterRestaurantId" value="${restaurantId}">
            <div class="modal-body">
                <div class="alert alert-info" style="font-size: 0.82rem;">
                    <div>
                        <strong>Hỗ trợ nhập đồng thời 2 sheet (tự động thêm mới hoặc cập nhật giá nếu trùng tên/ID):</strong><br>
                        • <strong>Sheet 1 (thuc_don_mon_le):</strong> Tên món | Nhóm | Đơn giá | Chay (1/0) | Dị ứng | Trạng thái<br>
                        • <strong>Sheet 2 (combo_cap_doi):</strong> Combo ID (tùy chọn) | Tên combo | Loại | Giá gốc | Giá KM | Dịp | Số món | Mô tả
                    </div>
                </div>
                <div class="mb-3">
                    <a href="${ctx}/admin/menu?action=downloadTemplate" class="btn btn-outline btn-sm">
                        <i class="fa-solid fa-download"></i> Tải file Excel mẫu chuẩn (.xlsx)
                    </a>
                </div>
                <input type="hidden" name="importRestaurantId" value="${restaurantId}">
                <div class="form-group mb-0">
                    <label class="form-label">Chọn tệp Excel (.xlsx) cho <c:out value="${not empty primaryRestaurant ? primaryRestaurant.restaurantName : 'La Vie en Rose'}"/></label>
                    <input name="excelFile" type="file" accept=".xlsx" class="form-control" style="padding: 7px;" required>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-file-import"></i> Import món &amp; combo ngay</button>
            </div>
        </form>
    </div>
</div>

<script>
var MENU_CTX = '${ctx}';
function renderImgPreview(boxId, url, icon, emptyText) {
    var box = document.getElementById(boxId);
    if (!box) return;
    box.innerHTML = '';
    if (url && url.trim()) {
        var img = document.createElement('img');
        var u = url.trim();
        img.src = (u.indexOf('http') === 0 || (MENU_CTX && u.indexOf(MENU_CTX + '/') === 0))
            ? u : (u.charAt(0) === '/' ? MENU_CTX + u : MENU_CTX + '/' + u);
        img.alt = 'Ảnh xem trước';
        img.onerror = function () {
            box.innerHTML = '<div class="img-placeholder"><i class="fa-solid ' + icon + '"></i><span>' + emptyText + '</span></div>';
        };
        box.appendChild(img);
    } else {
        box.innerHTML = '<div class="img-placeholder"><i class="fa-solid ' + icon + '"></i><span>' + emptyText + '</span></div>';
    }
}
function previewMenuImg(input, boxId, icon, emptyText) {
    if (input.files && input.files[0]) {
        var reader = new FileReader();
        reader.onload = function (e) { renderImgPreview(boxId, e.target.result, icon, emptyText); };
        reader.readAsDataURL(input.files[0]);
    }
}
function clearMenuImg(hiddenId, fileId, boxId, icon, emptyText) {
    var h = document.getElementById(hiddenId);
    var f = document.getElementById(fileId);
    if (h) h.value = '';
    if (f) f.value = '';
    renderImgPreview(boxId, '', icon, emptyText);
}
// [VŨ - R207, R208, R210, R213] Các hàm JS mở Modal và đổ dữ liệu từ data-* vào form khi Admin bấm nút Thêm mới / Sửa
function openMenuModal(defaultCat) {
    document.getElementById('menuModalTitle').textContent = 'Thêm Món ăn';
    document.getElementById('mItemId').value = '0';
    document.getElementById('mItemCat').value = defaultCat || 'MAIN_COURSE';
    document.getElementById('mItemName').value = '';
    document.getElementById('mItemPrice').value = '150000';
    document.getElementById('mItemAllergen').value = '';
    document.getElementById('mItemVeg').checked = false;
    document.getElementById('mItemStatus').value = 'AVAILABLE';
    document.getElementById('mItemImg').value = '';
    document.getElementById('mItemImgFile').value = '';
    renderImgPreview('mItemImgPreview', '', 'fa-utensils', 'Chọn ảnh để tải lên (PNG/JPG)');
    App.openModal('menuModal');
}
function editMenuFromBtn(btn) {
    var d = btn.dataset;
    document.getElementById('menuModalTitle').textContent = 'Cập nhật Món #' + d.id;
    document.getElementById('mItemId').value = d.id;
    document.getElementById('mItemRest').value = d.rest;
    document.getElementById('mItemName').value = d.name || '';
    document.getElementById('mItemCat').value = d.cat || 'MAIN_COURSE';
    document.getElementById('mItemPrice').value = d.price || '0';
    document.getElementById('mItemAllergen').value = d.allergen || '';
    document.getElementById('mItemVeg').checked = d.veg === 'true';
    document.getElementById('mItemStatus').value = d.status || 'AVAILABLE';
    document.getElementById('mItemImg').value = d.img || '';
    document.getElementById('mItemImgFile').value = '';
    renderImgPreview('mItemImgPreview', d.img || '', 'fa-utensils', 'Chưa có ảnh món ăn');
    App.openModal('menuModal');
}
function openComboModal() {
    document.getElementById('comboModalTitle').textContent = 'Tạo Combo Cặp đôi mới';
    document.getElementById('cComboId').value = '0';
    document.getElementById('cName').value = '';
    document.getElementById('cType').value = 'SPECIAL';
    document.getElementById('cStatus').value = 'ACTIVE';
    document.getElementById('cPrice').value = '1200000';
    document.getElementById('cPromoPrice').value = '';
    document.getElementById('cItemsCount').value = '4';
    document.getElementById('cOccasion').value = '';
    document.getElementById('cSlotId').value = '';
    setComboNoPast(true);
    document.getElementById('cStartDate').value = '';
    document.getElementById('cEndDate').value = '';
    document.getElementById('cDesc').value = '';
    document.getElementById('cImgUrl').value = '';
    document.getElementById('cImgFile').value = '';
    renderImgPreview('cImgPreview', '', 'fa-wine-glass', 'Chọn ảnh để tải lên (PNG/JPG)');
    comboDetailsLoad('', 4);
    App.openModal('comboModal');
}
function editComboFromBtn(btn) {
    var d = btn.dataset;
    document.getElementById('comboModalTitle').textContent = 'Cập nhật Combo & Ưu đãi #' + d.id;
    document.getElementById('cComboId').value = d.id;
    document.getElementById('cRestId').value = d.rest;
    document.getElementById('cName').value = d.name || '';
    document.getElementById('cType').value = d.type || 'SPECIAL';
    document.getElementById('cStatus').value = d.status || 'ACTIVE';
    document.getElementById('cItemsCount').value = d.count || '3';
    document.getElementById('cPrice').value = d.price || '0';
    document.getElementById('cPromoPrice').value = d.promo || '';
    document.getElementById('cOccasion').value = d.occasion || '';
    document.getElementById('cSlotId').value = d.slot || '';
    setComboNoPast(false);
    document.getElementById('cStartDate').value = d.start || '';
    document.getElementById('cEndDate').value = d.end || '';
    document.getElementById('cDesc').value = d.desc || '';
    document.getElementById('cImgUrl').value = d.img || '';
    document.getElementById('cImgFile').value = '';
    renderImgPreview('cImgPreview', d.img || '', 'fa-wine-glass', 'Chưa có ảnh combo');
    comboDetailsLoad(d.details || '', Number(d.count) || 3);
    App.openModal('comboModal');
}
// ---- Danh sach chi tiet mon trong combo: moi o = 1 mon; "Tong so mon" = tong so luong cac o (toi da 10)
var COMBO_MAX_ITEMS = 10;
var comboRows = [];      // [{id, name, qty, swap}]  id = 0: o chua chon mon
var comboPickRow = -1;
function comboMenuItem(id) {
    return document.querySelector('#cPickerList .cd-pick[data-id="' + id + '"]');
}
function comboTotal() {
    return comboRows.reduce(function (s, r) { return s + (Number(r.qty) || 1); }, 0);
}
function comboDetailsLoad(spec, count) {
    comboRows = [];
    (spec || '').split(';').forEach(function (part) {
        var p = part.split(':');
        if (p.length < 2 || !Number(p[0])) return;
        var b = comboMenuItem(p[0]);
        var cat = b ? String(b.getAttribute('data-cat') || '').toUpperCase() : '';
        comboRows.push({ id: Number(p[0]), name: b ? b.getAttribute('data-name') : ('Món #' + p[0]), cat: cat, qty: Number(p[1]) || 1, swap: cat === 'MAIN_COURSE' ? false : (p[2] === '1') });
    });
    if (!comboRows.length) {
        var n = Math.max(1, Math.min(COMBO_MAX_ITEMS, Number(count) || 1));
        for (var i = 0; i < n; i++) comboRows.push({ id: 0, name: '', cat: '', qty: 1, swap: false });
    }
    comboPickerClose();
    comboRender();
}
function comboRender() {
    var box = document.getElementById('cDetailRows');
    var pk = document.getElementById('cPicker');
    if (pk && pk.parentNode === box) { pk.hidden = true; document.getElementById('cDetailBox').appendChild(pk); comboPickRow = -1; }
    box.innerHTML = '';
    comboRows.forEach(function (r, i) {
        var row = document.createElement('div');
        row.className = 'cd-row' + (r.id ? ' filled' : '');
        var no = document.createElement('span'); no.className = 'cd-no'; no.textContent = (i + 1) + '.';
        var choose = document.createElement('button');
        choose.type = 'button'; choose.className = 'btn btn-sm cd-choose ' + (r.id ? 'btn-ghost' : 'btn-outline');
        choose.innerHTML = r.id ? '' : '<i class="fa-solid fa-utensils"></i> Chọn món';
        if (r.id) choose.textContent = r.name;
        choose.title = r.id ? 'Bấm để đổi món' : 'Chọn món lẻ';
        choose.addEventListener('click', function () { comboPickerOpen(i); });
        var qty = document.createElement('input');
        qty.type = 'number'; qty.min = '1'; qty.max = String(COMBO_MAX_ITEMS); qty.value = r.qty; qty.className = 'form-control';
        qty.name = 'detailQty'; qty.setAttribute('data-no-hint', ''); qty.title = 'Số lượng';
        qty.addEventListener('change', function () {
            var v = Math.max(1, Number(qty.value) || 1);
            var others = comboTotal() - r.qty;
            if (others + v > COMBO_MAX_ITEMS) {
                v = Math.max(1, COMBO_MAX_ITEMS - others);
                if (typeof App !== 'undefined' && App.toast) App.toast('Combo tối đa ' + COMBO_MAX_ITEMS + ' món.', 'warning');
            }
            r.qty = v; comboRender();
        });
        var isMain = String(r.cat || '').toUpperCase() === 'MAIN_COURSE';
        if (isMain) r.swap = false;
        var swapLbl = document.createElement('label');
        var swap = document.createElement('input'); swap.type = 'checkbox'; swap.checked = r.swap;
        if (isMain) {
            swap.disabled = true;
            swapLbl.title = 'Món chính cố định trong combo, không được đổi';
            swapLbl.style.opacity = '0.68';
        } else {
            swap.addEventListener('change', function () { r.swap = swap.checked; comboRender(); });
        }
        swapLbl.appendChild(swap); swapLbl.appendChild(document.createTextNode(isMain ? ' Cố định' : ' Đổi được'));
        var del = document.createElement('button');
        del.type = 'button'; del.className = 'cd-del'; del.title = 'Bỏ ô này'; del.innerHTML = '&times;';
        del.addEventListener('click', function () {
            comboRows.splice(i, 1);
            if (!comboRows.length) comboRows.push({ id: 0, name: '', cat: '', qty: 1, swap: false });
            comboPickerClose(); comboRender();
        });
        var hid = document.createElement('input'); hid.type = 'hidden'; hid.name = 'detailItemId'; hid.value = r.id || '';
        var hidSwap = document.createElement('input'); hidSwap.type = 'hidden'; hidSwap.name = 'detailSwap'; hidSwap.value = r.swap ? '1' : '0';
        [no, choose, qty, swapLbl, del, hid, hidSwap].forEach(function (el) { row.appendChild(el); });
        box.appendChild(row);
    });
    document.getElementById('cItemsCount').value = comboTotal();
    var empty = comboRows.filter(function (r) { return !r.id; }).length;
    document.getElementById('cDetailHint').textContent = empty
        ? ('Còn ' + empty + ' ô chưa chọn món · tối đa ' + COMBO_MAX_ITEMS + ' món')
        : ('Đủ ' + comboTotal() + ' món · tăng "Tổng số món" để thêm ô (tối đa ' + COMBO_MAX_ITEMS + ')');
}
// Doi "Tong so mon": tang -> them o trong; giam -> bo o trong cuoi / giam so luong o cuoi
function comboCountChanged() {
    var inp = document.getElementById('cItemsCount');
    var target = Math.max(1, Math.min(COMBO_MAX_ITEMS, Number(inp.value) || 1));
    if (Number(inp.value) > COMBO_MAX_ITEMS && typeof App !== 'undefined' && App.toast) App.toast('Combo tối đa ' + COMBO_MAX_ITEMS + ' món.', 'warning');
    while (comboTotal() < target) comboRows.push({ id: 0, name: '', qty: 1, swap: false });
    while (comboTotal() > target && comboRows.length) {
        var emptyIdx = -1;
        for (var i = comboRows.length - 1; i >= 0; i--) { if (!comboRows[i].id) { emptyIdx = i; break; } }
        if (emptyIdx >= 0) { comboRows.splice(emptyIdx, 1); continue; }
        var last = comboRows[comboRows.length - 1];
        if (last.qty > 1) last.qty--; else comboRows.pop();
    }
    if (!comboRows.length) comboRows.push({ id: 0, name: '', qty: 1, swap: false });
    comboPickerClose();
    comboRender();
}
function comboPickerOpen(i) {
    comboPickRow = i;
    var picker = document.getElementById('cPicker');
    var rest = document.getElementById('cRestId').value;
    var taken = {};
    comboRows.forEach(function (r, k) { if (r.id && k !== i) taken[r.id] = true; });
    document.querySelectorAll('#cPickerList .cd-pick').forEach(function (b) {
        var id = b.getAttribute('data-id');
        b.hidden = rest && b.getAttribute('data-rest') !== String(rest);
        b.disabled = !!taken[id];
        b.title = taken[id] ? 'Món đã có trong combo (tăng số lượng ở ô đó)' : '';
    });
    var search = document.getElementById('cPickerSearch');
    search.value = '';
    comboPickerFilter();
    var rowEl = document.getElementById('cDetailRows').children[i];
    if (rowEl) rowEl.after(picker);
    picker.hidden = false;
    search.focus();
}
function comboPickerClose() {
    var picker = document.getElementById('cPicker');
    if (!picker) return;
    picker.hidden = true;
    document.getElementById('cDetailBox').appendChild(picker);
    comboPickRow = -1;
}
function comboPickerFilter() {
    var q = (document.getElementById('cPickerSearch').value || '').trim().toLowerCase();
    var rest = document.getElementById('cRestId').value;
    document.querySelectorAll('#cPickerList .cd-pick').forEach(function (b) {
        var okRest = !rest || b.getAttribute('data-rest') === String(rest);
        b.hidden = !okRest || (q && (b.getAttribute('data-name') || '').toLowerCase().indexOf(q) < 0);
    });
}
document.addEventListener('DOMContentLoaded', function () {
    var cnt = document.getElementById('cItemsCount');
    if (!cnt) return;
    cnt.addEventListener('change', comboCountChanged);
    document.getElementById('cPickerSearch').addEventListener('input', comboPickerFilter);
    document.getElementById('cPickerSearch').addEventListener('keydown', function (e) { if (e.key === 'Enter') e.preventDefault(); });
    document.querySelectorAll('#cPickerList .cd-pick').forEach(function (b) {
        b.addEventListener('click', function () {
            if (b.disabled || comboPickRow < 0 || !comboRows[comboPickRow]) return;
            comboRows[comboPickRow].id = Number(b.getAttribute('data-id'));
            comboRows[comboPickRow].name = b.getAttribute('data-name');
            comboRows[comboPickRow].cat = String(b.getAttribute('data-cat') || '').toUpperCase();
            if (comboRows[comboPickRow].cat === 'MAIN_COURSE') comboRows[comboPickRow].swap = false;
            comboPickerClose();
            comboRender();
        });
    });
    // Luu: da chon it nhat 1 mon thi moi o phai co mon; chua chon o nao (combo cu chua khai bao mon) -> giu nguyen chi tiet cu
    var form = cnt.closest('form');
    form.addEventListener('submit', function (e) {
        var empty = comboRows.filter(function (r) { return !r.id; }).length;
        var filled = comboRows.length - empty;
        if (filled > 0 && empty > 0) {
            e.preventDefault();
            e.stopImmediatePropagation();
            if (typeof App !== 'undefined' && App.toast) App.toast('Còn ' + empty + ' ô chưa chọn món. Bấm "Chọn món" hoặc bỏ ô đó (×).', 'error');
            return;
        }
        document.getElementById('cSyncDetails').value = filled > 0 ? '1' : '0';
    }, true);
});
// Tao combo moi: ngay uu dai khong duoc o qua khu. Sua combo cu: giu nguyen ngay da luu.
function setComboNoPast(on) {
    ['cStartDate', 'cEndDate'].forEach(function (id) {
        var el = document.getElementById(id);
        if (on) el.setAttribute('data-no-past', '');
        else { el.removeAttribute('data-no-past'); el.removeAttribute('min'); }
    });
}
function openSlotModal() {
    document.getElementById('slotModalTitle').textContent = 'Thêm Khung giờ phục vụ';
    document.getElementById('tsSlotId').value = '0';
    document.getElementById('tsName').value = '';
    document.getElementById('tsStart').value = '18:00';
    document.getElementById('tsEnd').value = '20:00';
    App.openModal('slotModal');
}
function editSlotFromBtn(btn) {
    var d = btn.dataset;
    document.getElementById('slotModalTitle').textContent = 'Cập nhật Khung giờ #' + d.id;
    document.getElementById('tsSlotId').value = d.id;
    document.getElementById('tsRestId').value = d.rest;
    document.getElementById('tsName').value = d.name || '';
    document.getElementById('tsStart').value = (d.start || '18:00').substring(0, 5);
    document.getElementById('tsEnd').value = (d.end || '20:00').substring(0, 5);

    App.openModal('slotModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
