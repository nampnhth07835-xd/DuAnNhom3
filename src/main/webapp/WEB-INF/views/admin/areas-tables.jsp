<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <!-- Restaurant Header & Mode Switcher -->
        <div class="card mb-3">
            <div class="card-body flex-between flex-wrap gap-md">
                <div class="flex flex-wrap gap-sm" style="align-items: center;">
                    <span class="badge badge-primary"><i class="fa-solid fa-store"></i> <c:choose><c:when test="${not empty restaurants}"><c:out value="${restaurants[0].restaurantName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose></span>
                </div>

                <div class="flex flex-wrap gap-sm">
                    <a href="${ctx}/admin/areas?restaurantId=${selectedRestaurantId}&amp;tab=svg"
                       class="btn btn-sm ${activeTab != 'list' ? 'btn-primary' : 'btn-outline'}">
                        <i class="fa-solid fa-vector-square"></i> Thiết kế sơ đồ 2D SVG
                    </a>
                    <a href="${ctx}/admin/areas?restaurantId=${selectedRestaurantId}&amp;tab=list"
                       class="btn btn-sm ${activeTab == 'list' ? 'btn-primary' : 'btn-outline'}">
                        <i class="fa-solid fa-table-list"></i> Danh sách &amp; ảnh thực tế
                    </a>
                </div>
            </div>
        </div>

        <c:choose>
            <%-- ===============================================================
                 TAB 1: 2D INTERACTIVE SVG FLOOR PLAN STUDIO
                 =============================================================== --%>
            <c:when test="${activeTab != 'list'}">
                <div class="card mb-3">
                    <div class="card-header flex-wrap">
                        <div>
                            <h3 class="mb-0"><i class="fa-solid fa-compass-drafting" style="color: var(--color-primary);"></i> Studio thiết kế không gian 2D SVG · Kéo thả trực tiếp</h3>
                            <div class="text-muted" style="font-size: 0.82rem;">Kéo thả khu vực, tường/cửa, bàn ăn · Kéo góc tròn để đổi kích thước · Chuột phải lên cạnh tường bao để thêm/xóa đỉnh đa giác.</div>
                        </div>
                        <span id="svg-element-summary" class="badge badge-gold"></span>
                    </div>

                    <div class="card-body">
                        <!-- Floor Shape Preset Toolbar -->
                        <div class="svg-toolbar">
                            <span class="svg-toolbar-label"><i class="fa-solid fa-draw-polygon"></i> Hình dáng sàn:</span>
                            <button type="button" class="btn btn-outline btn-sm svg-preset-btn" data-preset="RECTANGLE" onclick="SvgFloorPlan.applyPreset('RECTANGLE')">Chữ nhật</button>
                            <button type="button" class="btn btn-outline btn-sm svg-preset-btn" data-preset="L_SHAPE" onclick="SvgFloorPlan.applyPreset('L_SHAPE')">Chữ L</button>
                            <button type="button" class="btn btn-outline btn-sm svg-preset-btn" data-preset="U_SHAPE" onclick="SvgFloorPlan.applyPreset('U_SHAPE')">Chữ U</button>
                            <button type="button" class="btn btn-outline btn-sm svg-preset-btn" data-preset="OVAL" onclick="SvgFloorPlan.applyPreset('OVAL')">Hình oval</button>
                            <button type="button" id="btn-toggle-polygon-edit" class="btn btn-outline btn-sm svg-preset-btn" data-preset="CUSTOM_POLYGON" onclick="SvgFloorPlan.togglePolygonMode()">✎ Tự vẽ đa giác</button>
                            <button type="button" class="btn btn-ghost btn-sm" onclick="SvgFloorPlan.addPolygonVertex()">+ Thêm đỉnh</button>
                            <span style="margin-left: auto; display: inline-flex; gap: 6px;">
                                <button type="button" id="btn-svg-undo" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.undo()" title="Hoàn tác (Ctrl+Z)" disabled><i class="fa-solid fa-rotate-left"></i> Hoàn tác</button>
                                <button type="button" id="btn-svg-redo" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.redo()" title="Làm lại (Ctrl+Y)" disabled><i class="fa-solid fa-rotate-right"></i> Làm lại</button>
                            </span>
                        </div>

                        <!-- Floor tabs: moi tang co so do rieng (khu vuc, tuong, ban) -->
                        <div class="svg-toolbar" id="svg-floor-toolbar">
                            <span class="svg-toolbar-label"><i class="fa-solid fa-layer-group"></i> Tầng:</span>
                            <span id="svg-floor-tabs" style="display: inline-flex; gap: 6px; flex-wrap: wrap;"></span>
                            <button type="button" class="btn btn-ghost btn-sm" onclick="SvgFloorPlan.addFloor()">+ Thêm tầng</button>
                            <button type="button" class="btn btn-ghost btn-sm" onclick="SvgFloorPlan.renameFloor()"><i class="fa-solid fa-pen"></i> Đổi tên tầng</button>
                            <span class="text-muted" style="font-size: 0.78rem;">Đối tượng thêm mới sẽ thuộc tầng đang chọn.</span>
                        </div>

                        <!-- Quick Add Objects Toolbar -->
                        <div class="svg-toolbar">
                            <span class="svg-toolbar-label"><i class="fa-solid fa-plus-circle"></i> Thêm đối tượng:</span>
                            <button type="button" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.quickAdd('area')">+ Khu vực</button>
                            <button type="button" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.quickAdd('wall_h')">+ Tường ngang</button>
                            <button type="button" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.quickAdd('wall_v')">+ Tường dọc</button>
                            <button type="button" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.quickAdd('door')">+ Cửa đi</button>
                            <button type="button" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.quickAdd('window')">+ Cửa kính view</button>
                            <button type="button" class="btn btn-primary btn-sm" onclick="SvgFloorPlan.quickAdd('ROUND')">+ Bàn tròn</button>
                            <button type="button" class="btn btn-primary btn-sm" onclick="SvgFloorPlan.quickAdd('SQUARE')">+ Bàn vuông</button>
                            <button type="button" class="btn btn-primary btn-sm" onclick="SvgFloorPlan.quickAdd('RECT')">+ Bàn CN</button>
                            <button type="button" class="btn btn-primary btn-sm" onclick="SvgFloorPlan.quickAdd('SOFA')">+ Sofa đôi</button>
                        </div>

                        <!-- SVG Stage + Right Inspector Panel -->
                        <div class="svg-builder-layout">
                            <div>
                                <c:set var="svgPresetVal" value="RECTANGLE"/>
                                <c:if test="${not empty floorShapePreset}"><c:set var="svgPresetVal" value="${floorShapePreset}"/></c:if>
                                <c:set var="svgBoundaryVal" value="[[30,30],[1160,30],[1160,660],[30,660]]"/>
                                <c:if test="${not empty floorBoundaryPoints}"><c:set var="svgBoundaryVal" value="${floorBoundaryPoints}"/></c:if>
                                <div class="svg-stage-wrap">
                                    <svg id="admin-floor-stage" class="plan-svg" viewBox="0 0 1200 700"
                                         data-preset="<c:out value='${svgPresetVal}'/>"
                                         data-boundary="<c:out value='${svgBoundaryVal}'/>">
                                        <defs>
                                            <pattern id="admin-svg-grid" width="20" height="20" patternUnits="userSpaceOnUse">
                                                <path d="M20 0H0V20" fill="none" stroke="var(--svg-grid-line)" stroke-width="0.8"/>
                                            </pattern>
                                            <clipPath id="admin-floor-clip">
                                                <polygon class="svg-floor-clip-poly" points="30,30 1160,30 1160,660 30,660"/>
                                            </clipPath>
                                        </defs>

                                        <rect width="1200" height="700" fill="url(#admin-svg-grid)"/>
                                        <polygon class="svg-floor-polygon" points="30,30 1160,30 1160,660 30,660"/>

                                        <g id="admin-floor-items-layer" clip-path="url(#admin-floor-clip)">
                                            <!-- 1. AREAS LAYER -->
                                            <c:forEach var="a" items="${areas}">
                                                <c:set var="aCx" value="${a.posX + a.width / 2}"/>
                                                <c:set var="aCy" value="${a.posY + a.height / 2}"/>
                                                <g class="draggable-item" data-item-type="A" data-item-id="${a.areaId}"
                                                   data-floor="${a.floorNumber}" data-floor-name="<c:out value='${a.floorName}'/>"
                                                   data-locked="${a.lockedByBooking ? 'true' : 'false'}"
                                                   data-label="<c:out value='${a.areaName}'/>"
                                                   data-pos-x="${a.posX}" data-pos-y="${a.posY}"
                                                   data-width="${a.width}" data-height="${a.height}" data-rotation="0"
                                                   data-color="<c:out value='${a.colorTheme}'/>"
                                                   data-privacy="<c:out value='${a.privacyLevel}'/>"
                                                   transform="rotate(0 ${aCx} ${aCy})"
                                                   style="cursor: ${a.lockedByBooking ? 'not-allowed' : 'move'};">
                                                    <rect class="svg-main-shape svg-area-rect"
                                                          x="${a.posX}" y="${a.posY}" width="${a.width}" height="${a.height}"
                                                          rx="12" fill="<c:out value='${a.colorTheme}'/>"/>
                                                    <text class="svg-main-label svg-area-text" x="${a.posX + 12}" y="${a.posY + 24}">
                                                        <c:if test="${a.lockedByBooking}">🔒 </c:if><c:out value="${a.areaName}"/>
                                                    </text>
                                                    <rect class="svg-sel-box" x="${a.posX - 4}" y="${a.posY - 4}" width="${a.width + 8}" height="${a.height + 8}"
                                                          fill="none" stroke="#7B1E3B" stroke-dasharray="5 3" stroke-width="2" style="display: none;"/>
                                                    <circle class="svg-rs-handle" cx="${a.posX + a.width + 4}" cy="${a.posY + a.height + 4}"
                                                            r="7" fill="#FFFFFF" stroke="#7B1E3B" stroke-width="2.5" style="cursor: nwse-resize; display: none;"/>
                                                </g>
                                            </c:forEach>

                                            <!-- 2. ARCHITECTURAL WALLS / DOORS / WINDOWS / STAGES LAYER -->
                                            <c:forEach var="w" items="${walls}">
                                                <c:set var="wCx" value="${w.posX + w.width / 2}"/>
                                                <c:set var="wCy" value="${w.posY + w.height / 2}"/>
                                                <g class="draggable-item" data-item-type="W" data-item-id="${w.wallId}" data-locked="false"
                                                   data-floor="${w.floorNumber}"
                                                   data-wall-type="<c:out value='${w.wallType}'/>"
                                                   data-color="<c:out value='${w.color}'/>"
                                                   data-label="<c:out value='${w.label}'/>"
                                                   data-pos-x="${w.posX}" data-pos-y="${w.posY}"
                                                   data-width="${w.width}" data-height="${w.height}"
                                                   data-rotation="${w.rotation}"
                                                   transform="rotate(${w.rotation} ${wCx} ${wCy})" style="cursor: move;">
                                                    <rect class="svg-main-shape" x="${w.posX}" y="${w.posY}" width="${w.width}" height="${w.height}"
                                                          rx="${w.wallType == 'STAGE' ? 10 : 3}" fill="<c:out value='${w.color}'/>"/>
                                                    <text class="svg-main-label svg-wall-label" x="${wCx}" y="${w.posY - 5}" text-anchor="middle">
                                                        <c:out value="${w.label}"/>
                                                    </text>
                                                    <rect class="svg-sel-box" x="${w.posX - 4}" y="${w.posY - 4}" width="${w.width + 8}" height="${w.height + 8}"
                                                          fill="none" stroke="#7B1E3B" stroke-dasharray="5 3" stroke-width="2" style="display: none;"/>
                                                    <circle class="svg-rs-handle" cx="${w.posX + w.width + 4}" cy="${w.posY + w.height + 4}"
                                                            r="7" fill="#FFFFFF" stroke="#7B1E3B" stroke-width="2.5" style="cursor: nwse-resize; display: none;"/>
                                                    <circle class="svg-rs-handle-x" cx="${w.posX + w.width + 4}" cy="${w.posY + w.height / 2}"
                                                            r="6" fill="#FFF8E7" stroke="#C8A26A" stroke-width="2.5" style="cursor: ew-resize; display: none;"/>
                                                </g>
                                            </c:forEach>

                                            <!-- 3. TABLES LAYER -->
                                            <c:forEach var="t" items="${tables}">
                                                <c:set var="tCx" value="${t.posX + t.width / 2}"/>
                                                <c:set var="tCy" value="${t.posY + t.height / 2}"/>
                                                <c:set var="tFill" value="${t.status != 'AVAILABLE' ? 'var(--svg-blocked)' : (t.currentSlotStatus == 'BOOKED' ? 'var(--svg-booked)' : (t.currentSlotStatus == 'HOLD_TEMPORARY' ? 'var(--svg-hold)' : (t.currentSlotStatus == 'BLOCKED' ? 'var(--svg-blocked)' : 'var(--svg-avail)')))}"/>
                                                <g class="draggable-item svg-table-group" data-item-type="T" data-item-id="${t.tableId}"
                                                   data-floor="${t.floorNumber}"
                                                   data-locked="${t.lockedByBooking ? 'true' : 'false'}"
                                                   data-label="<c:out value='${t.tableNumber}'/>"
                                                   data-shape="<c:out value='${t.shapeType}'/>"
                                                   data-capacity="${t.capacity}"
                                                   data-surcharge="${t.surcharge}"
                                                   data-status="<c:out value='${t.status}'/>"
                                                   data-slot-status="<c:out value='${t.currentSlotStatus}'/>"
                                                   data-view-desc="<c:out value='${t.viewDescription}'/>"
                                                   data-photo-count="${not empty t.photos ? t.photos.size() : 0}"
                                                   <c:if test="${not empty t.photos}">data-first-photo="<c:out value='${t.photos[0].photoUrl}'/>"</c:if>
                                                   data-pos-x="${t.posX}" data-pos-y="${t.posY}"
                                                   data-width="${t.width}" data-height="${t.height}"
                                                   data-rotation="${t.rotation}"
                                                   transform="rotate(${t.rotation} ${tCx} ${tCy})"
                                                   style="cursor: ${t.lockedByBooking ? 'not-allowed' : 'move'};">
                                                    <c:choose>
                                                        <c:when test="${t.shapeType == 'ROUND'}">
                                                            <ellipse class="svg-main-shape" cx="${tCx}" cy="${tCy}" rx="${t.width / 2}" ry="${t.height / 2}"
                                                                     fill="${tFill}" stroke="#FFFFFF" stroke-width="2.5"/>
                                                        </c:when>
                                                        <c:otherwise>
                                                            <rect class="svg-main-shape" x="${t.posX}" y="${t.posY}" width="${t.width}" height="${t.height}"
                                                                  rx="${t.shapeType == 'SOFA' ? 18 : 8}" fill="${tFill}" stroke="#FFFFFF" stroke-width="2.5"/>
                                                        </c:otherwise>
                                                    </c:choose>
                                                    <text class="svg-main-label" x="${tCx}" y="${tCy + 2}" text-anchor="middle"
                                                          font-size="12.5" font-weight="800" fill="#FFFFFF" style="pointer-events: none;">
                                                        <c:if test="${t.lockedByBooking}">🔒</c:if><c:out value="${t.tableNumber}"/>
                                                    </text>
                                                    <text class="svg-sub-label" x="${tCx}" y="${tCy + 16}" text-anchor="middle"
                                                          font-size="9.5" fill="rgba(255,255,255,0.88)" style="pointer-events: none;">
                                                        ${t.capacity} khách
                                                    </text>
                                                    <rect class="svg-sel-box" x="${t.posX - 4}" y="${t.posY - 4}" width="${t.width + 8}" height="${t.height + 8}"
                                                          fill="none" stroke="#7B1E3B" stroke-dasharray="5 3" stroke-width="2" style="display: none;"/>
                                                    <circle class="svg-rs-handle" cx="${t.posX + t.width + 4}" cy="${t.posY + t.height + 4}"
                                                            r="7" fill="#FFFFFF" stroke="#7B1E3B" stroke-width="2.5" style="cursor: nwse-resize; display: none;"/>
                                                </g>
                                            </c:forEach>
                                        </g>

                                        <g id="polygon-vertex-layer"></g>
                                    </svg>
                                </div>

                                <div class="svg-legend-row">
                                    <span><i class="svg-legend-dot" style="background: var(--svg-avail);"></i> Bàn trống</span>
                                    <span><i class="svg-legend-dot" style="background: var(--svg-hold);"></i> Đang giữ chỗ</span>
                                    <span><i class="svg-legend-dot" style="background: var(--svg-booked);"></i> Đã đặt</span>
                                    <span><i class="svg-legend-dot" style="background: var(--svg-blocked);"></i> Bảo trì</span>
                                    <span class="text-muted">🔒 Đang có đơn hiệu lực (bảo vệ chống xóa/di chuyển)</span>
                                </div>
                            </div>

                            <!-- RIGHT SIDEBAR: INSPECTOR & ATOMIC SAVE -->
                            <div style="display: grid; gap: 14px;">
                                <div class="svg-inspector-card">
                                    <h4 class="mb-2" style="font-size: 0.96rem; color: var(--color-primary);">
                                        <i class="fa-solid fa-sliders"></i> Thuộc tính đối tượng
                                    </h4>
                                    <div id="admin-svg-inspector"></div>
                                </div>

                                <div class="svg-inspector-card">
                                    <div id="svg-unsaved-badge" class="badge badge-warning mb-2" style="display: none; width: 100%; justify-content: center; padding: 6px 10px;">
                                        <i class="fa-solid fa-circle-exclamation"></i>&nbsp; Có thay đổi chưa lưu
                                    </div>
                                    <form id="svgFloorPlanSaveForm" method="post" action="${ctx}/admin/areas">
                                        <input type="hidden" name="action" value="saveFloorPlanSvg">
                                        <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                        <input type="hidden" id="svgLayoutJsonInput" name="layoutJson" value="">
                                        <button type="button" class="btn btn-primary w-full" style="padding: 11px 16px;" onclick="SvgFloorPlan.submitLayoutForm()">
                                            <i class="fa-solid fa-floppy-disk"></i> Lưu toàn bộ sơ đồ SVG
                                        </button>
                                    </form>
                                    <p class="text-muted mt-2 mb-0" style="font-size: 0.78rem;">
                                        Tự động đồng bộ vị trí khu vực, tường/cửa và gán khu vực cho từng bàn trong 1 SQL transaction + audit log.
                                    </p>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- Right-click Object Context Menu -->
                <div id="svg-obj-ctx-menu" class="svg-ctx-menu">
                    <button type="button" onclick="SvgFloorPlan.rotateSelected90()"><i class="fa-solid fa-rotate-right"></i> Xoay 90°</button>
                    <button type="button" onclick="SvgFloorPlan.duplicateSelected()"><i class="fa-regular fa-copy"></i> Nhân bản</button>
                    <button type="button" class="danger" onclick="SvgFloorPlan.deleteSelected()"><i class="fa-solid fa-trash"></i> Xóa đối tượng</button>
                </div>
            </c:when>

            <%-- ===============================================================
                 TAB 2: DETAILED LIST & REAL TABLE PHOTOS MANAGEMENT
                 =============================================================== --%>
            <c:otherwise>
                <div class="flex gap-sm mb-3">
                    <button type="button" class="btn btn-outline btn-sm" onclick="openAreaModal()">
                        <i class="fa-solid fa-door-closed"></i> Thêm khu vực
                    </button>
                    <button type="button" class="btn btn-primary btn-sm" onclick="openTableModal()">
                        <i class="fa-solid fa-plus"></i> Thêm bàn mới
                    </button>
                </div>

                <!-- Areas List -->
                <div class="card mb-3">
                    <div class="card-header"><h3 class="mb-0">Các khu vực không gian</h3></div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead>
                                <tr>
                                    <th>ID</th>
                                    <th>Tên khu vực</th>
                                    <th>Mức độ riêng tư</th>
                                    <th>Vị trí SVG</th>
                                    <th>Mô tả</th>
                                    <th>Số bàn</th>
                                    <th style="text-align: right;">Thao tác</th>
                                </tr>
                            </thead>
                            <tbody>
                                <c:forEach var="a" items="${areas}">
                                    <tr>
                                        <td>#${a.areaId}</td>
                                        <td>
                                            <span style="display: inline-block; width: 12px; height: 12px; border-radius: 3px; background: <c:out value='${a.colorTheme}'/>; border: 1px solid #999; margin-right: 4px;"></span>
                                            <strong><c:out value="${a.areaName}"/></strong>
                                        </td>
                                        <td>
                                            <span class="badge ${a.privacyLevel == 'EXCLUSIVE_PRIVATE' ? 'badge-primary' : (a.privacyLevel == 'HIGH' ? 'badge-gold' : 'badge-neutral')}">
                                                <c:out value="${a.privacyLabel}"/>
                                            </span>
                                        </td>
                                        <td style="font-size: 0.8rem;">(${a.posX}, ${a.posY}) · ${a.width}×${a.height}</td>
                                        <td><c:out value="${a.description}"/></td>
                                        <td><strong>${a.tableCount}</strong></td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <button type="button" class="btn btn-ghost btn-sm"
                                                    data-id="${a.areaId}"
                                                    data-name="<c:out value='${a.areaName}'/>"
                                                    data-privacy="<c:out value='${a.privacyLevel}'/>"
                                                    data-color="<c:out value='${a.colorTheme}'/>"
                                                    data-desc="<c:out value='${a.description}'/>"
                                                    onclick="editAreaFromBtn(this)">
                                                <i class="fa-solid fa-pen"></i>
                                            </button>
                                            <form method="post" action="${ctx}/admin/areas" style="display: inline;" onsubmit="return confirm('Xóa khu vực này?');">
                                                <input type="hidden" name="action" value="deleteArea">
                                                <input type="hidden" name="returnTab" value="list">
                                                <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                                <input type="hidden" name="areaId" value="${a.areaId}">
                                                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);"><i class="fa-solid fa-trash"></i></button>
                                            </form>
                                        </td>
                                    </tr>
                                </c:forEach>
                            </tbody>
                        </table>
                    </div>
                </div>

                <!-- Floor Plan Tables & Photos -->
                <div class="card">
                    <div class="card-header"><h3 class="mb-0">Danh mục bàn ăn &amp; ảnh thực tế</h3></div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead>
                                <tr>
                                    <th>Mã bàn &amp; kiểu</th>
                                    <th>Khu vực</th>
                                    <th>Sức chứa</th>
                                    <th>Đặc điểm không gian</th>
                                    <th>Phụ phí bàn</th>
                                    <th>Ảnh thực tế</th>
                                    <th>Trạng thái</th>
                                    <th style="text-align: right;">Thao tác</th>
                                </tr>
                            </thead>
                            <tbody>
                                <c:forEach var="t" items="${tables}">
                                    <tr>
                                        <td>
                                            <strong><c:out value="${t.tableNumber}"/></strong>
                                            <span class="badge badge-neutral" style="font-size: 0.72rem;"><c:out value="${t.shapeType}"/></span>
                                        </td>
                                        <td><c:out value="${t.areaName}"/></td>
                                        <td>${t.capacity} người</td>
                                        <td>
                                            <div class="flex flex-wrap gap-sm">
                                                <c:if test="${t.windowSide}"><span class="badge badge-info">Cửa sổ</span></c:if>
                                                <c:if test="${t.hasCityView}"><span class="badge badge-gold">View phố</span></c:if>
                                                <c:if test="${t.hasCurtainDivider}"><span class="badge badge-primary">Rèm riêng tư</span></c:if>
                                                <c:if test="${t.quietZone}"><span class="badge badge-success">Yên tĩnh</span></c:if>
                                            </div>
                                        </td>
                                        <td><fmt:formatNumber value="${t.surcharge}" type="number" groupingUsed="true"/> đ</td>
                                        <td>
                                            <div class="flex flex-wrap gap-sm" style="align-items: center;">
                                                <c:forEach var="ph" items="${t.photos}">
                                                    <form method="post" action="${ctx}/admin/areas" style="display: inline;" onsubmit="return confirm('Xóa ảnh này?');">
                                                        <input type="hidden" name="action" value="deleteTablePhoto">
                                                        <input type="hidden" name="returnTab" value="list">
                                                        <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
                                                        <input type="hidden" name="photoId" value="${ph.photoId}">
                                                        <button type="submit" class="badge badge-neutral" style="border: none; cursor: pointer;" title="Bấm để xóa ảnh">
                                                            <i class="fa-regular fa-image"></i> #${ph.photoId} &times;
                                                        </button>
                                                    </form>
                                                </c:forEach>
                                                <button type="button" class="btn btn-ghost btn-sm" data-table-id="${t.tableId}" data-table-number="<c:out value='${t.tableNumber}'/>" onclick="openPhotoModal(this)">
                                                    <i class="fa-solid fa-camera"></i> +Ảnh
                                                </button>
                                            </div>
                                        </td>
                                        <td><span class="badge ${t.status == 'AVAILABLE' ? 'badge-success' : 'badge-warning'}"><c:out value="${t.status}"/></span></td>
                                        <td style="text-align: right; white-space: nowrap;">
                                            <button type="button" class="btn btn-ghost btn-sm"
                                                    data-id="${t.tableId}"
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
                                            <form method="post" action="${ctx}/admin/areas" style="display: inline;" onsubmit="return confirm('Xóa bàn này?');">
                                                <input type="hidden" name="action" value="deleteTable">
                                                <input type="hidden" name="returnTab" value="list">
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
            </c:otherwise>
        </c:choose>
    </main>
