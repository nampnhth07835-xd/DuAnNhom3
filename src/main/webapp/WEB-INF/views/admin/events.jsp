<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Filters -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/admin/events" class="grid grid-4" style="gap: 12px; align-items: end;">
                    <div>
                        <label class="form-label" for="evKw">Tìm mã đơn / khách / nhà hàng</label>
                        <input id="evKw" name="keyword" type="text" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="BK..., Tên khách...">
                    </div>
                    <div>
                        <label class="form-label" for="evDate">Ngày tổ chức</label>
                        <input id="evDate" name="bookingDate" type="date" class="form-control" value="<c:out value='${bookingDateFilter}'/>">
                    </div>
                    <div>
                        <label class="form-label" for="evStatus">Trạng thái điều phối</label>
                        <select id="evStatus" name="status" class="form-select">
                            <option value="">Sẵn sàng phân công (đã cọc / đang phục vụ)</option>
                            <option value="CONFIRMED" ${statusFilter == 'CONFIRMED' ? 'selected' : ''}>Đã xác nhận (đủ cọc)</option>
                            <option value="ARRIVED" ${statusFilter == 'ARRIVED' ? 'selected' : ''}>Đang phục vụ</option>
                            <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ đặt cọc / chờ xác nhận</option>
                            <option value="COMPLETED" ${statusFilter == 'COMPLETED' ? 'selected' : ''}>Đã hoàn tất</option>
                            <option value="ALL" ${statusFilter == 'ALL' ? 'selected' : ''}>Tất cả (trừ hủy)</option>
                        </select>
                    </div>
                    <div style="display: flex; gap: 8px;">
                        <button type="submit" class="btn btn-primary"><i class="fa-solid fa-filter"></i> Lọc</button>
                        <a href="${ctx}/admin/events" class="btn btn-ghost">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- Event Preparation Board -->
        <div class="card">
            <div class="card-header">
                <h3 class="mb-0">Bảng điều phối chuẩn bị sự kiện</h3>
                <a href="${ctx}/staff/assignments" class="btn btn-outline btn-sm">
                    <i class="fa-solid fa-list-check"></i> Việc được phân công của tôi
                </a>
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Sự kiện &amp; thời gian</th>
                            <th>Cặp đôi &amp; bàn</th>
                            <th>Nhân sự</th>
                            <th>Tiến độ checklist</th>
                            <th>Ảnh nghiệm thu &amp; bước gần nhất</th>
                            <th style="text-align: right;">Điều phối</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty eventBoard}">
                                <tr><td colspan="6" class="text-center text-muted" style="padding: 28px;">Không có sự kiện nào cần chuẩn bị theo bộ lọc.</td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="ev" items="${eventBoard}">
                                    <tr>
                                        <td>
                                            <a href="${ctx}/admin/events/detail?id=${ev.bookingId}" style="font-weight: 700; color: var(--color-primary);">
                                                <c:out value="${ev.bookingCode}"/>
                                            </a>
                                            <div class="text-muted" style="font-size: 0.78rem;">
                                                <c:out value="${ev.bookingDate}"/> · <c:out value="${ev.slotName}"/> (<c:out value="${ev.slotStartTime}"/>)
                                            </div>
                                            <span class="badge ${ev.bookingStatus == 'CONFIRMED' ? 'badge-info' : (ev.bookingStatus == 'ARRIVED' ? 'badge-gold' : (ev.bookingStatus == 'COMPLETED' ? 'badge-success' : 'badge-warning'))}">
                                                <c:out value="${CodeLabels.of(ev.bookingStatus)}"/>
                                            </span>
                                        </td>
                                        <td>
                                            <strong><c:out value="${ev.bookerName}"/></strong>
                                            <c:if test="${not empty ev.partnerName}"> &amp; <c:out value="${ev.partnerName}"/></c:if>
                                            <div class="text-muted" style="font-size: 0.78rem;">
                                                <c:out value="${ev.restaurantName}"/> · Bàn <c:out value="${ev.tableNumber}"/> (<c:out value="${ev.areaName}"/>)
                                            </div>
                                        </td>
                                        <td>
                                            <c:choose>
                                                <c:when test="${ev.awaitingDeposit}">
                                                    <span class="badge badge-warning" title="Chờ khách đặt cọc trước khi phân công nhân viên">
                                                        <i class="fa-solid fa-hourglass-half"></i> Chờ đặt cọc
                                                    </span>
                                                </c:when>
                                                <c:otherwise>
                                                    <span class="badge ${ev.staffCount > 0 ? 'badge-primary' : 'badge-warning'}">
                                                        <i class="fa-solid fa-user-check"></i> ${ev.staffCount} nhân sự
                                                    </span>
                                                </c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td style="min-width: 160px;">
                                            <div class="flex-between" style="font-size: 0.8rem; margin-bottom: 4px;">
                                                <span>${ev.checklistDone} / ${ev.checklistTotal} mục</span>
                                                <strong>${ev.checklistPercent}%</strong>
                                            </div>
                                            <div style="height: 8px; background: #EFE6E8; border-radius: 99px; overflow: hidden;">
                                                <div style="height: 100%; width: ${ev.checklistPercent}%; background: ${ev.checklistPercent == 100 ? 'var(--color-success)' : 'var(--color-primary)'};"></div>
                                            </div>
                                        </td>
                                        <td style="font-size: 0.82rem;">
                                            <div><i class="fa-solid fa-camera"></i> ${ev.photoCount} ảnh nghiệm thu</div>
                                            <c:if test="${not empty ev.latestStep}">
                                                <span class="badge badge-neutral mt-1"><c:out value="${CodeLabels.of(ev.latestStep)}"/></span>
                                            </c:if>
                                        </td>
                                        <td style="text-align: right;">
                                            <a href="${ctx}/admin/events/detail?id=${ev.bookingId}" class="btn btn-primary btn-sm">
                                                <i class="fa-solid fa-sliders"></i> Vận hành
                                            </a>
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
