<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Search & Filter Toolbar -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/customers" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <div style="flex: 1; min-width: 240px;">
                        <label class="form-label" for="custKeyword">Tìm kiếm khách hàng</label>
                        <input id="custKeyword" name="keyword" type="text" class="form-control"
                               value="<c:out value='${keyword}'/>"
                               placeholder="Nhập họ tên, số điện thoại hoặc email...">
                    </div>
                    <div style="width: 190px;">
                        <label class="form-label" for="custStatus">Trạng thái</label>
                        <select id="custStatus" name="status" class="form-select">
                            <option value="">Tất cả trạng thái</option>
                            <option value="ACTIVE" ${statusFilter == 'ACTIVE' ? 'selected' : ''}>Đang hoạt động</option>
                            <option value="LOCKED" ${statusFilter == 'LOCKED' ? 'selected' : ''}>Đã khóa</option>
                            <option value="INACTIVE" ${statusFilter == 'INACTIVE' ? 'selected' : ''}>Chưa kích hoạt</option>
                        </select>
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary">
                            <i class="fa-solid fa-magnifying-glass"></i> Tìm kiếm
                        </button>
                        <a href="${ctx}/admin/customers" class="btn btn-ghost">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- Customer Table -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Danh sách tài khoản khách hàng</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Khách hàng</th>
                            <th>Liên hệ</th>
                            <th>Ngày đăng ký</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty customers}">
                                <tr>
                                    <td colspan="6" class="text-center text-muted" style="padding: 36px;">
                                        Không tìm thấy khách hàng nào phù hợp. (khách đăng ký mới tại <code>/auth/register</code> sẽ tự động xuất hiện tại đây.)
                                    </td>
                                </tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="cust" items="${customers}">
                                    <tr>
                                        <td>#${cust.userId}</td>
                                        <td style="min-width: 180px;">
                                            <div class="flex gap-sm" style="align-items: center;">
                                                <span class="avatar-circle">
                                                    <c:choose>
                                                        <c:when test="${not empty cust.avatarUrl}">
                                                            <img src="<c:out value='${fn:startsWith(cust.avatarUrl, "http") or fn:startsWith(cust.avatarUrl, "//") ? cust.avatarUrl : ctx.concat(fn:startsWith(cust.avatarUrl, "/") ? "" : "/").concat(cust.avatarUrl)}'/>" alt=""
                                                                 onerror="this.parentElement.textContent='<c:out value="${cust.initials}"/>';">
                                                        </c:when>
                                                        <c:otherwise><c:out value="${cust.initials}"/></c:otherwise>
                                                    </c:choose>
                                                </span>
                                                <div style="min-width: 0;">
                                                    <strong><c:out value="${cust.fullName}"/></strong>
                                                    <div class="text-muted" style="font-size: 0.78rem; overflow-wrap: anywhere;"><c:out value="${cust.email}"/></div>
                                                </div>
                                            </div>
                                        </td>
                                        <td>
                                            <div><c:out value="${not empty cust.phoneNumber ? cust.phoneNumber : '—'}"/></div>
                                            <c:if test="${not empty cust.dob}"><div class="text-muted" style="font-size: 0.74rem;">NS: <c:out value="${cust.dob}"/></div></c:if>
                                        </td>
                                        <td style="white-space: nowrap;"><c:out value="${CodeLabels.time(cust.createdAt)}"/></td>
                                        <td>
                                            <span class="badge ${cust.status == 'ACTIVE' ? 'badge-success' : (cust.status == 'LOCKED' ? 'badge-danger' : 'badge-warning')}">
                                                <c:out value="${cust.status == 'ACTIVE' ? 'Đang hoạt động' : (cust.status == 'LOCKED' ? 'Đã khóa' : (cust.status == 'INACTIVE' ? 'Chưa kích hoạt' : cust.status))}"/>
                                            </span>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <a href="${ctx}/admin/customers/detail?id=${cust.userId}" class="btn btn-ghost btn-sm">
                                                <i class="fa-regular fa-eye"></i> Chi tiết
                                            </a>
                                            <c:choose>
                                                <c:when test="${cust.status == 'LOCKED'}">
                                                    <form method="post" action="${ctx}/admin/customers" style="display: inline;"
                                                          data-confirm="Mở khóa tài khoản khách hàng này?">
                                                        <input type="hidden" name="action" value="unlock">
                                                        <input type="hidden" name="userId" value="${cust.userId}">
                                                        <button type="submit" class="btn btn-success btn-sm">
                                                            <i class="fa-solid fa-lock-open"></i> Mở khóa
                                                        </button>
                                                    </form>
                                                </c:when>
                                                <c:otherwise>
                                                    <form method="post" action="${ctx}/admin/customers" style="display: inline;"
                                                          data-confirm="Khóa tài khoản khách hàng này?">
                                                        <input type="hidden" name="action" value="lock">
                                                        <input type="hidden" name="userId" value="${cust.userId}">
                                                        <button type="submit" class="btn btn-danger btn-sm">
                                                            <i class="fa-solid fa-lock"></i> Khóa
                                                        </button>
                                                    </form>
                                                </c:otherwise>
                                            </c:choose>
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