</div>

<!-- Area CRUD Modal -->
<div id="areaModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="areaModalTitle" class="mb-0">Thêm khu vực không gian</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/areas" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveArea">
            <input type="hidden" name="returnTab" value="list">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <input type="hidden" id="mAreaId" name="areaId" value="0">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Tên khu vực <span class="required">*</span></label>
                    <input id="mAreaName" name="areaName" type="text" class="form-control" data-rules="required" placeholder="VD: Phòng VIP Hoa Hồng, Ban công tầng 5...">
                </div>
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Mức độ riêng tư <span class="required">*</span></label>
                        <select id="mAreaPrivacy" name="privacyLevel" class="form-select">
                            <option value="EXCLUSIVE_PRIVATE">EXCLUSIVE_PRIVATE — Phòng riêng tuyệt đối</option>
                            <option value="HIGH">HIGH — Riêng tư cao</option>
                            <option value="STANDARD">STANDARD — Tiêu chuẩn</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Màu nền trên sơ đồ SVG</label>
                        <input id="mAreaColor" name="colorTheme" type="color" class="form-control" style="height: 40px; padding: 4px;" value="#FCE4EC">
                    </div>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Mô tả không gian</label>
                    <textarea id="mAreaDesc" name="description" rows="3" class="form-textarea"></textarea>
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu khu vực</button>
            </div>
        </form>
    </div>
