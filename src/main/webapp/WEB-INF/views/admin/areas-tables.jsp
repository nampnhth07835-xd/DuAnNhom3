<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <%-- Thanh tieu de: nha hang + thao tac nhanh --%>
        <div class="card mb-3">
            <div class="card-body flex-between flex-wrap gap-md">
                <div class="flex flex-wrap gap-sm" style="align-items: center;">
                    <span class="badge badge-primary"><i class="fa-solid fa-store"></i> <c:choose><c:when test="${not empty restaurants}"><c:out value="${restaurants[0].restaurantName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose></span>
                    <span class="badge badge-neutral" id="spFloorCount">0 tầng</span>
                    <span class="badge badge-neutral">${fn:length(areas)} khu vực</span>
                    <span class="badge badge-neutral">${fn:length(tables)} bàn</span>
                </div>
                <div class="flex flex-wrap gap-sm">
                    <button type="button" class="btn btn-outline btn-sm" onclick="openAreaModal()"><i class="fa-solid fa-layer-group"></i> Thêm khu vực</button>
                    <button type="button" class="btn btn-primary btn-sm" onclick="openTableModal()"><i class="fa-solid fa-plus"></i> Thêm bàn</button>
                </div>
            </div>
        </div>

        <%-- Hai man rieng: Danh sach ban / Tang & khu vuc (khong con hien chung mot man) --%>
        <div class="sp-tabs" role="tablist" aria-label="Chọn màn hình">
            <button type="button" class="sp-tab" role="tab" data-sp-tab="tables" onclick="switchSpaceTab('tables')"><i class="fa-solid fa-chair"></i> Danh sách bàn <span class="sp-tab-n">${fn:length(tables)}</span></button>
            <button type="button" class="sp-tab" role="tab" data-sp-tab="areas" onclick="switchSpaceTab('areas')"><i class="fa-solid fa-layer-group"></i> Tầng &amp; khu vực <span class="sp-tab-n">${fn:length(areas)}</span></button>
        </div>
        <script>
        function switchSpaceTab(view) {
            if (view !== 'areas') view = 'tables';
            document.querySelectorAll('.sp-tab').forEach(function (b) {
                var on = b.getAttribute('data-sp-tab') === view;
                b.classList.toggle('active', on);
                b.setAttribute('aria-selected', on ? 'true' : 'false');
            });
            var areaCard = document.getElementById('spSectionAreas');
            var tableCard = document.getElementById('spSectionTables');
            if (areaCard) areaCard.hidden = view !== 'areas';
            if (tableCard) tableCard.hidden = view !== 'tables';
            document.querySelectorAll('input[name=returnTab]').forEach(function (i) { i.value = view; });
            try { sessionStorage.setItem('spActiveTab', view); } catch (e) { /* bo qua */ }
        }
        </script>

        <%-- ================= 1. TANG & KHU VUC ================= --%>
        <div class="card mb-3" id="spSectionAreas">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-layer-group"></i> Tầng &amp; khu vực</h3>
                <span class="text-muted" style="font-size: 0.82rem;">Ảnh không gian hiển thị cho khách ở trang đặt bàn</span>
            </div>
            <div class="card-body" id="spAreaFloors">
                <c:if test="${empty areas}">
                    <p class="text-muted mb-0">Chưa có khu vực nào. Bấm <strong>Thêm khu vực</strong> để tạo tầng / khu vực đầu tiên.</p>
                </c:if>
                <div class="sp-area-grid" id="spAreaPool">
                    <c:forEach var="a" items="${areas}">
                        <div class="sp-area-card" data-floor="${a.floorNumber}" data-floor-name="<c:out value='${a.floorName}'/>">
                            <div class="sp-area-pic">
                                <c:choose>
                                    <c:when test="${not empty a.coverImageUrl}">
                                        <img src="${fn:startsWith(a.coverImageUrl, 'http') ? '' : ctx}<c:out value='${a.coverImageUrl}'/>" alt="<c:out value='${a.areaName}'/>" loading="lazy" onerror="this.remove();">
                                    </c:when>
                                    <c:otherwise><i class="fa-regular fa-image"></i></c:otherwise>
                                </c:choose>
                                <span class="badge ${a.privacyLevel == 'EXCLUSIVE_PRIVATE' ? 'badge-primary' : (a.privacyLevel == 'HIGH' ? 'badge-gold' : 'badge-neutral')} sp-area-privacy"><c:out value="${a.privacyLabel}"/></span>
                            </div>
                            <div class="sp-area-body">
                                <div class="flex-between" style="gap: 6px;">
                                    <strong><c:out value="${a.areaName}"/></strong>
                                    <span class="text-muted" style="font-size: 0.78rem; white-space: nowrap;">${a.tableCount} bàn</span>
                                </div>
                                <div class="sp-area-desc"><c:out value="${empty a.description ? 'Chưa có mô tả.' : a.description}"/></div>
                                <div class="flex gap-sm" style="justify-content: flex-end;">
                                    <button type="button" class="btn btn-ghost btn-sm"
                                            data-id="${a.areaId}"
                                            data-name="<c:out value='${a.areaName}'/>"
                                            data-privacy="<c:out value='${a.privacyLevel}'/>"
                                            data-desc="<c:out value='${a.description}'/>"
                                            data-floor="${a.floorNumber}"
                                            data-floor-name="<c:out value='${a.floorName}'/>"
                                            data-cover="<c:out value='${a.coverImageUrl}'/>"
                                            data-color="<c:out value='${a.colorTheme}'/>"
                                            data-pos-x="${a.posX}" data-pos-y="${a.posY}" data-width="${a.width}" data-height="${a.height}"
                                            onclick="editAreaFromBtn(this)"><i class="fa-solid fa-pen"></i> Sửa</button>
                                    <form method="post" action="${ctx}/admin/areas" style="display: inline;" data-confirm="Xóa khu vực <c:out value='${a.areaName}'/>? Chỉ xóa được khi khu vực chưa có đơn đặt bàn.">
                                        <input type="hidden" name="action" value="deleteArea">
                                        <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                        <input type="hidden" name="areaId" value="${a.areaId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" ${a.lockedByBooking ? 'disabled title="Khu vực đang có đơn đặt bàn"' : ''}><i class="fa-solid fa-trash"></i></button>
                                    </form>
                                </div>
                            </div>
                        </div>
                    </c:forEach>
                </div>
            </div>
        </div>

        <%-- ================= 2. BAN THEO TANG & KHU VUC ================= --%>
        <div class="card" id="spSectionTables">
            <div class="card-header">
                <h3 class="mb-0"><i class="fa-solid fa-chair"></i> Bàn theo tầng &amp; khu vực</h3>
                <span class="text-muted" style="font-size: 0.82rem;" id="spTableCount"></span>
            </div>
            <div class="card-body sp-filters">
                <select id="spFloor" class="form-select" aria-label="Lọc tầng"><option value="">Tất cả tầng</option></select>
                <select id="spArea" class="form-select" aria-label="Lọc khu vực">
                    <option value="">Tất cả khu vực</option>
                    <c:forEach var="a" items="${areas}"><option value="${a.areaId}" data-floor="${a.floorNumber}"><c:out value="${a.areaName}"/></option></c:forEach>
                </select>
                <select id="spStatus" class="form-select" aria-label="Lọc trạng thái">
                    <option value="">Mọi trạng thái</option>
                    <option value="AVAILABLE">Đang hoạt động</option>
                    <option value="MAINTENANCE">Khóa bảo trì</option>
                </select>
                <input id="spSearch" type="search" class="form-control" placeholder="Tìm số bàn, mô tả góc nhìn...">
            </div>
            <div class="table-responsive">
                <table class="data-table" data-pager="page" id="spTable">
                    <thead>
                        <tr>
                            <th>Bàn</th>
                            <th>Tầng / khu vực</th>
                            <th>Sức chứa</th>
                            <th>Phụ phí</th>
                            <th>Tiêu chí hẹn hò</th>
                            <th>Ảnh góc ngồi</th>
                            <th>Trạng thái</th>
                            <th style="text-align: right;">Thao tác</th>
                        </tr>
                    </thead>
                    <tbody id="spTableBody">
                        <c:if test="${empty tables}">
                            <tr><td colspan="8" class="text-center text-muted" style="padding: 24px;">Chưa có bàn nào.</td></tr>
                        </c:if>
                        <c:forEach var="t" items="${tables}">
                            <tr class="sp-row" data-floor="${t.floorNumber}" data-area="${t.areaId}" data-status="${t.status == 'AVAILABLE' ? 'AVAILABLE' : 'MAINTENANCE'}"
                                data-search="<c:out value='${fn:toLowerCase(t.tableNumber)} ${fn:toLowerCase(t.viewDescription)} ${fn:toLowerCase(t.areaName)}'/>">
                                <td>
                                    <div class="flex gap-sm" style="align-items: center;">
                                        <div class="sp-thumb">
                                            <c:choose>
                                                <c:when test="${not empty t.primaryPhotoUrl}"><img src="${fn:startsWith(t.primaryPhotoUrl, 'http') ? '' : ctx}<c:out value='${t.primaryPhotoUrl}'/>" alt="" loading="lazy" onerror="this.remove();"></c:when>
                                                <c:otherwise><i class="fa-solid fa-chair"></i></c:otherwise>
                                            </c:choose>
                                        </div>
                                        <div>
                                            <strong><c:out value="${t.tableNumber}"/></strong>
                                            <c:if test="${not empty t.viewDescription}"><div class="cell-sub" style="max-width: 220px;"><c:out value="${t.viewDescription}"/></div></c:if>
                                        </div>
                                    </div>
                                </td>
                                <td><div class="cell-title"><c:out value="${t.floorName}"/></div><div class="cell-sub"><c:out value="${t.areaName}"/></div></td>
                                <td>${t.capacity} người</td>
                                <td><c:choose><c:when test="${t.surcharge > 0}"><fmt:formatNumber value="${t.surcharge}" type="number" groupingUsed="true"/> đ</c:when><c:otherwise><span class="text-muted">Miễn phí</span></c:otherwise></c:choose></td>
                                <td>
                                    <div class="flex flex-wrap gap-sm" style="font-size: 0.76rem;">
                                        <c:if test="${t.windowSide}"><span class="badge badge-info">Cửa sổ</span></c:if>
                                        <c:if test="${t.hasCityView}"><span class="badge badge-gold">View phố</span></c:if>
                                        <c:if test="${t.hasCurtainDivider}"><span class="badge badge-primary">Rèm ngăn</span></c:if>
                                        <c:if test="${t.quietZone}"><span class="badge badge-success">Yên tĩnh</span></c:if>
                                    </div>
                                </td>
                                <td>
                                    <div class="flex flex-wrap gap-sm" style="align-items: center;">
                                        <c:forEach var="ph" items="${t.photos}">
                                            <form method="post" action="${ctx}/admin/areas" class="sp-photo" data-confirm="Xóa ảnh này của bàn <c:out value='${t.tableNumber}'/>?">
                                                <input type="hidden" name="action" value="deleteTablePhoto">
                                                <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                                <input type="hidden" name="photoId" value="${ph.photoId}">
                                                <img src="${fn:startsWith(ph.photoUrl, 'http') ? '' : ctx}<c:out value='${ph.photoUrl}'/>" alt="" loading="lazy" onerror="this.style.visibility='hidden';">
                                                <button type="submit" title="Xóa ảnh">&times;</button>
                                            </form>
                                        </c:forEach>
                                        <button type="button" class="btn btn-ghost btn-sm" title="Thêm, đổi hoặc xóa ảnh của bàn" onclick="editTableFromBtn(document.getElementById('spEdit${t.tableId}'), true)">
                                            <i class="fa-solid fa-camera"></i> Sửa ảnh
                                        </button>
                                    </div>
                                </td>
                                <td>
                                    <form method="post" action="${ctx}/admin/areas" enctype="multipart/form-data"
                                          data-confirm="${t.status == 'AVAILABLE' ? 'Khóa bảo trì' : 'Mở lại'} bàn <c:out value='${t.tableNumber}'/>?">
                                        <input type="hidden" name="action" value="saveTable">
                                        <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                        <input type="hidden" name="tableId" value="${t.tableId}">
                                        <input type="hidden" name="areaId" value="${t.areaId}">
                                        <input type="hidden" name="tableNumber" value="<c:out value='${t.tableNumber}'/>">
                                        <input type="hidden" name="capacity" value="${t.capacity}">
                                        <input type="hidden" name="surcharge" value="${t.surcharge}">
                                        <input type="hidden" name="shapeType" value="<c:out value='${t.shapeType}'/>">
                                        <input type="hidden" name="viewDescription" value="<c:out value='${t.viewDescription}'/>">
                                        <c:if test="${t.windowSide}"><input type="hidden" name="windowSide" value="1"></c:if>
                                        <c:if test="${t.hasCityView}"><input type="hidden" name="hasCityView" value="1"></c:if>
                                        <c:if test="${t.hasCurtainDivider}"><input type="hidden" name="hasCurtainDivider" value="1"></c:if>
                                        <c:if test="${t.quietZone}"><input type="hidden" name="quietZone" value="1"></c:if>
                                        <input type="hidden" name="status" value="${t.status == 'AVAILABLE' ? 'MAINTENANCE' : 'AVAILABLE'}">
                                        <span class="badge ${t.status == 'AVAILABLE' ? 'badge-success' : 'badge-warning'}">${t.status == 'AVAILABLE' ? 'Hoạt động' : 'Bảo trì'}</span>
                                        <button type="submit" class="btn btn-ghost btn-sm" title="${t.status == 'AVAILABLE' ? 'Khóa bảo trì' : 'Mở lại bàn'}">
                                            <i class="fa-solid ${t.status == 'AVAILABLE' ? 'fa-lock' : 'fa-lock-open'}"></i>
                                        </button>
                                    </form>
                                </td>
                                <td style="text-align: right; white-space: nowrap;">
                                    <c:set var="spPhotoData" value=""/>
                                    <c:forEach var="ph" items="${t.photos}" varStatus="phs">
                                        <c:set var="spPhotoData" value="${spPhotoData}${phs.first ? '' : '||'}${ph.photoId}|${ph.photoUrl}"/>
                                    </c:forEach>
                                    <button type="button" class="btn btn-ghost btn-sm" id="spEdit${t.tableId}" title="Sửa bàn"
                                            data-id="${t.tableId}"
                                            data-photos="<c:out value='${spPhotoData}'/>"
                                            data-area-id="${t.areaId}"
                                            data-number="<c:out value='${t.tableNumber}'/>"
                                            data-capacity="${t.capacity}"
                                            data-shape="<c:out value='${t.shapeType}'/>"
                                            data-view-desc="<c:out value='${t.viewDescription}'/>"
                                            data-window="${t.windowSide}"
                                            data-city="${t.hasCityView}"
                                            data-curtain="${t.hasCurtainDivider}"
                                            data-quiet="${t.quietZone}"
                                            data-surcharge="${t.surcharge}"
                                            data-status="<c:out value='${t.status}'/>"
                                            onclick="editTableFromBtn(this)">
                                        <i class="fa-solid fa-pen"></i>
                                    </button>
                                    <form method="post" action="${ctx}/admin/areas" style="display: inline;" data-confirm="Xóa bàn <c:out value='${t.tableNumber}'/>? Bàn đã có đơn đặt sẽ không xóa được.">
                                        <input type="hidden" name="action" value="deleteTable">
                                        <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                        <input type="hidden" name="tableId" value="${t.tableId}">
                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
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

