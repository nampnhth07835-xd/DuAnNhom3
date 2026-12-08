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
            <div class="flex gap-sm flex-wrap">
                <a href="${ctx}/admin/decor/requests" class="btn btn-sm ${empty statusFilter ? 'btn-primary' : 'btn-ghost'}">Tất cả</a>
                <a href="${ctx}/admin/decor/requests?status=PENDING" class="btn btn-sm ${statusFilter == 'PENDING' ? 'btn-primary' : 'btn-ghost'}">Chờ duyệt</a>
                <a href="${ctx}/admin/decor/requests?status=APPROVED" class="btn btn-sm ${statusFilter == 'APPROVED' ? 'btn-primary' : 'btn-ghost'}">Đã duyệt</a>
                <a href="${ctx}/admin/decor/requests?status=REJECTED" class="btn btn-sm ${statusFilter == 'REJECTED' ? 'btn-primary' : 'btn-ghost'}">Từ chối</a>
            </div>
            <div class="flex gap-sm">
                <a href="${ctx}/admin/themes" class="btn btn-ghost btn-sm">&larr; Quản lý chủ đề</a>
                <a href="${ctx}/admin/decor" class="btn btn-outline btn-sm">&larr; Dịch vụ &amp; phong cách</a>
            </div>
        </div>

        <div class="card">
            <div class="card-header"><h3 class="mb-0">Danh sách yêu cầu trang trí</h3></div>
            <div class="table-responsive">
                <table class="data-table">
                    <thead>
                        <tr>
                            <th>Đơn booking / ID</th>
                            <th>Chủ đề &amp; phong cách bàn</th>
                            <th>Hạng mục &amp; ảnh tham khảo</th>
                            <th>Tổng phí</th>
                            <th>Trạng thái</th>
                            <th>Duyệt &amp; gửi ảnh mẫu</th>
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
                                    <div class="flex flex-wrap gap-sm mt-1">
                                        <c:if test="${r.keepSecret}"><span class="badge badge-primary"><i class="fa-solid fa-user-secret"></i> Giữ bí mật</span></c:if>
                                        <c:if test="${r.customerConfirmed}"><span class="badge badge-success">Khách đã xác nhận</span></c:if>
                                        <c:if test="${r.customTheme}"><span class="badge badge-gold">Thiết kế chủ đề riêng</span></c:if>
                                    </div>
                                </td>
                                <td>
                                    <strong><c:out value="${r.themeName}"/></strong>
                                    <c:if test="${not empty r.customThemeIdea}">
                                        <div class="text-muted" style="font-size: 0.78rem;">Ý tưởng: <c:out value="${r.customThemeIdea}"/></div>
                                    </c:if>
                                    <div class="text-muted" style="font-size: 0.8rem;">
                                        Tông màu: <c:out value="${not empty r.colorTone ? r.colorTone : '—'}"/> · Phong cách: <c:out value="${not empty r.tableStyle ? r.tableStyle : 'Mặc định'}"/>
                                    </div>
                                    <div class="text-muted" style="font-size: 0.78rem;">
                                        Lời chúc: <c:out value="${not empty r.customTextContent ? r.customTextContent : '—'}"/> · Hạn xong: <c:out value="${not empty r.setupDeadlineTime ? r.setupDeadlineTime : 'Trước giờ hẹn'}"/>
                                    </div>
                                </td>
                                <td>
                                    <c:if test="${not empty r.details}">
                                        <ul style="margin: 0 0 6px 16px; padding: 0; font-size: 0.8rem;">
                                            <c:forEach var="d" items="${r.details}">
                                                <li><c:out value="${d.serviceName}"/> &times; ${d.quantity}</li>
                                            </c:forEach>
                                        </ul>
                                    </c:if>
                                    <div class="flex flex-wrap gap-sm">
                                        <c:if test="${not empty r.selectedSampleImageUrl}">
                                            <a href="${ctx}${r.selectedSampleImageUrl}" target="_blank" class="badge badge-info">
                                                <i class="fa-regular fa-image"></i> Ảnh mẫu đã chọn
                                            </a>
                                        </c:if>
                                        <c:if test="${not empty r.customUploadedPhotoUrl}">
                                            <a href="${ctx}${r.customUploadedPhotoUrl}" target="_blank" class="badge badge-gold">
                                                <i class="fa-solid fa-upload"></i> Ảnh khách tải lên
                                            </a>
                                        </c:if>
                                    </div>
                                </td>
                                <td style="white-space: nowrap;">
                                    <strong><fmt:formatNumber value="${r.grandTotalCost}" type="number" groupingUsed="true"/> đ</strong>
                                </td>
                                <td>
                                    <span class="badge ${r.status == 'APPROVED' ? 'badge-success' : (r.status == 'REJECTED' ? 'badge-danger' : 'badge-warning')}">
                                        <c:choose>
                                            <c:when test="${r.status == 'APPROVED'}">Đã duyệt</c:when>
                                            <c:when test="${r.status == 'REJECTED'}">Từ chối</c:when>
                                            <c:otherwise>Chờ duyệt</c:otherwise>
                                        </c:choose>
                                    </span>
                                    <%-- Tien do thi cong tai ban (tu dong theo don): Cho lam -> Dang lam -> Da xong --%>
                                    <c:if test="${not empty r.progressStatus}">
                                        <div class="mt-1" style="white-space: nowrap;">
                                            <c:set var="progress" value="${r.progressStatus}"/>
                                            <%@ include file="/WEB-INF/views/son/progress-badge.jspf" %>
                                        </div>
                                    </c:if>
                                    <c:if test="${not empty r.customDesignProofUrl}">
                                        <div class="mt-1">
                                            <a href="${ctx}${r.customDesignProofUrl}" target="_blank" style="font-size: 0.74rem;">Xem ảnh duyệt</a>
                                        </div>
                                    </c:if>
                                </td>
                                <td>
                                    <form method="post" action="${ctx}/admin/decor/requests" enctype="multipart/form-data" class="flex flex-wrap gap-sm" style="align-items: center;">
                                        <input type="hidden" name="action" value="reviewRequest">
                                        <input type="hidden" name="decorRequestId" value="${r.decorRequestId}">
                                        <input type="file" name="proofFile" accept="image/*" class="form-control" style="width: 170px; padding: 5px; font-size: 0.78rem;" title="Tải ảnh mẫu thiết kế duyệt">
                                        <select name="status" class="form-select" style="width: 130px; padding: 6px; font-size: 0.8rem;">
                                            <option value="APPROVED" ${r.status == 'APPROVED' ? 'selected' : ''}>Đã duyệt</option>
                                            <option value="PENDING" ${r.status == 'PENDING' ? 'selected' : ''}>Chờ duyệt</option>
                                            <option value="REJECTED" ${r.status == 'REJECTED' ? 'selected' : ''}>Từ chối</option>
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