</div>

<!-- Table CRUD Modal -->
<div id="tableModal" class="modal-backdrop">
    <div class="modal-dialog">
        <div class="modal-header">
            <h3 id="tableModalTitle" class="mb-0">Thêm bàn mới</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/areas" enctype="multipart/form-data" data-validate="true" novalidate>
            <input type="hidden" name="action" value="saveTable">
            <input type="hidden" name="returnTab" value="list">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <input type="hidden" id="mTableId" name="tableId" value="0">
            <div class="modal-body">
                <div class="grid grid-2" style="gap: 12px;">
                    <div class="form-group">
                        <label class="form-label">Khu vực <span class="required">*</span></label>
                        <select id="mTableArea" name="areaId" class="form-select" data-rules="required">
                            <c:forEach var="a" items="${areas}">
                                <option value="${a.areaId}"><c:out value="${a.areaName}"/></option>
                            </c:forEach>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Số bàn <span class="required">*</span></label>
                        <input id="mTableNumber" name="tableNumber" type="text" class="form-control" data-rules="required" placeholder="VD: VIP-01">
                    </div>
                </div>
                <div class="grid grid-4" style="gap: 10px;">
                    <div class="form-group">
                        <label class="form-label">Sức chứa</label>
                        <input id="mTableCapacity" name="capacity" type="number" min="1" max="20" class="form-control" value="2">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Phụ phí (VNĐ)</label>
                        <input id="mTableSurcharge" name="surcharge" type="number" step="50000" min="0" class="form-control" value="0">
                    </div>
                    <div class="form-group">
                        <label class="form-label">Kiểu dáng SVG</label>
                        <select id="mTableShape" name="shapeType" class="form-select">
                            <option value="ROUND">Bàn tròn</option>
                            <option value="SQUARE">Bàn vuông</option>
                            <option value="RECT">Bàn CN</option>
                            <option value="SOFA">Sofa đôi</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label class="form-label">Trạng thái</label>
                        <select id="mTableStatus" name="status" class="form-select">
                            <option value="AVAILABLE">AVAILABLE</option>
                            <option value="MAINTENANCE">MAINTENANCE</option>
                        </select>
                    </div>
                </div>
                <div class="form-group">
                    <label class="form-label">Mô tả góc nhìn</label>
                    <input id="mTableViewDesc" name="viewDescription" type="text" class="form-control" placeholder="VD: Góc cửa sổ ngắm phố đêm lãng mạn...">
                </div>
                <div class="form-group">
                    <label class="form-label">Tiện ích &amp; góc nhìn</label>
                    <div class="grid grid-2" style="gap: 8px; padding: 12px; border: 1px solid var(--color-border); border-radius: 10px;">
                        <label><input type="checkbox" id="mWindow" name="windowSide" value="1"> Cạnh cửa sổ</label>
                        <label><input type="checkbox" id="mCity" name="hasCityView" value="1"> View thành phố</label>
                        <label><input type="checkbox" id="mCurtain" name="hasCurtainDivider" value="1"> Rèm / vách ngăn riêng tư</label>
                        <label><input type="checkbox" id="mQuiet" name="quietZone" value="1" checked> Khu vực yên tĩnh</label>
                    </div>
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Ảnh thực tế góc bàn (tùy chọn)</label>
                    <input name="tablePhotoFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu bàn</button>
            </div>
        </form>
    </div>