<%-- Modal khu vuc --%>
<div id="areaModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 620px;">
        <div class="modal-header">
            <h3 id="areaModalTitle" class="mb-0">Thêm khu vực</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/areas" enctype="multipart/form-data" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveArea">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <input type="hidden" id="mAreaId" name="areaId" value="0">
            <%-- Giu nguyen du lieu vi tri cu (khong con dung so do SVG) --%>
            <input type="hidden" id="mAreaPosX" name="posX" value="60">
            <input type="hidden" id="mAreaPosY" name="posY" value="60">
            <input type="hidden" id="mAreaW" name="width" value="420">
            <input type="hidden" id="mAreaH" name="height" value="260">
            <input type="hidden" id="mAreaColor" name="colorTheme" value="#FCE4EC">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label" for="mAreaFloorPreset">Chọn tầng</label>
                    <select id="mAreaFloorPreset" class="form-select">
                        <option value="__new__">+ Tạo tầng mới / Tự nhập...</option>
                    </select>
                </div>
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label" for="mAreaFloor">Tầng số <span class="required">*</span></label>
                        <input id="mAreaFloor" name="floorNumber" type="number" min="1" max="20" class="form-control" value="1">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="mAreaFloorName">Tên tầng</label>
                        <input id="mAreaFloorName" name="floorName" type="text" maxlength="50" class="form-control" placeholder="VD: Tầng trệt, Tầng thượng...">
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label" for="mAreaName">Tên khu vực <span class="required">*</span></label>
                    <input id="mAreaName" name="areaName" type="text" class="form-control" data-rules="required" placeholder="VD: Phòng VIP Hoa Hồng, Ban công...">
                </div>
                <div class="form-group">
                    <label class="form-label" for="mAreaPrivacy">Mức độ riêng tư</label>
                    <select id="mAreaPrivacy" name="privacyLevel" class="form-select">
                        <option value="STANDARD">Tiêu chuẩn</option>
                        <option value="HIGH">Góc riêng tư</option>
                        <option value="EXCLUSIVE_PRIVATE">Phòng riêng</option>
                    </select>
                </div>
                <div class="form-group">
                    <label class="form-label" for="mAreaDesc">Mô tả không gian</label>
                    <textarea id="mAreaDesc" name="description" rows="2" class="form-textarea" placeholder="VD: Ban công ngoài trời, view hồ, nến và hoa tươi..."></textarea>
                </div>
                <div class="form-group">
                    <label class="form-label">Ảnh không gian khu vực</label>
                    <div class="sp-cover-edit">
                        <div class="sp-cover-preview" id="mAreaCoverPreview"><i class="fa-regular fa-image"></i></div>
                        <div style="display: grid; gap: 6px;">
                            <input name="coverImageFile" type="file" accept="image/*" class="form-control" style="padding: 7px;" id="mAreaCoverFile">
                            <input id="mAreaCoverUrl" name="coverImageUrl" type="text" class="form-control" placeholder="hoặc dán URL ảnh (https://... hoặc /uploads/...)">
                            <label style="font-size: 0.82rem;"><input type="checkbox" name="removeCover" value="1" id="mAreaRemoveCover"> Xóa ảnh hiện tại</label>
                        </div>
                    </div>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary">Lưu khu vực</button>
            </div>
        </form>
    </div>
