<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="flex-between flex-wrap gap-sm mb-3">
            <div>
                <span class="badge badge-gold mb-1"><i class="fa-solid fa-calendar-heart"></i> Lịch sử hẹn hò</span>
                <h1 class="mb-0" style="font-size: 1.9rem;">Đơn đặt bàn của tôi</h1>
                <p class="text-muted mb-0">Theo dõi trạng thái chuẩn bị, thanh toán cọc, đổi lịch hoặc in hóa đơn chi tiết.</p>
            </div>
            <a href="${ctx}/booking/create" class="btn btn-primary">
                <i class="fa-solid fa-plus"></i> Đặt bàn hẹn hò mới
            </a>
        </div>

        <!-- Search & Status Filter -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/booking/my-bookings" class="grid grid-3" style="gap: 12px; align-items: end;">
                    <div>
                        <label class="form-label" for="myBkKw">Tìm mã đặt bàn</label>
                        <input id="myBkKw" name="keyword" type="text" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="VD: BK2026...">
                    </div>
                    <div>
                        <label class="form-label" for="myBkStatus">Trạng thái đơn</label>
                        <select id="myBkStatus" name="status" class="form-select">
                            <option value="">Tất cả trạng thái</option>
                            <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ xác nhận / chờ cọc</option>
                            <option value="CONFIRMED" ${statusFilter == 'CONFIRMED' ? 'selected' : ''}>Đã xác nhận giữ bàn</option>
                            <option value="ARRIVED" ${statusFilter == 'ARRIVED' ? 'selected' : ''}>Đã check-in tại quán</option>
                            <option value="COMPLETED" ${statusFilter == 'COMPLETED' ? 'selected' : ''}>Đã hoàn tất</option>
                            <option value="CANCELLED" ${statusFilter == 'CANCELLED' ? 'selected' : ''}>Đã hủy</option>
                        </select>
                    </div>
                    <div style="display: flex; gap: 8px;">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Lọc đơn</button>
                        <a href="${ctx}/booking/my-bookings" class="btn btn-ghost">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <c:choose>
            <c:when test="${empty bookings}">
                <div class="card">
                    <div class="card-body text-center" style="padding: 48px 20px;">
                        <i class="fa-regular fa-calendar-xmark" style="font-size: 3rem; color: var(--color-text-light);"></i>
                        <h3 class="mt-2 mb-1">Chưa tìm thấy đơn đặt bàn nào</h3>
                        <p class="text-muted mb-3">Hãy bắt đầu lên kế hoạch cho buổi hẹn hò hoặc lễ kỷ niệm lãng mạn của hai bạn ngay hôm nay!</p>
                        <a href="${ctx}/restaurants" class="btn btn-primary"><i class="fa-solid fa-chair"></i> Xem sơ đồ bàn &amp; đặt chỗ</a>
                    </div>
                </div>
            </c:when>
            <c:otherwise>
                <div style="display: grid; gap: 16px;">
                    <c:forEach var="b" items="${bookings}">
                        <div class="card">
                            <div class="card-body">
                                <div class="flex-between flex-wrap gap-sm mb-2">
                                    <div class="flex flex-wrap gap-sm" style="align-items: center;">
                                        <span class="badge badge-primary" style="font-size: 0.86rem;"><c:out value="${b.bookingCode}"/></span>
                                        <c:choose>
                                            <c:when test="${b.bookingStatus == 'CONFIRMED'}"><span class="badge badge-info">Đã xác nhận</span></c:when>
                                            <c:when test="${b.bookingStatus == 'ARRIVED'}"><span class="badge badge-gold">Đã check-in</span></c:when>
                                            <c:when test="${b.bookingStatus == 'COMPLETED'}"><span class="badge badge-success">Hoàn tất</span></c:when>
                                            <c:when test="${b.bookingStatus == 'CANCELLED'}"><span class="badge badge-danger"><c:out value="${b.cancelTypeLabel}"/></span></c:when>
                                            <c:otherwise><span class="badge badge-warning">Chờ xác nhận</span></c:otherwise>
                                        </c:choose>
                                        <span class="text-muted" style="font-size: 0.84rem;">
                                            <i class="fa-regular fa-calendar"></i> <c:out value="${b.bookingDate}"/> · <c:out value="${b.displayTime}"/>
                                        </span>
                                    </div>
                                    <div style="text-align: right;">
                                        <span class="text-muted" style="font-size: 0.8rem;">Tổng hóa đơn:</span>
                                        <strong style="font-size: 1.15rem; color: var(--color-primary);">
                                            <fmt:formatNumber value="${b.totalAmount}" type="number" groupingUsed="true"/> đ
                                        </strong>
                                    </div>
                                </div>

                                <div class="grid grid-3 mb-2" style="gap: 12px; font-size: 0.9rem;">
                                    <div>
                                        <div class="text-muted" style="font-size: 0.78rem;">Nhà hàng &amp; bàn</div>
                                        <strong><c:out value="${b.restaurantName}"/></strong>
                                        <div class="text-muted" style="font-size: 0.82rem;">Bàn <c:out value="${b.tableNumber}"/> · <c:out value="${b.areaName}"/> (${b.guestCount} khách)</div>
                                    </div>
                                    <div>
                                        <div class="text-muted" style="font-size: 0.78rem;">Người đặt &amp; người thương</div>
                                        <div><strong><c:out value="${b.bookerName}"/></strong> · <c:out value="${b.bookerPhone}"/></div>
                                        <c:if test="${not empty b.partnerName}">
                                            <div class="text-muted" style="font-size: 0.82rem;"><i class="fa-regular fa-heart"></i> Cùng: <c:out value="${b.partnerName}"/></div>
                                        </c:if>
                                    </div>
                                    <div>
                                        <div class="text-muted" style="font-size: 0.78rem;">Thanh toán</div>
                                        <div>Đã thanh toán: <strong style="color: var(--color-success);"><fmt:formatNumber value="${b.totalPaid}" type="number" groupingUsed="true"/> đ</strong></div>
                                        <div>Còn lại: <strong><fmt:formatNumber value="${b.bookingStatus == 'CANCELLED' ? 0 : b.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
                                    </div>
                                </div>

                                <div class="flex-between flex-wrap gap-sm" style="border-top: 1px solid var(--color-border); padding-top: 12px;">
                                    <div class="text-muted" style="font-size: 0.8rem;">
                                        Cọc yêu cầu: <strong><fmt:formatNumber value="${b.depositAmount}" type="number" groupingUsed="true"/> đ</strong>
                                    </div>
                                    <div class="flex flex-wrap gap-sm">
                                        <a href="${ctx}/booking/detail?id=${b.bookingId}" class="btn btn-primary btn-sm">
                                            <i class="fa-solid fa-eye"></i> Chi tiết &amp; thanh toán
                                        </a>
                                        <a href="${ctx}/booking/invoice?id=${b.bookingId}" class="btn btn-outline btn-sm" target="_blank">
                                            <i class="fa-solid fa-print"></i> Hóa đơn
                                        </a>
                                        <c:if test="${b.reviewable}">
                                            <c:choose>
                                                <c:when test="${not empty reviewStatus and not empty reviewStatus[b.bookingId]}">
                                                    <a href="${ctx}/booking_reviews_client/hien-thi?bookingId=${b.bookingId}" class="btn btn-ghost btn-sm" style="color: #8A5A00;">
                                                        <i class="fa-regular fa-star"></i> Xem đánh giá
                                                        <c:if test="${reviewStatus[b.bookingId]}"><span class="badge badge-success" style="margin-left: 4px;">Nhà hàng đã phản hồi</span></c:if>
                                                    </a>
                                                </c:when>
                                                <c:otherwise>
                                                    <a href="${ctx}/booking_reviews_client/hien-thi?bookingId=${b.bookingId}" class="btn btn-ghost btn-sm" style="color: #8A5A00;">
                                                        <i class="fa-solid fa-star"></i> Đánh giá đơn này
                                                    </a>
                                                </c:otherwise>
                                            </c:choose>
                                        </c:if>
                                        <c:if test="${b.bookingStatus != 'PENDING'}">
                                            <a href="${ctx}/complaints/create?bookingId=${b.bookingId}" class="btn btn-ghost btn-sm">
                                                <i class="fa-solid fa-headset"></i> Khiếu nại
                                            </a>
                                        </c:if>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </c:otherwise>
        </c:choose>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