</div>

<!-- Add Table Photo Modal -->
<div id="tablePhotoModal" class="modal-backdrop">
    <div class="modal-dialog" style="max-width: 460px;">
        <div class="modal-header">
            <h3 id="photoModalTitle" class="mb-0">Thêm ảnh thực tế bàn</h3>
            <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
        </div>
        <form method="post" action="${ctx}/admin/areas" enctype="multipart/form-data">
            <input type="hidden" name="action" value="addTablePhoto">
            <input type="hidden" id="mPhotoReturnTab" name="returnTab" value="svg">
            <input type="hidden" name="restaurantId" value="${selectedRestaurantId}">
            <input type="hidden" id="mPhotoTableId" name="tableId" value="">
            <div class="modal-body">
                <div class="form-group">
                    <label class="form-label">Chọn tệp ảnh tải lên</label>
                    <input name="tablePhotoFile" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                </div>
                <div class="form-group mb-0">
                    <label class="form-label">Hoặc nhập URL ảnh (/media/...)</label>
                    <input name="photoUrl" type="text" class="form-control" placeholder="/media/tables/vip01.jpg">
                </div>
            </div>
            <div class="modal-footer">
                <button type="button" class="btn btn-ghost" data-modal-close>Hủy</button>
                <button type="submit" class="btn btn-primary"><i class="fa-solid fa-upload"></i> Tải lên</button>
            </div>
        </form>
    </div>