</div>

<%-- Modal ban --%>
<div id="tableModal" class="modal-backdrop" data-form-page>
    <div class="modal-dialog" style="max-width: 620px;">
        <div class="modal-header">
            <h3 id="tableModalTitle" class="mb-0">Thêm bàn mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/areas" enctype="multipart/form-data" data-validate="true" novalidate id="mTableForm">
            <input type="hidden" name="action" value="saveTable">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <input type="hidden" id="mTableId" name="tableId" value="0">
            <input type="hidden" id="mTableShape" name="shapeType" value="ROUND">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label" for="mTableArea">Tầng / khu vực <span class="required">*</span></label>
                        <select id="mTableArea" name="areaId" class="form-select" data-rules="required">
                            <option value="">-- Chọn khu vực --</option>
                            <c:forEach var="a" items="${areas}">
                                <option value="${a.areaId}" data-floor="${a.floorNumber}" data-floor-name="<c:out value='${a.floorName}'/>"><c:out value="${a.areaName}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="mTableNumber">Số bàn <span class="required">*</span></label>
                        <input id="mTableNumber" name="tableNumber" type="text" class="form-control" data-rules="required" placeholder="VD: VIP-01">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="mTableCapacity">Sức chứa (người)</label>
                        <input id="mTableCapacity" name="capacity" type="number" min="1" max="20" class="form-control" value="2">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="mTableSurcharge">Phụ phí bàn (đ)</label>
                        <input id="mTableSurcharge" name="surcharge" type="number" step="10000" min="0" max="10000000" class="form-control" value="0" title="Tối đa 10.000.000 đ">
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="mTableStatus">Trạng thái</label>
                        <select id="mTableStatus" name="status" class="form-select">
                            <option value="AVAILABLE">Đang hoạt động</option>
                            <option value="MAINTENANCE">Khóa bảo trì</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label" for="mTableViewDesc">Mô tả góc nhìn</label>
                        <input id="mTableViewDesc" name="viewDescription" type="text" class="form-control" placeholder="VD: Góc cửa sổ ngắm phố đêm...">
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Tiêu chí hẹn hò</label>
                    <div class="flex flex-wrap gap-md" style="font-size: 0.9rem;">
                        <label><input type="checkbox" id="mWindow" name="windowSide" value="1"> Cạnh cửa sổ</label>
                        <label><input type="checkbox" id="mCity" name="hasCityView" value="1"> View thành phố</label>
                        <label><input type="checkbox" id="mCurtain" name="hasCurtainDivider" value="1"> Rèm / vách ngăn</label>
                        <label><input type="checkbox" id="mQuiet" name="quietZone" value="1"> Yên tĩnh</label>
                    </div>
                </div>
                <div class="form-group" id="mTablePhotoGroup">
                    <label class="form-label">Ảnh góc ngồi</label>
                    <input name="tablePhotoFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                    <input name="photoUrl" type="text" class="form-control mt-1" placeholder="hoặc URL ảnh">
                </div>
            </div>
        </form>

        <%-- Anh goc ngoi cua ban dang sua: doi tung anh, dat anh chinh, xoa, them anh (khong can xoa roi them lai) --%>
        <div class="sp-photo-manager" id="mTablePhotoManager" hidden>
            <div class="sp-pm-head">
                <h4 class="mb-0"><i class="fa-solid fa-images"></i> Ảnh góc ngồi của bàn</h4>
                <span class="text-muted" style="font-size: 0.82rem;">Ảnh đầu tiên là ảnh chính, khách thấy ở trang đặt bàn. Bấm "Đổi ảnh" để thay ảnh, không cần xóa đi thêm lại.</span>
            </div>
            <div class="sp-pm-grid" id="mTablePhotoList"></div>
            <form method="post" action="${ctx}/admin/areas" enctype="multipart/form-data" class="sp-pm-add" id="mTablePhotoAdd">
                <input type="hidden" name="action" value="addTablePhoto">
                <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                <input type="hidden" name="tableId" value="">
                <input type="hidden" name="returnEdit" value="">
                <div class="form-group mb-0" style="min-width: 0;">
                    <label class="form-label">Thêm ảnh mới</label>
                    <input name="tablePhotoFile" type="file" accept="image/*" class="form-control">
                </div>
                <div class="form-group mb-0" style="min-width: 0;">
                    <label class="form-label">hoặc URL ảnh</label>
                    <input name="photoUrl" type="text" class="form-control" placeholder="/uploads/tables/vip01.jpg">
                </div>
                <div class="sp-pm-add-act">
                    <button type="submit" class="btn btn-outline"><i class="fa-solid fa-plus"></i> Thêm ảnh</button>
                </div>
            </form>
        </div>
        <%-- Footer dat sau khu anh de nut Luu luon o cuoi modal --%>
        <div class="modal-footer">
            <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
            <button type="submit" form="mTableForm" class="btn btn-primary">Lưu bàn</button>
        </div>
    </div>
