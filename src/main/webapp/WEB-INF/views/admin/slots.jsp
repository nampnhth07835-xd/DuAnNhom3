<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Selector Bar -->
        <div class="card mb-3">
            <div class="card-body flex-between flex-wrap gap-md">
                <form method="get" action="${ctx}/admin/slots" class="flex flex-wrap gap-sm" style="align-items: center;">
                    <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                    <span class="badge badge-primary"><i class="fa-solid fa-store"></i> <c:choose><c:when test="${not empty restaurants}"><c:out value="${restaurants[0].restaurantName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose></span>
                    <input type="date" name="bookingDate" min="${today}" max="${maxDate}" class="form-control" style="width: 160px;" value="<c:out value='${bookingDate}'/>">
                    <select name="slotId" class="form-select" style="width: 220px;">
                        <c:forEach var="s" items="${timeSlots}">
                            <option value="${s.slotId}" ${selectedSlotId == s.slotId ? 'selected' : ''}>
                                <c:out value="${s.slotName}"/> (<c:out value="${s.timeRangeLabel}"/>)
                            </option>
                        </c:forEach>
                    </select>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-magnifying-glass"></i> Xem lịch</button>
                </form>

                <div class="flex gap-sm">
                    <form method="post" action="${ctx}/admin/slots" style="display: inline;">
                        <input type="hidden" name="action" value="releaseExpired">
                        <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                        <input type="hidden" name="bookingDate" value="<c:out value='${bookingDate}'/>">
                        <input type="hidden" name="slotId" value="${selectedSlotId}">
                        <button type="submit" class="btn btn-outline btn-sm">
                            <i class="fa-solid fa-broom"></i> Giải phóng giữ chỗ quá hạn
                        </button>
                    </form>
                    <button type="button" class="btn btn-gold btn-sm" onclick="openSlotModal()">
                        <i class="fa-solid fa-plus"></i> Thêm khung giờ
                    </button>
                </div>
            </div>
        </div>

        <!-- 7-Day Session Schedule (Mặc định mở Sáng · Chiều · Tối, bỏ tích nếu bận) -->
        <div class="card mb-3">
            <form method="post" action="${ctx}/admin/slots">
                <input type="hidden" name="action" value="saveDateSchedule">
                <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                <input type="hidden" name="bookingDate" value="<c:out value='${bookingDate}'/>">
                <input type="hidden" name="slotId" value="${selectedSlotId}">
                <input type="hidden" name="fromDate" value="<c:out value='${bookingDate}'/>">
                <input type="hidden" name="toDate" value="<c:out value='${scheduleEndDate}'/>">
                <div class="card-header flex-between flex-wrap gap-sm">
                    <div>
                        <h3 class="mb-0"><i class="fa-regular fa-calendar-check" style="color: var(--color-primary);"></i> Sơ đồ ngày phục vụ</h3>
                        <div class="text-muted" style="font-size: 0.8rem;">Mặc định mỗi ngày mở đủ <strong>Sáng · Chiều · Tối</strong>. Bỏ tích những ca bận / tạm nghỉ trong tương lai rồi bấm lưu.</div>
                    </div>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-floppy-disk"></i> Lưu lịch ngày</button>
                </div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Ngày</th>
                                <c:forEach var="s" items="${timeSlots}">
                                    <th class="text-center">
                                        <div><c:out value="${s.slotName}"/></div>
                                        <div class="text-muted" style="font-size: 0.74rem; font-weight: 500;"><c:out value="${s.timeRangeLabel}"/></div>
                                    </th>
                                </c:forEach>
                            </tr>
                        </thead>
                        <tbody>
                            <c:forEach var="d" items="${scheduleDates}">
                                <tr>
                                    <td>
                                        <strong><c:out value="${d}"/></strong>
                                        <c:if test="${d == today}"><span class="badge badge-gold" style="margin-left: 6px;">Hôm nay</span></c:if>
                                    </td>
                                    <c:forEach var="s" items="${timeSlots}">
                                        <c:set var="slotKey" value="${d}|${s.slotId}"/>
                                        <c:set var="isClosed" value="${disabledSlotKeys != null and disabledSlotKeys.contains(slotKey)}"/>
                                        <td class="text-center">
                                            <label style="display: inline-flex; align-items: center; gap: 6px; cursor: pointer; padding: 4px 10px; border-radius: 999px; background: ${isClosed ? '#FEF2F2' : '#ECFDF5'}; border: 1px solid ${isClosed ? '#FECACA' : '#A7F3D0'};">
                                                <input type="checkbox" name="openSlotKey" value="${slotKey}" ${not isClosed ? 'checked' : ''} style="accent-color: var(--color-primary); width: 16px; height: 16px;">
                                                <span style="font-size: 0.8rem; font-weight: 600; color: ${isClosed ? '#991B1B' : '#065F46'};">${isClosed ? 'Bận / Nghỉ' : 'Mở'}</span>
                                            </label>
                                        </td>
                                    </c:forEach>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </form>
        </div>

        <div class="grid grid-2" style="grid-template-columns: 0.9fr 1.1fr; align-items: start;">
            <!-- Time Slots Master -->
            <div class="card">
                <div class="card-header"><h3 class="mb-0">Khung giờ phục vụ</h3></div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Tên ca</th>
                                <th>Giờ</th>
                                <th>Phụ phí</th>
                                <th style="text-align: right;">Thao tác</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:forEach var="s" items="${timeSlots}">
                                <tr>
                                    <td><strong><c:out value="${s.slotName}"/></strong></td>
                                    <td><c:out value="${s.timeRangeLabel}"/></td>
                                    <td><fmt:formatNumber value="${s.slotSurcharge}" type="number" groupingUsed="true"/> đ</td>
                                    <td style="text-align: right; white-space: nowrap;">
                                        <button type="button" class="btn btn-ghost btn-sm"
                                                data-id="${s.slotId}"
                                                data-name="<c:out value='${s.slotName}'/>"
                                                data-start="<c:out value='${s.startTime}'/>"
                                                data-end="<c:out value='${s.endTime}'/>"
                                                data-surcharge="${s.slotSurcharge}"
                                                onclick="editSlotFromBtn(this)">
                                            <i class="fa-solid fa-pen"></i>
                                        </button>
                                        <form method="post" action="${ctx}/admin/slots" style="display: inline;" onsubmit="return confirm('Xóa khung giờ này?');">
                                            <input type="hidden" name="action" value="deleteSlot">
                                            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                            <input type="hidden" name="bookingDate" value="<c:out value='${bookingDate}'/>">
                                            <input type="hidden" name="slotId" value="${s.slotId}">
                                            <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                        </form>
                                    </td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </div>

            <!-- Live Table Availability Matrix -->
            <div class="card">
                <div class="card-header">
                    <h3 class="mb-0">Tình trạng bàn ngày <c:out value="${bookingDate}"/></h3>
                </div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead>
                            <tr>
                                <th>Bàn / khu vực</th>
                                <th>Trạng thái hiện tại</th>
                                <th>Cập nhật nhanh</th>
                            </tr>
                        </thead>
                        <tbody>
                            <c:choose>
                                <c:when test="${empty availabilityRows}">
                                    <tr><td colspan="3" class="text-center text-muted">Chưa có dữ liệu bàn hoặc khung giờ cho nhà hàng này.</td></tr>
                                </c:when>
                                <c:otherwise>
                                    <c:forEach var="row" items="${availabilityRows}">
                                        <tr>
                                            <td>
                                                <strong>Bàn <c:out value="${row.tableNumber}"/></strong>
                                                <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${row.areaName}"/></div>
                                            </td>
                                            <td>
                                                <span class="badge ${row.status == 'AVAILABLE' ? 'badge-success' : (row.status == 'HOLD_TEMPORARY' ? 'badge-warning' : (row.status == 'BOOKED' ? 'badge-primary' : 'badge-neutral'))}">
                                                    ${row.status == 'AVAILABLE' ? 'Trống' : (row.status == 'HOLD_TEMPORARY' ? 'Đang giữ chỗ' : (row.status == 'BOOKED' ? 'Có đơn trùng giờ' : 'Bảo trì'))}
                                                </span>
                                                <c:if test="${not empty row.holdExpiresAt}">
                                                    <div class="text-muted" style="font-size: 0.72rem;">Hết giữ: <c:out value="${row.holdExpiresAt}"/></div>
                                                </c:if>
                                            </td>
                                            <td>
                                                <c:choose>
                                                <c:when test="${row.status == 'BOOKED'}">
                                                    <a class="btn btn-secondary btn-sm"
                                                       href="${ctx}/admin/checkin?date=<c:out value='${bookingDate}'/>">Xem trên sơ đồ check-in</a>
                                                </c:when>
                                                <c:otherwise>
                                                <form method="post" action="${ctx}/admin/slots" class="flex gap-sm">
                                                    <input type="hidden" name="action" value="updateAvailability">
                                                    <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                                    <input type="hidden" name="bookingDate" value="<c:out value='${bookingDate}'/>">
                                                    <input type="hidden" name="slotId" value="${selectedSlotId}">
                                                    <input type="hidden" name="tableId" value="${row.tableId}">
                                                    <select name="status" class="form-select" style="padding: 6px 10px; font-size: 0.82rem;">
                                                        <option value="AVAILABLE" ${row.status == 'AVAILABLE' ? 'selected' : ''}>Trống</option>
                                                        <option value="HOLD_TEMPORARY" ${row.status == 'HOLD_TEMPORARY' ? 'selected' : ''}>Giữ chỗ</option>
                                                        <option value="BLOCKED" ${row.status == 'BLOCKED' ? 'selected' : ''}>Bảo trì</option>
                                                    </select>
                                                    <button type="submit" class="btn btn-primary btn-sm">Lưu</button>
                                                </form>
                                                </c:otherwise>
                                                </c:choose>
                                            </td>
                                        </tr>
                                    </c:forEach>
                                </c:otherwise>
                            </c:choose>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </main>
