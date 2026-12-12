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
                <a href="${ctx}/booking/my-bookings" class="btn btn-ghost btn-sm mb-1">
                    <i class="fa-solid fa-arrow-left"></i> Đơn đặt bàn của tôi
                </a>
                <h1 class="mb-0" style="font-size: 1.9rem;">Gửi khiếu nại dịch vụ &amp; theo dõi bồi hoàn</h1>
                <p class="text-muted mb-0">Mọi sự cố chưa đúng cam kết (trang trí, bánh muộn, riêng tư, phục vụ) sẽ được bộ phận CSKH tiếp nhận và xử lý minh bạch.</p>
            </div>
        </div>

        <div style="display: grid; grid-template-columns: 0.95fr 1.25fr; gap: 22px; align-items: start;" class="hero-grid">
            <!-- Submit New Complaint Form -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-headset" style="color: var(--color-primary);"></i> Tạo phiếu khiếu nại mới</h3></div>
                <div class="card-body">
                    <c:choose>
                        <c:when test="${empty myBookings}">
                            <p class="text-muted mb-0">Bạn chưa có đơn đặt bàn nào để gửi khiếu nại.</p>
                        </c:when>
                        <c:otherwise>
                            <form method="post" action="${ctx}/complaints/create" data-validate="true" novalidate>
                                <div class="form-group">
                                    <label class="form-label" for="cpBooking">Đơn đặt bàn gặp sự cố <span class="required">*</span></label>
                                    <select id="cpBooking" name="bookingId" class="form-select" required>
                                        <c:forEach var="b" items="${myBookings}">
                                            <option value="${b.bookingId}" ${selectedBookingId == b.bookingId ? 'selected' : ''}>
                                                <c:out value="${b.bookingCode}"/> · <c:out value="${b.restaurantName}"/> (<c:out value="${b.bookingDate}"/>)
                                            </option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="cpType">Loại sự cố <span class="required">*</span></label>
                                    <select id="cpType" name="complaintType" class="form-select" required>
                                        <option value="WRONG_DECOR">Trang trí không đúng mẫu đã duyệt</option>
                                        <option value="LATE_CAKE">Bánh / hoa / quà mang ra trễ giờ</option>
                                        <option value="NO_PRIVACY">Không đảm bảo riêng tư / ồn ào</option>
                                        <option value="BAD_SERVICE">Chất lượng phục vụ / món ăn kém</option>
                                        <option value="OTHER">Sự cố khác</option>
                                    </select>
                                </div>
                                <div class="form-group">
                                    <label class="form-label" for="cpContent">Nội dung chi tiết sự cố <span class="required">*</span></label>
                                    <textarea id="cpContent" name="content" rows="4" class="form-textarea" data-rules="required"
                                              placeholder="Mô tả rõ sự cố gặp phải và thời điểm xảy ra để nhà hàng xác minh nhanh chóng..."></textarea>
                                </div>
                                <button type="submit" class="btn btn-primary w-full">
                                    <i class="fa-solid fa-paper-plane"></i> Gửi khiếu nại cho CSKH
                                </button>
                            </form>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>

            <!-- Existing Complaints & Compensations History -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Lịch sử khiếu nại &amp; bồi hoàn của tôi</h3></div>
                <div class="card-body" style="display: grid; gap: 14px;">
                    <c:choose>
                        <c:when test="${empty myComplaints}">
                            <p class="text-muted text-center mb-0" style="padding: 24px;">Bạn chưa gửi phiếu khiếu nại nào.</p>
                        </c:when>
                        <c:otherwise>
                            <c:forEach var="c" items="${myComplaints}">
                                <div style="padding: 14px; border: 1px solid var(--color-border); border-radius: 10px;">
                                    <div class="flex-between flex-wrap gap-sm mb-1">
                                        <div>
                                            <strong>#<c:out value="${c.complaintId}"/> · <c:out value="${c.bookingCode}"/></strong>
                                            <span class="badge badge-neutral"><c:out value="${c.complaintTypeLabel}"/></span>
                                        </div>
                                        <c:choose>
                                            <c:when test="${c.status == 'RESOLVED'}"><span class="badge badge-success">Đã giải quyết</span></c:when>
                                            <c:when test="${c.status == 'INVESTIGATING'}"><span class="badge badge-info">Đang xác minh</span></c:when>
                                            <c:when test="${c.status == 'REJECTED'}"><span class="badge badge-danger">Từ chối</span></c:when>
                                            <c:otherwise><span class="badge badge-warning">Đã tiếp nhận</span></c:otherwise>
                                        </c:choose>
                                    </div>
                                    <div class="text-muted mb-1" style="font-size: 0.8rem;"><c:out value="${c.restaurantName}"/> · <c:out value="${c.createdAt}"/></div>
                                    <div style="font-size: 0.92rem; margin-bottom: 10px;"><c:out value="${c.content}"/></div>

                                    <c:if test="${not empty c.compensation}">
                                        <div style="padding: 12px; background: #F0FFF4; border: 1px solid #B7E4C7; border-radius: 8px; font-size: 0.88rem;">
                                            <div style="font-weight: 700; color: var(--color-success); margin-bottom: 4px;">
                                                <i class="fa-solid fa-gift"></i> Phương án bồi hoàn: <c:out value="${c.compensation.compensationTypeLabel}"/>
                                            </div>
                                            <c:if test="${not empty c.compensation.amount and c.compensation.amount > 0}">
                                                <div>Giá trị: <strong><fmt:formatNumber value="${c.compensation.amount}" type="number" groupingUsed="true"/> đ</strong></div>
                                            </c:if>
                                            <c:if test="${not empty c.compensation.voucherCode and (c.compensation.compensationType == 'VOUCHER' or c.compensation.compensationType == 'FREE_DECOR_NEXT_TIME')}">
                                                <div>Mã voucher áp dụng ngay: <span class="badge badge-primary"><code><c:out value="${c.compensation.voucherCode}"/></code></span>
                                                    <span class="text-muted" style="font-size: 0.82rem;">(Hạn dùng 90 ngày kể từ ngày cấp)</span>
                                                    · <a href="${ctx}/account/vouchers">Xem trong Phiếu giảm giá của tôi</a></div>
                                            </c:if>
                                            <div class="mt-1">Phản hồi từ nhà hàng: <c:out value="${c.compensation.resolutionNote}"/></div>
                                        </div>
                                    </c:if>
                                </div>
                            </c:forEach>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>
        </div>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
