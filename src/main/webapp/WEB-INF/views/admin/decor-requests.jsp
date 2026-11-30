<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between mb-3 flex-wrap gap-sm">
            <div class="flex gap-sm">
                <a href="${ctx}/admin/decor/requests" class="btn btn-sm ${empty statusFilter ? 'btn-primary' : 'btn-ghost'}">Tất cả</a>
                <a href="${ctx}/admin/decor/requests?status=PENDING" class="btn btn-sm ${statusFilter == 'PENDING' ? 'btn-primary' : 'btn-ghost'}">Chờ duyệt (PENDING)</a>
                <a href="${ctx}/admin/decor/requests?status=APPROVED" class="btn btn-sm ${statusFilter == 'APPROVED' ? 'btn-primary' : 'btn-ghost'}">Đã duyệt (APPROVED)</a>
                <a href="${ctx}/admin/decor/requests?status=REJECTED" class="btn btn-sm ${statusFilter == 'REJECTED' ? 'btn-primary' : 'btn-ghost'}">Từ chối (REJECTED)</a>
            </div>
            <a href="${ctx}/admin/themes" class="btn btn-outline btn-sm">&larr; Quản lý Chủ đề &amp; Dịch vụ</a>
        </div>

        <div class="card">
            <div class="card-header"><h3 class="mb-0">Danh sách Yêu cầu Trang trí (${requests.size()})</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Đơn Booking / ID</th>
                            <th>Chủ đề &amp; Tông màu</th>
                            <th>Nội dung chữ &amp; Hạn xong</th>
                            <th>Tổng phí Decor</th>
                            <th>Trạng thái</th>
                            <th>Duyệt mẫu &amp; Gửi ảnh thiết kế</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="r" items="${requests}">
                            <tr>
                                <td>
                                    <strong><c:out value="${not empty r.bookingCode ? r.bookingCode : 'Yêu cầu lẻ'}"/></strong>
                                    <div class="text-muted" style="font-size: 0.78rem;">
                                        #${r.decorRequestId} · <c:out value="${r.bookerName}"/>
                                        <c:if test="${not empty r.bookingDate}"> (<c:out value="${r.bookingDate}"/>)</c:if>
                                    </div>
                                    <c:if test="${r.keepSecret}"><span class="badge badge-primary mt-1"><i class="fa-solid fa-user-secret"></i> Giữ bí mật</span></c:if>
                                </td>
                                <td>
                                    <strong><c:out value="${r.themeName}"/></strong>
                                    <div class="text-muted" style="font-size: 0.8rem;">
                                        Tông: <c:out value="${not empty r.colorTone ? r.colorTone : '—'}"/> · <c:out value="${r.tableStyle}"/>
                                    </div>
                                </td>
                                <td>
                                    <div><c:out value="${not empty r.customTextContent ? r.customTextContent : '—'}"/></div>
                                    <div class="text-muted" style="font-size: 0.78rem;">Deadline: <c:out value="${not empty r.setupDeadlineTime ? r.setupDeadlineTime : 'Trước giờ hẹn'}"/></div>
                                </td>
                                <td style="white-space: nowrap;">
                                    <strong><fmt:formatNumber value="${r.grandTotalCost}" type="number" groupingUsed="true"/> đ</strong>
                                </td>
                                <td>
                                    <span class="badge ${r.status == 'APPROVED' ? 'badge-success' : (r.status == 'REJECTED' ? 'badge-danger' : 'badge-warning')}">
                                        <c:out value="${r.status}"/>
                                    </span>
                                    <c:if test="${not empty r.customDesignProofUrl}">
                                        <div class="text-muted" style="font-size: 0.72rem;">Đã gửi mẫu</div>
                                    </c:if>
                                </td>
                                <td>
                                    <form method="post" action="${ctx}/admin/decor/requests" enctype="multipart/form-data" class="flex flex-wrap gap-sm" style="align-items: center;">
                                        <input type="hidden" name="action" value="reviewRequest">
                                        <input type="hidden" name="decorRequestId" value="${r.decorRequestId}">
                                        <input type="file" name="proofFile" accept="image/*" class="form-control" style="width: 170px; padding: 5px; font-size: 0.78rem;" title="Tải ảnh mẫu thiết kế duyệt">
                                        <select name="status" class="form-select" style="width: 130px; padding: 6px; font-size: 0.8rem;">
                                            <option value="APPROVED" ${r.status == 'APPROVED' ? 'selected' : ''}>APPROVED</option>
                                            <option value="PENDING" ${r.status == 'PENDING' ? 'selected' : ''}>PENDING</option>
                                            <option value="REJECTED" ${r.status == 'REJECTED' ? 'selected' : ''}>REJECTED</option>
                                        </select>
                                        <button type="submit" class="btn btn-primary btn-sm">Cập nhật</button>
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