</div>

<script src="${ctx}/assets/js/svg-floorplan.js?v=20261206a"></script>
<script>
function openAreaModal() {
    document.getElementById('areaModalTitle').textContent = 'Thêm Khu vực Không gian';
    document.getElementById('mAreaId').value = '0';
    document.getElementById('mAreaName').value = '';
    document.getElementById('mAreaPrivacy').value = 'EXCLUSIVE_PRIVATE';
    document.getElementById('mAreaColor').value = '#FCE4EC';
    document.getElementById('mAreaDesc').value = '';
    App.openModal('areaModal');
}

function editAreaFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('areaModalTitle').textContent = 'Cập nhật Khu vực #' + d.id;
    document.getElementById('mAreaId').value = d.id;
    document.getElementById('mAreaName').value = d.name || '';
    document.getElementById('mAreaPrivacy').value = d.privacy || 'STANDARD';
    document.getElementById('mAreaColor').value = d.color || '#FCE4EC';
    document.getElementById('mAreaDesc').value = d.desc || '';
    App.openModal('areaModal');
}

function openTableModal() {
    document.getElementById('tableModalTitle').textContent = 'Thêm Bàn mới';
    document.getElementById('mTableId').value = '0';
    document.getElementById('mTableNumber').value = '';
    document.getElementById('mTableCapacity').value = '2';
    document.getElementById('mTableSurcharge').value = '0';
    document.getElementById('mTableShape').value = 'ROUND';
    document.getElementById('mTableViewDesc').value = '';
    document.getElementById('mTableStatus').value = 'AVAILABLE';
    document.getElementById('mWindow').checked = false;
    document.getElementById('mCity').checked = false;
    document.getElementById('mCurtain').checked = false;
    document.getElementById('mQuiet').checked = true;
    App.openModal('tableModal');
}