</div>

<%-- Form an dung chung cho thao tac tren tung anh (doi / dat anh chinh / xoa) --%>
<form method="post" action="${ctx}/admin/areas" enctype="multipart/form-data" id="mPhotoActionForm" hidden>
    <input type="hidden" name="action" value="">
    <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
    <input type="hidden" name="photoId" value="">
    <input type="hidden" name="returnEdit" value="">
</form>

<style>
    .sp-floor-block { margin-bottom: 16px; }
    .sp-floor-block:last-child { margin-bottom: 0; }
    .sp-floor-title { display: flex; align-items: center; gap: 8px; font-weight: 800; color: var(--color-primary); margin-bottom: 8px; }
    .sp-area-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(240px, 1fr)); gap: 12px; }
    .sp-area-card { border: 1px solid var(--color-border); border-radius: 12px; overflow: hidden; background: #FFF; display: flex; flex-direction: column; }
    .sp-area-pic { position: relative; height: 120px; background: linear-gradient(135deg, #F7E6EC, #FBF3EC); display: grid; place-items: center; color: #C9A3B0; font-size: 1.8rem; }
    .sp-area-pic img { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
    .sp-area-privacy { position: absolute; left: 8px; top: 8px; }
    .sp-area-body { padding: 10px 12px; display: grid; gap: 6px; font-size: 0.88rem; }
    .sp-area-desc { color: var(--color-text-muted); font-size: 0.8rem; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden; min-height: 2.2em; }
    .sp-filters { display: grid; grid-template-columns: repeat(3, minmax(150px, 200px)) minmax(200px, 1fr); gap: 8px; padding-top: 0; }
    .sp-thumb { width: 46px; height: 46px; border-radius: 8px; overflow: hidden; background: #F7EEF1; display: grid; place-items: center; color: #C9A3B0; flex: 0 0 46px; }
    .sp-thumb img { width: 100%; height: 100%; object-fit: cover; }
    .sp-photo { position: relative; display: inline-block; width: 40px; height: 40px; border-radius: 6px; overflow: hidden; background: #F7EEF1; margin: 0; }
    .sp-photo img { width: 100%; height: 100%; object-fit: cover; }
    .sp-photo button { position: absolute; top: 0; right: 0; border: 0; background: rgba(185, 28, 28, .85); color: #FFF; width: 16px; height: 16px; line-height: 14px; font-size: 12px; padding: 0; cursor: pointer; border-radius: 0 0 0 6px; }
    .sp-cover-edit { display: grid; grid-template-columns: 120px minmax(0, 1fr); gap: 10px; align-items: start; }
    .sp-cover-preview { height: 90px; border-radius: 10px; overflow: hidden; background: #F7EEF1; display: grid; place-items: center; color: #C9A3B0; font-size: 1.6rem; }
    .sp-cover-preview img { width: 100%; height: 100%; object-fit: cover; }
    @media (max-width: 900px) { .sp-filters { grid-template-columns: 1fr 1fr; } }
    .sp-tabs { display: flex; gap: 6px; flex-wrap: wrap; margin: 0 0 14px; padding: 6px; background: #FFF; border: 1px solid var(--color-border); border-radius: 14px; }
    .sp-tab { flex: 1 1 200px; display: inline-flex; align-items: center; justify-content: center; gap: 8px; padding: 10px 14px; border: 0; border-radius: 10px; background: transparent; color: var(--color-text-muted); font-weight: 700; font-size: 0.95rem; cursor: pointer; }
    .sp-tab:hover { background: var(--color-primary-soft, #FBEFF3); color: var(--color-primary); }
    .sp-tab.active { background: var(--color-primary); color: #FFF; box-shadow: 0 4px 12px rgba(123, 30, 59, .22); }
    .sp-tab-n { min-width: 24px; padding: 1px 8px; border-radius: 999px; background: rgba(0, 0, 0, .07); font-size: 0.8rem; }
    .sp-tab.active .sp-tab-n { background: rgba(255, 255, 255, .22); }
    #spSectionAreas[hidden], #spSectionTables[hidden] { display: none !important; }
    .sp-photo-manager { border-top: 1px solid var(--color-border); padding: 18px 24px 22px; display: grid; gap: 12px; }
    .sp-photo-manager[hidden] { display: none; }
    .sp-pm-head { display: grid; gap: 4px; }
    .sp-pm-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(170px, 1fr)); gap: 12px; }
    .sp-pm-item { border: 1px solid var(--color-border); border-radius: 12px; overflow: hidden; background: #FFF; display: grid; }
    .sp-pm-item.primary { border-color: var(--color-primary); box-shadow: 0 0 0 2px var(--color-primary-soft, #FBEFF3); }
    .sp-pm-pic { position: relative; height: 120px; background: #F7EEF1; display: grid; place-items: center; color: #C9A3B0; }
    .sp-pm-pic img { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
    .sp-pm-pic .badge { position: absolute; left: 8px; top: 8px; }
    .sp-pm-actions { display: flex; flex-wrap: wrap; gap: 4px; padding: 8px; }
    .sp-pm-actions form { margin: 0; }
    .sp-pm-actions .btn { padding: 4px 8px; font-size: 0.78rem; }
    .sp-pm-empty { padding: 14px; border: 1px dashed var(--color-border); border-radius: 12px; color: var(--color-text-muted); font-size: 0.86rem; text-align: center; }
    .sp-pm-add { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr) auto; gap: 10px; align-items: end; }
    .sp-pm-add .form-control { height: 42px; padding: 7px 10px; box-sizing: border-box; }
    .sp-pm-add-act { display: flex; align-items: flex-end; }
    .sp-pm-add-act .btn { height: 42px; min-height: 42px; white-space: nowrap; }
    @media (max-width: 700px) { .sp-pm-add { grid-template-columns: 1fr; } .sp-pm-add-act .btn { width: 100%; } }
</style>

<script>
const SP_CTX = '${ctx}';
function spImg(url) { return !url ? '' : (/^(https?:)?\/\//.test(url) ? url : SP_CTX + url); }

/* ---------- Gom the khu vuc theo tang ---------- */
(function () {
    const pool = document.getElementById('spAreaPool');
    const host = document.getElementById('spAreaFloors');
    const cards = Array.from(pool.querySelectorAll('.sp-area-card'));
    const floors = {};
    cards.forEach(c => {
        const f = parseInt(c.dataset.floor || '1', 10) || 1;
        if (!floors[f]) floors[f] = { name: c.dataset.floorName || ('Tầng ' + f), cards: [] };
        floors[f].cards.push(c);
    });
    const keys = Object.keys(floors).map(Number).sort((a, b) => a - b);
    document.getElementById('spFloorCount').textContent = keys.length + ' tầng';
    const floorPreset = document.getElementById('mAreaFloorPreset');
    const floorSel = document.getElementById('spFloor');
    window.__spFloorsMap = floors;
    window.__spFloorKeys = keys;
    keys.forEach(f => {
        const block = document.createElement('div');
        block.className = 'sp-floor-block';
        const title = document.createElement('div');
        title.className = 'sp-floor-title';
        title.innerHTML = '<i class="fa-solid fa-building"></i> ';
        title.appendChild(document.createTextNode(floors[f].name + ' · ' + floors[f].cards.length + ' khu vực'));
        block.appendChild(title);
        const grid = document.createElement('div');
        grid.className = 'sp-area-grid';
        floors[f].cards.forEach(c => grid.appendChild(c));
        block.appendChild(grid);
        host.appendChild(block);
        if (floorPreset) {
            const po = document.createElement('option');
            po.value = String(f);
            const rawName = floors[f].name && floors[f].name !== ('Tầng ' + f) ? floors[f].name : '';
            po.dataset.rawName = rawName;
            po.textContent = rawName ? ('Tầng ' + f + ' — ' + rawName) : ('Tầng ' + f);
            floorPreset.insertBefore(po, floorPreset.lastElementChild);
        }
        const fo = document.createElement('option');
        fo.value = String(f);
        fo.textContent = floors[f].name;
        floorSel.appendChild(fo);
    });
    pool.remove();

    // O chon khu vuc trong modal ban: nhom theo tang (Tang -> Khu vuc)
    const areaSel = document.getElementById('mTableArea');
    const groups = {};
    Array.from(areaSel.querySelectorAll('option[data-floor]')).forEach(o => {
        const f = parseInt(o.dataset.floor || '1', 10) || 1;
        if (!groups[f]) {
            groups[f] = document.createElement('optgroup');
            groups[f].label = o.dataset.floorName || ('Tầng ' + f);
        }
        groups[f].appendChild(o);
    });
    Object.keys(groups).map(Number).sort((a, b) => a - b).forEach(f => areaSel.appendChild(groups[f]));
})();

/* ---------- Loc danh sach ban (phan trang dung bo chung cua app.js: 10 dong / trang, tham so ?page=) ---------- */
(function () {
    const table = document.getElementById('spTable');
    const rows = Array.from(document.querySelectorAll('#spTableBody .sp-row'));
    const fFloor = document.getElementById('spFloor'), fArea = document.getElementById('spArea'),
          fStatus = document.getElementById('spStatus'), fSearch = document.getElementById('spSearch');
    const count = document.getElementById('spTableCount');
    // toFirst = true khi nguoi dung vua doi bo loc -> ve trang 1; lan dau giu trang trong URL
    function apply(toFirst) {
        const q = fSearch.value.trim().toLowerCase();
        let shown = 0;
        rows.forEach(r => {
            const ok = (!fFloor.value || r.dataset.floor === fFloor.value)
                && (!fArea.value || r.dataset.area === fArea.value)
                && (!fStatus.value || r.dataset.status === fStatus.value)
                && (!q || (r.dataset.search || '').indexOf(q) >= 0);
            r.style.display = '';
            r.toggleAttribute('data-pager-skip', !ok);
            r.hidden = !ok;
            if (ok) shown++;
        });
        count.textContent = shown + ' / ' + rows.length + ' bàn';
        if (toFirst && table && table.pagerShow) table.pagerShow(1);
    }
    fFloor.addEventListener('change', () => {
        // Chi hien khu vuc cua tang da chon
        Array.from(fArea.options).forEach(o => { o.hidden = !!(o.value && fFloor.value && o.dataset.floor !== fFloor.value); });
        if (fArea.selectedOptions[0] && fArea.selectedOptions[0].hidden) fArea.value = '';
        apply(true);
    });
    [fArea, fStatus].forEach(x => x.addEventListener('change', () => apply(true)));
    fSearch.addEventListener('input', () => apply(true));
    apply(false);
})();

/* ---------- Modal khu vuc ---------- */
function syncFloorPresetFromFields() {
    const preset = document.getElementById('mAreaFloorPreset');
    if (!preset) return;
    const f = String(document.getElementById('mAreaFloor').value || '').trim();
    const match = Array.from(preset.options).find(o => o.value === f);
    preset.value = match ? f : '__new__';
}
(function () {
    const preset = document.getElementById('mAreaFloorPreset');
    const floorInp = document.getElementById('mAreaFloor');
    const nameInp = document.getElementById('mAreaFloorName');
    if (!preset || !floorInp || !nameInp) return;
    preset.addEventListener('change', () => {
        if (preset.value === '__new__') {
            const keys = window.__spFloorKeys || [];
            const nextFloor = keys.length ? Math.min(20, Math.max.apply(null, keys) + 1) : 1;
            floorInp.value = String(nextFloor);
            nameInp.value = '';
            nameInp.focus();
        } else {
            const opt = preset.selectedOptions[0];
            floorInp.value = preset.value;
            nameInp.value = (opt && opt.dataset.rawName) ? opt.dataset.rawName : '';
        }
    });
    floorInp.addEventListener('input', syncFloorPresetFromFields);
})();
function setCoverPreview(url) {
    const box = document.getElementById('mAreaCoverPreview');
    box.innerHTML = url ? '<img alt="" src="' + spImg(url).replace(/"/g, '&quot;') + '">' : '<i class="fa-regular fa-image"></i>';
}
function openAreaModal() {
    document.getElementById('areaModalTitle').textContent = 'Thêm khu vực';
    document.getElementById('mAreaId').value = '0';
    document.getElementById('mAreaName').value = '';
    document.getElementById('mAreaPrivacy').value = 'STANDARD';
    document.getElementById('mAreaDesc').value = '';
    const preset = document.getElementById('mAreaFloorPreset');
    const keys = window.__spFloorKeys || [];
    if (preset && keys.length > 0) {
        const first = String(keys[0]);
        preset.value = first;
        const opt = preset.selectedOptions[0];
        document.getElementById('mAreaFloor').value = first;
        document.getElementById('mAreaFloorName').value = (opt && opt.dataset.rawName) ? opt.dataset.rawName : '';
    } else {
        if (preset) preset.value = '__new__';
        document.getElementById('mAreaFloor').value = '1';
        document.getElementById('mAreaFloorName').value = '';
    }
    document.getElementById('mAreaCoverUrl').value = '';
    document.getElementById('mAreaCoverFile').value = '';
    document.getElementById('mAreaRemoveCover').checked = false;
    ['mAreaPosX', 'mAreaPosY'].forEach(id => { document.getElementById(id).value = '60'; });
    document.getElementById('mAreaW').value = '420';
    document.getElementById('mAreaH').value = '260';
    document.getElementById('mAreaColor').value = '#FCE4EC';
    setCoverPreview('');
    App.openModal('areaModal');
}
function editAreaFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('areaModalTitle').textContent = 'Sửa khu vực ' + (d.name || '');
    document.getElementById('mAreaId').value = d.id;
    document.getElementById('mAreaName').value = d.name || '';
    document.getElementById('mAreaPrivacy').value = d.privacy || 'STANDARD';
    document.getElementById('mAreaDesc').value = d.desc || '';
    document.getElementById('mAreaFloor').value = d.floor || '1';
    document.getElementById('mAreaFloorName').value = d.floorName && d.floorName !== ('Tầng ' + d.floor) ? d.floorName : '';
    syncFloorPresetFromFields();
    document.getElementById('mAreaCoverUrl').value = d.cover || '';
    document.getElementById('mAreaCoverFile').value = '';
    document.getElementById('mAreaRemoveCover').checked = false;
    document.getElementById('mAreaPosX').value = d.posX || '60';
    document.getElementById('mAreaPosY').value = d.posY || '60';
    document.getElementById('mAreaW').value = d.width || '420';
    document.getElementById('mAreaH').value = d.height || '260';
    document.getElementById('mAreaColor').value = d.color || '#FCE4EC';
    setCoverPreview(d.cover || '');
    App.openModal('areaModal');
}
document.getElementById('mAreaCoverUrl').addEventListener('input', e => setCoverPreview(e.target.value.trim()));
document.getElementById('mAreaCoverFile').addEventListener('change', e => {
    const f = e.target.files && e.target.files[0];
    if (!f) return;
    const r = new FileReader();
    r.onload = () => { document.getElementById('mAreaCoverPreview').innerHTML = '<img alt="" src="' + r.result + '">'; };
    r.readAsDataURL(f);
});

/* ---------- Modal ban ---------- */
function openTableModal() {
    document.getElementById('tableModalTitle').textContent = 'Thêm bàn mới';
    document.getElementById('mTableId').value = '0';
    document.getElementById('mTableArea').value = '';
    document.getElementById('mTableNumber').value = '';
    document.getElementById('mTableCapacity').value = '2';
    document.getElementById('mTableSurcharge').value = '0';
    document.getElementById('mTableShape').value = 'ROUND';
    document.getElementById('mTableStatus').value = 'AVAILABLE';
    document.getElementById('mTableViewDesc').value = '';
    document.getElementById('mWindow').checked = false;
    document.getElementById('mCity').checked = false;
    document.getElementById('mCurtain').checked = false;
    document.getElementById('mQuiet').checked = false;
    document.getElementById('mTablePhotoGroup').style.display = '';
    document.getElementById('mTablePhotoManager').hidden = true;
    App.openModal('tableModal');
}
/* ---------- Anh goc ngoi khi sua ban ---------- */
const SP_RESTAURANT = '${selectedRestaurantId}';
function spEsc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }
function renderTablePhotos(tableId, raw) {
    const list = document.getElementById('mTablePhotoList');
    const photos = String(raw || '').split('||').filter(Boolean).map(s => {
        const i = s.indexOf('|');
        return { id: s.substring(0, i), url: s.substring(i + 1) };
    });
    const add = document.getElementById('mTablePhotoAdd');
    add.querySelector('input[name=tableId]').value = tableId;
    add.querySelector('input[name=returnEdit]').value = tableId;
    add.querySelectorAll('input[type=file], input[name=photoUrl]').forEach(x => { x.value = ''; });
    if (!photos.length) {
        list.innerHTML = '<div class="sp-pm-empty"><i class="fa-regular fa-image"></i> Bàn chưa có ảnh. Thêm ảnh ở ô bên dưới.</div>';
        return;
    }
    list.innerHTML = photos.map((p, idx) => '<div class="sp-pm-item' + (idx === 0 ? ' primary' : '') + '">'
        + '<div class="sp-pm-pic"><img alt="" src="' + spEsc(spImg(p.url)) + '" onerror="this.style.visibility=\'hidden\';">'
        + (idx === 0 ? '<span class="badge badge-primary">Ảnh chính</span>' : '') + '</div>'
        + '<div class="sp-pm-actions">'
        + '<form method="post" action="' + SP_CTX + '/admin/areas" enctype="multipart/form-data">'
        + '<input type="hidden" name="action" value="replaceTablePhoto">'
        + '<input type="hidden" name="restaurantId" value="' + spEsc(SP_RESTAURANT) + '">'
        + '<input type="hidden" name="photoId" value="' + spEsc(p.id) + '">'
        + '<input type="hidden" name="returnEdit" value="' + spEsc(tableId) + '">'
        + '<label class="btn btn-outline btn-sm" style="margin: 0; cursor: pointer;" title="Chọn ảnh khác để thay ảnh này"><i class="fa-solid fa-arrows-rotate"></i> Đổi ảnh'
        + '<input type="file" name="tablePhotoFile" accept="image/*" hidden onchange="if (this.files.length) { this.form.requestSubmit ? this.form.requestSubmit() : this.form.submit(); }"></label>'
        + '</form>'
        + (idx === 0 ? '' : '<button type="button" class="btn btn-ghost btn-sm" onclick="tablePhotoAction(\'primaryTablePhoto\', ' + Number(p.id) + ', ' + Number(tableId) + ')"><i class="fa-regular fa-star"></i> Đặt làm ảnh chính</button>')
        + '<button type="button" class="btn btn-ghost btn-sm" style="color: var(--color-danger);" onclick="tablePhotoAction(\'deleteTablePhoto\', ' + Number(p.id) + ', ' + Number(tableId) + ')"><i class="fa-solid fa-trash"></i> Xóa</button>'
        + '</div></div>').join('');
}
function tablePhotoAction(action, photoId, tableId) {
    const f = document.getElementById('mPhotoActionForm');
    f.querySelector('input[name=action]').value = action;
    f.querySelector('input[name=photoId]').value = photoId;
    f.querySelector('input[name=returnEdit]').value = tableId;
    const go = () => { f.requestSubmit ? f.requestSubmit() : f.submit(); };
    if (action === 'deleteTablePhoto' && typeof App !== 'undefined' && App.confirm) {
        App.confirm('Xóa ảnh này của bàn?').then(ok => { if (ok) go(); });
    } else {
        go();
    }
}
function editTableFromBtn(btn, focusPhotos) {
    if (!btn) return;
    const d = btn.dataset;
    document.getElementById('tableModalTitle').textContent = 'Sửa bàn ' + (d.number || '');
    document.getElementById('mTableId').value = d.id;
    document.getElementById('mTableArea').value = d.areaId;
    document.getElementById('mTableNumber').value = d.number || '';
    document.getElementById('mTableCapacity').value = d.capacity || '2';
    document.getElementById('mTableSurcharge').value = Math.round(Number(d.surcharge || 0));
    document.getElementById('mTableShape').value = d.shape || 'ROUND';
    document.getElementById('mTableStatus').value = d.status === 'AVAILABLE' ? 'AVAILABLE' : 'MAINTENANCE';
    document.getElementById('mTableViewDesc').value = d.viewDesc || '';
    document.getElementById('mWindow').checked = d.window === 'true';
    document.getElementById('mCity').checked = d.city === 'true';
    document.getElementById('mCurtain').checked = d.curtain === 'true';
    document.getElementById('mQuiet').checked = d.quiet === 'true';
    // Anh cua ban da co: sua ngay ben duoi (doi / dat anh chinh / xoa / them)
    document.getElementById('mTablePhotoGroup').style.display = 'none';
    document.getElementById('mTablePhotoManager').hidden = false;
    renderTablePhotos(d.id, d.photos);
    App.openModal('tableModal');
    if (focusPhotos) {
        setTimeout(() => { document.getElementById('mTablePhotoManager').scrollIntoView({ behavior: 'smooth', block: 'start' }); }, 60);
    }
}

/* Mo dung man dang xem; vua sua anh xong thi mo lai trang sua ban do (cho app.js nap xong) */
(function () {
    let tab = new URLSearchParams(location.search).get('tab');
    if (!tab) { try { tab = sessionStorage.getItem('spActiveTab'); } catch (e) { tab = null; } }
    switchSpaceTab(tab || 'tables');
})();
document.addEventListener('DOMContentLoaded', function () {
    const params = new URLSearchParams(location.search);
    const editId = params.get('editTable');
    if (editId) {
        const btn = document.getElementById('spEdit' + editId);
        if (btn) {
            switchSpaceTab('tables');
            editTableFromBtn(btn, true);
        }
        params.delete('editTable');
        const qs = params.toString();
        if (history.replaceState) history.replaceState(null, '', location.pathname + (qs ? '?' + qs : ''));
    }
});
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
