<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- System Roles Overview -->
        <div class="card mb-3">
            <div class="card-header">
                <h3 class="mb-0">Danh mục Vai trò Hệ thống ([roles])</h3>
            </div>
            <div class="card-body">
                <div class="grid grid-4" style="gap: 14px;">
                    <c:forEach var="r" items="${roles}">
                        <div style="border: 1px solid var(--color-border); border-radius: 12px; padding: 16px; background: var(--color-bg);">
                            <div class="flex-between mb-1">
                                <span class="badge ${r.roleCode == 'ADMIN' ? 'badge-primary' : (r.roleCode == 'CUSTOMER' ? 'badge-info' : 'badge-gold')}">
                                    <c:out value="${r.roleCode}"/>
                                </span>
                                <strong>${not empty roleCounts[r.roleId] ? roleCounts[r.roleId] : 0} tài khoản</strong>
                            </div>
                            <div style="font-weight: 700; margin-top: 6px;"><c:out value="${r.roleName}"/></div>
                            <div class="text-muted" style="font-size: 0.8rem; margin-top: 4px;">
                                <c:out value="${r.description}"/>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </div>
        </div>

        <!-- User-Role Assignment Matrix -->
        <div class="card">
            <div class="card-header flex-wrap">
                <h3 class="mb-0">Gán &amp; Thay đổi Vai trò cho Tài khoản</h3>
                <form method="get" action="${ctx}/admin/roles" class="flex gap-sm">
                    <input type="text" name="keyword" class="form-control" style="width: 260px; padding: 7px 12px;"
                           value="<c:out value='${keyword}'/>" placeholder="Tìm tên, email hoặc SĐT...">
                    <button type="submit" class="btn btn-primary btn-sm">Tìm</button>
                </form>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Tài khoản</th>
                            <th>Trạng thái</th>
                            <th>Phân quyền hiện tại &amp; Điều chỉnh nhanh</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="u" items="${allUsers}">
                            <tr>
                                <td>#${u.userId}</td>
                                <td>
                                    <strong><c:out value="${u.fullName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${u.email}"/></div>
                                </td>
                                <td>
                                    <span class="badge ${u.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}">
                                        <c:out value="${u.status}"/>
                                    </span>
                                </td>
                                <td>
                                    <form method="post" action="${ctx}/admin/roles" class="flex flex-wrap gap-sm" style="align-items: center;">
                                        <input type="hidden" name="userId" value="${u.userId}">
                                        <c:forEach var="r" items="${roles}">
                                            <label style="display: inline-flex; align-items: center; gap: 5px; padding: 4px 10px; border: 1px solid var(--color-border); border-radius: 999px; font-size: 0.78rem; background: ${u.hasRole(r.roleCode) ? 'var(--color-primary-soft)' : '#FFF'}; cursor: pointer;">
                                                <input type="checkbox" name="roleIds" value="${r.roleId}" ${u.hasRole(r.roleCode) ? 'checked' : ''}>
                                                <span><c:out value="${r.roleCode}"/></span>
                                            </label>
                                        </c:forEach>
                                        <button type="submit" class="btn btn-primary btn-sm">
                                            <i class="fa-solid fa-floppy-disk"></i> Lưu
                                        </button>
                                    </form>
                                </td>
                            </tr>
                        </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
