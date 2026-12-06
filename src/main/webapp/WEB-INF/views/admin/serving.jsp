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
                            <div class="sv-guest"><i class="fa-regular fa-user"></i> <c:out value="${b.bookerName}"/>
                                <c:if test="${not empty b.partnerName}"> &amp; <c:out value="${b.partnerName}"/></c:if>
                            </div>

                            <div class="sv-section-title">
                                <c:choose>
                                    <c:when test="${empty todo}"><span style="color: var(--color-success);"><i class="fa-solid fa-circle-check"></i> Đã lên đủ món &amp; dịch vụ</span></c:when>
                                    <c:otherwise><i class="fa-solid fa-bell-concierge"></i> Còn ${fn:length(todo)} mục phải lên</c:otherwise>
                                </c:choose>
                            </div>
                            <c:forEach var="ck" items="${todo}">
                                <form method="post" action="${ctx}${bookingListPath}" class="sv-todo">
                                    <input type="hidden" name="action" value="completeService">
                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                    <input type="hidden" name="checklistId" value="${ck.checklistId}">
                                    <input type="hidden" name="returnTo" value="serving">
                                    <span><c:out value="${ck.itemName}"/></span>
                                    <button type="submit" class="btn btn-outline btn-sm"><i class="fa-solid fa-check"></i> Đã lên</button>
                                </form>
                            </c:forEach>
                            <c:if test="${fn:length(todo) > 1}">
                                <form method="post" action="${ctx}${bookingListPath}" style="margin-top: 6px;">
                                    <input type="hidden" name="action" value="completeAllServices">
                                    <input type="hidden" name="bookingId" value="${b.bookingId}">
                                    <input type="hidden" name="returnTo" value="serving">
                                    <button type="submit" class="btn btn-ghost btn-sm w-full">Lên tất cả</button>
                                </form>
                            </c:if>

                            <div class="sv-foot">
                                <div>
                                    <div class="cell-sub">Còn phải thu</div>
                                    <c:choose>
                                        <c:when test="${b.remainingAmount > 0}"><strong style="color: var(--color-warning); font-size: 1.05rem;"><fmt:formatNumber value="${b.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></c:when>
                                        <c:otherwise><strong style="color: var(--color-success);">Đã trả đủ</strong></c:otherwise>
                                    </c:choose>
                                </div>
                                <div class="ck-actions">
                                    <a href="${opsDetailUrl}?id=${b.bookingId}#service-checklist" class="btn btn-outline btn-sm"><i class="fa-solid fa-plus"></i> Gọi thêm món</a>
                                    <c:choose>
                                        <c:when test="${b.remainingAmount > 0}">
                                            <a href="${ctx}${portalBase}/bookings/checkout?id=${b.bookingId}" class="btn btn-success btn-sm"><i class="fa-solid fa-cash-register"></i> Thanh toán</a>
                                        </c:when>
                                        <c:otherwise>
                                            <form method="post" action="${ctx}${bookingListPath}">
                                                <input type="hidden" name="action" value="updateStatus">
                                                <input type="hidden" name="bookingId" value="${b.bookingId}">
                                                <input type="hidden" name="bookingStatus" value="COMPLETED">
                                                <input type="hidden" name="returnTo" value="serving">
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
    .sv-section-title { font-size: 0.85rem; font-weight: 700; margin-bottom: 6px; }
    .sv-todo { display: flex; justify-content: space-between; align-items: center; gap: 8px; padding: 6px 0; border-bottom: 1px dashed var(--color-border); font-size: 0.88rem; margin: 0; }
    .sv-foot { display: flex; justify-content: space-between; align-items: flex-end; gap: 8px; margin-top: 12px; padding-top: 10px; border-top: 1px solid var(--color-border); }
    .ck-actions { display: flex; gap: 6px; align-items: center; justify-content: flex-end; flex-wrap: wrap; }
    .ck-actions form { display: inline-flex; margin: 0; }
</style>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
