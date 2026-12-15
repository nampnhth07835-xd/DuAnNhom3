<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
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
                        <c:when test="${empty selectedBooking}">
                            <%-- Khong co o chon don: khach bam nut "Khieu nai" ngay tren don can khieu nai --%>
                            <div class="text-center" style="padding: 10px 4px;">
                                <i class="fa-solid fa-receipt" style="font-size: 1.8rem; color: var(--color-primary);"></i>
                                <p style="margin: 10px 0 6px; font-weight: 600;">Bạn muốn khiếu nại đơn nào?</p>
                                <p class="text-muted" style="font-size: 0.9rem;">Mở <strong>Đơn đặt bàn của tôi</strong> và bấm nút <strong>Khiếu nại</strong> ngay trên đơn gặp sự cố. Phiếu khiếu nại sẽ tự gắn với đúng đơn đó.</p>
                                <a href="${ctx}/booking/my-bookings" class="btn btn-primary btn-sm"><i class="fa-solid fa-receipt"></i> Đến Đơn đặt bàn của tôi</a>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <c:set var="sbk" value="${selectedBooking}"/>
                            <c:set var="openForBooking" value="${false}"/>
                            <c:forEach var="oc" items="${myComplaints}">
                                <c:if test="${oc.bookingId == sbk.bookingId and (oc.status == 'OPEN' or oc.status == 'INVESTIGATING')}"><c:set var="openForBooking" value="${true}"/></c:if>
                            </c:forEach>
                            <form method="post" action="${ctx}/complaints/create" data-validate="true" novalidate>
                                <input type="hidden" name="bookingId" value="${sbk.bookingId}">
                                <div class="form-group">
                                    <label class="form-label">Đơn đặt bàn gặp sự cố</label>
                                    <div style="padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 10px; background: #FBF8F6;">
                                        <strong style="color: var(--color-primary);"><c:out value="${sbk.bookingCode}"/></strong>
                                        <div class="text-muted" style="font-size: 0.85rem;"><c:out value="${sbk.restaurantName}"/><c:if test="${not empty sbk.tableNumber}"> · Bàn <c:out value="${sbk.tableNumber}"/></c:if> · <c:out value="${sbk.bookingDate}"/></div>
                                    </div>
                                    <c:if test="${openForBooking}">
                                        <div class="text-muted mt-1" style="font-size: 0.82rem; color: #8A5A00;"><i class="fa-solid fa-circle-info"></i> Đơn này đã có khiếu nại đang được xử lý (xem bên phải). Bạn vẫn có thể gửi thêm nếu có sự cố khác.</div>
                                    </c:if>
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
            <div class="card" id="history">
                <div class="card-header"><h3 class="mb-0">Lịch sử khiếu nại &amp; bồi hoàn của tôi</h3></div>
                <div class="card-body" style="display: grid; gap: 14px;">
                    <c:choose>
                        <c:when test="${empty myComplaints}">
                            <p class="text-muted text-center mb-0" style="padding: 24px;">Bạn chưa gửi phiếu khiếu nại nào.</p>
                        </c:when>
                        <c:otherwise>
                            <c:forEach var="c" items="${myComplaints}">
                                <div style="padding: 14px; border: 1px solid ${not empty selectedBooking and c.bookingId == selectedBooking.bookingId ? 'var(--color-primary)' : 'var(--color-border)'}; border-radius: 10px;">
                                    <div class="flex-between flex-wrap gap-sm mb-1">
                                        <div>
                                            <strong>#<c:out value="${c.complaintId}"/> · <c:out value="${c.bookingCode}"/></strong>
                                            <span class="badge badge-neutral"><c:out value="${c.complaintTypeLabel}"/></span>
                                        </div>
                                        <c:choose>
                                            <c:when test="${c.status == 'RESOLVED'}"><span class="badge badge-success">Đã giải quyết</span></c:when>
                                            <c:when test="${c.status == 'INVESTIGATING'}"><span class="badge badge-info">Đã xác minh · đang xử lý bồi hoàn</span></c:when>
                                            <c:when test="${c.status == 'REJECTED'}"><span class="badge badge-danger">Từ chối</span></c:when>
                                            <c:otherwise><span class="badge badge-warning">Đã tiếp nhận</span></c:otherwise>
                                        </c:choose>
                                    </div>
                                    <div class="text-muted mb-1" style="font-size: 0.8rem;"><c:out value="${c.restaurantName}"/> · <c:out value="${CodeLabels.time(c.createdAt)}"/></div>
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
