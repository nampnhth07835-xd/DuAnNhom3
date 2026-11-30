<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between mb-3 flex-wrap gap-sm">
            <a href="${ctx}/admin/customers" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Quay lại danh sách
            </a>

            <c:choose>
                <c:when test="${customer.status == 'LOCKED'}">
                    <form method="post" action="${ctx}/admin/customers" onsubmit="return confirm('Mở khóa tài khoản khách hàng này?');">
                        <input type="hidden" name="action" value="unlock">
                        <input type="hidden" name="userId" value="${customer.userId}">
                        <input type="hidden" name="returnTo" value="detail">
                        <button type="submit" class="btn btn-success btn-sm">
                            <i class="fa-solid fa-lock-open"></i> Mở khóa tài khoản
                        </button>
                    </form>
                </c:when>
                <c:otherwise>
                    <form method="post" action="${ctx}/admin/customers" onsubmit="return confirm('Khóa tài khoản khách hàng này?');">
                        <input type="hidden" name="action" value="lock">
                        <input type="hidden" name="userId" value="${customer.userId}">
                        <input type="hidden" name="returnTo" value="detail">
                        <button type="submit" class="btn btn-danger btn-sm">
                            <i class="fa-solid fa-lock"></i> Khóa tài khoản
                        </button>
                    </form>
                </c:otherwise>
            </c:choose>
        </div>

        <!-- Customer Profile Summary -->
        <div class="grid grid-3 mb-3">
            <div class="card">
                <div class="card-header"><h4 class="mb-0">Thông tin cơ bản</h4></div>
                <div class="card-body" style="display: grid; gap: 10px; font-size: 0.9rem;">
                    <div><strong>Họ tên:</strong> <c:out value="${customer.fullName}"/></div>
                    <div><strong>Email:</strong> <c:out value="${customer.email}"/></div>
                    <div><strong>SĐT:</strong> <c:out value="${not empty customer.phoneNumber ? customer.phoneNumber : '—'}"/></div>
                    <div><strong>Ngày sinh:</strong> <c:out value="${not empty customer.dob ? customer.dob : '—'}"/></div>
                    <div>
                        <strong>Trạng thái:</strong>
                        <span class="badge ${customer.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}"><c:out value="${customer.status}"/></span>
                    </div>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h4 class="mb-0">Ngày kỷ niệm cặp đôi (${anniversaries.size()})</h4></div>
                <div class="card-body" style="font-size: 0.88rem;">
                    <c:choose>
                        <c:when test="${empty anniversaries}">
                            <p class="text-muted mb-0">Khách hàng chưa khai báo ngày kỷ niệm.</p>
                        </c:when>
                        <c:otherwise>
                            <c:forEach var="ann" items="${anniversaries}">
                                <div style="padding-bottom: 10px; margin-bottom: 10px; border-bottom: 1px solid var(--color-border);">
                                    <strong><c:out value="${ann.partnerName}"/></strong> · <span class="badge badge-primary"><c:out value="${ann.anniversaryTypeLabel}"/></span>
                                    <div class="text-muted">Ngày: <c:out value="${ann.anniversaryDate}"/></div>
                                    <c:if test="${not empty ann.notes}"><div><c:out value="${ann.notes}"/></div></c:if>
                                </div>
                            </c:forEach>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h4 class="mb-0">Sở thích &amp; Dị ứng người đi cùng</h4></div>
                <div class="card-body" style="font-size: 0.88rem;">
                    <c:choose>
                        <c:when test="${empty preferences}">
                            <p class="text-muted mb-0">Chưa có dữ liệu sở thích đối tác.</p>
                        </c:when>
                        <c:otherwise>
                            <c:forEach var="pref" items="${preferences}">
                                <div style="padding-bottom: 10px; margin-bottom: 10px; border-bottom: 1px solid var(--color-border);">
                                    <div>Hoa: <strong><c:out value="${pref.favoriteFlower}"/></strong> · Màu: <strong><c:out value="${pref.favoriteColor}"/></strong></div>
                                    <div>Nhạc: <strong><c:out value="${pref.favoriteMusicGenre}"/></strong> · Ẩm thực: <strong><c:out value="${pref.favoriteCuisine}"/></strong></div>
                                    <div class="mt-1"><span class="badge badge-danger">Dị ứng: <c:out value="${not empty pref.allergies ? pref.allergies : 'Không'}"/></span></div>
                                </div>
                            </c:forEach>
                        </c:otherwise>
                    </c:choose>
                </div>
            </div>
        </div>

        <!-- Booking History -->
        <div class="card mb-3">
            <div class="card-header"><h3 class="mb-0">Lịch sử Đặt bàn (${bookings.size()})</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Mã Booking</th>
                            <th>Nhà hàng</th>
                            <th>Ngày hẹn</th>
                            <th>Bàn &amp; Khung giờ</th>
                            <th>Số khách</th>
                            <th>Tổng tiền</th>
                            <th>Trạng thái</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty bookings}">
                                <tr><td colspan="7" class="text-center text-muted">Chưa có đơn đặt bàn nào.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="b" items="${bookings}">
                                    <tr>
                                        <td><strong><c:out value="${b.bookingCode}"/></strong></td>
                                        <td><c:out value="${b.restaurantName}"/></td>
                                        <td><c:out value="${b.bookingDate}"/></td>
                                        <td>Bàn <c:out value="${b.tableNumber}"/> · <c:out value="${b.slotName}"/></td>
                                        <td>${b.guestCount}</td>
                                        <td><fmt:formatNumber value="${b.totalAmount}" type="number" groupingUsed="true"/> đ</td>
                                        <td><span class="badge badge-info"><c:out value="${b.bookingStatus}"/></span></td>
                                    </tr>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>

        <!-- Payment History -->
        <div class="card">
            <div class="card-header"><h3 class="mb-0">Lịch sử Thanh toán (${payments.size()})</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Mã Booking</th>
                            <th>Loại</th>
                            <th>Phương thức</th>
                            <th>Số tiền</th>
                            <th>Trạng thái</th>
                            <th>Thời gian thanh toán</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty payments}">
                                <tr><td colspan="7" class="text-center text-muted">Chưa có lịch sử thanh toán.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="p" items="${payments}">
                                    <tr>
                                        <td>#${p.paymentId}</td>
                                        <td><strong><c:out value="${p.bookingCode}"/></strong></td>
                                        <td><c:out value="${p.paymentType}"/></td>
                                        <td><span class="badge badge-neutral"><c:out value="${p.paymentMethod}"/></span></td>
                                        <td><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/> đ</td>
                                        <td><span class="badge ${p.paymentStatus == 'PAID' ? 'badge-success' : 'badge-warning'}"><c:out value="${p.paymentStatus}"/></span></td>
                                        <td><c:out value="${not empty p.paidAt ? p.paidAt : '—'}"/></td>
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

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