function editTableFromBtn(btn) {
    const d = btn.dataset;
    document.getElementById('tableModalTitle').textContent = 'Cập nhật Bàn ' + d.number;
    document.getElementById('mTableId').value = d.id;
    document.getElementById('mTableArea').value = d.areaId;
    document.getElementById('mTableNumber').value = d.number || '';
    document.getElementById('mTableCapacity').value = d.capacity || '2';
    document.getElementById('mTableSurcharge').value = d.surcharge || '0';
    document.getElementById('mTableShape').value = d.shape || 'ROUND';
    document.getElementById('mTableViewDesc').value = d.viewDesc || '';
    document.getElementById('mTableStatus').value = d.status || 'AVAILABLE';
    document.getElementById('mWindow').checked = d.window === 'true';
    document.getElementById('mCity').checked = d.city === 'true';
    document.getElementById('mCurtain').checked = d.curtain === 'true';
    document.getElementById('mQuiet').checked = d.quiet === 'true';
    App.openModal('tableModal');
}

function openPhotoModal(btn) {
    openPhotoModalForTable(btn.dataset.tableId, btn.dataset.tableNumber, 'list');
}

function openPhotoModalForTable(tableId, tableNumber, returnTab) {
    document.getElementById('photoModalTitle').textContent = 'Thêm ảnh thực tế cho Bàn ' + (tableNumber || '');
    document.getElementById('mPhotoTableId').value = tableId;
    var rt = document.getElementById('mPhotoReturnTab');
    if (rt) rt.value = returnTab || 'svg';
    App.openModal('tablePhotoModal');
}
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
