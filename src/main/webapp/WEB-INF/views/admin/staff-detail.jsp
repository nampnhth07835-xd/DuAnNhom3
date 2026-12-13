<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content" data-soft-region>
        <div class="flex-between mb-3">
            <a href="${ctx}/admin/staff" class="btn btn-ghost btn-sm">
                <i class="fa-solid fa-arrow-left"></i> Quay lại danh sách nhân sự
            </a>
            <c:if test="${not isSelf}">
                <form method="post" action="${ctx}/admin/staff"
                      data-confirm="${staff.status == 'LOCKED' ? 'Mở khóa tài khoản này? Người này sẽ đăng nhập lại được.' : 'Khóa tài khoản này? Người này sẽ bị đăng xuất và không đăng nhập được nữa.'}">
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
            <!-- Sua thong tin -->
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0"><i class="fa-solid fa-id-card"></i> Thông tin tài khoản</h3>
                    <span class="badge ${staff.status == 'ACTIVE' ? 'badge-success' : 'badge-danger'}">${staff.status == 'ACTIVE' ? 'Đang hoạt động' : 'Đã khóa'}</span>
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
                            <label class="form-label" for="editEmail">Email đăng nhập <span class="required">*</span></label>
                            <input id="editEmail" name="email" type="email" class="form-control"
                                   value="<c:out value='${staff.email}'/>" data-rules="required|email">
                            <c:if test="${staff.customer}">
                                <small class="text-muted"><i class="fa-solid fa-circle-info"></i> Email này cũng đang dùng làm tài khoản khách hàng (cùng mật khẩu).</small>
                            </c:if>
                        </div>
                        <div class="grid grid-2" style="gap: 14px;">
                            <div class="form-group">
                                <label class="form-label" for="editPhone">Số điện thoại</label>
                                <input id="editPhone" name="phoneNumber" type="tel" class="form-control"
                                       value="<c:out value='${staff.phoneNumber}'/>" data-rules="phone">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="editDob">Ngày sinh</label>
                                <input id="editDob" name="dob" type="date" data-no-future class="form-control"
                                       value="<c:out value='${staff.dob}'/>">
                            </div>
                        </div>

                        <button type="submit" class="btn btn-primary">
                            <i class="fa-solid fa-floppy-disk"></i> Lưu thông tin
                        </button>
                    </form>
                </div>
            </div>

            <!-- Phan quyen: chi Nhan vien hoac Quan tri vien -->
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0"><i class="fa-solid fa-shield-halved"></i> Phân quyền</h3>
                    <span class="badge ${staff.admin ? 'badge-primary' : 'badge-gold'}"><c:out value="${staff.staffRoleName}"/></span>
                </div>
                <div class="card-body">
                    <form method="post" action="${ctx}/admin/roles"
                          data-confirm="Đổi quyền của tài khoản này? Lần thao tác tới người này sẽ dùng quyền mới.">
                        <input type="hidden" name="userId" value="${staff.userId}">

                        <div class="sd-roles">
                            <c:forEach var="r" items="${allStaffRoles}">
                                <c:set var="isAdminRole" value="${r.roleCode == 'ADMIN'}"/>
                                <label class="sd-role ${(isAdminRole and staff.admin) or (not isAdminRole and not staff.admin) ? 'checked' : ''}">
                                    <input type="radio" name="roleIds" value="${r.roleId}"
                                           ${(isAdminRole and staff.admin) or (not isAdminRole and not staff.admin) ? 'checked' : ''}
                                           ${isSelf ? 'disabled' : ''}>
                                    <span class="sd-role-icon"><i class="fa-solid ${isAdminRole ? 'fa-user-shield' : 'fa-user-tie'}"></i></span>
                                    <span>
                                        <strong>${isAdminRole ? 'Quản trị viên' : 'Nhân viên'}</strong>
                                        <small>${isAdminRole ? 'Vào được trang Quản lý (cấu hình, thống kê, nhân sự) và cả trang Nhân viên.' : 'Chỉ vào trang Nhân viên: check-in, hàng chờ, phục vụ bàn, thu ngân, chuẩn bị sự kiện.'}</small>
                                    </span>
                                </label>
                            </c:forEach>
                        </div>

                        <c:choose>
                            <c:when test="${isSelf}">
                                <p class="text-muted mb-0" style="font-size: 0.84rem;"><i class="fa-solid fa-circle-info"></i> Bạn không tự đổi quyền của chính mình được. Nhờ một quản trị viên khác đổi giúp.</p>
                            </c:when>
                            <c:otherwise>
                                <button type="submit" class="btn btn-gold"><i class="fa-solid fa-shield-halved"></i> Lưu phân quyền</button>
                            </c:otherwise>
                        </c:choose>
                    </form>
                </div>
            </div>
        </div>

        <!-- Lich su thao tac -->
        <div class="card">
            <div class="card-header" style="flex-wrap: wrap; gap: 8px;">
                <h3 class="mb-0"><i class="fa-solid fa-clock-rotate-left"></i> Lịch sử thao tác${isSelf ? ' của tôi' : ''}</h3>
                <a href="${ctx}/admin/audit-logs?staffId=${staff.userId}" class="btn btn-ghost btn-sm">
                    <i class="fa-solid fa-filter"></i> Lọc theo ngày / loại thao tác
                </a>
            </div>
            <div class="card-body" style="padding-bottom: 6px;">
                <div class="al-stats">
                    <div class="al-stat"><span>Tổng thao tác</span><strong>${activitySummary.total}</strong></div>
                    <div class="al-stat"><span>Hôm nay</span><strong>${activitySummary.today}</strong></div>
                    <div class="al-stat"><span>7 ngày qua</span><strong>${activitySummary.last7Days}</strong></div>
                    <div class="al-stat"><span>Đăng nhập gần nhất</span><strong style="font-size: 0.95rem;"><c:out value="${empty activitySummary.lastLogin ? '—' : CodeLabels.time(activitySummary.lastLogin)}"/></strong></div>
                    <div class="al-stat"><span>Thao tác gần nhất</span><strong style="font-size: 0.95rem;"><c:out value="${empty activitySummary.lastAction ? '—' : CodeLabels.time(activitySummary.lastAction)}"/></strong></div>
                </div>
                <p class="text-muted mt-2 mb-0" style="font-size: 0.82rem;">Hiện ${recentLogs.size()} thao tác mới nhất.</p>
            </div>
            <c:set var="activityLogs" value="${recentLogs}" scope="request"/>
            <c:set var="activityShowStaff" value="${false}" scope="request"/>
            <%@ include file="/WEB-INF/views/admin/_activity-log-table.jspf" %>
        </div>

        <style>
        .sd-roles { display: grid; gap: 10px; margin-bottom: 16px; }
        .sd-role { display: flex; align-items: flex-start; gap: 12px; padding: 12px 14px; border: 1.5px solid var(--color-border); border-radius: 12px; cursor: pointer; transition: border-color .15s, background .15s; }
        .sd-role input { margin-top: 5px; }
        .sd-role.checked { border-color: var(--color-primary, #7B1E3B); background: rgba(123, 30, 59, 0.05); }
        .sd-role-icon { width: 34px; height: 34px; border-radius: 10px; display: inline-flex; align-items: center; justify-content: center; background: rgba(123, 30, 59, 0.08); color: var(--color-primary, #7B1E3B); flex: 0 0 auto; }
        .sd-role small { display: block; color: var(--color-text-muted, #7A6A70); font-size: 0.8rem; margin-top: 2px; }
        </style>
        <script>
        (function () {
            document.querySelectorAll('.sd-role input[type=radio]').forEach(function (r) {
                r.addEventListener('change', function () {
                    document.querySelectorAll('.sd-role').forEach(function (l) {
                        l.classList.toggle('checked', l.querySelector('input').checked);
                    });
                });
            });
        })();
        </script>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
