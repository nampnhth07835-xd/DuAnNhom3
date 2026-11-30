<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between mb-3">
            <a href="${ctx}/admin/staff" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Quay lại danh sách nhân sự
            </a>
            <c:if test="${staff.userId != sessionScope.currentUser.userId}">
                <form method="post" action="${ctx}/admin/staff"
                      onsubmit="return confirm('Xác nhận thay đổi trạng thái tài khoản nhân sự này?');">
                    <input type="hidden" name="action" value="${staff.status == 'LOCKED' ? 'unlock' : 'lock'}">
                    <input type="hidden" name="userId" value="${staff.userId}">
                    <input type="hidden" name="returnTo" value="detail">
                    <button type="submit" class="btn btn-sm ${staff.status == 'LOCKED' ? 'btn-success' : 'btn-danger'}">
                        <i class="fa-solid ${staff.status == 'LOCKED' ? 'fa-lock-open' : 'fa-lock'}"></i>
                        ${staff.status == 'LOCKED' ? 'Mở khóa tài khoản' : 'Khóa tài khoản'}
                    </button>
                </form>
            </c:if>
        </div>

        <div class="grid grid-2 mb-3" style="align-items: start;">
            <!-- Edit Staff Profile -->
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0">Cập nhật thông tin nhân viên</h3>
                    <span class="badge ${staff.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}"><c:out value="${staff.status}"/></span>
                </div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/staff" data-validate="true" novalidate>
                        <input type="hidden" name="action" value="update">
                        <input type="hidden" name="userId" value="${staff.userId}">
                        <input type="hidden" name="returnTo" value="detail">

                        <div class="form-group">
                            <label class="form-label" for="editName">Họ và tên <span class="required">*</span></label>
                            <input id="editName" name="fullName" type="text" class="form-control"
                                   value="<c:out value='${staff.fullName}'/>" data-rules="required|min:2">
                        </div>
                        <div class="form-group">
                            <label class="form-label" for="editEmail">Email <span class="required">*</span></label>
                            <input id="editEmail" name="email" type="email" class="form-control"
                                   value="<c:out value='${staff.email}'/>" data-rules="required|email">
                        </div>
                        <div class="grid grid-2" style="gap: 14px;">
                            <div class="form-group">
                                <label class="form-label" for="editPhone">Số điện thoại</label>
                                <input id="editPhone" name="phoneNumber" type="tel" class="form-control"
                                       value="<c:out value='${staff.phoneNumber}'/>" data-rules="phone">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="editDob">Ngày sinh</label>
                                <input id="editDob" name="dob" type="date" class="form-control"
                                       value="<c:out value='${staff.dob}'/>">
                            </div>
                        </div>

                        <button type="submit" class="btn btn-primary">
                            <i class="fa-solid fa-floppy-disk"></i> Lưu thông tin
                        </button>
                    </form>
                </div>
            </div>

            <!-- Update RBAC Roles for this Staff -->
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0">Phân quyền Vai trò (RBAC)</h3>
                </div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/roles">
                        <input type="hidden" name="userId" value="${staff.userId}">
                        <input type="hidden" name="returnTo" value="staffDetail">

                        <p class="text-muted" style="font-size: 0.86rem;">
                            Chọn một hoặc nhiều vai trò áp dụng cho tài khoản này. Mọi thay đổi được ghi nhận tự động vào <code>staff_audit_logs</code>.
                        </p>

                        <div style="display: grid; gap: 10px; margin-bottom: 18px;">
                            <c:forEach var="r" items="${allStaffRoles}">
                                <label style="display: flex; align-items: flex-start; gap: 10px; padding: 10px 12px; border: 1px solid var(--color-border); border-radius: 10px; cursor: pointer;">
                                    <input type="checkbox" name="roleIds" value="${r.roleId}"
                                           style="margin-top: 4px;"
                                           ${staff.hasRole(r.roleCode) ? 'checked' : ''}>
                                    <span>
                                        <strong><c:out value="${r.roleName}"/></strong>
                                        <span class="badge badge-neutral" style="margin-left: 4px;"><c:out value="${r.roleCode}"/></span>
                                        <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${r.description}"/></div>
                                    </span>
                                </label>
                            </c:forEach>
                        </div>

                        <button type="submit" class="btn btn-gold">
                            <i class="fa-solid fa-shield-halved"></i> Cập nhật vai trò
                        </button>
                    </form>
                </div>
            </div>
        </div>

        <!-- Staff Personal Audit Logs -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Lịch sử thao tác của nhân viên (${recentLogs.size()} gần nhất)</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Log ID</th>
                            <th>Thời gian</th>
                            <th>Hành động</th>
                            <th>Bảng mục tiêu</th>
                            <th>Chi tiết thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty recentLogs}">
                                <tr><td colspan="5" class="text-center text-muted">Nhân sự này chưa có lịch sử thao tác nào.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="log" items="${recentLogs}">
                                    <tr>
                                        <td>#${log.logId}</td>
                                        <td><c:out value="${log.createdAt}"/></td>
                                        <td><span class="badge badge-primary"><c:out value="${log.action}"/></span></td>
                                        <td><code><c:out value="${log.targetTable}"/></code> <c:if test="${not empty log.targetId}">#${log.targetId}</c:if></td>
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
