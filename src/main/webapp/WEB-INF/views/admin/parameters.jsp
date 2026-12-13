<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <c:if test="${not empty errorMessage}">
            <div class="card mb-3"><div class="card-body" style="color: var(--color-danger);"><c:out value="${errorMessage}"/></div></div>
        </c:if>

        <!-- Tham so he thong (bang, tu phan trang 10 dong) -->
        <form method="post" action="${ctx}/admin/parameters" class="card mb-3">
            <input type="hidden" name="action" value="saveParams">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <div class="card-header flex-between flex-wrap gap-sm">
                <h3 class="mb-0"><i class="fa-solid fa-sliders"></i> Tham số hệ thống</h3>
                <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-floppy-disk"></i> Lưu tham số</button>
            </div>
            <div class="table-responsive">
                <table class="data-table param-table">
                    <thead>
                        <tr><th style="width: 34%;">Tham số</th><th style="width: 220px;">Giá trị</th><th>Ghi chú</th></tr>
                    </thead>
                    <tbody>
                    <c:forEach var="g" items="${paramGroups}">
                        <c:forEach var="p" items="${g.value}">
                            <tr>
                                <td>
                                    <label class="param-name" for="param_${p.key}">
                                        <c:out value="${p.label}"/>
                                        <c:if test="${not empty p.hint}">
                                            <span title="<c:out value='${p.hint}'/>" style="cursor: help; color: var(--color-primary); margin-left: 4px;"><i class="fa-regular fa-circle-question"></i></span>
                                        </c:if>
                                    </label>
                                    <span class="param-group"><c:out value="${g.key}"/></span>
                                </td>
                                <td>
                                    <c:choose>
                                        <c:when test="${p.type == 'NUMBER'}">
                                            <input type="number" class="form-control" id="param_${p.key}" name="param_${p.key}"<c:if test="${fn:contains(p.label, '(đ)')}"> data-money step="1000"</c:if>
                                                   value="<c:out value='${p.value}'/>"
                                                   <c:if test="${p.min != null}">min="${p.min}"</c:if>
                                                   <c:if test="${p.max != null}">max="${p.max}"</c:if>>
                                        </c:when>
                                        <c:otherwise>
                                            <input type="text" class="form-control" id="param_${p.key}" name="param_${p.key}"
                                                   value="<c:out value='${p.value}'/>">
                                        </c:otherwise>
                                    </c:choose>
                                </td>
                                <td class="param-hint">
                                    <div class="text-muted" style="font-size: 0.82rem;">
                                        <c:if test="${p.min != null && p.max != null}">Giới hạn: ${p.min}–${p.max}</c:if>
                                        <c:if test="${p.min != null && p.max != null && not empty p.defaultValue}"> · </c:if>
                                        <c:if test="${not empty p.defaultValue}">Mặc định: <c:out value="${p.defaultValue}"/></c:if>
                                    </div>
                                </td>
                            </tr>
                        </c:forEach>
                    </c:forEach>
                    </tbody>
                </table>
            </div>
        </form>

        <!-- Chon nha hang -->
        <div class="card mb-3">
            <form method="get" action="${ctx}/admin/parameters" class="card-body flex-between flex-wrap gap-md">
                <div class="flex gap-sm" style="align-items: center;">
                    <label class="form-label mb-0" for="restaurantId">Nhà hàng áp dụng</label>
                    <select class="form-control" id="restaurantId" name="restaurantId" onchange="this.form.submit()">
                        <c:forEach var="r" items="${restaurants}">
                            <option value="${r.restaurantId}" ${r.restaurantId == selectedRestaurantId ? 'selected' : ''}><c:out value="${r.restaurantName}"/></option>
                        </c:forEach>
                    </select>
                </div>
                <a class="btn btn-ghost btn-sm" href="${ctx}/admin/slots?restaurantId=${selectedRestaurantId}">
                    <i class="fa-solid fa-calendar-days"></i> Lịch mở bàn theo ngày
                </a>
            </form>
        </div>

        <c:if test="${not empty selectedRestaurantId}">
        <div class="grid grid-2" style="align-items: start;">
            <!-- Chinh sach coc / huy -->
            <form method="post" action="${ctx}/admin/parameters" class="card">
                <input type="hidden" name="action" value="savePolicy">
                <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                <div class="card-header flex-between">
                    <h3 class="mb-0"><i class="fa-solid fa-file-shield"></i> Chính sách cọc & hủy</h3>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-floppy-disk"></i> Lưu</button>
                </div>
                <div class="card-body">
                    <div class="grid grid-2" style="gap: 12px;">
                        <div class="form-group">
                            <label class="form-label">Tỷ lệ cọc (%)</label>
                            <input type="number" step="0.01" min="0" max="100" class="form-control" name="depositRequirementPercent" value="${policy.depositRequirementPercent}">
                        </div>
                        <div class="form-group">
                            <label class="form-label">Hoàn tiền khi hủy đúng hạn (%)</label>
                            <input type="number" step="0.01" min="0" max="100" class="form-control" name="refundPercentage" value="${policy.refundPercentage}">
                        </div>
                        <div class="form-group">
                            <label class="form-label">Hủy trước tối thiểu (giờ)</label>
                            <input type="number" min="0" class="form-control" name="cancellationLeadHours" value="${policy.cancellationLeadHours}">
                        </div>
                        <div class="form-group">
                            <label class="form-label">Giữ bàn khi khách đến trễ (phút)</label>
                            <input type="number" min="0" class="form-control" name="maxHoldTimeMinutes" value="${policy.maxHoldTimeMinutes}">
                        </div>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Điều khoản hiển thị cho khách</label>
                        <textarea class="form-control" name="policyTerms" rows="4"><c:out value="${policy.policyTerms}"/></textarea>
                    </div>
                </div>
            </form>

            <!-- Khung gio phuc vu -->
            <div class="card">
                <div class="card-header flex-between">
                    <h3 class="mb-0"><i class="fa-solid fa-clock"></i> Khung giờ phục vụ</h3>
                    <button type="button" class="btn btn-ghost btn-sm" onclick="fillSlot()"><i class="fa-solid fa-plus"></i> Thêm mới</button>
                </div>
                <div class="table-responsive">
                    <table class="data-table">
                        <thead><tr><th>Tên ca</th><th>Giờ</th><th style="text-align:right;">Thao tác</th></tr></thead>
                        <tbody>
                        <c:forEach var="s" items="${timeSlots}">
                            <tr>
                                <td><strong><c:out value="${s.slotName}"/></strong></td>
                                <td><c:out value="${s.timeRangeLabel}"/></td>
                                <td style="text-align:right; white-space:nowrap;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${s.slotId}" data-name="<c:out value='${s.slotName}'/>"
                                            data-start="<c:out value='${s.startTime}'/>" data-end="<c:out value='${s.endTime}'/>"
                                            data-surcharge="${s.slotSurcharge}" onclick="fillSlot(this)">
                                        <i class="fa-solid fa-pen"></i>
                                    </button>
                                    <form method="post" action="${ctx}/admin/parameters" style="display:inline;" data-confirm="Xóa khung giờ này?">
                                        <input type="hidden" name="action" value="deleteSlot">
                                        <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                        <input type="hidden" name="slotId" value="${s.slotId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                    </form>
                                </td>
                            </tr>
                        </c:forEach>
                        <c:if test="${empty timeSlots}">
                            <tr><td colspan="3" class="text-muted">Chưa có khung giờ nào.</td></tr>
                        </c:if>
                        </tbody>
                    </table>
                </div>
                <form method="post" action="${ctx}/admin/parameters" class="card-body" id="slotForm" style="border-top: 1px solid var(--color-border, #eee);">
                    <input type="hidden" name="action" value="saveSlot">
                    <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                    <input type="hidden" name="slotId" id="slotId" value="0">
                    <h4 class="mb-2" id="slotFormTitle">Thêm khung giờ</h4>
                    <div class="grid grid-2" style="gap: 12px;">
                        <div class="form-group" style="grid-column: 1 / -1;">
                            <label class="form-label">Tên ca</label>
                            <input type="text" class="form-control" name="slotName" id="slotName" required maxlength="100">
                        </div>
                        <div class="form-group">
                            <label class="form-label">Bắt đầu</label>
                            <input type="time" class="form-control" name="startTime" id="slotStart" required>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Kết thúc</label>
                            <input type="time" class="form-control" name="endTime" id="slotEnd" required>
                        </div>
                    </div>
                    <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-floppy-disk"></i> Lưu khung giờ</button>
                </form>
            </div>
        </div>
        </c:if>
    </main>
</div>

<script>
function fillSlot(btn) {
    var d = btn ? btn.dataset : {};
    document.getElementById('slotId').value = d.id || 0;
    document.getElementById('slotName').value = d.name || '';
    document.getElementById('slotStart').value = (d.start || '').substring(0, 5);
    document.getElementById('slotEnd').value = (d.end || '').substring(0, 5);

    document.getElementById('slotFormTitle').textContent = btn ? 'Sửa khung giờ' : 'Thêm khung giờ';
    document.getElementById('slotName').focus();
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
