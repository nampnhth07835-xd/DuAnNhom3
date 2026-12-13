<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%-- ==============================================================================
     [VŨ - GIAO DIỆN THỰC ĐƠN & COMBO KHÁCH HÀNG] URL: /menu (MenuComboServlet)
     Người phụ trách: Trịnh Nguyên Vũ (Nhóm 3) — Gồm 13 chức năng (R217–R229):
       - [VŨ - R217] Danh sách Combo cặp đôi theo giá ưu đãi, dịp đặc biệt, khung giờ
       - [VŨ - R218] Danh mục Thực đơn món lẻ (APPETIZER, MAIN_COURSE, DESSERT, DRINK, WINE)
       - [VŨ - R219] Xem chi tiết giá từng món trong Combo (Modal) & Đổi món tùy chọn
       - [VŨ - R220] Gọi thêm món lẻ ngoài Combo (EXTRA_ITEM) & xóa món gọi thêm
       - [VŨ - R221] Khai báo dị ứng thực phẩm, ăn chay, nguyên liệu tránh, nêm nếm gửi Bếp
       - [VŨ - R222] Giỏ thực đơn tự tính giá realtime (cột phải Sticky) & ghi chú lịch lên món
       - [VŨ - R223] Gắn giỏ thực đơn vào đơn đặt bàn đang mở & xác nhận đồng bộ Hóa đơn
       - [VŨ - R224] Thả tim lưu Món ăn / Combo yêu thích (AJAX /api/favorites/menu)
       - [VŨ - R225] Cảnh báo dị ứng tự động từ Hồ sơ người thương (Server + JS Realtime Scanner)
       - [VŨ - R226] Lịch sử các Combo & Món ăn khách hàng đã đặt
       - [VŨ - R227] Đặt lại nhanh thực đơn cũ (Re-order 1-click an toàn với món tạm ngưng)
       - [VŨ - R228] Thanh tìm kiếm, lọc đa tiêu chí (ẩm thực, dịp, số món, ăn chay, khoảng giá) & sắp xếp
       - [VŨ - R229] Khung Gợi ý Combo thông minh theo gu ẩm thực, ngân sách & loại trừ dị ứng
     Lưu ý: 2 nút chuyển Tab Combo / Món lẻ (switchMenuTab) là phần tối ưu giao diện của thành viên nhóm.
     ============================================================================== --%>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <!-- Page Header & Quick Anchors -->
        <div class="section-header" style="margin-bottom: 18px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-utensils"></i> Ẩm thực tinh tế &amp; an toàn dị ứng</div>
                <h1 class="section-title mb-0">Thực đơn, combo cặp đôi &amp; khẩu vị</h1>
                <p class="section-subtitle">Combo cặp đôi và món gọi thêm.</p>
            </div>
            <div class="flex flex-wrap gap-sm" style="align-items: center;">
                <button type="button" id="btnMenuTabCombo" class="btn btn-primary btn-sm" onclick="switchMenuTab('combo')">
                    <i class="fa-solid fa-utensils"></i> Combo (${combos.size()})
                </button>
                <button type="button" id="btnMenuTabItems" class="btn btn-outline btn-sm" onclick="switchMenuTab('items')">
                    <i class="fa-solid fa-wine-glass"></i> Món lẻ (${menuItems.size()})
                </button>
                <c:if test="${not empty editableBookings}">
                    <a href="#active-bookings-section" class="btn btn-outline btn-sm">
                        <i class="fa-solid fa-receipt"></i> Đơn đang mở (${editableBookings.size()})
                    </a>
                </c:if>
                <c:if test="${not empty pastMenuOrders}">
                    <a href="#history-section" class="btn btn-ghost btn-sm"><i class="fa-solid fa-clock-rotate-left"></i> Lịch sử (${pastMenuOrders.size()})</a>
                </c:if>
                <c:if test="${draft.hasMenuSelection()}">
                    <span class="badge badge-success" style="font-size: 0.88rem; padding: 8px 14px;">
                        <i class="fa-solid fa-bowl-food"></i> Giỏ thực đơn: <fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ
                    </span>
                </c:if>
            </div>
        </div>

        <%-- [VŨ - R225] Banner cảnh báo dị ứng tự động: lấy từ Hồ sơ người thương (userAllergies) kết hợp JS quét realtime khi gõ --%>
        <c:if test="${not empty userAllergies}">
            <div class="alert alert-warning mb-2">
                <i class="fa-solid fa-triangle-exclamation" style="font-size: 1.15rem;"></i>
                <div>
                    <strong>Hệ thống tự động rà soát dị ứng từ Hồ sơ người thương:</strong>
                    <c:forEach var="alg" items="${userAllergies}">
                        <span class="badge badge-danger" style="margin-left: 4px;"><c:out value="${alg}"/></span>
                    </c:forEach>
                    — Các món và combo chứa thành phần trùng khớp sẽ được cảnh báo đỏ ngay bên dưới.
                </div>
            </div>
        </c:if>
        <div id="liveAllergyAlert" class="alert alert-danger mb-3" style="display: none;">
            <i class="fa-solid fa-shield-virus" style="font-size: 1.15rem;"></i>
            <div id="liveAllergyAlertText"></div>
        </div>

        <%-- [VŨ - R217, R218, R228] Thanh tìm kiếm gọn, bộ lọc nâng cao thu gọn --%>
        <div class="card mb-3">
            <div class="card-body" style="padding: 14px 18px;">
                <form method="get" action="${ctx}/menu">
                    <input type="hidden" name="restaurantId" value="<c:out value='${restaurantId}'/>">
                    <div class="flex flex-wrap gap-sm" style="align-items: center;">
                        <input name="keyword" type="text" class="form-control" style="flex: 1; min-width: 200px;"
                               value="<c:out value='${keyword}'/>" placeholder="Tìm món hoặc combo (Súp, Bò bít tết, Valentine...)...">
                        <select name="comboType" class="form-select" style="width: 175px;">
                            <option value="">Mọi loại combo</option>
                            <option value="BASIC" ${comboTypeFilter == 'BASIC' ? 'selected' : ''}>Tiết kiệm</option>
                            <option value="PREMIUM" ${comboTypeFilter == 'PREMIUM' ? 'selected' : ''}>Cao cấp</option>
                            <option value="PROPOSAL" ${comboTypeFilter == 'PROPOSAL' ? 'selected' : ''}>Cầu hôn</option>
                            <option value="SPECIAL" ${comboTypeFilter == 'SPECIAL' ? 'selected' : ''}>Đặc biệt</option>
                            <option value="SEASONAL" ${comboTypeFilter == 'SEASONAL' ? 'selected' : ''}>Theo mùa</option>
                        </select>
                        <select name="sortBy" class="form-select" style="width: 175px;">
                            <option value="price_asc" ${sortBy == 'price_asc' ? 'selected' : ''}>Giá thấp đến cao</option>
                            <option value="price_desc" ${sortBy == 'price_desc' ? 'selected' : ''}>Giá cao đến thấp</option>
                        </select>
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                        <a href="${ctx}/menu" class="btn btn-ghost btn-sm">Đặt lại</a>
                    </div>
                    <details class="mt-2" ${not empty occasionFilter or not empty cuisineFilter or not empty minItemsFilter or not empty categoryFilter or not empty minPrice or not empty maxPrice or vegetarianOnly ? 'open' : ''}>
                        <summary class="text-muted" style="cursor: pointer; font-size: 0.84rem; user-select: none;">
                            <i class="fa-solid fa-sliders"></i> Bộ lọc nâng cao (ẩm thực, dịp, nhóm món, khoảng giá, ăn chay)
                        </summary>
                        <div class="grid grid-4 mt-2" style="gap: 10px; align-items: end;">
                            <div>
                                <label class="form-label">Dịp đặc biệt</label>
                                <input name="occasion" type="text" class="form-control" value="<c:out value='${occasionFilter}'/>" placeholder="Valentine, Kỷ niệm...">
                            </div>
                            <div>
                                <label class="form-label">Ẩm thực / số món</label>
                                <div class="flex gap-sm">
                                    <select name="cuisine" class="form-select" style="min-width: 0; flex: 1;">
                                        <option value="">Mọi ẩm thực</option>
                                        <c:forEach var="cu" items="${cuisines}">
                                            <option value="<c:out value='${cu}'/>" ${cuisineFilter == cu ? 'selected' : ''}><c:out value="${cu}"/></option>
                                        </c:forEach>
                                    </select>
                                    <input name="minItems" type="number" min="1" max="15" class="form-control" style="width: 85px;" value="<c:out value='${minItemsFilter}'/>" placeholder="Số món">
                                </div>
                            </div>
                            <div>
                                <label class="form-label">Nhóm món lẻ</label>
                                <select name="category" class="form-select">
                                    <option value="">Tất cả nhóm món</option>
                                    <option value="APPETIZER" ${categoryFilter == 'APPETIZER' ? 'selected' : ''}>Khai vị</option>
                                    <option value="MAIN_COURSE" ${categoryFilter == 'MAIN_COURSE' ? 'selected' : ''}>Món chính</option>
                                    <option value="DESSERT" ${categoryFilter == 'DESSERT' ? 'selected' : ''}>Tráng miệng</option>
                                    <option value="DRINK" ${categoryFilter == 'DRINK' ? 'selected' : ''}>Đồ uống</option>
                                    <option value="WINE" ${categoryFilter == 'WINE' ? 'selected' : ''}>Rượu vang</option>
                                </select>
                            </div>
                            <div class="flex gap-sm">
                                <div style="flex: 1;">
                                    <label class="form-label">Giá từ</label>
                                    <input name="minPrice" type="number" step="50000" min="0" class="form-control" value="<c:out value='${minPrice}'/>" placeholder="0 đ">
                                </div>
                                <div style="flex: 1;">
                                    <label class="form-label">Đến</label>
                                    <input name="maxPrice" type="number" step="50000" min="0" class="form-control" value="<c:out value='${maxPrice}'/>" placeholder="Tối đa">
                                </div>
                            </div>
                            <label style="grid-column: 1 / -1; display: inline-flex; align-items: center; gap: 6px; font-size: 0.86rem; cursor: pointer;">
                                <input type="checkbox" name="vegetarian" value="1" ${vegetarianOnly ? 'checked' : ''}> Chỉ hiển thị món ăn chay
                            </label>
                        </div>
                    </details>
                </form>
            </div>
        </div>

        <%-- [VŨ - R217..R229] Cột trái: Combo & Món lẻ (#masterMenuForm); Cột phải Sticky gọn: Giỏ món + Gợi ý combo + Yêu thích + Lịch sử --%>
        <div class="grid grid-2 mb-4" style="grid-template-columns: 1.38fr 0.62fr; align-items: start; gap: 20px;">
            <%-- Cột trái: Form chính chọn Combo / Món lẻ --%>
            <form id="masterMenuForm" method="post" action="${ctx}/menu" data-keep-draft>
                    <%-- [VŨ - R217 & R219] Panel 1: Thẻ Combo cặp đôi kèm giá gốc/giá KM, nút thả tim (R224), đổi món (R219) & nút mở Modal Chi tiết --%>
                    <div id="combosPanel">
                        <div id="combos-section" class="flex-between flex-wrap gap-sm mb-2">
                            <h2 class="mb-0" style="font-size: 1.35rem;">1. Combo cặp đôi</h2>
                            <span class="text-muted" style="font-size: 0.82rem;">Bấm <strong>Chi tiết</strong> để xem giá từng món &amp; tiết kiệm</span>
                        </div>
                        <div class="grid grid-2 mb-3">
                <label class="card" style="cursor: pointer; border-width: 2px; border-color: ${empty draft.comboId ? 'var(--color-primary)' : 'var(--color-border)'};">
                    <div class="card-body">
                        <div class="flex-between mb-1">
                            <span class="badge badge-neutral">Tự chọn</span>
                            <input type="radio" class="combo-radio" name="comboId" value="" data-combo-name="" data-combo-price="0" ${empty draft.comboId ? 'checked' : ''}>
                        </div>
                        <h4>Không chọn combo · Chỉ gọi món lẻ</h4>
                        <p class="text-muted mb-0" style="font-size: 0.85rem;">Tự do lựa chọn các món khai vị, món chính, tráng miệng và đồ uống ở phần thực đơn món lẻ bên dưới.</p>
                    </div>
                </label>

                <c:forEach var="cb" items="${combos}">
                    <c:set var="cbAllergens" value=""/>
                    <c:forEach var="cdA" items="${cb.details}">
                        <c:if test="${not empty cdA.allergenIngredients}">
                            <c:set var="cbAllergens" value="${cbAllergens} ${cdA.allergenIngredients},"/>
                        </c:if>
                    </c:forEach>
                    <div class="card card-hover combo-card"
                         data-combo-id="${cb.comboId}"
                         data-combo-name="<c:out value='${cb.comboName}'/>"
                         data-allergens="<c:out value='${cbAllergens}'/>"
                         style="border-width: 2px; border-color: ${draft.comboId == cb.comboId ? 'var(--color-primary)' : 'var(--color-border)'};">
                        <div class="card-body">
                            <div class="flex-between mb-1">
                                <div class="flex flex-wrap gap-sm">
                                    <span class="badge badge-gold"><c:out value="${CodeLabels.of(cb.comboType)}"/></span>
                                    <span class="badge badge-neutral">${cb.totalItemsCount} món</span>
                                    <c:if test="${not empty cb.occasionTag}">
                                        <span class="badge badge-primary"><c:out value="${cb.occasionTag}"/></span>
                                    </c:if>
                                </div>
                                <div class="flex-center gap-sm">
                                    <button type="button" class="fav-menu-btn btn btn-ghost btn-sm"
                                            data-combo-id="${cb.comboId}" style="padding: 4px 8px; color: ${cb.favorited ? '#B92B38' : '#665B60'};" title="Lưu yêu thích">
                                        <i class="${cb.favorited ? 'fa-solid' : 'fa-regular'} fa-heart"></i>
                                    </button>
                                    <input type="radio" class="combo-radio" name="comboId" value="${cb.comboId}"
                                           data-combo-name="<c:out value='${cb.comboName}'/>"
                                           data-combo-price="${cb.effectivePrice}"
                                           ${draft.comboId == cb.comboId ? 'checked' : ''}>
                                </div>
                            </div>

                            <h3 class="mb-1" style="font-size: 1.12rem;"><c:out value="${cb.comboName}"/></h3>
                            <div class="text-muted" style="font-size: 0.8rem; margin-bottom: 6px;">
                                <c:out value="${cb.cuisineType}"/>
                                <c:if test="${not empty cb.applicableSlotName}"> · Ca: <strong><c:out value="${cb.applicableSlotName}"/></strong></c:if>
                            </div>
                            <c:if test="${not empty cb.description}">
                                <p class="text-muted" style="font-size: 0.83rem; margin-bottom: 10px; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden;"><c:out value="${cb.description}"/></p>
                            </c:if>

                            <c:if test="${cb.allergenWarning}">
                                <div class="badge badge-danger mb-2"><i class="fa-solid fa-triangle-exclamation"></i> Có món chứa chất dị ứng trong hồ sơ!</div>
                            </c:if>
                            <div class="live-allergen-tag badge badge-danger mb-2" style="display: none;"></div>
                            <c:if test="${cb.hasOutOfStockItem}">
                                <div class="badge badge-warning mb-2"><i class="fa-solid fa-circle-exclamation"></i> Có món tạm hết — bấm Chi tiết để đổi món</div>
                            </c:if>

                            <%-- Lưu lựa chọn đổi món ẩn trong form; người dùng xem danh sách & đổi món trong popup Chi tiết --%>
                            <div id="swapSummaryBadge_${cb.comboId}" class="badge badge-info mb-2" style="display: none; font-size: 0.72rem;"></div>
                            <div style="display: none;">
                                <c:forEach var="cd" items="${cb.details}">
                                    <c:if test="${cd.optionalSwap}">
                                        <c:set var="curAltId" value="${draft.comboId == cb.comboId ? draft.swappedComboItems[cd.itemId] : ''}"/>
                                        <c:set var="curSwapQty" value="${draft.comboId == cb.comboId and not empty draft.swappedComboQty[cd.itemId] ? draft.swappedComboQty[cd.itemId] : cd.quantity}"/>
                                        <input type="hidden" id="swapVal_${cb.comboId}_${cd.itemId}" name="swap_${cb.comboId}_${cd.itemId}"
                                               class="combo-swap-hidden" data-combo-id="${cb.comboId}" data-item-id="${cd.itemId}"
                                               data-qty="${cd.quantity}" data-unit-price="${cd.itemUnitPrice}" data-surcharge="0"
                                               value="<c:out value='${curAltId}'/>">
                                        <input type="hidden" id="swapQty_${cb.comboId}_${cd.itemId}" name="swapqty_${cb.comboId}_${cd.itemId}"
                                               class="combo-swap-qty-hidden" value="<c:out value='${curSwapQty}'/>">
                                    </c:if>
                                </c:forEach>
                            </div>

                            <div class="flex-between mt-auto" style="align-items: center; padding-top: 8px;">
                                <div>
                                    <c:if test="${cb.promoActiveNow}">
                                        <span class="text-muted" style="text-decoration: line-through; font-size: 0.84rem; margin-right: 6px;">
                                            <fmt:formatNumber value="${cb.comboPrice}" type="number" groupingUsed="true"/> đ
                                        </span>
                                    </c:if>
                                    <strong style="color: var(--color-primary); font-size: 1.15rem;">
                                        <fmt:formatNumber value="${cb.effectivePrice}" type="number" groupingUsed="true"/> đ
                                    </strong>
                                    <c:if test="${cb.savingsAmount > 0}">
                                        <div style="font-size: 0.74rem; color: var(--color-success); font-weight: 600;">
                                            Tiết kiệm <fmt:formatNumber value="${cb.savingsAmount}" type="number" groupingUsed="true"/> đ
                                        </div>
                                    </c:if>
                                </div>
                                <button type="button" class="btn btn-outline btn-sm" onclick="openComboDetailModal(${cb.comboId})">
                                    <i class="fa-solid fa-eye"></i> Chi tiết
                                </button>
                            </div>
                        </div>
                    </div>
                </c:forEach>
                        </div>
                    </div>

                    <%-- [VŨ - R218 & R220] Panel 2: Bảng danh mục Món lẻ gọi thêm ngoài Combo kèm cảnh báo dị ứng & ô nhập số lượng --%>
                    <div id="itemsPanel" style="display: none;">
                        <div id="items-section" class="card">
                            <div class="card-header flex-between">
                                <h3 class="mb-0">2. Thực đơn món lẻ / gọi thêm ngoài combo</h3>
                                <span class="badge badge-info">Gọi thêm</span>
                            </div>
                            <div class="table-responsive">
                                <table class="data-table">
                            <thead>
                                <tr>
                                    <th>Món ăn &amp; cảnh báo dị ứng</th>
                                    <th>Nhóm</th>
                                    <th>Đơn giá</th>
                                    <th style="width: 110px;">SL gọi thêm</th>
                                </tr>
                            </thead>
                            <tbody>
                                <c:forEach var="m" items="${menuItems}">
                                    <c:set var="exQty" value="${not empty draft.extraMenuItemQuantities[m.itemId] ? draft.extraMenuItemQuantities[m.itemId] : 0}"/>
                                    <tr class="menu-item-row"
                                        data-item-id="${m.itemId}"
                                        data-item-name="<c:out value='${m.itemName}'/>"
                                        data-item-price="${m.unitPrice}"
                                        data-allergens="<c:out value='${m.allergenIngredients}'/>">
                                        <td>
                                            <div class="flex gap-sm" style="align-items: center;">
                                                <button type="button" class="fav-menu-btn btn btn-ghost btn-sm"
                                                        data-item-id="${m.itemId}" style="padding: 3px 7px; color: ${m.favorited ? '#B92B38' : '#665B60'};" title="Lưu món yêu thích">
                                                    <i class="${m.favorited ? 'fa-solid' : 'fa-regular'} fa-heart"></i>
                                                </button>
                                                <div>
                                                    <strong><c:out value="${m.itemName}"/></strong>
                                                    <c:if test="${m.vegetarian}"><span class="badge badge-success" style="margin-left: 4px;">Chay</span></c:if>
                                                    <div class="text-muted" style="font-size: 0.76rem;"><c:out value="${m.restaurantName}"/></div>
                                                    <c:if test="${not empty m.allergenIngredients}">
                                                        <div class="allergen-note" style="font-size: 0.75rem; color: ${m.allergenWarning ? 'var(--color-danger)' : 'var(--color-text-muted)'}; font-weight: ${m.allergenWarning ? '700' : '400'};">
                                                            <i class="fa-solid fa-triangle-exclamation"></i> Dị ứng: <c:out value="${m.allergenIngredients}"/>
                                                        </div>
                                                    </c:if>
                                                    <div class="live-item-allergen badge badge-danger" style="display: none; margin-top: 3px; font-size: 0.7rem;"></div>
                                                </div>
                                            </div>
                                        </td>
                                        <td><span class="badge badge-neutral"><c:out value="${CodeLabels.of(m.category)}"/></span></td>
                                        <td style="white-space: nowrap;"><fmt:formatNumber value="${m.unitPrice}" type="number" groupingUsed="true"/> đ</td>
                                        <td>
                                            <input type="number" min="0" max="20" name="extraQty_${m.itemId}" value="${exQty}"
                                                   class="form-control extra-qty-input"
                                                   data-item-name="<c:out value='${m.itemName}'/>"
                                                   data-item-price="${m.unitPrice}"
                                                   style="padding: 6px 8px;">
                                        </td>
                                    </tr>
                                </c:forEach>
                            </tbody>
                                </table>
                            </div>
                        </div>
                    </div>
            </form>

            <%-- Cột phải Sticky: Giỏ thực đơn + các khối phụ thu gọn (Gợi ý combo, Yêu thích, Lịch sử món đã gọi) --%>
            <aside style="display: grid; gap: 14px; position: sticky; top: 88px; align-self: start;">
                <div class="card">
                    <div class="card-header flex-between">
                        <h3 class="mb-0">3. Giỏ món &amp; yêu cầu phục vụ</h3>
                        <button type="submit" form="masterMenuForm" name="action" value="clearDraft" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Làm trống</button>
                    </div>
                    <div class="card-body">
                        <!-- Live Cart Breakdown -->
                        <div style="padding: 12px; border-radius: 10px; background: var(--color-bg); border: 1px solid var(--color-border); margin-bottom: 14px;">
                            <div style="font-weight: 700; font-size: 0.88rem; margin-bottom: 6px;">
                                <i class="fa-solid fa-cart-shopping" style="color: var(--color-primary);"></i> Tóm tắt giỏ thực đơn (tự tính giá)
                            </div>
                            <div id="liveCartLines" style="font-size: 0.82rem; display: grid; gap: 4px; margin-bottom: 8px;">
                                <div class="text-muted">Chưa chọn combo hoặc món lẻ nào.</div>
                            </div>
                            <div class="flex-between" style="border-top: 1px dashed var(--color-border); padding-top: 8px;">
                                <strong>Tổng dự kiến thực đơn:</strong>
                                <strong id="liveCartTotal" style="color: var(--color-primary); font-size: 1.05rem;">
                                    <fmt:formatNumber value="${draft.estimatedMenuCost}" type="number" groupingUsed="true"/> đ
                                </strong>
                            </div>
                        </div>

                        <!-- R221: Dietary & Serving Schedule -->
                        <div class="form-group">
                            <label class="form-label">Dị ứng thực phẩm cần tránh (tự cảnh báo realtime)</label>
                            <input id="foodAllergiesInput" form="masterMenuForm" name="foodAllergies" type="text" class="form-control"
                                   value="<c:out value='${draft.foodAllergies}'/>" placeholder="VD: Hải sản, đậu phộng, sữa, bơ...">
                        </div>
                        <div class="form-group">
                            <label class="form-label">Nguyên liệu không sử dụng</label>
                            <input id="excludedIngredientsInput" form="masterMenuForm" name="excludedIngredients" type="text" class="form-control"
                                   value="<c:out value='${draft.excludedIngredients}'/>" placeholder="VD: Không hành, không tiêu, không ngò...">
                        </div>
                        <div class="form-group">
                            <label class="form-label">Yêu cầu gia vị / độ chín</label>
                            <input form="masterMenuForm" name="seasoningRequest" type="text" class="form-control"
                                   value="<c:out value='${draft.seasoningRequest}'/>" placeholder="VD: Bò chín vừa (Medium), ít cay, nêm nhạt">
                        </div>
                        <div class="form-group">
                            <label class="form-label">Lịch lên món / ghi chú phục vụ</label>
                            <textarea form="masterMenuForm" name="servingScheduleNote" rows="2" class="form-textarea"
                                      placeholder="VD: Lên món chính sau khai vị 15 phút, tráng miệng lúc 20:15"><c:out value="${draft.servingScheduleNote}"/></textarea>
                        </div>
                        <label style="display: flex; align-items: center; gap: 8px; margin-bottom: 14px; cursor: pointer; font-size: 0.9rem;">
                            <input form="masterMenuForm" type="checkbox" name="isVegetarian" value="1" ${draft.vegetarian ? 'checked' : ''}>
                            <span>Yêu cầu chế biến theo chế độ ăn chay</span>
                        </label>

                        <div style="display: grid; gap: 8px;">
                            <button type="submit" form="masterMenuForm" class="btn btn-primary w-full">
                                <i class="fa-solid fa-floppy-disk"></i> Lưu vào giỏ thực đơn
                            </button>
                            <button type="submit" form="masterMenuForm" name="goCheckout" value="1" class="btn btn-gold w-full">
                                Lưu &amp; tạo đơn đặt bàn mới &rarr;
                            </button>
                        </div>

                        <!-- R222 & R223: Attach Draft directly to an Existing Booking -->
                        <c:if test="${not empty editableBookings and draft.hasMenuSelection()}">
                            <div style="margin-top: 14px; padding-top: 12px; border-top: 1px solid var(--color-border);">
                                <div style="font-size: 0.82rem; font-weight: 600; margin-bottom: 6px;">
                                    <i class="fa-solid fa-link"></i> Hoặc gắn giỏ này vào đơn đã đặt:
                                </div>
                                <div class="flex gap-sm">
                                    <select form="masterMenuForm" name="bookingId" class="form-select" style="font-size: 0.8rem;">
                                        <c:forEach var="eb" items="${editableBookings}">
                                            <option value="${eb.bookingId}">
                                                <c:out value="${eb.bookingCode}"/> · <c:out value="${eb.bookingDate}"/> (<c:out value="${eb.restaurantName}"/>)
                                            </option>
                                        </c:forEach>
                                    </select>
                                    <button type="submit" form="masterMenuForm" name="action" value="attachMenuToBooking" class="btn btn-success btn-sm" style="white-space: nowrap;">
                                        Gắn &amp; cập nhật
                                    </button>
                                </div>
                            </div>
                        </c:if>
                    </div>
                </div>

                <c:if test="${not empty requestScope.currentUser}">
                    <%-- [VŨ - R229] Gợi ý combo thông minh thu gọn bên phải --%>
                    <details class="card" open>
                        <summary class="card-header flex-between" style="cursor: pointer; list-style: none; padding: 11px 16px;">
                            <span style="font-weight: 700; font-size: 0.9rem;"><i class="fa-solid fa-wand-sparkles" style="color: var(--color-accent-dark);"></i> Gợi ý combo</span>
                            <span class="badge badge-neutral" style="font-size: 0.72rem;">${not empty recommendedCombos ? recommendedCombos.size() : 0}</span>
                        </summary>
                        <div class="card-body" style="padding: 12px 14px; display: flex; flex-direction: column; gap: 8px;">
                            <form method="get" action="${ctx}/menu" class="flex gap-sm" style="align-items: center;">
                                <input type="number" name="budget" step="100000" min="100000" class="form-control" style="flex: 1; padding: 5px 8px; font-size: 0.8rem;"
                                       value="<c:out value='${budgetFilter}'/>" placeholder="Ngân sách tối đa (đ)">
                                <button type="submit" class="btn btn-gold btn-sm" style="padding: 5px 10px; font-size: 0.78rem;">Gợi ý</button>
                            </form>
                            <div style="display: flex; flex-direction: column; gap: 6px; max-height: 220px; overflow-y: auto;">
                                <c:choose>
                                    <c:when test="${empty recommendedCombos}">
                                        <div class="text-muted" style="font-size: 0.8rem;">Chưa có combo phù hợp mức ngân sách / hồ sơ dị ứng.</div>
                                    </c:when>
                                    <c:otherwise>
                                        <c:forEach var="rc" items="${recommendedCombos}">
                                            <div class="flex-between gap-sm" style="flex: 0 0 auto; padding: 8px 10px; border-radius: 8px; background: var(--color-accent-soft); font-size: 0.8rem;">
                                                <div style="min-width: 0;">
                                                    <strong style="display: block; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;"><c:out value="${rc.comboName}"/></strong>
                                                    <div style="color: var(--color-primary); font-weight: 700;"><fmt:formatNumber value="${rc.effectivePrice}" type="number" groupingUsed="true"/> đ</div>
                                                    <c:if test="${not empty rc.recommendationReason}">
                                                        <div class="text-muted" style="font-size: 0.7rem;"><c:out value="${rc.recommendationReason}"/></div>
                                                    </c:if>
                                                </div>
                                                <form method="post" action="${ctx}/menu" style="margin: 0; flex-shrink: 0;">
                                                    <input type="hidden" name="action" value="quickSelectCombo">
                                                    <input type="hidden" name="comboId" value="${rc.comboId}">
                                                    <button type="submit" class="btn btn-primary btn-sm" style="padding: 4px 8px; font-size: 0.74rem;">Chọn</button>
                                                </form>
                                            </div>
                                        </c:forEach>
                                    </c:otherwise>
                                </c:choose>
                            </div>
                        </div>
                    </details>

                    <%-- [VŨ - R224] Combo & món yêu thích đã lưu thu gọn bên phải --%>
                    <details id="favorites-section" class="card">
                        <summary class="card-header flex-between" style="cursor: pointer; list-style: none; padding: 11px 16px;">
                            <span style="font-weight: 700; font-size: 0.9rem;"><i class="fa-solid fa-heart" style="color: #B92B38;"></i> Món yêu thích</span>
                            <span class="badge badge-neutral" style="font-size: 0.72rem;">${not empty favoriteMenuItems ? favoriteMenuItems.size() : 0}</span>
                        </summary>
                        <div class="card-body" style="padding: 12px 14px; display: flex; flex-direction: column; gap: 8px;">
                            <div style="display: flex; flex-direction: column; gap: 6px; max-height: 200px; overflow-y: auto;">
                                <c:choose>
                                    <c:when test="${empty favoriteMenuItems}">
                                        <div class="text-muted" style="font-size: 0.8rem;">Chưa có combo / món yêu thích nào.</div>
                                    </c:when>
                                    <c:otherwise>
                                        <c:forEach var="fav" items="${favoriteMenuItems}">
                                            <div class="flex-between gap-sm" style="flex: 0 0 auto; padding: 7px 10px; border: 1px solid var(--color-border); border-radius: 8px; font-size: 0.8rem;">
                                                <div style="min-width: 0;">
                                                    <c:choose>
                                                        <c:when test="${not empty fav.comboId}">
                                                            <strong style="display: block; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;"><c:out value="${fav.comboName}"/></strong>
                                                            <span class="text-muted" style="font-size: 0.74rem;">Combo · <fmt:formatNumber value="${fav.comboPrice}" type="number" groupingUsed="true"/> đ</span>
                                                        </c:when>
                                                        <c:otherwise>
                                                            <strong style="display: block; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;"><c:out value="${fav.itemName}"/></strong>
                                                            <span class="text-muted" style="font-size: 0.74rem;"><fmt:formatNumber value="${fav.itemPrice}" type="number" groupingUsed="true"/> đ</span>
                                                        </c:otherwise>
                                                    </c:choose>
                                                </div>
                                                <div style="flex-shrink: 0;">
                                                    <c:choose>
                                                        <c:when test="${not empty fav.comboId}">
                                                            <form method="post" action="${ctx}/menu" style="margin: 0;">
                                                                <input type="hidden" name="action" value="quickSelectCombo">
                                                                <input type="hidden" name="comboId" value="${fav.comboId}">
                                                                <button type="submit" class="btn btn-outline btn-sm" style="padding: 3px 8px; font-size: 0.74rem;">Chọn</button>
                                                            </form>
                                                        </c:when>
                                                        <c:otherwise>
                                                            <button type="button" class="btn btn-outline btn-sm" style="padding: 3px 8px; font-size: 0.74rem;"
                                                                    onclick="pickFavoriteDish(${fav.itemId})">+ Thêm</button>
                                                        </c:otherwise>
                                                    </c:choose>
                                                </div>
                                            </div>
                                        </c:forEach>
                                    </c:otherwise>
                                </c:choose>
                            </div>
                            <a href="${ctx}/favorites" class="text-muted" style="font-size: 0.76rem; text-align: right;">Quản lý tất cả &rarr;</a>
                        </div>
                    </details>

                    <%-- [VŨ - R226 & R227] Lịch sử món đã gọi thu gọn bên phải --%>
                    <details id="history-section" class="card" ${not empty historyKeyword ? 'open' : ''}>
                        <summary class="card-header flex-between" style="cursor: pointer; list-style: none; padding: 11px 16px;">
                            <span style="font-weight: 700; font-size: 0.9rem;"><i class="fa-solid fa-clock-rotate-left"></i> Lịch sử món đã gọi</span>
                            <span class="badge badge-neutral" style="font-size: 0.72rem;">${not empty pastMenuOrders ? pastMenuOrders.size() : 0}</span>
                        </summary>
                        <div class="card-body" style="padding: 12px 14px; display: flex; flex-direction: column; gap: 8px;">
                            <form method="get" action="${ctx}/menu" class="flex gap-sm">
                                <input type="text" name="historyKeyword" class="form-control" style="flex: 1; padding: 5px 8px; font-size: 0.8rem;"
                                       value="<c:out value='${historyKeyword}'/>" placeholder="Tìm mã đơn, combo...">
                                <button type="submit" class="btn btn-outline btn-sm" style="padding: 5px 9px; font-size: 0.78rem;">Tìm</button>
                            </form>
                            <c:choose>
                                <c:when test="${empty pastMenuOrders}">
                                    <div class="text-muted text-center" style="font-size: 0.8rem; padding: 8px;">Chưa có lịch sử đặt thực đơn nào.</div>
                                </c:when>
                                <c:otherwise>
                                    <div style="display: flex; flex-direction: column; gap: 6px; max-height: 260px; overflow-y: auto;">
                                        <c:forEach var="po" items="${pastMenuOrders}">
                                            <div class="hist-order-item" style="flex: 0 0 auto; padding: 8px 10px; border: 1px solid var(--color-border); border-radius: 8px; font-size: 0.78rem;">
                                                <div class="flex-between gap-sm">
                                                    <div style="min-width: 0;">
                                                        <span class="badge badge-primary" style="font-size: 0.68rem;"><c:out value="${po.bookingCode}"/></span>
                                                        <span class="text-muted"> · <c:out value="${po.bookingDate}"/></span>
                                                        <strong style="display: block; margin-top: 2px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis;"><c:out value="${not empty po.comboName ? po.comboName : 'Món lẻ tự chọn'}"/></strong>
                                                    </div>
                                                    <form method="post" action="${ctx}/menu" style="margin: 0; flex-shrink: 0;">
                                                        <input type="hidden" name="action" value="reorderOrder">
                                                        <input type="hidden" name="menuOrderId" value="${po.menuOrderId}">
                                                        <button type="submit" class="btn btn-gold btn-sm" style="padding: 3px 8px; font-size: 0.72rem;" title="Đặt lại nhanh">
                                                            <i class="fa-solid fa-rotate-right"></i> Đặt lại
                                                        </button>
                                                    </form>
                                                </div>
                                                <div class="flex-between mt-1">
                                                    <span class="text-muted">
                                                        <c:if test="${not empty po.items}">${po.items.size()} món</c:if>
                                                    </span>
                                                    <strong style="color: var(--color-primary);"><fmt:formatNumber value="${po.totalMenuPrice}" type="number" groupingUsed="true"/> đ</strong>
                                                </div>
                                            </div>
                                        </c:forEach>
                                    </div>
                                    <div id="histPager" class="flex-between gap-sm" style="display: none; padding-top: 6px; border-top: 1px dashed var(--color-border);">
                                        <span id="histPageInfo" class="text-muted" style="font-size: 0.75rem;"></span>
                                        <div class="flex gap-sm">
                                            <button type="button" id="histPrev" class="btn btn-outline btn-sm" style="padding: 2px 8px; font-size: 0.74rem;">&laquo;</button>
                                            <button type="button" id="histNext" class="btn btn-outline btn-sm" style="padding: 2px 8px; font-size: 0.74rem;">&raquo;</button>
                                        </div>
                                    </div>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </details>
                </c:if>
            </aside>
        </div>

        <%-- [VŨ - R219, R220, R221, R222, R223] Khu vực 4: Quản lý & xác nhận thực đơn trực tiếp trên các đơn đặt bàn đang PENDING/CONFIRMED --%>
        <c:if test="${not empty editableBookings}">
            <div id="active-bookings-section" class="card mb-4">
                <div class="card-header flex-between flex-wrap gap-sm">
                    <h3 class="mb-0"><i class="fa-solid fa-clipboard-check" style="color: var(--color-primary);"></i> 4. Quản lý &amp; xác nhận thực đơn trên đơn đặt bàn hiện có</h3>
                    <span class="text-muted" style="font-size: 0.82rem;">Đổi món combo, thêm/xóa món lẻ, sửa khẩu vị &amp; xác nhận đồng bộ hóa đơn ngay tại đây</span>
                </div>
                <div class="card-body" style="display: grid; gap: 16px;">
                    <c:forEach var="eb" items="${editableBookings}">
                        <div style="border: 1px solid var(--color-border); border-radius: 12px; padding: 14px; background: var(--color-bg);">
                            <div class="flex-between flex-wrap gap-sm mb-2">
                                <div>
                                    <span class="badge badge-primary"><c:out value="${eb.bookingCode}"/></span>
                                    <span class="badge badge-info"><c:out value="${eb.bookingStatus}"/></span>
                                    <strong style="margin-left: 6px;"><c:out value="${eb.restaurantName}"/></strong>
                                    <span class="text-muted" style="font-size: 0.82rem;"> · Ngày <c:out value="${eb.bookingDate}"/> · <c:out value="${eb.slotName}"/> · Bàn <c:out value="${eb.tableNumber}"/></span>
                                </div>
                                <div class="flex flex-wrap gap-sm" style="align-items: center;">
                                    <span style="font-size: 0.84rem;">
                                        Thực đơn: <strong style="color: var(--color-primary);"><fmt:formatNumber value="${eb.billMenuCost}" type="number" groupingUsed="true"/> đ</strong>
                                        | Tổng hóa đơn: <strong><fmt:formatNumber value="${eb.billTotalAmount}" type="number" groupingUsed="true"/> đ</strong>
                                    </span>
                                    <c:if test="${not empty eb.menuOrderId}">
                                        <form method="post" action="${ctx}/menu" style="display: inline;">
                                            <input type="hidden" name="action" value="confirmBookingMenu">
                                            <input type="hidden" name="bookingId" value="${eb.bookingId}">
                                            <button type="submit" class="btn btn-success btn-sm">
                                                <i class="fa-solid fa-check-double"></i> Xác nhận thực đơn &amp; hóa đơn
                                            </button>
                                        </form>
                                    </c:if>
                                </div>
                            </div>

                            <!-- Itemized details on this booking -->
                            <div class="table-responsive mb-2">
                                <table class="data-table" style="background: #fff;">
                                    <thead>
                                        <tr>
                                            <th>Món đã đặt <c:if test="${not empty eb.comboName}">(<c:out value="${eb.comboName}"/>)</c:if></th>
                                            <th>Nguồn</th>
                                            <th>SL</th>
                                            <th>Đơn giá</th>
                                            <th>Tiến độ bếp</th>
                                            <th style="text-align: right;">Tùy chỉnh trực tiếp</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <c:choose>
                                            <c:when test="${empty eb.items}">
                                                <tr><td colspan="6" class="text-center text-muted">Đơn đặt bàn này chưa có món ăn nào. Hãy thêm món lẻ bên dưới hoặc gắn từ giỏ thực đơn ở trên.</td></tr>
                                            </c:when>
                                            <c:otherwise>
                                                <c:forEach var="it" items="${eb.items}">
                                                    <tr>
                                                        <td>
                                                            <strong><c:out value="${it.itemName}"/></strong>
                                                            <c:if test="${not empty it.originalItemName}"><div class="text-muted" style="font-size: 0.74rem;">đổi từ <c:out value="${it.originalItemName}"/></div></c:if>
                                                            <c:if test="${it.itemSource != 'EXTRA_ITEM' and it.swapSurcharge > 0}"><div style="font-size: 0.74rem; color: var(--color-warning, #b7791f);">+<fmt:formatNumber value="${it.swapSurcharge * it.quantity}" type="number" groupingUsed="true"/> đ phụ thu đổi món</div></c:if>
                                                        </td>
                                                        <td><span class="badge ${it.itemSource == 'EXTRA_ITEM' ? 'badge-gold' : (it.itemSource == 'COMBO_SWAPPED' ? 'badge-info' : 'badge-neutral')}"><c:choose><c:when test="${it.itemSource == 'EXTRA_ITEM'}">Gọi thêm</c:when><c:when test="${it.itemSource == 'COMBO_SWAPPED'}">Đổi món trong combo</c:when><c:when test="${it.itemSource == 'COMBO_DEFAULT'}">Món trong combo</c:when><c:otherwise><c:out value="${it.itemSource}"/></c:otherwise></c:choose></span></td>
                                                        <td>${it.quantity}</td>
                                                        <td><fmt:formatNumber value="${it.unitPrice}" type="number" groupingUsed="true"/> đ</td>
                                                        <td><span class="badge ${it.prepStatus == 'COMPLETED' ? 'badge-success' : (it.prepStatus == 'PREPARING' ? 'badge-warning' : 'badge-neutral')}"><c:out value="${it.prepStatus}"/></span></td>
                                                        <td style="text-align: right;">
                                                            <c:if test="${it.prepStatus == 'PENDING' and it.itemSource != 'EXTRA_ITEM' and not it.swappable}">
                                                                <span class="text-muted" style="font-size: 0.74rem;">Món cố định của combo</span>
                                                            </c:if>
                                                            <c:if test="${it.prepStatus == 'PENDING' and it.itemSource != 'EXTRA_ITEM' and it.swappable}">
                                                                <c:set var="origId" value="${empty it.originalItemId ? it.itemId : it.originalItemId}"/>
                                                                <form method="post" action="${ctx}/menu" class="flex gap-sm" style="justify-content: flex-end;">
                                                                    <input type="hidden" name="action" value="swapBookingItem">
                                                                    <input type="hidden" name="detailId" value="${it.detailId}">
                                                                    <select name="replacementItemId" class="form-select" style="width: 220px; padding: 4px 6px; font-size: 0.78rem;">
                                                                        <c:if test="${not empty it.originalItemId}">
                                                                            <option value="${it.originalItemId}">Trả lại món gốc: <c:out value="${it.originalItemName}"/></option>
                                                                        </c:if>
                                                                        <c:forEach var="alt" items="${allAvailableMenuItems}">
                                                                            <c:if test="${alt.itemId != it.itemId and alt.itemId != origId and not empty alt.category and not empty it.category
                                                                                          and fn:toUpperCase(fn:trim(alt.category)) == fn:toUpperCase(fn:trim(it.category))}">
                                                                                <c:set var="swapExtra" value="${alt.unitPrice - it.basePrice}"/>
                                                                                <c:if test="${swapExtra < 0}"><c:set var="swapExtra" value="0"/></c:if>
                                                                                <option value="${alt.itemId}"><c:out value="${alt.itemName}"/>
                                                                                    <c:choose>
                                                                                        <c:when test="${swapExtra > 0}">(+<fmt:formatNumber value="${swapExtra}" type="number" groupingUsed="true"/> đ/phần)</c:when>
                                                                                        <c:otherwise>(không phụ thu)</c:otherwise>
                                                                                    </c:choose>
                                                                                </option>
                                                                            </c:if>
                                                                        </c:forEach>
                                                                    </select>
                                                                    <button type="submit" class="btn btn-outline btn-sm" style="padding: 4px 8px; font-size: 0.76rem;">Đổi món</button>
                                                                </form>
                                                            </c:if>
                                                            <c:if test="${it.prepStatus == 'PENDING' and it.itemSource == 'EXTRA_ITEM'}">
                                                                <form method="post" action="${ctx}/menu" style="display: inline;">
                                                                    <input type="hidden" name="action" value="removeBookingExtraItem">
                                                                    <input type="hidden" name="detailId" value="${it.detailId}">
                                                                    <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger); padding: 4px 8px;">
                                                                        <i class="fa-solid fa-trash"></i> Xóa
                                                                    </button>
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

                            <!-- Quick Add Extra Item (R220) + Update Dietary/Schedule (R221) -->
                            <div class="grid grid-2" style="gap: 12px;">
                                <form method="post" action="${ctx}/menu" class="flex flex-wrap gap-sm" style="align-items: center; background: #fff; padding: 10px; border-radius: 8px;">
                                    <input type="hidden" name="action" value="addBookingExtraItem">
                                    <input type="hidden" name="bookingId" value="${eb.bookingId}">
                                    <strong style="font-size: 0.82rem; width: 100%;"><i class="fa-solid fa-plus-circle"></i> Gọi thêm món lẻ ngoài combo:</strong>
                                    <select name="itemId" class="form-select" style="flex: 1; font-size: 0.8rem;">
                                        <c:forEach var="alt" items="${allAvailableMenuItems}">
                                            <option value="${alt.itemId}"><c:out value="${alt.itemName}"/> (<fmt:formatNumber value="${alt.unitPrice}" type="number" groupingUsed="true"/> đ)</option>
                                        </c:forEach>
                                    </select>
                                    <input type="number" name="quantity" min="1" max="20" value="1" class="form-control" style="width: 65px; padding: 5px;">
                                    <button type="submit" class="btn btn-primary btn-sm">+ Thêm món</button>
                                </form>

                                <form method="post" action="${ctx}/menu" style="background: #fff; padding: 10px; border-radius: 8px;">
                                    <input type="hidden" name="action" value="updateBookingDietary">
                                    <input type="hidden" name="bookingId" value="${eb.bookingId}">
                                    <div style="font-size: 0.82rem; font-weight: 700; margin-bottom: 6px;"><i class="fa-solid fa-sliders"></i> Chỉnh yêu cầu phục vụ &amp; dị ứng cho bếp:</div>
                                    <div class="grid grid-2" style="gap: 6px;">
                                        <input type="text" name="foodAllergies" class="form-control" style="font-size: 0.78rem; padding: 5px 8px;" value="<c:out value='${eb.foodAllergies}'/>" placeholder="Dị ứng (VD: Hải sản)">
                                        <input type="text" name="excludedIngredients" class="form-control" style="font-size: 0.78rem; padding: 5px 8px;" value="<c:out value='${eb.excludedIngredients}'/>" placeholder="Không ăn (VD: Không hành)">
                                        <input type="text" name="seasoningRequest" class="form-control" style="font-size: 0.78rem; padding: 5px 8px;" value="<c:out value='${eb.seasoningRequest}'/>" placeholder="Gia vị / Độ chín">
                                        <input type="text" name="servingScheduleNote" class="form-control" style="font-size: 0.78rem; padding: 5px 8px;" value="<c:out value='${eb.servingScheduleNote}'/>" placeholder="Lịch lên món (VD: 20:15)">
                                    </div>
                                    <div class="flex-between mt-1">
                                        <label style="font-size: 0.78rem;"><input type="checkbox" name="isVegetarian" value="1" ${eb.vegetarian ? 'checked' : ''}> Ăn chay</label>
                                        <button type="submit" class="btn btn-outline btn-sm" style="padding: 4px 10px; font-size: 0.76rem;">Lưu yêu cầu bếp</button>
                                    </div>
                                </form>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </div>
        </c:if>

        <c:if test="${not empty requestScope.currentUser}">
            <script>
            (function () {
                const histLink = document.querySelector('a[href="#history-section"]');
                const histDetails = document.getElementById('history-section');
                if (histLink && histDetails) {
                    histLink.addEventListener('click', function () { histDetails.open = true; });
                }
                const items = Array.from(document.querySelectorAll('.hist-order-item'));
                const pageSize = 5;
                if (items.length <= pageSize) return;
                let page = 1;
                const totalPages = Math.ceil(items.length / pageSize);
                const pager = document.getElementById('histPager');
                const info = document.getElementById('histPageInfo');
                const prev = document.getElementById('histPrev');
                const next = document.getElementById('histNext');
                if (!pager) return;
                pager.style.display = 'flex';
                function render() {
                    const from = (page - 1) * pageSize, to = from + pageSize;
                    items.forEach(function (el, idx) { el.style.display = (idx >= from && idx < to) ? '' : 'none'; });
                    info.textContent = page + '/' + totalPages + ' (' + items.length + ' đơn)';
                    prev.disabled = page <= 1;
                    next.disabled = page >= totalPages;
                }
                prev.onclick = function () { if (page > 1) { page--; render(); } };
                next.onclick = function () { if (page < totalPages) { page++; render(); } };
                render();
            })();
            </script>
        </c:if>
    </div>
