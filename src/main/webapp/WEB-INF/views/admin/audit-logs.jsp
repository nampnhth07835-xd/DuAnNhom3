<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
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
                                    <c:out value="${st.fullName}"/> (#${st.userId})
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div>
                        <label class="form-label" for="logAction">Hành động</label>
                        <select id="logAction" name="action" class="form-select">
                            <option value="">Tất cả hành động</option>
                            <c:forEach var="act" items="${actions}">
                                <option value="<c:out value='${act}'/>" ${filterAction == act ? 'selected' : ''}>
                                    <c:out value="${act}"/>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <div>
                        <label class="form-label" for="logTable">Bảng tác động</label>
                        <select id="logTable" name="targetTable" class="form-select">
                            <option value="">Tất cả bảng</option>
                            <c:forEach var="tbl" items="${targetTables}">
                                <option value="<c:out value='${tbl}'/>" ${filterTargetTable == tbl ? 'selected' : ''}>
                                    <c:out value="${tbl}"/>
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
                    </div>
                </form>
            </div>
        </div>

        <!-- Audit Log Table -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Lịch sử thao tác nhân viên (${logs.size()} bản ghi)</h3>
            </div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Log ID</th>
                            <th>Thời gian</th>
                            <th>Nhân sự thực hiện</th>
                            <th>Hành động</th>
                            <th>Bảng &amp; Đối tượng</th>
                            <th>Mô tả chi tiết</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty logs}">
                                <tr><td colspan="6" class="text-center text-muted">Không có nhật ký thao tác nào khớp bộ lọc.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="log" items="${logs}">
                                    <tr>
                                        <td>#${log.logId}</td>
                                        <td style="white-space: nowrap;"><c:out value="${log.createdAt}"/></td>
                                        <td>
                                            <a href="${ctx}/admin/staff/detail?id=${log.staffId}" style="font-weight: 600;">
                                                <c:out value="${log.staffName}"/>
                                            </a>
                                            <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${log.staffEmail}"/></div>
                                        </td>
                                        <td><span class="badge badge-primary"><c:out value="${log.action}"/></span></td>
                                        <td>
                                            <code><c:out value="${log.targetTable}"/></code>
                                            <c:if test="${not empty log.targetId}">
                                                <span class="text-muted">#${log.targetId}</span>
                                            </c:if>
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