</div>

<!-- Time Slot CRUD Modal -->
<div id="slotModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 480px;">
        <div class="modal-header">
            <h3 id="slotModalTitle" class="mb-0">Thêm khung giờ phục vụ</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/slots" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveSlot">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <input type="hidden" name="bookingDate" value="<c:out value='${bookingDate}'/>">
            <input type="hidden" id="mSlotId" name="slotId" value="0">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên khung giờ <span class="required">*</span></label>
                    <input id="mSlotName" name="slotName" type="text" class="form-control" data-rules="required" placeholder="VD: Bữa tối Ánh nến">
                </div>
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Giờ bắt đầu <span class="required">*</span></label>
                        <input id="mSlotStart" name="startTime" type="time" class="form-control" data-rules="required" value="18:00">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Giờ kết thúc <span class="required">*</span></label>
                        <input id="mSlotEnd" name="endTime" type="time" class="form-control" data-rules="required" value="20:00">
                    </div>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Phụ phí khung giờ (VNĐ)</label>
                    <input id="mSlotSurcharge" name="slotSurcharge" type="number" step="50000" min="0" class="form-control" value="0">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu khung giờ</button>
            </div>
        </form>
    </div>
</div>

<script>
function openSlotModal() {
    document.getElementById('slotModalTitle').textContent = 'Thêm Khung giờ phục vụ';
    document.getElementById('mSlotId').value = '0';
    document.getElementById('mSlotName').value = '';
    document.getElementById('mSlotStart').value = '18:00';
    document.getElementById('mSlotEnd').value = '20:00';
    document.getElementById('mSlotSurcharge').value = '0';
    App.openModal('slotModal');
}

function editSlotFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('slotModalTitle').textContent = 'Cập nhật Khung giờ #' + d.id;
    document.getElementById('mSlotId').value = d.id;
    document.getElementById('mSlotName').value = d.name || '';
    document.getElementById('mSlotStart').value = (d.start || '').substring(0, 5);
    document.getElementById('mSlotEnd').value = (d.end || '').substring(0, 5);
    document.getElementById('mSlotSurcharge').value = d.surcharge || '0';
    App.openModal('slotModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
