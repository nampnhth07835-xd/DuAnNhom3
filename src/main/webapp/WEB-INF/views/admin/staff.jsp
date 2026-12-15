<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Filter & Create Button -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/staff" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <div style="flex: 1; min-width: 220px;">
                        <label class="form-label" for="staffKeyword">Tìm kiếm nhân sự</label>
                        <input id="staffKeyword" name="keyword" type="text" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="Tên, SĐT hoặc email...">
                    </div>
                    <div style="width: 200px;">
                        <label class="form-label" for="staffRole">Vai trò</label>
                        <select id="staffRole" name="roleCode" class="form-select">
                            <option value="">Tất cả vai trò</option>
                            <c:forEach var="r" items="${staffRoles}">
                                <option value="<c:out value='${r.roleCode}'/>" ${roleCodeFilter == r.roleCode ? 'selected' : ''}>
                                    <c:out value="${r.roleName}"/>
                                </option>
                            </c:forEach>
                        </select>
                    </div>
                    <div style="width: 170px;">
                        <label class="form-label" for="staffStatus">Trạng thái</label>
                        <select id="staffStatus" name="status" class="form-select">
                            <option value="">Tất cả</option>
                            <option value="ACTIVE" ${statusFilter == 'ACTIVE' ? 'selected' : ''}>Đang hoạt động</option>
                            <option value="LOCKED" ${statusFilter == 'LOCKED' ? 'selected' : ''}>Đã khóa</option>
                        </select>
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-magnifying-glass"></i> Lọc</button>
                        <a href="${ctx}/admin/staff" class="btn btn-ghost">Đặt lại</a>
                        <button type="button" class="btn btn-gold" onclick="App.openModal('createStaffModal')">
                            <i class="fa-solid fa-user-plus"></i> Tạo nhân viên
                        </button>
                    </div>
                </form>
            </div>
        </div>

        <!-- Staff Directory Table -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Danh sách nhân sự nhà hàng</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>ID</th>
                            <th>Nhân sự</th>
                            <th>SĐT</th>
                            <th>Vai trò được cấp</th>
                            <th>Hoạt động gần nhất</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty staffList}">
                                <tr><td colspan="7" class="text-center text-muted">Không có nhân sự phù hợp bộ lọc.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="st" items="${staffList}">
                                    <tr>
                                        <td>#${st.userId}</td>
                                        <td>
                                            <div class="flex gap-sm" style="align-items: center;">
                                                <span class="avatar-circle"><c:out value="${st.initials}"/></span>
                                                <div>
                                                    <strong><c:out value="${st.fullName}"/></strong>
                                                    <div class="text-muted" style="font-size: 0.8rem;"><c:out value="${st.email}"/></div>
                                                </div>
                                            </div>
                                        </td>
                                        <td><c:out value="${not empty st.phoneNumber ? st.phoneNumber : '—'}"/></td>
                                        <td>
                                            <div class="flex flex-wrap gap-sm">
                                                <span class="badge ${st.admin ? 'badge-primary' : 'badge-gold'}"><c:out value="${st.staffRoleName}"/></span>
                                                <c:if test="${st.customer}"><span class="badge badge-neutral" title="Email này cũng có tài khoản khách hàng">+ Khách hàng</span></c:if>
                                            </div>
                                        </td>
                                        <td style="font-size: 0.84rem; white-space: nowrap;">
                                            <c:set var="la" value="${lastActivity[st.userId]}"/>
                                            <c:choose>
                                                <c:when test="${empty la}"><span class="text-muted">Chưa có</span></c:when>
                                                <c:otherwise>
                                                    <div><i class="fa-solid fa-right-to-bracket text-muted"></i> <c:out value="${empty la[0] ? '—' : CodeLabels.time(la[0])}"/></div>
                                                    <div class="text-muted"><i class="fa-solid fa-pen"></i> <c:out value="${empty la[1] ? '—' : CodeLabels.time(la[1])}"/></div>
                                                </c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td>
                                            <span class="badge ${st.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}">
                                                ${st.status == 'ACTIVE' ? 'Đang hoạt động' : 'Đã khóa'}
                                            </span>
                                        </td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <a href="${ctx}/admin/staff/detail?id=${st.userId}" class="btn btn-ghost btn-sm">
                                                <i class="fa-solid fa-pen-to-square"></i> Sửa, phân quyền &amp; lịch sử
                                            </a>
                                            <c:if test="${st.userId != requestScope.currentUser.userId}">
                                                <c:choose>
                                                    <c:when test="${st.status == 'LOCKED'}">
                                                        <form method="post" action="${ctx}/admin/staff" style="display: inline;"
                                                              data-confirm="Mở khóa tài khoản nhân viên này?">
                                                            <input type="hidden" name="action" value="unlock">
                                                            <input type="hidden" name="userId" value="${st.userId}">
                                                            <button type="submit" class="btn btn-success btn-sm">
                                                                <i class="fa-solid fa-lock-open"></i>
                                                            </button>
                                                        </form>
                                                    </c:when>
                                                    <c:otherwise>
                                                        <form method="post" action="${ctx}/admin/staff" style="display: inline;"
                                                              data-confirm="Khóa tài khoản nhân viên này?">
                                                            <input type="hidden" name="action" value="lock">
                                                            <input type="hidden" name="userId" value="${st.userId}">
                                                            <button type="submit" class="btn btn-danger btn-sm">
                                                                <i class="fa-solid fa-lock"></i>
                                                            </button>
                                                        </form>
                                                    </c:otherwise>
                                                </c:choose>
                                            </c:if>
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

