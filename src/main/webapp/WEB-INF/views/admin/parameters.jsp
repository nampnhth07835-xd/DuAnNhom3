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

        <c:if test="${not empty selectedRestaurantId}">
        <form method="post" action="${ctx}/admin/parameters" class="card">
            <input type="hidden" name="action" value="savePolicy">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <div class="card-header flex-between">
                <h3 class="mb-0"><i class="fa-solid fa-file-shield"></i> Chính sách cọc &amp; hủy</h3>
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
                <div class="form-group mb-0">
                    <label class="form-label">Điều khoản hiển thị cho khách</label>
                    <textarea class="form-control" name="policyTerms" rows="4"><c:out value="${policy.policyTerms}"/></textarea>
                </div>
            </div>
        </form>
        </c:if>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
