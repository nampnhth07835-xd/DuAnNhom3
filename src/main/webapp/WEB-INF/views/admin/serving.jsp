<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <c:choose>
            <c:when test="${empty serving}">
                <div class="card">
                    <div class="card-body text-center text-muted" style="padding: 48px 16px;">
                        <i class="fa-solid fa-mug-saucer" style="font-size: 2rem; display: block; margin-bottom: 10px;"></i>
                        Hiện chưa có bàn nào có khách. Khách đến quầy được check-in tại
                        <a href="${ctx}${portalBase}/checkin">Quầy check-in</a>.
                    </div>
                </div>
            </c:when>
            <c:otherwise>
                <div class="sv-grid">
                    <c:forEach var="b" items="${serving}">
                        <c:set var="todo" value="${todoByBooking[b.bookingId]}"/>
                        <div class="card sv-card ${not empty todo ? 'has-todo' : ''}">
                            <div class="sv-head">
                                <div>
                                    <div class="sv-table">Bàn <c:out value="${b.tableNumber}"/></div>
                                    <div class="cell-sub"><c:out value="${b.areaName}"/> · ${b.guestCount} khách · vào <c:out value="${b.displayTime}"/>
                                        <c:if test="${b.bookingDate != todayDate}"> · <span style="color: var(--color-danger);">từ hôm trước</span></c:if>
                                    </div>
                                </div>
                                <a href="${opsDetailUrl}?id=${b.bookingId}" class="btn btn-ghost btn-sm" title="Mở đơn"><c:out value="${b.bookingCode}"/> <i class="fa-solid fa-chevron-right"></i></a>
                            </div>
                            <c:set var="grp" value="${groupOf[b.bookingId]}"/>
                            <div class="sv-guest"><i class="fa-regular fa-user"></i>
                                <c:choose>
                                    <c:when test="${not empty grp and b.bookingId != grp.rootId}">Đi cùng <c:out value="${grp.rootBooker}"/></c:when>
                                    <c:otherwise><c:out value="${b.bookerName}"/><c:if test="${not empty b.partnerName}"> &amp; <c:out value="${b.partnerName}"/></c:if></c:otherwise>
                                </c:choose>
                            </div>
                            <c:if test="${not empty grp}">
                                <div class="sv-group"><i class="fa-solid fa-link"></i> Nhóm <c:out value="${grp.rootCode}"/> · ${grp.count} bàn: <c:out value="${grp.tables}"/></div>
                            </c:if>

                            <c:set var="doneList" value="${doneByBooking[b.bookingId]}"/>
                            <c:set var="svTotal" value="${totalByBooking[b.bookingId]}"/>
                            <c:set var="svTable" value="${fn:escapeXml(b.tableNumber)}"/>
                            <div class="sv-section-title flex-between">
                                <c:choose>
                                    <c:when test="${empty todo}"><span style="color: var(--color-success);"><i class="fa-solid fa-circle-check"></i> Đã lên đủ món &amp; dịch vụ</span></c:when>
                                    <c:otherwise><span><i class="fa-solid fa-bell-concierge"></i> Còn ${fn:length(todo)} mục phải lên</span></c:otherwise>
                                </c:choose>
                                <c:if test="${svTotal > 0}"><span class="badge ${empty todo ? 'badge-success' : 'badge-warning'}">${svTotal - fn:length(todo)}/${svTotal} dịch vụ đã lên</span></c:if>
                            </div>
                            <c:if test="${svTotal > 0}">
                                <div class="svc-progress" style="margin-bottom: 6px;"><span style="width: ${(svTotal - fn:length(todo)) * 100 / svTotal}%;"></span></div>
                            </c:if>
                            <c:forEach var="ck" items="${todo}">
                                <form method="post" action="${ctx}${bookingListPath}" class="sv-todo"
                                      data-confirm="Xác nhận đã lên “${fn:escapeXml(ck.itemName)}” cho khách Bàn ${svTable}?">
                                    <input type="hidden" name="action" value="completeService">
                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                    <input type="hidden" name="checklistId" value="${ck.checklistId}">
                                    <input type="hidden" name="returnTo" value="serving">
                                    <span><c:out value="${ck.itemName}"/></span>
                                    <button type="submit" class="btn btn-outline btn-sm"><i class="fa-solid fa-check"></i> Đã lên</button>
                                </form>
                            </c:forEach>
                            <c:if test="${fn:length(todo) > 1}">
                                <form method="post" action="${ctx}${bookingListPath}" style="margin-top: 6px;"
                                      data-confirm="Lên đồ &amp; hoàn thành tất cả ${fn:length(todo)} dịch vụ còn lại cho Bàn ${svTable} (đơn ${fn:escapeXml(b.bookingCode)})? Mọi món chưa lên cũng được đánh dấu đã lên.">
                                    <input type="hidden" name="action" value="completeAllServices">
                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                    <input type="hidden" name="returnTo" value="serving">
                                    <button type="submit" class="btn btn-ghost btn-sm w-full">Lên tất cả</button>
                                </form>
                            </c:if>
                            <c:forEach var="ck" items="${doneList}">
                                <form method="post" action="${ctx}${bookingListPath}" class="sv-done"
                                      data-confirm="Hoàn tác dịch vụ “${fn:escapeXml(ck.itemName)}” của Bàn ${svTable} về CHƯA LÊN?">
                                    <input type="hidden" name="action" value="undoService">
                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                    <input type="hidden" name="checklistId" value="${ck.checklistId}">
                                    <input type="hidden" name="returnTo" value="serving">
                                    <span><i class="fa-solid fa-circle-check" style="color: var(--color-success);"></i> <c:out value="${ck.itemName}"/>
                                        · <c:out value="${not empty ck.completedByStaffName ? ck.completedByStaffName : 'Nhân viên'}"/><c:if test="${not empty ck.completedAtText}"> · ${ck.completedAtText}</c:if></span>
                                    <button type="submit" class="btn btn-ghost btn-sm svc-undo" title="Bấm nhầm? Đưa mục này về chưa lên"><i class="fa-solid fa-rotate-left"></i> Hoàn tác</button>
                                </form>
                            </c:forEach>

                            <div class="sv-foot">
                                <div>
                                    <div class="cell-sub">Còn phải thu</div>
                                    <c:choose>
                                        <c:when test="${b.remainingAmount > 0}"><strong style="color: var(--color-warning); font-size: 1.05rem;"><fmt:formatNumber value="${b.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></c:when>
                                        <c:otherwise><strong style="color: var(--color-success);">Đã trả đủ</strong></c:otherwise>
                                    </c:choose>
                                    <c:if test="${not empty grp and grp.due > 0}">
                                        <div class="cell-sub">Cả nhóm: <strong><fmt:formatNumber value="${grp.due}" type="number" groupingUsed="true"/> đ</strong></div>
                                    </c:if>
                                </div>
                                <div class="ck-actions">
                                    <button type="button" class="btn btn-outline btn-sm"
                                            onclick="openServingOrderModal(${b.bookingId}, 'Bàn ${fn:escapeXml(svTable)} · ${fn:escapeXml(b.bookerName)}')">
                                        <i class="fa-solid fa-plus"></i> Gọi thêm món
                                    </button>
                                    <a href="${opsDetailUrl}?id=${b.bookingId}" class="btn btn-ghost btn-sm" title="Chi tiết đơn"><i class="fa-solid fa-eye"></i></a>
                                    <c:if test="${not empty grp and grp.due > 0}">
                                        <a href="${ctx}${portalBase}/bookings/checkout?id=${b.bookingId}&group=1" class="btn btn-primary btn-sm"><i class="fa-solid fa-people-group"></i> Thanh toán cả nhóm</a>
                                    </c:if>
                                    <c:choose>
                                        <c:when test="${b.remainingAmount > 0}">
                                            <a href="${ctx}${portalBase}/bookings/checkout?id=${b.bookingId}" class="btn btn-success btn-sm"><i class="fa-solid fa-cash-register"></i> Thanh toán</a>
                                        </c:when>
                                        <c:otherwise>
                                            <c:choose>
                                                <c:when test="${not empty todo}"><c:set var="svDoneMsg">CẢNH BÁO: Bàn ${svTable} còn ${fn:length(todo)} dịch vụ CHƯA lên cho khách! Vẫn hoàn tất đơn ${fn:escapeXml(b.bookingCode)} và trả bàn?</c:set></c:when>
                                                <c:otherwise><c:set var="svDoneMsg">Hoàn tất đơn ${fn:escapeXml(b.bookingCode)} và trả Bàn ${svTable}?</c:set></c:otherwise>
                                            </c:choose>
                                            <form method="post" action="${ctx}${bookingListPath}" data-confirm="${svDoneMsg}">
                                                <input type="hidden" name="action" value="updateStatus">
                                                <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                <input type="hidden" name="bookingStatus" value="COMPLETED">
                                                <input type="hidden" name="returnTo" value="serving">
                                                <c:if test="${not empty todo}"><input type="hidden" name="confirmPendingServices" value="1"></c:if>
                                                <button type="submit" class="btn btn-success btn-sm"><i class="fa-solid fa-flag-checkered"></i> Hoàn tất &amp; trả bàn</button>
                                            </form>
                                        </c:otherwise>
                                    </c:choose>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>
    </main>