<!-- Create Staff Modal -->
<div id="createStaffModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 class="mb-0">Tạo tài khoản nhân sự mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/staff" data-validate="true" novalidate>
            <input type="hidden" name="action" value="create">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 14px;">
                    <div class="form-group mb-0">
                        <label class="form-label" for="newStaffName">Họ tên <span class="required">*</span></label>
                        <input id="newStaffName" name="fullName" type="text" class="form-control" data-rules="required|min:2">
                    </div>
                    <div class="form-group mb-0">
                        <label class="form-label" for="newStaffPhone">Số điện thoại <span class="required">*</span></label>
                        <input id="newStaffPhone" name="phoneNumber" type="tel" class="form-control" data-rules="required|phone" placeholder="0901234567">
                    </div>
                </div>

                <div class="grid grid-2 mt-2" style="gap: 14px;">
                    <div class="form-group mb-0">
                        <label class="form-label" for="newStaffEmail">Email <span class="required">*</span></label>
                        <input id="newStaffEmail" name="email" type="email" class="form-control" data-rules="required|email">
                    </div>
                    <div class="form-group mb-0">
                        <label class="form-label" for="newStaffDob">Ngày sinh</label>
                        <input id="newStaffDob" name="dob" type="date" data-no-future class="form-control">
                    </div>
                </div>

                <div class="form-group mt-2">
                    <label class="form-label" for="newStaffPass">Mật khẩu khởi tạo <span class="required">*</span></label>
                    <input id="newStaffPass" name="password" type="password" class="form-control" data-rules="required|min:6" placeholder="Tối thiểu 6 ký tự">
                </div>

                <div class="form-group mb-0">
                    <label class="form-label">Phân quyền <span class="required">*</span></label>
                    <div class="grid grid-2" style="gap: 10px;">
                        <c:forEach var="r" items="${staffRoles}">
                            <label style="display: flex; align-items: flex-start; gap: 10px; padding: 12px; border: 1px solid var(--color-border); border-radius: 10px; cursor: pointer;">
                                <input type="radio" name="roleIds" value="${r.roleId}" style="margin-top: 4px;" ${r.roleCode == 'STAFF' ? 'checked' : ''}>
                                <span>
                                    <strong>${r.roleCode == 'ADMIN' ? 'Quản trị viên' : 'Nhân viên'}</strong>
                                    <small class="text-muted" style="display: block; font-size: 0.78rem;">${r.roleCode == 'ADMIN' ? 'Vào trang Quản lý và trang Nhân viên' : 'Chỉ vào trang Nhân viên (quầy, phục vụ, thu ngân)'}</small>
                                </span>
                            </label>
                        </c:forEach>
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-user-plus"></i> Tạo tài khoản</button>
            </div>
        </form>
    </div>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
