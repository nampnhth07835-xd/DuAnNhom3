<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Real-Time KPI Row -->
        <div class="grid grid-4 mb-3">
            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Khách hàng cặp đôi</div>
                    <div class="kpi-value"><c:out value="${not empty metrics.totalCustomers ? metrics.totalCustomers : 0}"/></div>
                </div>
                <span class="kpi-icon" style="background: var(--color-primary-soft); color: var(--color-primary);">
                    <i class="fa-solid fa-users"></i>
                </span>
            </div>

            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Nhân sự nhà hàng</div>
                    <div class="kpi-value"><c:out value="${not empty metrics.totalStaff ? metrics.totalStaff : 0}"/></div>
                </div>
                <span class="kpi-icon" style="background: var(--color-accent-soft); color: var(--color-accent-dark);">
                    <i class="fa-solid fa-user-tie"></i>
                </span>
            </div>

            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Tổng đơn đặt bàn</div>
                    <div class="kpi-value"><c:out value="${not empty metrics.totalBookings ? metrics.totalBookings : 0}"/></div>
                    <div class="text-muted" style="font-size: 0.76rem;">
                        Đang chờ duyệt: <strong><c:out value="${not empty metrics.pendingBookings ? metrics.pendingBookings : 0}"/></strong>
                    </div>
                </div>
                <span class="kpi-icon" style="background: var(--color-info-bg); color: var(--color-info);">
                    <i class="fa-solid fa-calendar-check"></i>
                </span>
            </div>

            <div class="kpi-card">
                <div>
                    <div class="kpi-label">Doanh thu đã thu</div>
                    <div class="kpi-value" style="font-size: 1.35rem;">
                        <fmt:formatNumber value="${not empty metrics.paidRevenue ? metrics.paidRevenue : 0}" type="number" groupingUsed="true"/> đ
                    </div>
                    <div class="text-muted" style="font-size: 0.76rem;">
                        Khiếu nại mở: <strong><c:out value="${not empty metrics.openComplaints ? metrics.openComplaints : 0}"/></strong>
                    </div>
                </div>
                <span class="kpi-icon" style="background: var(--color-success-bg); color: var(--color-success);">
                    <i class="fa-solid fa-coins"></i>
                </span>
            </div>
        </div>

        <!-- Quick Actions for Core Operations -->
        <div class="grid grid-4 mb-3">
            <a href="${ctx}/admin/bookings" class="card card-hover">
                <div class="card-body">
                    <div class="feature-icon"><i class="fa-solid fa-calendar-check"></i></div>
                    <h4 class="mb-0">Quản lý Đặt bàn</h4>
                    <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Xác nhận đơn, check-in ARRIVED, hoàn tất &amp; thu tiền tại quán.</p>
                </div>
            </a>
            <a href="${ctx}/admin/events" class="card card-hover">
                <div class="card-body">
                    <div class="feature-icon"><i class="fa-solid fa-champagne-glasses"></i></div>
                    <h4 class="mb-0">Chuẩn bị Sự kiện</h4>
                    <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Phân công nhân sự, checklist, ảnh nghiệm thu &amp; tiến độ trực tiếp.</p>
                </div>
            </a>
            <a href="${ctx}/admin/reviews" class="card card-hover">
                <div class="card-body">
                    <div class="feature-icon"><i class="fa-solid fa-star"></i></div>
                    <h4 class="mb-0">Đánh giá &amp; Khiếu nại</h4>
                    <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Kiểm duyệt đánh giá 5 tiêu chí và xử lý bồi hoàn / voucher.</p>
                </div>
            </a>
            <a href="${ctx}/admin/analytics" class="card card-hover">
                <div class="card-body">
                    <div class="feature-icon"><i class="fa-solid fa-chart-line"></i></div>
                    <h4 class="mb-0">Thống kê &amp; Báo cáo</h4>
                    <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Biểu đồ doanh thu, tỷ lệ hủy, xu hướng chủ đề &amp; xuất Excel/CSV.</p>
                </div>
            </a>
        </div>

        <!-- Quick Actions for Accounts & RBAC -->
        <div class="grid grid-4 mb-3">
            <a href="${ctx}/admin/customers" class="card card-hover">
                <div class="card-body">
                    <div class="feature-icon"><i class="fa-solid fa-address-book"></i></div>
                    <h4 class="mb-0">Khách hàng</h4>
                    <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Tra cứu hồ sơ, kỷ niệm, lịch sử đặt bàn &amp; khóa tài khoản.</p>
                </div>
            </a>
            <c:if test="${sessionScope.currentUser.admin}">
                <a href="${ctx}/admin/staff" class="card card-hover">
                    <div class="card-body">
                        <div class="feature-icon"><i class="fa-solid fa-user-gear"></i></div>
                        <h4 class="mb-0">Nhân sự</h4>
                        <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Tạo tài khoản nhân viên, cập nhật và quản lý trạng thái.</p>
                    </div>
                </a>
                <a href="${ctx}/admin/roles" class="card card-hover">
                    <div class="card-body">
                        <div class="feature-icon"><i class="fa-solid fa-shield-halved"></i></div>
                        <h4 class="mb-0">Phân quyền RBAC</h4>
                        <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Gán &amp; thay đổi vai trò ADMIN, Lễ tân, Trang trí, Đầu bếp...</p>
                    </div>
                </a>
                <a href="${ctx}/admin/audit-logs" class="card card-hover">
                    <div class="card-body">
                        <div class="feature-icon"><i class="fa-solid fa-clock-rotate-left"></i></div>
                        <h4 class="mb-0">Audit Logs</h4>
                        <p class="text-muted mt-1 mb-0" style="font-size: 0.84rem;">Truy vết chi tiết toàn bộ thao tác quan trọng của nhân sự.</p>
                    </div>
                </a>
            </c:if>
        </div>

        <!-- Recent Staff Audit Logs -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Hoạt động nhân sự gần nhất</h3>
                <c:if test="${sessionScope.currentUser.admin}">
                    <a href="${ctx}/admin/audit-logs" class="btn btn-outline btn-sm">Xem tất cả &rarr;</a>
                </c:if>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Thời gian</th>
                            <th>Nhân sự</th>
                            <th>Hành động</th>
                            <th>Bảng dữ liệu</th>
                            <th>Mô tả chi tiết</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty recentLogs}">
                                <tr><td colspan="5" class="text-center text-muted">Chưa có bản ghi nhật ký thao tác nào.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="log" items="${recentLogs}">
                                    <tr>
                                        <td style="white-space: nowrap;"><c:out value="${log.createdAt}"/></td>
                                        <td>
                                            <strong><c:out value="${log.staffName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${log.staffEmail}"/></div>
                                        </td>
                                        <td><span class="badge badge-primary"><c:out value="${log.action}"/></span></td>
                                        <td>
                                            <code><c:out value="${log.targetTable}"/></code>
                                            <c:if test="${not empty log.targetId}">#${log.targetId}</c:if>
                                        </td>
                                        <td><c:out value="${log.description}"/></td>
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