</div>

<style>
    .sv-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); gap: 16px; align-items: start; }
    .sv-card { padding: 16px; margin: 0; border-top: 4px solid var(--color-success); }
    .sv-card.has-todo { border-top-color: var(--color-warning); }
    .sv-head { display: flex; justify-content: space-between; align-items: flex-start; gap: 8px; }
    .sv-table { font-size: 1.25rem; font-weight: 800; color: var(--color-primary); }
    .sv-guest { margin: 8px 0 10px; font-weight: 600; }
    .sv-group { display: inline-flex; align-items: center; gap: 6px; margin: -4px 0 10px; padding: 3px 10px; border-radius: 999px; background: rgba(31, 92, 153, 0.09); color: #1F5C99; font-size: 0.78rem; font-weight: 600; }
    .sv-section-title { font-size: 0.85rem; font-weight: 700; margin-bottom: 6px; }
    .sv-todo { display: flex; justify-content: space-between; align-items: center; gap: 8px; padding: 6px 0; border-bottom: 1px dashed var(--color-border); font-size: 0.88rem; margin: 0; }
    .sv-foot { display: flex; justify-content: space-between; align-items: flex-end; gap: 8px; margin-top: 12px; padding-top: 10px; border-top: 1px solid var(--color-border); }
    .ck-actions { display: flex; gap: 6px; align-items: center; justify-content: flex-end; flex-wrap: wrap; }
    .ck-actions form { display: inline-flex; margin: 0; }
</style>

<!-- Modal pop-up goi them mon & tuy chon ngay tai Ban dang phuc vu -->
<div id="servingOrderModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 1040px; width: 95vw;">
        <div class="modal-header">
            <h3 class="mb-0"><i class="fa-solid fa-utensils" style="color: var(--color-primary);"></i> Gọi thêm món · <span id="svOrderTitle"></span></h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}${bookingListPath}" id="svOrderForm">
            <input type="hidden" name="action" value="addMenuItem">
            <input type="hidden" name="returnTo" value="serving">
            <input type="hidden" id="svOrderBookingId" name="bookingId" value="0">
            <div class="modal-body" style="padding: 14px 18px;">
                <div class="menu-picker mp-pos" data-menu-picker data-ctx="${ctx}" id="svMenuPicker">
                    <div class="mp-head">
                        <div>
                            <label class="form-label mb-0">Thực đơn gọi món &amp; tùy chọn</label>
                            <div class="mp-picked" data-mp-picked>Chưa chọn món nào</div>
                        </div>
                        <div class="mp-search">
                            <i class="fa-solid fa-magnifying-glass"></i>
                            <input type="search" class="form-control" placeholder="Tìm món..." autocomplete="off">
                        </div>
                    </div>
                    <div class="mp-tabs" data-mp-tabs></div>
                    <div class="mp-list" data-mp-list>
                        <c:forEach var="mi" items="${menuItems}">
                            <div class="mp-row" data-name="<c:out value='${mi.itemName}'/>" data-cat="<c:out value='${mi.category}'/>" data-img="<c:out value='${mi.imageUrl}'/>">
                                <span class="mp-name"><c:out value="${mi.itemName}"/><c:if test="${mi.vegetarian}"> <i class="fa-solid fa-leaf mp-veg" title="Món chay"></i></c:if></span>
                                <span class="mp-price"><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</span>
                                <span class="mp-qty">
                                    <input type="hidden" name="menuItemId" value="${mi.itemId}">
                                    <button type="button" class="mp-step" data-step="-1" aria-label="Bớt"><i class="fa-solid fa-minus"></i></button>
                                    <input type="number" name="menuItemQty" min="0" max="50" value="0" class="form-control js-qty" data-price="${mi.unitPrice}" aria-label="Số lượng">
                                    <button type="button" class="mp-step" data-step="1" aria-label="Thêm"><i class="fa-solid fa-plus"></i></button>
                                </span>
                            </div>
                        </c:forEach>
                        <c:if test="${empty menuItems}"><div class="mp-empty">Chưa có món ăn.</div></c:if>
                    </div>
                    <div class="mp-foot">
                        <span style="font-size: 0.84rem;">Cộng thêm: <strong data-mp-total>0 đ</strong></span>
                        <button type="submit" class="btn btn-primary btn-sm" data-mp-submit disabled><i class="fa-solid fa-plus"></i> Xác nhận gọi món</button>
                    </div>
                </div>
            </div>
        </form>
    </div>
</div>
<script src="${ctx}/assets/js/menu-picker.js?v=20261215l"></script>
<script>
function openServingOrderModal(bookingId, label) {
    document.getElementById('svOrderBookingId').value = bookingId;
    document.getElementById('svOrderTitle').textContent = label || ('#' + bookingId);
    var picker = document.getElementById('svMenuPicker');
    if (picker) {
        picker.querySelectorAll('.js-qty').forEach(function (inp) {
            inp.value = '0';
            inp.dispatchEvent(new Event('input', { bubbles: true }));
        });
        picker.querySelectorAll('.mp-opt-note').forEach(function (n) { n.value = ''; });
        picker.querySelectorAll('.mp-opt-chip.is-on').forEach(function (c) { c.classList.remove('is-on'); });
    }
    App.openModal('servingOrderModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
