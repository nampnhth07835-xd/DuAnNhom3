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
        <div class="mb-3">
            <button type="button" class="btn btn-primary btn-sm" onclick="openScriptModal()">
                <i class="fa-solid fa-plus"></i> Tạo mẫu kịch bản bất ngờ
            </button>
        </div>

        <!-- 1. Surprise Scripts Catalog -->
        <div class="card mb-3">
            <div class="card-header"><h3 class="mb-0">Thư viện kịch bản bất ngờ</h3></div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page">
                    <thead>
                        <tr>
                            <th>Kịch bản</th>
                            <th>Loại</th>
                            <th>Hướng dẫn từng bước &amp; phối hợp nhân sự</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="sc" items="${scripts}">
                            <tr>
                                <td><strong><c:out value="${sc.scriptTitle}"/></strong></td>
                                <td><span class="badge badge-primary"><c:out value="${sc.scriptTypeLabel}"/></span></td>
                                <td style="font-size: 0.84rem;">
                                    <c:forEach var="st" items="${sc.steps}" varStatus="si">
                                        <div style="margin-bottom: 2px;"><strong style="color: var(--color-primary);">Bước ${si.count}:</strong> <c:out value="${st}"/></div>
                                    </c:forEach>
                                    <c:if test="${not empty sc.staffCoordinationNote}">
                                        <div class="text-muted mt-1"><i class="fa-solid fa-headset"></i> <c:out value="${sc.staffCoordinationNote}"/></div>
                                    </c:if>
                                </td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${sc.scriptId}" data-title="<c:out value='${sc.scriptTitle}'/>"
                                            data-type="<c:out value='${sc.scriptType}'/>"
                                            data-steps="<c:out value='${sc.stepByStepInstructions}'/>"
                                            data-note="<c:out value='${sc.staffCoordinationNote}'/>"
                                            onclick="editScriptFromBtn(this)"><i class="fa-solid fa-pen"></i></button>
                                    <form method="post" action="${ctx}/admin/surprises" style="display: inline;" data-confirm="Xóa kịch bản này?">
                                        <input type="hidden" name="action" value="deleteScript">
                                        <input type="hidden" name="scriptId" value="${sc.scriptId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                    </form>
                                </td>
                            </tr>
                        </c:forEach>
                    </tbody>
                </table>
            </div>
        </div>

        <!-- 2. Customer Surprise Executions Approval -->
        <div class="card">
            <div class="card-header"><h3 class="mb-0">Kế hoạch bất ngờ theo đơn đặt bàn</h3></div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page2">
                    <thead>
                        <tr>
                            <th>Booking</th>
                            <th>Kịch bản &amp; secret passcode</th>
                            <th>Nhạc / video</th>
                            <th>Chụp ảnh / quay phim</th>
                            <th>Trạng thái duyệt</th>
                            <th style="text-align: right;">Phê duyệt</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:forEach var="ex" items="${executions}">
                            <tr>
                                <td>
                                    <strong><c:choose><c:when test="${not empty ex.bookingCode}"><c:out value="${ex.bookingCode}"/></c:when><c:otherwise>#${ex.executionId}</c:otherwise></c:choose></strong>
                                    <div class="text-muted" style="font-size: 0.78rem;"><c:out value="${ex.bookerName}"/> · <c:out value="${ex.bookingDate}"/></div>
                                </td>
                                <td>
                                    <strong><c:out value="${not empty ex.scriptTitle ? ex.scriptTitle : 'Tự thiết kế'}"/></strong>
                                    <c:if test="${not empty ex.secretPasscode}">
                                        <div><span class="badge badge-primary">Passcode: <code><c:out value="${ex.secretPasscode}"/></code></span></div>
                                    </c:if>
                                </td>
                                <td style="font-size: 0.82rem;">
                                    <c:if test="${not empty ex.songTitle}">
                                        <div><i class="fa-solid fa-music"></i> <c:out value="${ex.songTitle}"/> (<c:out value="${ex.artistName}"/>)</div>
                                    </c:if>
                                    <c:if test="${ex.useProjector}"><span class="badge badge-info">Có máy chiếu</span></c:if>
                                    <c:if test="${not empty ex.playTimeSpot}"><div class="text-muted">Phát lúc: <c:out value="${ex.playTimeSpot}"/></div></c:if>
                                </td>
                                <td style="font-size: 0.82rem;">
                                    <c:choose>
                                        <c:when test="${not empty ex.photoServiceType}">
                                            <div><strong><c:out value="${CodeLabels.of(ex.photoServiceType)}"/></strong> (${ex.photoDurationMinutes}p)</div>
                                            <div><fmt:formatNumber value="${ex.photographyFee}" type="number" groupingUsed="true"/> đ</div>
                                        </c:when>
                                        <c:otherwise>—</c:otherwise>
                                    </c:choose>
                                </td>
                                <td>
                                    <span class="badge ${ex.approvedByRestaurant ? 'badge-success' : 'badge-warning'}">
                                        ${ex.approvedByRestaurant ? 'ĐÃ DUYỆT' : 'CHỜ DUYỆT'}
                                    </span>
                                    <%-- Tien do thuc hien tai ban (tu dong theo don): Cho lam -> Dang lam -> Da xong --%>
                                    <c:if test="${not empty ex.progressStatus}">
                                        <div class="mt-1" style="white-space: nowrap;">
                                            <c:set var="progress" value="${ex.progressStatus}"/>
                                            <%@ include file="/WEB-INF/views/son/progress-badge.jspf" %>
                                        </div>
                                    </c:if>
                                </td>
                                <td style="text-align: right;">
                                    <form method="post" action="${ctx}/admin/surprises">
                                        <input type="hidden" name="action" value="approveExecution">
                                        <input type="hidden" name="executionId" value="${ex.executionId}">
                                        <input type="hidden" name="approved" value="${ex.approvedByRestaurant ? '0' : '1'}">
                                        <button type="submit" class="btn btn-sm ${ex.approvedByRestaurant ? 'btn-ghost' : 'btn-success'}">
                                            ${ex.approvedByRestaurant ? 'Hủy duyệt' : 'Phê duyệt'}
                                        </button>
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