</main>

<%-- [VŨ - R217 & R219] Modal xem chi tiết danh sách món trong Combo, đơn giá từng món lẻ và số tiền tiết kiệm --%>
<div id="comboDetailModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 640px;">
        <div class="modal-header">
            <h3 id="cdModalTitle" class="mb-0">Chi tiết combo cặp đôi</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <div id="cdModalBody" class="modal-body"></div>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
            <button type="button" id="cdSelectBtn" class="btn btn-primary">Chọn combo này vào giỏ</button>
        </div>
    </div>
</div>

<script>
// [VŨ - R217 & R219] Dữ liệu JSON chi tiết Combo & từ khóa dị ứng hồ sơ do MenuComboServlet truyền xuống
const COMBOS_META = <c:out value="${not empty combosMetaJson ? combosMetaJson : '[]'}" escapeXml="false"/>;
const MENU_ITEMS_META = <c:out value="${not empty menuItemsMetaJson ? menuItemsMetaJson : '[]'}" escapeXml="false"/>;
const PROFILE_ALLERGIES = <c:out value="${not empty profileAllergiesJson ? profileAllergiesJson : '[]'}" escapeXml="false"/>;

function formatVnd(n) {
    return Number(n || 0).toLocaleString('vi-VN') + ' đ';
}
function escHtml(s) {
    return String(s || '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
}
function menuItemById(id) {
    const n = Number(id);
    return MENU_ITEMS_META.find(m => Number(m.itemId) === n) || null;
}
function syncSwapHiddenMeta(comboId) {
    let swapped = 0;
    document.querySelectorAll('input.combo-swap-hidden[data-combo-id="' + comboId + '"]').forEach(function (inp) {
        const altId = inp.value;
        if (!altId) { inp.dataset.surcharge = '0'; return; }
        swapped++;
        const alt = menuItemById(altId);
        const origPrice = Number(inp.dataset.unitPrice || 0);
        inp.dataset.surcharge = alt ? String(Math.max(0, Number(alt.unitPrice || 0) - origPrice)) : '0';
    });
    const badge = document.getElementById('swapSummaryBadge_' + comboId);
    if (badge) {
        badge.style.display = swapped > 0 ? 'inline-block' : 'none';
        if (swapped > 0) badge.textContent = 'Đã tùy chỉnh đổi ' + swapped + ' món';
    }
}
function pickFavoriteDish(itemId) {
    switchMenuTab('items');
    const inp = document.querySelector('input[name="extraQty_' + itemId + '"]');
    if (inp) {
        inp.value = String(Math.max(1, parseInt(inp.value || '0', 10) + 1));
        recalcLiveCart();
        scanRealtimeAllergies();
        inp.scrollIntoView({ behavior: 'smooth', block: 'center' });
        App.toast('Đã thêm món vào giỏ thực đơn. Nhớ bấm Lưu vào giỏ!', 'success');
    }
}

// [VŨ - R217 & R219] Mở Modal hiển thị chi tiết từng món trong Combo, so sánh tổng giá lẻ vs giá Combo, tiết kiệm & đổi món
function openComboDetailModal(comboId) {
    var combo = COMBOS_META.find(c => c.comboId === comboId) || null;
    if (!combo) return;
    document.getElementById('cdModalTitle').textContent = combo.comboName;

    var html = '<div style="margin-bottom: 12px; font-size: 0.88rem;">';
    html += '<strong>' + escHtml(combo.restaurantName) + '</strong> · ' + escHtml(combo.cuisineType);
    if (combo.applicableSlotName) html += ' · Áp dụng ca: <strong>' + escHtml(combo.applicableSlotName) + '</strong>';
    if (combo.description) html += '<p class="text-muted mt-1 mb-0">' + escHtml(combo.description) + '</p>';
    html += '</div>';

    html += '<table class="data-table" style="font-size: 0.84rem;"><thead><tr><th>Món trong Combo</th><th>SL</th><th>Đơn giá lẻ</th><th>Ghi chú &amp; đổi món</th></tr></thead><tbody>';
    var details = combo.details || [];
    for (var j = 0; j < details.length; j++) {
        var d = details[j];
        var note = d.optionalSwap ? '<span class="badge badge-info">Cho phép đổi món cùng loại</span>' : '<span class="badge badge-neutral">Mặc định</span>';
        if (d.itemStatus === 'OUT_OF_STOCK') note += ' <span class="badge badge-danger">Hết món</span>';
        if (d.allergens) note += '<div style="font-size: 0.74rem; color: #B92B38;">Dị ứng: ' + escHtml(d.allergens) + '</div>';
        if (d.optionalSwap) {
            var curVal = (document.getElementById('swapVal_' + comboId + '_' + d.itemId) || {}).value || '';
            var curQty = (document.getElementById('swapQty_' + comboId + '_' + d.itemId) || {}).value || String(d.quantity || 1);
            var cat = (d.category || '').trim().toUpperCase();
            var alts = MENU_ITEMS_META.filter(function (m) {
                return Number(m.itemId) !== Number(d.itemId) && (m.category || '').trim().toUpperCase() === cat;
            });
            note += '<select class="form-select mt-1 cd-modal-swap" data-item-id="' + d.itemId + '" data-unit-price="' + d.unitPrice + '" style="padding: 5px 8px; font-size: 0.8rem;">';
            note += '<option value="">Giữ nguyên (' + escHtml(d.itemName) + ')</option>';
            for (var k = 0; k < alts.length; k++) {
                var a = alts[k];
                var extra = Math.max(0, Number(a.unitPrice || 0) - Number(d.unitPrice || 0));
                note += '<option value="' + a.itemId + '" ' + (String(a.itemId) === String(curVal) ? 'selected' : '') + '>'
                    + 'Đổi sang: ' + escHtml(a.itemName) + (extra > 0 ? ' (+' + formatVnd(extra) + '/phần)' : ' (không phụ thu)')
                    + '</option>';
            }
            note += '</select>';
            if (d.quantity > 1) {
                note += '<select class="form-select mt-1 cd-modal-swap-qty" data-item-id="' + d.itemId + '" style="padding: 5px 8px; font-size: 0.8rem; ' + (curVal ? '' : 'display:none;') + '">';
                for (var kk = d.quantity; kk >= 1; kk--) {
                    var label = kk === d.quantity ? ('Đổi cả ' + kk + ' phần') : ('Chỉ đổi ' + kk + ' phần, giữ ' + (d.quantity - kk) + ' phần ' + escHtml(d.itemName));
                    note += '<option value="' + kk + '" ' + (String(kk) === String(curQty) ? 'selected' : '') + '>' + label + '</option>';
                }
                note += '</select>';
            }
            note += '<div class="text-muted" style="font-size: 0.72rem; margin-top: 2px;">Đổi món đắt hơn tính chênh lệch; món rẻ hơn không hoàn tiền.</div>';
        }
        html += '<tr><td><strong>' + escHtml(d.itemName) + '</strong></td><td>' + d.quantity + '</td><td style="white-space:nowrap;">' + formatVnd(d.unitPrice) + '</td><td>' + note + '</td></tr>';
    }
    html += '</tbody></table>';

    html += '<div id="cdModalTotals" style="margin-top: 14px; padding: 12px; border-radius: 10px; background: var(--color-accent-soft);"></div>';

    var body = document.getElementById('cdModalBody');
    body.innerHTML = html;

    function renderModalTotals() {
        var swapFee = 0;
        document.querySelectorAll('input.combo-swap-hidden[data-combo-id="' + comboId + '"]').forEach(function (inp) {
            if (!inp.value) return;
            var qEl = document.getElementById('swapQty_' + comboId + '_' + inp.dataset.itemId);
            swapFee += Number(inp.dataset.surcharge || 0) * Number(qEl ? qEl.value : (inp.dataset.qty || 1));
        });
        var tHtml = '<div class="flex-between"><span>Tổng giá gọi từng món lẻ:</span><span>' + formatVnd(combo.originalItemsTotal) + '</span></div>';
        tHtml += '<div class="flex-between" style="margin-top: 4px;"><span>Giá gốc gói Combo:</span><strong>' + formatVnd(combo.effectivePrice) + '</strong></div>';
        if (swapFee > 0) {
            tHtml += '<div class="flex-between" style="margin-top: 4px; color: var(--color-warning, #b7791f);"><span>Phụ thu đổi món:</span><strong>+' + formatVnd(swapFee) + '</strong></div>';
        }
        tHtml += '<div class="flex-between" style="margin-top: 4px;"><strong>Tổng sau tùy chỉnh:</strong><strong style="color: var(--color-primary); font-size: 1.1rem;">' + formatVnd(Number(combo.effectivePrice || 0) + swapFee) + '</strong></div>';
        if (Number(combo.savingsAmount || 0) > 0) {
            tHtml += '<div class="flex-between" style="margin-top: 4px; color: var(--color-success);"><span>Tiết kiệm được:</span><strong>' + formatVnd(combo.savingsAmount) + '</strong></div>';
        }
        document.getElementById('cdModalTotals').innerHTML = tHtml;
    }

    body.querySelectorAll('.cd-modal-swap').forEach(function (sel) {
        sel.addEventListener('change', function () {
            var itemId = sel.dataset.itemId;
            var hid = document.getElementById('swapVal_' + comboId + '_' + itemId);
            if (hid) hid.value = sel.value;
            var qSel = body.querySelector('.cd-modal-swap-qty[data-item-id="' + itemId + '"]');
            if (qSel) qSel.style.display = sel.value ? '' : 'none';
            syncSwapHiddenMeta(comboId);
            renderModalTotals();
            recalcLiveCart();
        });
    });
    body.querySelectorAll('.cd-modal-swap-qty').forEach(function (qSel) {
        qSel.addEventListener('change', function () {
            var qHid = document.getElementById('swapQty_' + comboId + '_' + qSel.dataset.itemId);
            if (qHid) qHid.value = qSel.value;
            renderModalTotals();
            recalcLiveCart();
        });
    });
    renderModalTotals();

    document.getElementById('cdSelectBtn').onclick = function() {
        var radio = document.querySelector('input.combo-radio[value="' + comboId + '"]');
        if (radio) {
            radio.checked = true;
            recalcLiveCart();
            scanRealtimeAllergies();
        }
        App.closeModal('comboDetailModal');
        App.toast('Đã chọn ' + combo.comboName + '. Nhớ bấm Lưu vào Giỏ thực đơn!', 'success');
    };
    App.openModal('comboDetailModal');
}

// [VŨ - R222] Tự động tính tổng tiền dự kiến của giỏ thực đơn (Combo đang chọn + tất cả món lẻ số lượng > 0) theo thời gian thực
function recalcLiveCart() {
    var lines = [];
    var total = 0;
    var checkedCombo = document.querySelector('input.combo-radio:checked');
    if (checkedCombo && checkedCombo.value) {
        var cName = checkedCombo.dataset.comboName || ('Combo #' + checkedCombo.value);
        var cPrice = Number(checkedCombo.dataset.comboPrice || 0);
        total += cPrice;
        lines.push('<div class="flex-between"><span><span class="badge badge-gold">Combo</span> ' + escHtml(cName) + '</span><strong>' + formatVnd(cPrice) + '</strong></div>');
        var swapExtra = 0;
        document.querySelectorAll('input.combo-swap-hidden[data-combo-id="' + checkedCombo.value + '"]').forEach(function(inp) {
            if (!inp.value) return;
            var qEl = document.getElementById('swapQty_' + checkedCombo.value + '_' + inp.dataset.itemId);
            swapExtra += Number(inp.dataset.surcharge || 0) * Number(qEl ? qEl.value : (inp.dataset.qty || 1));
        });
        if (swapExtra > 0) {
            total += swapExtra;
            lines.push('<div class="flex-between"><span>Phụ thu đổi món trong combo</span><span>' + formatVnd(swapExtra) + '</span></div>');
        }
    }
    document.querySelectorAll('.extra-qty-input').forEach(function(inp) {
        var qty = parseInt(inp.value || '0', 10);
        if (qty > 0) {
            var price = Number(inp.dataset.itemPrice || 0);
            var sub = qty * price;
            total += sub;
            lines.push('<div class="flex-between"><span>' + qty + 'x ' + (inp.dataset.itemName || '') + '</span><span>' + formatVnd(sub) + '</span></div>');
        }
    });
    var box = document.getElementById('liveCartLines');
    if (box) {
        box.innerHTML = lines.length > 0 ? lines.join('') : '<div class="text-muted">Chưa chọn Combo hoặc món lẻ nào.</div>';
    }
    var totEl = document.getElementById('liveCartTotal');
    if (totEl) totEl.textContent = formatVnd(total);
}

// [VŨ - R225] Bộ quét dị ứng realtime: đối chiếu từ khóa dị ứng (hồ sơ + ô khách đang gõ) với data-allergens của từng Combo/Món lẻ để tô đỏ & bật cảnh báo
function scanRealtimeAllergies() {
    var algInput = document.getElementById('foodAllergiesInput');
    var excInput = document.getElementById('excludedIngredientsInput');
    var raw = ((algInput ? algInput.value : '') + ',' + (excInput ? excInput.value : '')).toLowerCase();
    var tokens = [];
    for (var p = 0; p < PROFILE_ALLERGIES.length; p++) {
        if (PROFILE_ALLERGIES[p]) tokens.push(String(PROFILE_ALLERGIES[p]).toLowerCase());
    }
    raw.split(/[,;/]+/).forEach(function(part) {
        var t = part.replace('không', '').replace('dị ứng', '').trim();
        if (t.length >= 2 && tokens.indexOf(t) === -1) tokens.push(t);
    });

    var conflicts = [];
    document.querySelectorAll('.combo-card').forEach(function(card) {
        var ing = (card.dataset.allergens || '').toLowerCase();
        var tag = card.querySelector('.live-allergen-tag');
        var matched = [];
        tokens.forEach(function(tk) { if (ing.indexOf(tk) !== -1) matched.push(tk); });
        if (matched.length > 0) {
            if (tag) {
                tag.style.display = 'inline-block';
                tag.innerHTML = '<i class="fa-solid fa-triangle-exclamation"></i> Trùng dị ứng khai báo: ' + matched.join(', ');
            }
            var radio = card.querySelector('input.combo-radio');
            if (radio && radio.checked) conflicts.push('Combo "' + card.dataset.comboName + '" chứa: ' + matched.join(', '));
        } else if (tag) {
            tag.style.display = 'none';
        }
    });

    document.querySelectorAll('.menu-item-row').forEach(function(row) {
        var ing = (row.dataset.allergens || '').toLowerCase();
        var tag = row.querySelector('.live-item-allergen');
        var matched = [];
        tokens.forEach(function(tk) { if (ing.indexOf(tk) !== -1) matched.push(tk); });
        if (matched.length > 0) {
            row.style.background = '#FFF5F5';
            if (tag) {
                tag.style.display = 'inline-block';
                tag.textContent = 'Cảnh báo: ' + matched.join(', ');
            }
            var qtyInp = row.querySelector('.extra-qty-input');
            if (qtyInp && parseInt(qtyInp.value || '0', 10) > 0) {
                conflicts.push('Món "' + row.dataset.itemName + '" chứa: ' + matched.join(', '));
            }
        } else {
            row.style.background = '';
            if (tag) tag.style.display = 'none';
        }
    });

    var banner = document.getElementById('liveAllergyAlert');
    var bannerText = document.getElementById('liveAllergyAlertText');
    if (banner && bannerText) {
        if (conflicts.length > 0) {
            banner.style.display = 'flex';
            bannerText.innerHTML = '<strong>Cảnh báo dị ứng món đang chọn trong giỏ!</strong> ' + conflicts.join(' · ');
        } else {
            banner.style.display = 'none';
        }
    }
}

document.addEventListener('DOMContentLoaded', function() {
    COMBOS_META.forEach(function(c) { syncSwapHiddenMeta(c.comboId); });
    recalcLiveCart();
    scanRealtimeAllergies();

    document.querySelectorAll('input.combo-radio').forEach(function(r) {
        r.addEventListener('change', function() { recalcLiveCart(); scanRealtimeAllergies(); });
    });
    document.querySelectorAll('.extra-qty-input').forEach(function(inp) {
        inp.addEventListener('input', function() { recalcLiveCart(); scanRealtimeAllergies(); });
    });
    var algIn = document.getElementById('foodAllergiesInput');
    var excIn = document.getElementById('excludedIngredientsInput');
    if (algIn) algIn.addEventListener('input', scanRealtimeAllergies);
    if (excIn) excIn.addEventListener('input', scanRealtimeAllergies);

    // [VŨ - R224] Gọi AJAX POST /api/favorites/menu để bật/tắt trái tim yêu thích mà không cần tải lại trang
    document.querySelectorAll('.fav-menu-btn').forEach(function(btn) {
        btn.addEventListener('click', async function(e) {
            e.preventDefault();
            e.stopPropagation();
            var params = new URLSearchParams();
            if (btn.dataset.comboId) params.set('comboId', btn.dataset.comboId);
            if (btn.dataset.itemId) params.set('itemId', btn.dataset.itemId);
            try {
                var res = await App.fetchJson('/api/favorites/menu', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
                    body: params.toString()
                });
                var isFav = res.data && res.data.favorited;
                btn.style.color = isFav ? '#B92B38' : '#665B60';
                btn.innerHTML = isFav ? '<i class="fa-solid fa-heart"></i>' : '<i class="fa-regular fa-heart"></i>';
                App.toast(res.message, 'success');
            } catch (err) {}
        });
    });
});

// [Nhóm chung] Chuyển đổi hiển thị giữa Tab Combo và Tab Món lẻ (cột Giỏ hàng bên phải luôn giữ nguyên hiển thị)
function switchMenuTab(tab) {
    const cPanel = document.getElementById('combosPanel');
    const iPanel = document.getElementById('itemsPanel');
    const cBtn = document.getElementById('btnMenuTabCombo');
    const iBtn = document.getElementById('btnMenuTabItems');
    if (!cPanel || !iPanel || !cBtn || !iBtn) return;
    const isCombo = tab === 'combo';
    cPanel.style.display = isCombo ? 'block' : 'none';
    iPanel.style.display = isCombo ? 'none' : 'block';
    cBtn.className = 'btn btn-sm ' + (isCombo ? 'btn-primary' : 'btn-outline');
    iBtn.className = 'btn btn-sm ' + (!isCombo ? 'btn-primary' : 'btn-outline');
}
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
