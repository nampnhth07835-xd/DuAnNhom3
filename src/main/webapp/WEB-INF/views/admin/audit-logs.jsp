<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Multi-criteria Filter -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/audit-logs" class="grid grid-4" style="gap: 14px; align-items: end;">
                    <div>
                        <label class="form-label" for="logStaff">Nhân sự</label>
                        <select id="logStaff" name="staffId" class="form-select">
                            <option value="">Tất cả nhân sự</option>
                            <c:forEach var="st" items="${staffMembers}">
                                <option value="${st.userId}" ${filterStaffId == st.userId ? 'selected' : ''}>
                                    <c:out value="${st.fullName}"/> · <c:out value="${st.staffRoleName}"/>${st.userId == requestScope.currentUser.userId ? ' (tôi)' : ''}
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div>
                        <label class="form-label" for="logAction">Loại thao tác</label>
                        <select id="logAction" name="action" class="form-select">
                            <option value="">Tất cả thao tác</option>
                            <c:forEach var="act" items="${actions}">
                                <option value="<c:out value='${act}'/>" ${filterAction == act ? 'selected' : ''}>
                                    <c:out value="${CodeLabels.auditAction(act)}"/>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div>
                        <label class="form-label" for="logTable">Đối tượng</label>
                        <select id="logTable" name="targetTable" class="form-select">
                            <option value="">Tất cả đối tượng</option>
                            <c:forEach var="tbl" items="${targetTables}">
                                <option value="<c:out value='${tbl}'/>" ${filterTargetTable == tbl ? 'selected' : ''}>
                                    <c:out value="${CodeLabels.auditTable(tbl)}"/>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div class="flex gap-sm">
                        <div style="flex: 1;">
                            <label class="form-label" for="logFrom">Từ ngày</label>
                            <input id="logFrom" name="fromDate" type="date" class="form-control" value="<c:out value='${filterFromDate}'/>">
                        </div>
                        <div style="flex: 1;">
                            <label class="form-label" for="logTo">Đến ngày</label>
                            <input id="logTo" name="toDate" type="date" class="form-control" value="<c:out value='${filterToDate}'/>">
                        </div>
                    </div>

                    <div style="grid-column: 1 / -1;" class="flex gap-sm">
                        <button type="submit" class="btn btn-primary btn-sm">
                            <i class="fa-solid fa-filter"></i> Lọc nhật ký
                        </button>
                        <a href="${ctx}/admin/audit-logs" class="btn btn-ghost btn-sm">Xóa bộ lọc</a>
                        <a href="${ctx}/admin/my-activity" class="btn btn-ghost btn-sm"><i class="fa-solid fa-user-clock"></i> Chỉ thao tác của tôi</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- Audit Log Table -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-clock-rotate-left"></i> Lịch sử thao tác của nhân sự</h3>
                <span class="text-muted" style="font-size: 0.84rem;">Hiện ${logs.size()} thao tác mới nhất khớp bộ lọc (tối đa 200)</span>
            </div>
            <c:set var="activityLogs" value="${logs}" scope="request"/>
            <c:set var="activityShowStaff" value="${true}" scope="request"/>
            <%@ include file="/WEB-INF/views/admin/_activity-log-table.jspf" %>
        </div>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