<!-- Surprise Script Modal -->
<div id="scriptModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="scriptModalTitle" class="mb-0">Tạo mẫu kịch bản bất ngờ</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/surprises" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveScript">
            <input type="hidden" id="mScriptId" name="scriptId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Tên kịch bản <span class="required">*</span></label>
                        <input id="mScriptTitle" name="scriptTitle" type="text" class="form-control" data-rules="required">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Loại kịch bản</label>
                        <select id="mScriptType" name="scriptType" class="form-select">
                            <option value="PROPOSAL">Cầu hôn</option>
                            <option value="CONFESSION">Tỏ tình</option>
                            <option value="SURPRISE_PARTY">Kỷ niệm bất ngờ</option>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Hướng dẫn thực hiện từng bước <span class="required">*</span></label>
                    <textarea id="mScriptSteps" name="stepByStepInstructions" rows="4" class="form-textarea" data-rules="required" placeholder="Mỗi bước một dòng, VD:&#10;Tắt đèn chính, bật nhạc&#10;Mang nhẫn và hoa ra bàn&#10;Phát video kỷ niệm"></textarea>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Ghi chú phối hợp nhân sự</label>
                    <textarea id="mScriptNote" name="staffCoordinationNote" rows="2" class="form-textarea"></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu kịch bản</button>
            </div>
        </form>
    </div>
</div>

<script>
function openScriptModal() {
    document.getElementById('scriptModalTitle').textContent = 'Tạo mẫu Kịch bản Bất ngờ';
    document.getElementById('mScriptId').value = '0';
    document.getElementById('mScriptTitle').value = '';
    document.getElementById('mScriptType').value = 'PROPOSAL';
    document.getElementById('mScriptSteps').value = '';
    document.getElementById('mScriptNote').value = '';
    App.openModal('scriptModal');
}
function editScriptFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('scriptModalTitle').textContent = 'Cập nhật Kịch bản #' + d.id;
    document.getElementById('mScriptId').value = d.id;
    document.getElementById('mScriptTitle').value = d.title || '';
    document.getElementById('mScriptType').value = d.type || 'PROPOSAL';
    document.getElementById('mScriptSteps').value = d.steps || '';
    document.getElementById('mScriptNote').value = d.note || '';
    App.openModal('scriptModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
