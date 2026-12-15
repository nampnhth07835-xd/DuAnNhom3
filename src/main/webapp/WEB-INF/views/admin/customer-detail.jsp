<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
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
                    <form method="post" action="${ctx}/admin/customers" data-confirm="Mở khóa tài khoản khách hàng này?">
                        <input type="hidden" name="action" value="unlock">
                        <input type="hidden" name="userId" value="${customer.userId}">
                        <input type="hidden" name="returnTo" value="detail">
                        <button type="submit" class="btn btn-success btn-sm">
                            <i class="fa-solid fa-lock-open"></i> Mở khóa tài khoản
                        </button>
                    </form>
                </c:when>
                <c:otherwise>
                    <c:set var="openCount" value="${0}"/>
                    <c:set var="openCount" value="${not empty openBookingCount ? openBookingCount : 0}"/>
                    <c:choose>
                        <c:when test="${openCount > 0}">
                            <button type="button" class="btn btn-danger btn-sm" onclick="App.openModal('lockAccountModal')">
                                <i class="fa-solid fa-lock"></i> Khóa tài khoản
                            </button>
                        </c:when>
                        <c:otherwise>
                            <form method="post" action="${ctx}/admin/customers" data-confirm="Khóa tài khoản khách hàng này?">
                                <input type="hidden" name="action" value="lock">
                                <input type="hidden" name="userId" value="${customer.userId}">
                                <input type="hidden" name="returnTo" value="detail">
                                <button type="submit" class="btn btn-danger btn-sm">
                                    <i class="fa-solid fa-lock"></i> Khóa tài khoản
                                </button>
                            </form>
                        </c:otherwise>
                    </c:choose>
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
                        <span class="badge ${customer.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}"><c:out value="${customer.status == 'ACTIVE' ? 'Đang hoạt động' : (customer.status == 'LOCKED' ? 'Đã khóa' : customer.status)}"/></span>
                    </div>
                </div>
            </div>

            <div class="card">
                <div class="card-header"><h4 class="mb-0">Ngày kỷ niệm cặp đôi</h4></div>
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
                <div class="card-header"><h4 class="mb-0">Sở thích &amp; dị ứng người đi cùng</h4></div>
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
            <div class="card-header"><h3 class="mb-0">Lịch sử đặt bàn</h3></div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Mã booking</th>
                            <th>Nhà hàng</th>
                            <th>Ngày hẹn</th>
                            <th>Bàn &amp; khung giờ</th>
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
                                        <td><span class="badge ${b.bookingStatus == 'CANCELLED' ? 'badge-danger' : 'badge-info'}"><c:out value="${CodeLabels.of(b.bookingStatus)}"/></span></td>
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
            <div class="card-header"><h3 class="mb-0">Lịch sử thanh toán</h3></div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page2">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Mã booking</th>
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
                                        <td><span data-status-code><c:out value="${p.paymentType}"/></span></td>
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

<%-- Khoa tai khoan khi khach con don chua xong: admin chon giu don hay huy (Nha hang huy, hoan 100%) --%>
<c:if test="${customer.status != 'LOCKED' and openCount > 0}">
<div id="lockAccountModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0" style="color: var(--color-danger);"><i class="fa-solid fa-lock"></i> Khóa tài khoản đang có đơn chưa xong</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/customers" data-confirm="Khóa tài khoản này và xử lý các đơn theo lựa chọn?">
            <input type="hidden" name="action" value="lock">
            <input type="hidden" name="userId" value="${customer.userId}">
            <input type="hidden" name="returnTo" value="detail">
            <div class="modal-body" style="display: grid; gap: 12px; font-size: 0.9rem;">
                <div>Khách <strong><c:out value="${customer.fullName}"/></strong> còn <strong>${openCount} đơn</strong> chưa hoàn tất:</div>
                <ul style="margin: 0; padding-left: 18px; display: grid; gap: 3px;">
                    <c:forEach var="b" items="${bookings}">
                        <c:if test="${b.bookingStatus == 'PENDING' or b.bookingStatus == 'CONFIRMED' or b.bookingStatus == 'ARRIVED'}">
                            <li><strong><c:out value="${b.bookingCode}"/></strong> · <c:out value="${b.bookingDate}"/> · Bàn <c:out value="${b.tableNumber}"/>
                                · <c:choose><c:when test="${b.bookingStatus == 'ARRIVED'}">đang ngồi (không hủy được)</c:when><c:when test="${b.bookingStatus == 'CONFIRMED'}">đã xác nhận</c:when><c:otherwise>chờ xác nhận / chờ cọc</c:otherwise></c:choose></li>
                        </c:if>
                    </c:forEach>
                </ul>
                <label style="display: flex; gap: 8px; align-items: flex-start;">
                    <input type="radio" name="openBookings" value="KEEP" checked>
                    <span><strong>Giữ các đơn</strong>: khách vẫn đến nhận bàn bằng mã đơn hoặc số điện thoại; quầy check-in sẽ thấy cảnh báo "tài khoản đã khóa". Khách không đăng nhập để sửa / hủy đơn online được nữa.</span>
                </label>
                <label style="display: flex; gap: 8px; align-items: flex-start;">
                    <input type="radio" name="openBookings" value="CANCEL">
                    <span><strong>Hủy các đơn</strong> theo kiểu <em>Nhà hàng hủy</em> và <strong>hoàn 100%</strong> tiền khách đã trả (đơn đang ngồi vẫn giữ để phục vụ, thanh toán).</span>
                </label>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Đóng</button>
                <button type="submit" class="btn btn-danger"><i class="fa-solid fa-lock"></i> Khóa tài khoản</button>
            </div>
        </form>
    </div>
</div>
<c:if test="${param.lockAsk == '1'}">
<script>document.addEventListener('DOMContentLoaded', function () { if (typeof App !== 'undefined') App.openModal('lockAccountModal'); });</script>
</c:if>
</c:if>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
