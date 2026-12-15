<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Sự kiện được phân công cho bạn</h3>
                <c:if test="${not empty sessionScope.adminUser and requestScope.currentUser.userId == sessionScope.adminUser.userId}"><a href="${ctx}/admin/events" class="btn btn-outline btn-sm"><i class="fa-solid fa-table-list"></i> Xem toàn bộ sự kiện</a></c:if>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Mã sự kiện</th>
                            <th>Ngày &amp; ca</th>
                            <th>Nhà hàng &amp; bàn</th>
                            <th>Vai trò phụ trách</th>
                            <th>Tiến độ checklist</th>
                            <th style="text-align: right;">Thực hiện</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty myAssignments}">
                                <tr>
                                    <td colspan="6" class="text-center text-muted" style="padding: 32px;">
                                        Hiện bạn chưa được phân công buổi hẹn nào. Vào <strong>Chuẩn bị sự kiện</strong> để nhận phân công.
                                    </td>
                                </tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="asg" items="${myAssignments}">
                                    <tr>
                                        <td>
                                            <strong><c:out value="${asg.bookingCode}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;">Khách: <c:out value="${asg.bookerName}"/></div>
                                        </td>
                                        <td>
                                            <strong><c:out value="${asg.bookingDate}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${asg.slotName}"/></div>
                                        </td>
                                        <td>
                                            <strong><c:out value="${asg.restaurantName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.78rem;">Bàn <c:out value="${asg.tableNumber}"/></div>
                                        </td>
                                        <td>
                                            <span class="badge badge-primary"><c:out value="${asg.assignedRoleLabel}"/></span>
                                            <c:choose>
                                                <c:when test="${asg.completed}"><div style="margin-top: 4px;"><span class="badge badge-success"><i class="fa-solid fa-flag-checkered"></i> Đã hoàn tất</span></div></c:when>
                                                <c:when test="${asg.bookingStatus == 'CANCELLED'}"><div style="margin-top: 4px;"><span class="badge badge-danger">Đơn đã hủy</span></div></c:when>
                                                <c:otherwise><div style="margin-top: 4px;"><span class="badge badge-warning">Đang phụ trách</span></div></c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td style="min-width: 150px;">
                                            <div class="flex-between" style="font-size: 0.78rem; margin-bottom: 4px;">
                                                <span>${asg.completedChecklistItems}/${asg.totalChecklistItems} mục</span>
                                                <strong>${asg.checklistProgressPercent}%</strong>
                                            </div>
                                            <div style="height: 8px; background: #EFE6E8; border-radius: 99px; overflow: hidden;">
                                                <div style="height: 100%; width: ${asg.checklistProgressPercent}%; background: var(--color-primary);"></div>
                                            </div>
                                        </td>
                                        <td style="text-align: right;">
                                            <a href="${ctx}/staff/events/detail?id=${asg.bookingId}" class="btn btn-primary btn-sm">
                                                <i class="fa-solid fa-play"></i> Mở checklist &amp; tải ảnh
                                            </a>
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

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
