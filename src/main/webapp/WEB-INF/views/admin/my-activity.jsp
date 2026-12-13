<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="card mb-3">
            <div class="card-body flex-between" style="flex-wrap: wrap; gap: 14px;">
                <div class="flex gap-sm" style="align-items: center;">
                    <span class="avatar-circle" style="width: 48px; height: 48px; font-size: 1.05rem;"><c:out value="${me.initials}"/></span>
                    <div>
                        <strong style="font-size: 1.05rem;"><c:out value="${me.fullName}"/></strong>
                        <div class="text-muted" style="font-size: 0.84rem;"><c:out value="${me.email}"/></div>
                        <span class="badge ${me.admin ? 'badge-primary' : 'badge-gold'} mt-1"><c:out value="${me.staffRoleName}"/></span>
                    </div>
                </div>
                <div class="al-stats" style="flex: 1; max-width: 720px;">
                    <div class="al-stat"><span>Tổng thao tác</span><strong>${summary.total}</strong></div>
                    <div class="al-stat"><span>Hôm nay</span><strong>${summary.today}</strong></div>
                    <div class="al-stat"><span>7 ngày qua</span><strong>${summary.last7Days}</strong></div>
                    <div class="al-stat"><span>Đăng nhập gần nhất</span><strong style="font-size: 0.95rem;"><c:out value="${empty summary.lastLogin ? '—' : CodeLabels.time(summary.lastLogin)}"/></strong></div>
                </div>
            </div>
        </div>

        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}${activityBase}" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <div>
                        <label class="form-label" for="maAction">Loại thao tác</label>
                        <select id="maAction" name="action" class="form-select">
                            <option value="">Tất cả thao tác</option>
                            <c:forEach var="act" items="${actions}">
                                <option value="<c:out value='${act}'/>" ${filterAction == act ? 'selected' : ''}><c:out value="${CodeLabels.auditAction(act)}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div>
                        <label class="form-label" for="maFrom">Từ ngày</label>
                        <input id="maFrom" name="fromDate" type="date" class="form-control" value="<c:out value='${filterFromDate}'/>">
                    </div>
                    <div>
                        <label class="form-label" for="maTo">Đến ngày</label>
                        <input id="maTo" name="toDate" type="date" class="form-control" value="<c:out value='${filterToDate}'/>">
                    </div>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-filter"></i> Lọc</button>
                    <a href="${ctx}${activityBase}" class="btn btn-ghost btn-sm">Xóa bộ lọc</a>
                </form>
            </div>
        </div>

        <div class="card">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-clock-rotate-left"></i> Thao tác của tôi</h3>
                <span class="text-muted" style="font-size: 0.84rem;">Hiện ${logs.size()} thao tác mới nhất (tối đa 200)</span>
            </div>
            <c:set var="activityLogs" value="${logs}" scope="request"/>
            <c:set var="activityShowStaff" value="${false}" scope="request"/>
            <%@ include file="/WEB-INF/views/admin/_activity-log-table.jspf" %>
        </div>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
