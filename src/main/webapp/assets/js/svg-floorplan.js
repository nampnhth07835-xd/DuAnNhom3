/* ============================================================================
   L'AMOUR DINING — 2D INTERACTIVE SVG FLOOR PLAN ENGINE
   Powers both Admin Floor Plan Studio (drag/resize/rotate/polygon/walls/areas/tables)
   and Customer Interactive Live Floor Map (click table -> modal -> hold/book).
   ============================================================================ */
(function () {
    'use strict';

    var SVG_NS = 'http://www.w3.org/2000/svg';

    function buildOvalPolygon(cx, cy, rx, ry, segments) {
        var pts = [];
        for (var i = 0; i < segments; i++) {
            var angle = (2 * Math.PI * i) / segments;
            pts.push([Math.round(cx + rx * Math.cos(angle)), Math.round(cy + ry * Math.sin(angle))]);
        }
        return pts;
    }

    var FLOOR_PRESETS = {
        RECTANGLE: [[30, 30], [1160, 30], [1160, 660], [30, 660]],
        L_SHAPE: [[30, 30], [720, 30], [720, 340], [1160, 340], [1160, 660], [30, 660]],
        U_SHAPE: [[30, 30], [380, 30], [380, 350], [820, 350], [820, 30], [1160, 30], [1160, 660], [30, 660]],
        OVAL: buildOvalPolygon(600, 350, 560, 310, 24)
    };

    var currentFloorPreset = 'RECTANGLE';
    var currentFloorPolygon = FLOOR_PRESETS.RECTANGLE.map(function (p) { return [p[0], p[1]]; });
    var isPolygonEditMode = false;
    var selectedSvgGroup = null;
    var tempIdCounter = -1;
    var undoStack = [];
    var redoStack = [];
    var MAX_HISTORY = 40;
    var isRestoringHistory = false;
    var initialSnapshotKey = '';
    var isDirty = false;
    var isSubmittingLayout = false;
    var currentFloor = 1;
    var floorNames = {};

    /* ---------- Nhieu tang: moi tang hien thi rieng khu vuc / tuong / ban ---------- */
    function isOnCurrentFloor(el) {
        if (!el || !el.dataset) return true;
        var stage = document.getElementById('admin-floor-stage');
        if (!stage || !stage.contains(el)) return true;
        return parseInt(el.dataset.floor || '1', 10) === currentFloor;
    }

    function collectFloors() {
        var floors = {};
        Object.keys(floorNames).forEach(function (k) { floors[k] = true; });
        var stage = document.getElementById('admin-floor-stage');
        if (stage) {
            stage.querySelectorAll('.draggable-item').forEach(function (el) {
                floors[String(parseInt(el.dataset.floor || '1', 10))] = true;
            });
        }
        floors[String(currentFloor)] = true;
        return Object.keys(floors).map(function (k) { return parseInt(k, 10); }).sort(function (a, b) { return a - b; });
    }

    function renderFloorTabs() {
        var box = document.getElementById('svg-floor-tabs');
        if (!box) return;
        box.innerHTML = '';
        collectFloors().forEach(function (f) {
            var b = document.createElement('button');
            b.type = 'button';
            b.className = 'btn btn-sm ' + (f === currentFloor ? 'btn-primary' : 'btn-outline');
            b.textContent = floorNames[String(f)] || ('Tầng ' + f);
            b.onclick = function () { window.SvgFloorPlan.selectFloor(f); };
            box.appendChild(b);
        });
    }

    function applyFloorFilter() {
        var stage = document.getElementById('admin-floor-stage');
        if (!stage) return;
        stage.querySelectorAll('.draggable-item').forEach(function (el) {
            el.style.display = isOnCurrentFloor(el) ? '' : 'none';
        });
        if (selectedSvgGroup && !isOnCurrentFloor(selectedSvgGroup)) {
            selectedSvgGroup = null;
            renderAdminInspector();
        }
        renderFloorTabs();
    }

    function initFloorsFromStage() {
        var stage = document.getElementById('admin-floor-stage');
        if (!stage) return;
        stage.querySelectorAll('g[data-item-type="A"]').forEach(function (a) {
            var f = String(parseInt(a.dataset.floor || '1', 10));
            if (a.dataset.floorName && !floorNames[f]) floorNames[f] = a.dataset.floorName;
        });
        var floors = collectFloors();
        currentFloor = floors.length ? floors[0] : 1;
        applyFloorFilter();
    }

    function setDirtyState(dirty) {
        isDirty = !!dirty;
        var badge = document.getElementById('svg-unsaved-badge');
        if (badge) {
            badge.style.display = isDirty ? 'inline-flex' : 'none';
        }
    }

    function captureSnapshot() {
        var layer = document.getElementById('admin-floor-items-layer');
        if (!layer) return null;
        var polyStr = JSON.stringify(currentFloorPolygon);
        return {
            preset: currentFloorPreset,
            polygon: polyStr,
            editMode: isPolygonEditMode,
            itemsHtml: layer.innerHTML,
            key: currentFloorPreset + '|' + polyStr + '|' + layer.innerHTML
        };
    }

    function updateUndoRedoUI() {
        var btnUndo = document.getElementById('btn-svg-undo');
        var btnRedo = document.getElementById('btn-svg-redo');
        if (btnUndo) btnUndo.disabled = undoStack.length <= 1;
        if (btnRedo) btnRedo.disabled = redoStack.length === 0;
        var cur = undoStack.length > 0 ? undoStack[undoStack.length - 1] : null;
        setDirtyState(cur && initialSnapshotKey && cur.key !== initialSnapshotKey);
    }

    function pushHistory() {
        if (isRestoringHistory) return;
        var snap = captureSnapshot();
        if (!snap) return;
        if (undoStack.length > 0 && undoStack[undoStack.length - 1].key === snap.key) return;
        undoStack.push(snap);
        if (undoStack.length > MAX_HISTORY) undoStack.shift();
        redoStack = [];
        updateUndoRedoUI();
    }

    function restoreSnapshot(snap) {
        var layer = document.getElementById('admin-floor-items-layer');
        if (!snap || !layer) return;
        isRestoringHistory = true;
        try {
            currentFloorPreset = snap.preset;
            currentFloorPolygon = parseFloorPolygon(snap.polygon);
            isPolygonEditMode = !!snap.editMode;
            layer.innerHTML = snap.itemsHtml;
            applyFloorFilter();
            selectedSvgGroup = null;
            hideObjContextMenu();
            updatePresetButtonsUI();
            renderFloorPolygonOnStage('admin-floor-stage', true);
            renderAdminInspector();
            serializeFloorPlanJson();
            updateUndoRedoUI();
        } finally {
            isRestoringHistory = false;
        }
    }

    function snap10(v) {
        return Math.round(Number(v || 0) / 10) * 10;
    }

    function parseFloorPolygon(jsonStr) {
        try {
            var arr = JSON.parse(jsonStr);
            if (Array.isArray(arr) && arr.length >= 3) {
                return arr.map(function (p) { return [Math.round(Number(p[0])), Math.round(Number(p[1]))]; });
            }
        } catch (e) {}
        return FLOOR_PRESETS.RECTANGLE.map(function (p) { return [p[0], p[1]]; });
    }

    function polygonToSvgPoints(poly) {
        return poly.map(function (p) { return p[0] + ',' + p[1]; }).join(' ');
    }

    function isPointInPolygon(px, py, poly) {
        var inside = false;
        for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
            var xi = poly[i][0], yi = poly[i][1], xj = poly[j][0], yj = poly[j][1];
            if (((yi > py) !== (yj > py)) && (px < (xj - xi) * (py - yi) / ((yj - yi) || 0.0001) + xi)) {
                inside = !inside;
            }
        }
        return inside;
    }

    function ccw(a, b, c) {
        return (c[1] - a[1]) * (b[0] - a[0]) - (b[1] - a[1]) * (c[0] - a[0]);
    }

    function onSegment(p, q, r) {
        return q[0] <= Math.max(p[0], r[0]) && q[0] >= Math.min(p[0], r[0])
            && q[1] <= Math.max(p[1], r[1]) && q[1] >= Math.min(p[1], r[1]);
    }

    function segmentsIntersect(p1, q1, p2, q2) {
        var d1 = ccw(p1, q1, p2);
        var d2 = ccw(p1, q1, q2);
        var d3 = ccw(p2, q2, p1);
        var d4 = ccw(p2, q2, q1);
        if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) && ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) {
            return true;
        }
        if (d1 === 0 && onSegment(p1, p2, q1)) return true;
        if (d2 === 0 && onSegment(p1, q2, q1)) return true;
        if (d3 === 0 && onSegment(p2, p1, q2)) return true;
        if (d4 === 0 && onSegment(p2, q1, q2)) return true;
        return false;
    }

    function isPolygonSelfIntersecting(poly) {
        var n = poly ? poly.length : 0;
        if (n < 4) return false;
        for (var i = 0; i < n; i++) {
            var a1 = poly[i];
            var a2 = poly[(i + 1) % n];
            for (var j = i + 2; j < n; j++) {
                if (i === 0 && j === n - 1) continue;
                var b1 = poly[j];
                var b2 = poly[(j + 1) % n];
                if (segmentsIntersect(a1, a2, b1, b2)) return true;
            }
        }
        return false;
    }

    function polygonArea(poly) {
        var area = 0;
        for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
            area += (poly[j][0] + poly[i][0]) * (poly[j][1] - poly[i][1]);
        }
        return Math.abs(area / 2);
    }

    function isValidFloorPolygon(poly) {
        return poly && poly.length >= 3 && !isPolygonSelfIntersecting(poly) && polygonArea(poly) >= 8000;
    }

    function isRectInsideFloorBoundary(x, y, w, h, poly) {
        if (!poly || poly.length < 3) return true;
        var pad = 4;
        var pts = [
            [x + w / 2, y + h / 2],
            [x + pad, y + pad],
            [x + w - pad, y + pad],
            [x + pad, y + h - pad],
            [x + w - pad, y + h - pad]
        ];
        for (var i = 0; i < pts.length; i++) {
            if (!isPointInPolygon(pts[i][0], pts[i][1], poly)) return false;
        }
        return true;
    }

    function svgPoint(svg, clientX, clientY) {
        var pt = svg.createSVGPoint();
        pt.x = clientX;
        pt.y = clientY;
        var ctm = svg.getScreenCTM();
        return ctm ? pt.matrixTransform(ctm.inverse()) : { x: clientX, y: clientY };
    }

    function flashBoundaryWarning(svg) {
        if (!svg) return;
        var polyEl = svg.querySelector('.svg-floor-polygon');
        if (polyEl) {
            polyEl.classList.add('boundary-warn');
            setTimeout(function () { polyEl.classList.remove('boundary-warn'); }, 350);
        }
    }

    function detectAreaNameForTable(svg, x, y, w, h) {
        if (!svg) return 'Không gian chính';
        var cx = x + w / 2, cy = y + h / 2;
        var areas = svg.querySelectorAll('g[data-item-type="A"]');
        for (var i = areas.length - 1; i >= 0; i--) {
            var a = areas[i];
            if (!isOnCurrentFloor(a)) continue;
            var ax = parseInt(a.dataset.posX || '0', 10);
            var ay = parseInt(a.dataset.posY || '0', 10);
            var aw = parseInt(a.dataset.width || '0', 10);
            var ah = parseInt(a.dataset.height || '0', 10);
            if (cx >= ax && cx <= ax + aw && cy >= ay && cy <= ay + ah) {
                return a.dataset.label || 'Khu vực';
            }
        }
        return 'Khu vực mặc định';
    }

    function isTableOverlappingAnyOther(svg, targetG, candX, candY, candW, candH) {
        if (!svg) return false;
        var pad = 6;
        var tables = svg.querySelectorAll('g[data-item-type="T"]');
        for (var i = 0; i < tables.length; i++) {
            var other = tables[i];
            if (other === targetG || !isOnCurrentFloor(other)) continue;
            var ox = parseInt(other.dataset.posX || '0', 10);
            var oy = parseInt(other.dataset.posY || '0', 10);
            var ow = parseInt(other.dataset.width || '72', 10);
            var oh = parseInt(other.dataset.height || '72', 10);
            if (candX < ox + ow + pad && candX + candW + pad > ox && candY < oy + oh + pad && candY + candH + pad > oy) {
                return true;
            }
        }
        return false;
    }

    function findValidPointInsideBoundary(svg, targetG, w, h) {
        for (var y = 80; y <= 580; y += 50) {
            for (var x = 80; x <= 1060; x += 60) {
                if (isRectInsideFloorBoundary(x, y, w, h, currentFloorPolygon)
                    && !isTableOverlappingAnyOther(svg, targetG, x, y, w, h)) {
                    return { x: x, y: y };
                }
            }
        }
        return { x: 200, y: 200 };
    }

    function getWallFill(wallType, customColor) {
        if (customColor) return customColor;
        if (wallType === 'DOOR') return '#C8A26A';
        if (wallType === 'WINDOW') return '#0284C7';
        if (wallType === 'STAGE') return '#5B21B6';
        return '#6E2B42';
    }

    function getTableStatusFill(status, slotStatus) {
        if (status && status !== 'AVAILABLE') return 'var(--svg-blocked)';
        if (slotStatus === 'BOOKED') return 'var(--svg-booked)';
        if (slotStatus === 'HOLD_TEMPORARY') return 'var(--svg-hold)';
        if (slotStatus === 'BLOCKED') return 'var(--svg-blocked)';
        return 'var(--svg-avail)';
    }

    var tableFontScale = (function () { try { return parseFloat(localStorage.getItem('lfmFontScale')) || 1; } catch (e) { return 1; } })();

    function updateSvgElementGeometry(g) {
        if (!g || !g.dataset) return;
        var type = g.dataset.itemType;
        var x = Math.max(0, Math.min(1190, parseInt(g.dataset.posX || '0', 10)));
        var y = Math.max(0, Math.min(690, parseInt(g.dataset.posY || '0', 10)));
        var w = Math.max(10, Math.min(1200 - x, parseInt(g.dataset.width || '72', 10)));
        var h = Math.max(10, Math.min(700 - y, parseInt(g.dataset.height || '72', 10)));
        var r = parseInt(g.dataset.rotation || '0', 10);

        g.dataset.posX = x;
        g.dataset.posY = y;
        g.dataset.width = w;
        g.dataset.height = h;
        g.dataset.rotation = r;

        var cx = x + w / 2;
        var cy = y + h / 2;
        g.setAttribute('transform', 'rotate(' + r + ' ' + cx + ' ' + cy + ')');

        var mainShape = g.querySelector('.svg-main-shape');
        var labelEl = g.querySelector('.svg-main-label');
        var subLabelEl = g.querySelector('.svg-sub-label');
        var selBox = g.querySelector('.svg-sel-box');
        var rsHandle = g.querySelector('.svg-rs-handle');

        if (type === 'T' && mainShape) {
            var desiredTag = (g.dataset.shape === 'ROUND') ? 'ellipse' : 'rect';
            if (mainShape.tagName.toLowerCase() !== desiredTag) {
                var replacement = document.createElementNS(SVG_NS, desiredTag);
                replacement.setAttribute('class', 'svg-main-shape');
                replacement.setAttribute('fill', mainShape.getAttribute('fill') || 'var(--svg-avail)');
                replacement.setAttribute('stroke', '#FFFFFF');
                replacement.setAttribute('stroke-width', '2.5');
                g.replaceChild(replacement, mainShape);
                mainShape = replacement;
            }
            if (desiredTag === 'rect') {
                mainShape.setAttribute('rx', g.dataset.shape === 'SOFA' ? '18' : '8');
            }
            mainShape.setAttribute('fill', getTableStatusFill(g.dataset.status, g.dataset.slotStatus));
        }

        if (mainShape) {
            if (mainShape.tagName.toLowerCase() === 'ellipse') {
                mainShape.setAttribute('cx', cx);
                mainShape.setAttribute('cy', cy);
                mainShape.setAttribute('rx', w / 2);
                mainShape.setAttribute('ry', h / 2);
            } else {
                mainShape.setAttribute('x', x);
                mainShape.setAttribute('y', y);
                mainShape.setAttribute('width', w);
                mainShape.setAttribute('height', h);
            }
            if (type === 'A' && g.dataset.color) {
                mainShape.setAttribute('fill', g.dataset.color);
            } else if (type === 'W') {
                mainShape.setAttribute('fill', getWallFill(g.dataset.wallType, g.dataset.color));
            }
        }

        if (labelEl) {
            if (type === 'A') {
                labelEl.setAttribute('x', x + 12);
                labelEl.setAttribute('y', y + 24);
                labelEl.textContent = g.dataset.label || 'Khu vực';
            } else if (type === 'W') {
                var labelX = Math.max(65, Math.min(1135, cx));
                labelEl.setAttribute('x', labelX);
                if (h >= 24) {
                    labelEl.setAttribute('y', cy + 4);
                    labelEl.setAttribute('fill', '#FFFFFF');
                } else {
                    labelEl.setAttribute('y', y < 60 ? (y + h + 14) : (y - 6));
                    labelEl.removeAttribute('fill');
                }
                labelEl.textContent = g.dataset.label || '';
            } else if (type === 'T') {
                labelEl.setAttribute('x', cx);
                labelEl.setAttribute('y', cy + 2);
                labelEl.setAttribute('font-size', String(12.5 * tableFontScale));
                labelEl.textContent = g.dataset.label || 'Bàn';
            }
        }
        // Dau "da khoa vi tri": ve o khoa bang hinh SVG o goc (emoji trong SVG hien thanh "??" tren nhieu may)
        var lockBadge = g.querySelector('.svg-lock-badge');
        if (g.dataset.locked === 'true' && (type === 'A' || type === 'T')) {
            if (!lockBadge) {
                lockBadge = document.createElementNS(SVG_NS, 'g');
                lockBadge.setAttribute('class', 'svg-lock-badge');
                lockBadge.style.pointerEvents = 'none';
                var lbTitle = document.createElementNS(SVG_NS, 'title');
                lbTitle.textContent = 'Đang có đơn đặt bàn: khóa vị trí, không kéo / sửa được';
                var lbBg = document.createElementNS(SVG_NS, 'circle');
                lbBg.setAttribute('r', '8');
                lbBg.setAttribute('fill', '#7B1E3B');
                lbBg.setAttribute('stroke', '#FFFFFF');
                lbBg.setAttribute('stroke-width', '1.5');
                var lbShackle = document.createElementNS(SVG_NS, 'path');
                lbShackle.setAttribute('d', 'M -2.4 -0.5 V -2.6 A 2.4 2.4 0 0 1 2.4 -2.6 V -0.5');
                lbShackle.setAttribute('fill', 'none');
                lbShackle.setAttribute('stroke', '#FFFFFF');
                lbShackle.setAttribute('stroke-width', '1.4');
                var lbBody = document.createElementNS(SVG_NS, 'rect');
                lbBody.setAttribute('x', '-3.6');
                lbBody.setAttribute('y', '-0.8');
                lbBody.setAttribute('width', '7.2');
                lbBody.setAttribute('height', '5');
                lbBody.setAttribute('rx', '1');
                lbBody.setAttribute('fill', '#FFFFFF');
                lockBadge.appendChild(lbTitle);
                lockBadge.appendChild(lbBg);
                lockBadge.appendChild(lbShackle);
                lockBadge.appendChild(lbBody);
                g.appendChild(lockBadge);
            }
            var lbX = type === 'A' ? (x + w - 12) : (x + w - 4);
            var lbY = type === 'A' ? (y + 12) : (y + 4);
            lockBadge.setAttribute('transform', 'translate(' + lbX + ' ' + lbY + ')');
        } else if (lockBadge) {
            lockBadge.remove();
        }
        if (subLabelEl && type === 'T') {
            subLabelEl.setAttribute('x', cx);
            subLabelEl.setAttribute('y', cy + 2 + 13 * tableFontScale);
            subLabelEl.setAttribute('font-size', String(9.5 * tableFontScale));
            subLabelEl.textContent = (g.dataset.capacity || '2') + ' khách';
        }
        if (selBox) {
            selBox.setAttribute('x', x - 4);
            selBox.setAttribute('y', y - 4);
            selBox.setAttribute('width', w + 8);
            selBox.setAttribute('height', h + 8);
        }
        if (rsHandle) {
            rsHandle.setAttribute('cx', x + w + 4);
            rsHandle.setAttribute('cy', y + h + 4);
        }
        var rsHandleX = g.querySelector('.svg-rs-handle-x');
        if (rsHandleX) {
            rsHandleX.setAttribute('cx', x + w + 4);
            rsHandleX.setAttribute('cy', y + h / 2);
        }
    }

    function createVirtualSvgNode(item) {
        var g = document.createElementNS(SVG_NS, 'g');
        g.setAttribute('class', 'draggable-item' + (item.type === 'T' ? ' svg-table-group' : ''));
        g.style.cursor = 'move';
        g.dataset.itemType = item.type;
        g.dataset.itemId = item.id != null ? String(item.id) : String(tempIdCounter--);
        g.dataset.label = item.label || 'Mới';
        g.dataset.locked = 'false';
        g.dataset.posX = String(item.x != null ? item.x : 140);
        g.dataset.posY = String(item.y != null ? item.y : 140);
        g.dataset.width = String(item.w != null ? item.w : 72);
        g.dataset.height = String(item.h != null ? item.h : 72);
        g.dataset.rotation = String(item.r != null ? item.r : 0);
        g.dataset.floor = String(item.floor || currentFloor);
        if (item.type === 'A') g.dataset.floorName = floorNames[g.dataset.floor] || ('Tầng ' + g.dataset.floor);

        if (item.type === 'A') {
            g.dataset.color = item.color || '#FCE4EC';
            g.dataset.privacy = item.privacy || 'HIGH';
            var rectA = document.createElementNS(SVG_NS, 'rect');
            rectA.setAttribute('class', 'svg-main-shape svg-area-rect');
            rectA.setAttribute('rx', '12');
            rectA.setAttribute('fill', g.dataset.color);
            g.appendChild(rectA);
            var txtA = document.createElementNS(SVG_NS, 'text');
            txtA.setAttribute('class', 'svg-main-label svg-area-text');
            txtA.textContent = g.dataset.label;
            g.appendChild(txtA);
        } else if (item.type === 'W') {
            g.dataset.wallType = item.wallType || 'SOLID_WALL';
            g.dataset.color = item.color || getWallFill(g.dataset.wallType, null);
            var rectW = document.createElementNS(SVG_NS, 'rect');
            rectW.setAttribute('class', 'svg-main-shape');
            rectW.setAttribute('rx', g.dataset.wallType === 'STAGE' ? '10' : '3');
            rectW.setAttribute('fill', g.dataset.color);
            g.appendChild(rectW);
            var txtW = document.createElementNS(SVG_NS, 'text');
            txtW.setAttribute('class', 'svg-main-label svg-wall-label');
            txtW.setAttribute('text-anchor', 'middle');
            txtW.textContent = g.dataset.label;
            g.appendChild(txtW);
        } else if (item.type === 'T') {
            g.dataset.shape = item.shape || 'ROUND';
            g.dataset.capacity = String(item.capacity || 2);
            g.dataset.surcharge = String(item.surcharge != null ? item.surcharge : 150000);
            g.dataset.status = item.status || 'AVAILABLE';
            g.dataset.slotStatus = item.slotStatus || 'AVAILABLE';
            g.dataset.viewDesc = item.viewDesc || '';
            var shapeEl = (g.dataset.shape === 'ROUND')
                ? document.createElementNS(SVG_NS, 'ellipse')
                : document.createElementNS(SVG_NS, 'rect');
            if (shapeEl.tagName.toLowerCase() === 'rect') {
                shapeEl.setAttribute('rx', g.dataset.shape === 'SOFA' ? '18' : '8');
            }
            shapeEl.setAttribute('class', 'svg-main-shape');
            shapeEl.setAttribute('fill', getTableStatusFill(g.dataset.status, g.dataset.slotStatus));
            shapeEl.setAttribute('stroke', '#FFFFFF');
            shapeEl.setAttribute('stroke-width', '2.5');
            g.appendChild(shapeEl);

            var txtT = document.createElementNS(SVG_NS, 'text');
            txtT.setAttribute('class', 'svg-main-label');
            txtT.setAttribute('text-anchor', 'middle');
            txtT.setAttribute('font-size', '12.5');
            txtT.setAttribute('font-weight', '800');
            txtT.setAttribute('fill', '#FFFFFF');
            txtT.style.pointerEvents = 'none';
            txtT.textContent = g.dataset.label;
            g.appendChild(txtT);

            var subT = document.createElementNS(SVG_NS, 'text');
            subT.setAttribute('class', 'svg-sub-label');
            subT.setAttribute('text-anchor', 'middle');
            subT.setAttribute('font-size', '9.5');
            subT.setAttribute('fill', 'rgba(255,255,255,0.88)');
            subT.style.pointerEvents = 'none';
            subT.textContent = g.dataset.capacity + ' khách';
            g.appendChild(subT);
        }

        var selBox = document.createElementNS(SVG_NS, 'rect');
        selBox.setAttribute('class', 'svg-sel-box');
        selBox.setAttribute('fill', 'none');
        selBox.setAttribute('stroke', '#7B1E3B');
        selBox.setAttribute('stroke-dasharray', '5 3');
        selBox.setAttribute('stroke-width', '2');
        selBox.style.display = 'none';
        g.appendChild(selBox);

        var rsHandle = document.createElementNS(SVG_NS, 'circle');
        rsHandle.setAttribute('class', 'svg-rs-handle');
        rsHandle.setAttribute('r', '7');
        rsHandle.setAttribute('fill', '#FFFFFF');
        rsHandle.setAttribute('stroke', '#7B1E3B');
        rsHandle.setAttribute('stroke-width', '2.5');
        rsHandle.style.cursor = 'nwse-resize';
        rsHandle.style.display = 'none';
        g.appendChild(rsHandle);

        if (item.type === 'W') {
            var rsHandleX = document.createElementNS(SVG_NS, 'circle');
            rsHandleX.setAttribute('class', 'svg-rs-handle-x');
            rsHandleX.setAttribute('r', '6');
            rsHandleX.setAttribute('fill', '#FFF8E7');
            rsHandleX.setAttribute('stroke', '#C8A26A');
            rsHandleX.setAttribute('stroke-width', '2.5');
            rsHandleX.style.cursor = 'ew-resize';
            rsHandleX.style.display = 'none';
            g.appendChild(rsHandleX);
        }

        updateSvgElementGeometry(g);
        return g;
    }

    function renderFloorPolygonOnStage(svgId, editable) {
        var svg = document.getElementById(svgId);
        if (!svg) return;
        var ptsStr = polygonToSvgPoints(currentFloorPolygon);
        var polyEl = svg.querySelector('.svg-floor-polygon');
        if (polyEl) polyEl.setAttribute('points', ptsStr);
        var clipPoly = svg.querySelector('.svg-floor-clip-poly');
        if (clipPoly) clipPoly.setAttribute('points', ptsStr);
        if (editable) {
            renderPolygonVertexHandles(svg);
        }
    }

    function ensureWallEdgeCtxMenu() {
        var menu = document.getElementById('floor-wall-edge-ctx');
        if (!menu) {
            menu = document.createElement('div');
            menu.id = 'floor-wall-edge-ctx';
            menu.className = 'svg-ctx-menu';
            document.body.appendChild(menu);
            document.addEventListener('click', function () { menu.style.display = 'none'; });
        }
        return menu;
    }

    function showWallEdgeContextMenu(e, edgeIdx, svg) {
        e.preventDefault();
        e.stopPropagation();
        var pt = svgPoint(svg, e.clientX, e.clientY);
        var p1 = currentFloorPolygon[edgeIdx];
        var p2 = currentFloorPolygon[(edgeIdx + 1) % currentFloorPolygon.length];
        var dx = p2[0] - p1[0], dy = p2[1] - p1[1];
        var lenSq = dx * dx + dy * dy || 1;
        var t = Math.max(0.08, Math.min(0.92, ((pt.x - p1[0]) * dx + (pt.y - p1[1]) * dy) / lenSq));
        var nx = snap10(p1[0] + t * dx);
        var ny = snap10(p1[1] + t * dy);

        var menu = ensureWallEdgeCtxMenu();
        menu.innerHTML = '';

        var btnAdd = document.createElement('button');
        btnAdd.type = 'button';
        btnAdd.textContent = '+ Thêm đỉnh trên cạnh này';
        btnAdd.onclick = function () {
            if (currentFloorPolygon.length < 24) {
                currentFloorPolygon.splice(edgeIdx + 1, 0, [nx, ny]);
                currentFloorPreset = 'CUSTOM_POLYGON';
                isPolygonEditMode = true;
                updatePresetButtonsUI();
                renderFloorPolygonOnStage('admin-floor-stage', true);
                serializeFloorPlanJson();
                pushHistory();
            }
            menu.style.display = 'none';
        };
        menu.appendChild(btnAdd);

        if (currentFloorPolygon.length > 3) {
            var btnDel = document.createElement('button');
            btnDel.type = 'button';
            btnDel.className = 'danger';
            btnDel.textContent = '× Xóa đỉnh gần nhất';
            btnDel.onclick = function () {
                var bestIdx = 0, bestDist = Infinity;
                currentFloorPolygon.forEach(function (vp, idx) {
                    var d = Math.hypot(vp[0] - pt.x, vp[1] - pt.y);
                    if (d < bestDist) { bestDist = d; bestIdx = idx; }
                });
                currentFloorPolygon.splice(bestIdx, 1);
                currentFloorPreset = 'CUSTOM_POLYGON';
                isPolygonEditMode = true;
                updatePresetButtonsUI();
                renderFloorPolygonOnStage('admin-floor-stage', true);
                clampAllTablesInsideBoundary();
                serializeFloorPlanJson();
                pushHistory();
                menu.style.display = 'none';
            };
            menu.appendChild(btnDel);
        }

        menu.style.left = Math.min(e.clientX, window.innerWidth - 200) + 'px';
        menu.style.top = Math.min(e.clientY, window.innerHeight - 90) + 'px';
        menu.style.display = 'block';
    }

    function renderPolygonVertexHandles(svg) {
        var layer = svg.querySelector('#polygon-vertex-layer');
        if (!layer) return;
        layer.innerHTML = '';

        for (var i = 0; i < currentFloorPolygon.length; i++) {
            (function (edgeIdx) {
                var p1 = currentFloorPolygon[edgeIdx];
                var p2 = currentFloorPolygon[(edgeIdx + 1) % currentFloorPolygon.length];
                var line = document.createElementNS(SVG_NS, 'line');
                line.setAttribute('class', 'svg-wall-edge-hit');
                line.setAttribute('x1', p1[0]);
                line.setAttribute('y1', p1[1]);
                line.setAttribute('x2', p2[0]);
                line.setAttribute('y2', p2[1]);
                line.addEventListener('contextmenu', function (e) { showWallEdgeContextMenu(e, edgeIdx, svg); });
                layer.appendChild(line);
            })(i);
        }

        if (!isPolygonEditMode) return;
        currentFloorPolygon.forEach(function (pt, idx) {
            var c = document.createElementNS(SVG_NS, 'circle');
            c.setAttribute('class', 'svg-vertex-handle');
            c.setAttribute('cx', pt[0]);
            c.setAttribute('cy', pt[1]);
            c.setAttribute('r', '9');
            c.dataset.vertexIndex = String(idx);
            layer.appendChild(c);
        });
    }

    function updatePresetButtonsUI() {
        document.querySelectorAll('.svg-preset-btn[data-preset]').forEach(function (btn) {
            btn.classList.toggle('active-preset', btn.dataset.preset === currentFloorPreset);
        });
        var editBtn = document.getElementById('btn-toggle-polygon-edit');
        if (editBtn) {
            editBtn.classList.toggle('active-preset', isPolygonEditMode);
            editBtn.textContent = isPolygonEditMode ? '✓ Xong sửa đỉnh' : '✎ Tự vẽ đa giác';
        }
    }

    function clampAllTablesInsideBoundary() {
        var svg = document.getElementById('admin-floor-stage');
        if (!svg) return;
        svg.querySelectorAll('g[data-item-type="T"]').forEach(function (g) {
            if (g.dataset.locked === 'true') return;
            var x = parseInt(g.dataset.posX || '0', 10);
            var y = parseInt(g.dataset.posY || '0', 10);
            var w = parseInt(g.dataset.width || '72', 10);
            var h = parseInt(g.dataset.height || '72', 10);
            if (!isRectInsideFloorBoundary(x, y, w, h, currentFloorPolygon)) {
                var pos = findValidPointInsideBoundary(svg, g, w, h);
                g.dataset.posX = String(pos.x);
                g.dataset.posY = String(pos.y);
                updateSvgElementGeometry(g);
            }
        });
    }

    function selectSvgElement(g) {
        var svg = document.getElementById('admin-floor-stage');
        if (!svg) return;
        svg.querySelectorAll('.svg-sel-box, .svg-rs-handle, .svg-rs-handle-x').forEach(function (el) {
            el.style.display = 'none';
        });
        selectedSvgGroup = g;
        if (g && g.dataset.locked !== 'true') {
            var box = g.querySelector('.svg-sel-box');
            var rs = g.querySelector('.svg-rs-handle');
            var rsX = g.querySelector('.svg-rs-handle-x');
            if (box) box.style.display = 'block';
            if (rs) rs.style.display = 'block';
            if (rsX) rsX.style.display = 'block';
        }
        renderAdminInspector();
    }

    function escapeAttr(str) {
        return String(str || '').replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
    }

    function renderAdminInspector() {
        var box = document.getElementById('admin-svg-inspector');
        if (!box) return;
        if (!selectedSvgGroup) {
            box.innerHTML = '<p class="text-muted mb-0" style="font-size: 0.84rem;">Bấm chọn <strong>Bàn</strong>, <strong>Khu vực</strong> hoặc <strong>Tường / Cửa</strong> trên sơ đồ để chỉnh sửa kích thước, màu sắc, xoay góc hoặc phụ phí.</p>';
            return;
        }
        var d = selectedSvgGroup.dataset;
        if (d.locked === 'true') {
            box.innerHTML = '<div class="alert alert-warning mb-0" style="font-size: 0.84rem;"><i class="fa-solid fa-lock"></i> <strong>' + escapeAttr(d.label) + '</strong> đang có đơn đặt bàn hiệu lực. Hệ thống tạm khóa kéo thả/xóa để bảo vệ lịch đặt của khách.</div>';
            return;
        }

        var svg = document.getElementById('admin-floor-stage');
        var typeTitle = d.itemType === 'A' ? 'Khu vực không gian' : (d.itemType === 'W' ? 'Kiến trúc (Tường / Cửa)' : 'Bàn hẹn hò');
        var areaHint = '';
        if (d.itemType === 'T') {
            var areaName = detectAreaNameForTable(svg, parseInt(d.posX, 10), parseInt(d.posY, 10), parseInt(d.width, 10), parseInt(d.height, 10));
            areaHint = '<div class="mb-2" style="font-size: 0.8rem; color: var(--color-primary);">Thuộc khu vực: <strong>' + escapeAttr(areaName) + '</strong></div>';
        }

        var html = '<div style="font-weight: 800; color: var(--color-primary); margin-bottom: 6px;">' + typeTitle + '</div>'
            + areaHint
            + '<div class="form-group mb-2"><label class="form-label">Tên / Mã hiển thị</label><input type="text" id="insp_label" class="form-control" value="' + escapeAttr(d.label) + '"></div>'
            + '<div class="svg-inspector-grid-2 mb-2">'
            + '  <div><label class="form-label">Rộng (px)</label><input type="number" id="insp_w" class="form-control" step="10" min="10" max="1150" value="' + escapeAttr(d.width) + '"></div>'
            + '  <div><label class="form-label">Cao (px)</label><input type="number" id="insp_h" class="form-control" step="10" min="10" max="660" value="' + escapeAttr(d.height) + '"></div>'
            + '</div>'
            + '<div class="form-group mb-2"><label class="form-label">Góc xoay (°)</label>'
            + '  <div style="display: flex; gap: 6px;">'
            + '    <input type="number" id="insp_r" class="form-control" step="15" min="-180" max="360" value="' + escapeAttr(d.rotation || '0') + '">'
            + '    <button type="button" class="btn btn-outline btn-sm" onclick="SvgFloorPlan.rotateSelected90()" style="white-space: nowrap;">Xoay 90°</button>'
            + '  </div>'
            + '</div>';

        if (d.itemType === 'A') {
            html += '<div class="svg-inspector-grid-2 mb-2">'
                + '  <div><label class="form-label">Mức riêng tư</label><select id="insp_privacy" class="form-select">'
                + '    <option value="EXCLUSIVE_PRIVATE"' + (d.privacy === 'EXCLUSIVE_PRIVATE' ? ' selected' : '') + '>Phòng riêng VIP</option>'
                + '    <option value="HIGH"' + (d.privacy === 'HIGH' ? ' selected' : '') + '>Riêng tư cao</option>'
                + '    <option value="STANDARD"' + (d.privacy === 'STANDARD' ? ' selected' : '') + '>Tiêu chuẩn</option>'
                + '  </select></div>'
                + '  <div><label class="form-label">Màu nền</label><input type="color" id="insp_color" class="form-control" style="height: 38px; padding: 3px;" value="' + escapeAttr(d.color || '#FCE4EC') + '"></div>'
                + '</div>';
        } else if (d.itemType === 'W') {
            html += '<div class="svg-inspector-grid-2 mb-2">'
                + '  <div><label class="form-label">Loại</label><select id="insp_wallType" class="form-select">'
                + '    <option value="SOLID_WALL"' + (d.wallType === 'SOLID_WALL' ? ' selected' : '') + '>Tường ngăn</option>'
                + '    <option value="DOOR"' + (d.wallType === 'DOOR' ? ' selected' : '') + '>Cửa ra vào</option>'
                + '    <option value="WINDOW"' + (d.wallType === 'WINDOW' ? ' selected' : '') + '>Cửa kính / View</option>'
                + '  </select></div>'
                + '  <div><label class="form-label">Màu sắc</label><input type="color" id="insp_color" class="form-control" style="height: 38px; padding: 3px;" value="' + escapeAttr(d.color || '#6E2B42') + '"></div>'
                + '</div>';
        } else if (d.itemType === 'T') {
            html += '<div class="svg-inspector-grid-2 mb-2">'
                + '  <div><label class="form-label">Kiểu dáng</label><select id="insp_shape" class="form-select">'
                + '    <option value="ROUND"' + (d.shape === 'ROUND' ? ' selected' : '') + '>Bàn tròn</option>'
                + '    <option value="SQUARE"' + (d.shape === 'SQUARE' ? ' selected' : '') + '>Bàn vuông</option>'
                + '    <option value="RECT"' + (d.shape === 'RECT' ? ' selected' : '') + '>Bàn chữ nhật</option>'
                + '    <option value="SOFA"' + (d.shape === 'SOFA' ? ' selected' : '') + '>Sofa đôi</option>'
                + '  </select></div>'
                + '  <div><label class="form-label">Trạng thái</label><select id="insp_status" class="form-select">'
                + '    <option value="AVAILABLE"' + (d.status === 'AVAILABLE' ? ' selected' : '') + '>Sẵn sàng</option>'
                + '    <option value="MAINTENANCE"' + (d.status !== 'AVAILABLE' ? ' selected' : '') + '>Bảo trì</option>'
                + '  </select></div>'
                + '  <div><label class="form-label">Sức chứa</label><input type="number" id="insp_cap" class="form-control" min="1" max="20" value="' + escapeAttr(d.capacity || '2') + '"></div>'
                + '  <div><label class="form-label">Phụ phí (đ)</label><input type="number" id="insp_sur" class="form-control" step="50000" min="0" value="' + escapeAttr(d.surcharge || '0') + '"></div>'
                + '</div>'
                + '<div class="form-group mb-2"><label class="form-label">Mô tả góc nhìn</label><input type="text" id="insp_viewDesc" class="form-control" value="' + escapeAttr(d.viewDesc || '') + '" placeholder="VD: Góc cửa sổ ngắm phố đêm..."></div>';

            var tid = parseInt(d.itemId || '0', 10);
            if (tid > 0) {
                var pCount = parseInt(d.photoCount || '0', 10);
                html += '<div class="mb-2" style="padding: 8px 10px; border: 1px dashed var(--color-border); border-radius: 8px; background: var(--color-bg-soft);">'
                    + '  <div class="flex-between" style="align-items: center; gap: 8px;">'
                    + '    <span style="font-size: 0.78rem; font-weight: 600;"><i class="fa-regular fa-image"></i> Ảnh bàn (' + pCount + ')</span>'
                    + '    <button type="button" class="btn btn-outline btn-sm" onclick="openPhotoModalForTable(\'' + tid + '\', \'' + escapeAttr(d.label) + '\')"><i class="fa-solid fa-camera"></i> + Tải ảnh bàn</button>'
                    + '  </div>'
                    + '</div>';
            } else {
                html += '<div class="text-muted mb-2" style="font-size: 0.75rem;"><i class="fa-solid fa-circle-info"></i> Bấm "Lưu toàn bộ Sơ đồ SVG" để có thể tải ảnh cho bàn mới này.</div>';
            }
        }

        html += '<div style="display: flex; gap: 6px; margin-top: 10px;">'
            + '  <button type="button" class="btn btn-outline btn-sm" style="flex: 1;" onclick="SvgFloorPlan.duplicateSelected()"><i class="fa-regular fa-copy"></i> Nhân bản</button>'
            + '  <button type="button" class="btn btn-danger btn-sm" style="flex: 1;" onclick="SvgFloorPlan.deleteSelected()"><i class="fa-solid fa-trash"></i> Xóa</button>'
            + '</div>';

        box.innerHTML = html;

        bindInspectorInput('insp_label', function (v) { selectedSvgGroup.dataset.label = v; });
        bindInspectorInput('insp_w', function (v) { selectedSvgGroup.dataset.width = String(Math.max(10, parseInt(v || '10', 10))); });
        bindInspectorInput('insp_h', function (v) { selectedSvgGroup.dataset.height = String(Math.max(10, parseInt(v || '10', 10))); });
        bindInspectorInput('insp_r', function (v) { selectedSvgGroup.dataset.rotation = String(parseInt(v || '0', 10)); });
        bindInspectorInput('insp_privacy', function (v) { selectedSvgGroup.dataset.privacy = v; }, 'change');
        bindInspectorInput('insp_color', function (v) { selectedSvgGroup.dataset.color = v; });
        bindInspectorInput('insp_wallType', function (v) {
            selectedSvgGroup.dataset.wallType = v;
            selectedSvgGroup.dataset.color = getWallFill(v, null);
        }, 'change');
        bindInspectorInput('insp_shape', function (v) { selectedSvgGroup.dataset.shape = v; }, 'change');
        bindInspectorInput('insp_status', function (v) { selectedSvgGroup.dataset.status = v; }, 'change');
        bindInspectorInput('insp_cap', function (v) { selectedSvgGroup.dataset.capacity = v; });
        bindInspectorInput('insp_sur', function (v) { selectedSvgGroup.dataset.surcharge = v; });
        bindInspectorInput('insp_viewDesc', function (v) { selectedSvgGroup.dataset.viewDesc = v; });
    }

    function bindInspectorInput(id, setter, evt) {
        var el = document.getElementById(id);
        if (!el) return;
        var eventName = evt || 'input';
        el.addEventListener(eventName, function () {
            if (!selectedSvgGroup) return;
            setter(el.value);
            updateSvgElementGeometry(selectedSvgGroup);
            serializeFloorPlanJson();
            if (eventName === 'change') pushHistory();
        });
        if (eventName !== 'change') {
            el.addEventListener('change', function () {
                pushHistory();
            });
        }
    }

    function serializeFloorPlanJson() {
        var stage = document.getElementById('admin-floor-stage');
        if (!stage) return '{}';
        var areas = [], walls = [], tables = [];
        stage.querySelectorAll('.draggable-item').forEach(function (el) {
            var d = el.dataset;
            var base = {
                id: parseInt(d.itemId || '0', 10),
                label: d.label || '',
                x: parseInt(d.posX || '0', 10),
                y: parseInt(d.posY || '0', 10),
                w: parseInt(d.width || '60', 10),
                h: parseInt(d.height || '60', 10),
                r: parseInt(d.rotation || '0', 10),
                floor: parseInt(d.floor || '1', 10)
            };
            if (d.itemType === 'A') {
                base.color = d.color || '#FCE4EC';
                base.privacy = d.privacy || 'HIGH';
                base.floorName = floorNames[String(base.floor)] || d.floorName || ('Tầng ' + base.floor);
                areas.push(base);
            } else if (d.itemType === 'W') {
                base.wallType = d.wallType || 'SOLID_WALL';
                base.color = d.color || '#6E2B42';
                walls.push(base);
            } else if (d.itemType === 'T') {
                base.shape = d.shape || 'ROUND';
                base.capacity = parseInt(d.capacity || '2', 10);
                base.surcharge = parseFloat(d.surcharge || '0');
                base.status = d.status || 'AVAILABLE';
                base.viewDesc = d.viewDesc || '';
                tables.push(base);
            }
        });
        var payload = JSON.stringify({
            floorShapePreset: currentFloorPreset,
            floorBoundaryPoints: JSON.stringify(currentFloorPolygon),
            areas: areas,
            walls: walls,
            tables: tables
        });
        var inp = document.getElementById('svgLayoutJsonInput');
        if (inp) inp.value = payload;
        var summaryEl = document.getElementById('svg-element-summary');
        if (summaryEl) {
            summaryEl.textContent = areas.length + ' khu vực · ' + walls.length + ' tường/cửa · ' + tables.length + ' bàn';
        }
        return payload;
    }

    function hideObjContextMenu() {
        var m = document.getElementById('svg-obj-ctx-menu');
        if (m) m.style.display = 'none';
    }

    function initAdminDesigner() {
        var svg = document.getElementById('admin-floor-stage');
        if (!svg) return;

        currentFloorPreset = svg.dataset.preset || 'RECTANGLE';
        currentFloorPolygon = parseFloorPolygon(svg.dataset.boundary || '');
        svg.querySelectorAll('g[data-item-type="W"]').forEach(function (wEl) {
            updateSvgElementGeometry(wEl);
        });
        // Ve dau o khoa cho ban / khu vuc dang co don dat ban (khong cho keo)
        svg.querySelectorAll('g.draggable-item[data-locked="true"]').forEach(function (el) {
            updateSvgElementGeometry(el);
        });
        updatePresetButtonsUI();
        renderFloorPolygonOnStage('admin-floor-stage', true);
        initFloorsFromStage();
        renderAdminInspector();
        serializeFloorPlanJson();
        undoStack = [];
        redoStack = [];
        initialSnapshotKey = '';
        pushHistory();
        if (undoStack.length > 0) initialSnapshotKey = undoStack[0].key;
        setDirtyState(false);

        var dragState = null;

        svg.addEventListener('pointerdown', function (ev) {
            if (ev.button === 2) return;
            hideObjContextMenu();

            var vh = ev.target.closest('.svg-vertex-handle');
            if (vh && isPolygonEditMode) {
                dragState = { mode: 'vertex', vertexIndex: parseInt(vh.dataset.vertexIndex, 10) };
                ev.preventDefault();
                return;
            }

            var rsHandleX = ev.target.closest('.svg-rs-handle-x');
            var rsHandle = ev.target.closest('.svg-rs-handle');
            var g = ev.target.closest('.draggable-item');
            if (!g) {
                selectSvgElement(null);
                return;
            }
            selectSvgElement(g);
            if (g.dataset.locked === 'true') return;

            var p0 = svgPoint(svg, ev.clientX, ev.clientY);
            dragState = {
                g: g,
                mode: rsHandleX ? 'resize-x' : (rsHandle ? 'resize' : 'move'),
                startX: p0.x,
                startY: p0.y,
                origX: parseInt(g.dataset.posX || '0', 10),
                origY: parseInt(g.dataset.posY || '0', 10),
                origW: parseInt(g.dataset.width || '72', 10),
                origH: parseInt(g.dataset.height || '72', 10)
            };
            ev.preventDefault();
        });

        window.addEventListener('pointermove', function (ev) {
            if (!dragState) return;
            var p = svgPoint(svg, ev.clientX, ev.clientY);

            if (dragState.mode === 'vertex') {
                var vx = Math.max(20, Math.min(1180, snap10(p.x)));
                var vy = Math.max(20, Math.min(680, snap10(p.y)));
                var testPoly = currentFloorPolygon.map(function (pt, idx) {
                    return idx === dragState.vertexIndex ? [vx, vy] : [pt[0], pt[1]];
                });
                if (!isValidFloorPolygon(testPoly)) {
                    flashBoundaryWarning(svg);
                    return;
                }
                currentFloorPolygon[dragState.vertexIndex] = [vx, vy];
                currentFloorPreset = 'CUSTOM_POLYGON';
                updatePresetButtonsUI();
                renderFloorPolygonOnStage('admin-floor-stage', true);
                return;
            }

            var dx = p.x - dragState.startX;
            var dy = p.y - dragState.startY;
            var g = dragState.g;

            if (dragState.mode === 'move') {
                var nx = Math.max(0, Math.min(1200 - dragState.origW, snap10(dragState.origX + dx)));
                var ny = Math.max(0, Math.min(700 - dragState.origH, snap10(dragState.origY + dy)));
                if (g.dataset.itemType === 'T') {
                    if (!isRectInsideFloorBoundary(nx, ny, dragState.origW, dragState.origH, currentFloorPolygon)) {
                        flashBoundaryWarning(svg);
                        return;
                    }
                    if (isTableOverlappingAnyOther(svg, g, nx, ny, dragState.origW, dragState.origH)) return;
                }
                g.dataset.posX = String(nx);
                g.dataset.posY = String(ny);
            } else if (dragState.mode === 'resize-x') {
                var nwx = Math.max(20, Math.min(1200 - dragState.origX, snap10(dragState.origW + dx)));
                g.dataset.width = String(nwx);
            } else {
                var nw = Math.max(12, Math.min(1200 - dragState.origX, snap10(dragState.origW + dx)));
                var nh = Math.max(12, Math.min(700 - dragState.origY, snap10(dragState.origH + dy)));
                if (g.dataset.itemType === 'T') {
                    nw = Math.max(40, nw);
                    nh = Math.max(40, nh);
                    if (!isRectInsideFloorBoundary(dragState.origX, dragState.origY, nw, nh, currentFloorPolygon)) {
                        flashBoundaryWarning(svg);
                        return;
                    }
                    if (isTableOverlappingAnyOther(svg, g, dragState.origX, dragState.origY, nw, nh)) return;
                }
                g.dataset.width = String(nw);
                g.dataset.height = String(nh);
            }
            updateSvgElementGeometry(g);
            renderAdminInspector();
            serializeFloorPlanJson();
        });

        window.addEventListener('pointerup', function () {
            if (!dragState) return;
            if (dragState.mode === 'vertex') clampAllTablesInsideBoundary();
            dragState = null;
            serializeFloorPlanJson();
            pushHistory();
        });

        svg.addEventListener('contextmenu', function (ev) {
            var vh = ev.target.closest('.svg-vertex-handle');
            if (vh && isPolygonEditMode) {
                ev.preventDefault();
                if (currentFloorPolygon.length > 3) {
                    currentFloorPolygon.splice(parseInt(vh.dataset.vertexIndex, 10), 1);
                    renderFloorPolygonOnStage('admin-floor-stage', true);
                    clampAllTablesInsideBoundary();
                    serializeFloorPlanJson();
                    pushHistory();
                }
                return;
            }
            var g = ev.target.closest('.draggable-item');
            if (!g || g.dataset.locked === 'true') return;
            ev.preventDefault();
            selectSvgElement(g);
            var m = document.getElementById('svg-obj-ctx-menu');
            if (m) {
                m.style.left = Math.min(ev.clientX, window.innerWidth - 190) + 'px';
                m.style.top = Math.min(ev.clientY, window.innerHeight - 120) + 'px';
                m.style.display = 'block';
            }
        });

        document.addEventListener('pointerdown', function (ev) {
            if (!ev.target.closest('#svg-obj-ctx-menu')) hideObjContextMenu();
        });

        document.addEventListener('keydown', function (ev) {
            if (!document.getElementById('admin-floor-stage')) return;
            var tag = ev.target && ev.target.tagName ? ev.target.tagName.toUpperCase() : '';
            if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT') return;
            if (!(ev.ctrlKey || ev.metaKey) || ev.altKey) return;
            var k = (ev.key || '').toLowerCase();
            if (k === 'z' && !ev.shiftKey) {
                ev.preventDefault();
                window.SvgFloorPlan.undo();
            } else if (k === 'y' || (k === 'z' && ev.shiftKey)) {
                ev.preventDefault();
                window.SvgFloorPlan.redo();
            }
        });

        window.addEventListener('beforeunload', function (ev) {
            if (isDirty && !isSubmittingLayout) {
                ev.preventDefault();
                ev.returnValue = '';
            }
        });

        document.addEventListener('click', function (ev) {
            if (!isDirty || isSubmittingLayout) return;
            var link = ev.target.closest('a[href]');
            if (!link) return;
            var href = link.getAttribute('href') || '';
            if (!href || href.charAt(0) === '#' || href.indexOf('javascript:') === 0) return;
            if (!window.confirm('Bạn có thay đổi sơ đồ chưa lưu! Nếu rời trang, các chỉnh sửa sẽ bị mất.\n\nNhấn OK để rời trang, hoặc Hủy để ở lại và bấm "Lưu toàn bộ Sơ đồ SVG".')) {
                ev.preventDefault();
            } else {
                isDirty = false;
            }
        }, true);
    }

    function initGuestFloorMap() {
        var svg = document.getElementById('guest-floor-stage');
        if (!svg) return;
        currentFloorPolygon = parseFloorPolygon(svg.dataset.boundary || '');
        renderFloorPolygonOnStage('guest-floor-stage', false);
    }

    function applyTableFontScale() {
        document.querySelectorAll('g[data-item-type="T"]').forEach(function (g) {
            var cx = Number(g.dataset.x || 0) + Number(g.dataset.w || 0) / 2;
            var main = g.querySelector('.svg-main-label'), sub = g.querySelector('.svg-sub-label');
            if (main) main.setAttribute('font-size', String(12.5 * tableFontScale));
            if (sub) {
                sub.setAttribute('font-size', String(9.5 * tableFontScale));
                if (main && main.getAttribute('y')) sub.setAttribute('y', Number(main.getAttribute('y')) + 13 * tableFontScale);
            }
        });
        var sel = document.getElementById('svgFontScale');
        if (sel) sel.value = String(tableFontScale);
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', applyTableFontScale);
    else setTimeout(applyTableFontScale, 0);

    window.SvgFloorPlan = {
        /** Chinh co chu ten ban / so khach tren so do (luu trong trinh duyet, dung chung voi so do check-in). */
        setTableFontScale: function (s) {
            tableFontScale = parseFloat(s) || 1;
            try { localStorage.setItem('lfmFontScale', String(tableFontScale)); } catch (e) { /* bo qua */ }
            applyTableFontScale();
        },
        applyPreset: function (presetKey) {
            if (!FLOOR_PRESETS[presetKey]) return;
            currentFloorPreset = presetKey;
            currentFloorPolygon = FLOOR_PRESETS[presetKey].map(function (p) { return [p[0], p[1]]; });
            isPolygonEditMode = false;
            updatePresetButtonsUI();
            renderFloorPolygonOnStage('admin-floor-stage', true);
            clampAllTablesInsideBoundary();
            serializeFloorPlanJson();
            pushHistory();
        },
        togglePolygonMode: function () {
            isPolygonEditMode = !isPolygonEditMode;
            if (isPolygonEditMode) currentFloorPreset = 'CUSTOM_POLYGON';
            updatePresetButtonsUI();
            renderFloorPolygonOnStage('admin-floor-stage', true);
        },
        addPolygonVertex: function () {
            if (currentFloorPolygon.length >= 24) return;
            var bestIdx = 0, bestLen = -1;
            for (var i = 0; i < currentFloorPolygon.length; i++) {
                var a = currentFloorPolygon[i], b = currentFloorPolygon[(i + 1) % currentFloorPolygon.length];
                var len = Math.hypot(b[0] - a[0], b[1] - a[1]);
                if (len > bestLen) { bestLen = len; bestIdx = i; }
            }
            var p0 = currentFloorPolygon[bestIdx], p1 = currentFloorPolygon[(bestIdx + 1) % currentFloorPolygon.length];
            currentFloorPolygon.splice(bestIdx + 1, 0, [snap10((p0[0] + p1[0]) / 2), snap10((p0[1] + p1[1]) / 2)]);
            currentFloorPreset = 'CUSTOM_POLYGON';
            isPolygonEditMode = true;
            updatePresetButtonsUI();
            renderFloorPolygonOnStage('admin-floor-stage', true);
            serializeFloorPlanJson();
            pushHistory();
        },
        quickAdd: function (kind) {
            var svg = document.getElementById('admin-floor-stage');
            var layer = document.getElementById('admin-floor-items-layer');
            if (!svg || !layer) return;
            var item;
            if (kind === 'wall_h') item = { type: 'W', wallType: 'SOLID_WALL', label: 'Tường ngăn', x: 240, y: 200, w: 220, h: 12, r: 0, color: '#6E2B42' };
            else if (kind === 'wall_v') item = { type: 'W', wallType: 'SOLID_WALL', label: 'Vách dọc', x: 420, y: 140, w: 12, h: 220, r: 0, color: '#6E2B42' };
            else if (kind === 'door') item = { type: 'W', wallType: 'DOOR', label: 'Cửa ra vào', x: 540, y: 630, w: 120, h: 14, r: 0, color: '#C8A26A' };
            else if (kind === 'window') item = { type: 'W', wallType: 'WINDOW', label: 'Cửa kính View', x: 320, y: 40, w: 260, h: 10, r: 0, color: '#0284C7' };
            else if (kind === 'area') {
                var ac = svg.querySelectorAll('g[data-item-type="A"]').length + 1;
                var palette = ['#FCE4EC', '#FEF3C7', '#E0F2FE', '#EDE9FE', '#DCFCE7'];
                item = { type: 'A', label: 'Khu vực ' + ac, x: 80 + ((ac - 1) % 2) * 460, y: 80, w: 380, h: 240, r: 0, color: palette[ac % palette.length], privacy: 'HIGH' };
            } else {
                var tc = svg.querySelectorAll('g[data-item-type="T"]').length + 1;
                var w = kind === 'RECT' ? 96 : (kind === 'SOFA' ? 106 : 72);
                var h = (kind === 'RECT' || kind === 'SOFA') ? 58 : 72;
                var pos = findValidPointInsideBoundary(svg, null, w, h);
                item = { type: 'T', label: 'B' + (tc < 10 ? '0' + tc : tc), shape: kind, x: pos.x, y: pos.y, w: w, h: h, r: 0, capacity: 2, surcharge: 150000, status: 'AVAILABLE' };
            }
            var g = createVirtualSvgNode(item);
            if (item.type === 'A') {
                var fw = layer.querySelector('g[data-item-type="W"], g[data-item-type="T"]');
                if (fw) layer.insertBefore(g, fw); else layer.appendChild(g);
            } else if (item.type === 'W') {
                var ft = layer.querySelector('g[data-item-type="T"]');
                if (ft) layer.insertBefore(g, ft); else layer.appendChild(g);
            } else {
                layer.appendChild(g);
            }
            selectSvgElement(g);
            serializeFloorPlanJson();
            pushHistory();
        },
        rotateSelected90: function () {
            if (!selectedSvgGroup || selectedSvgGroup.dataset.locked === 'true') return;
            var d = selectedSvgGroup.dataset;
            var ow = parseInt(d.width || '60', 10), oh = parseInt(d.height || '60', 10);
            if (d.itemType === 'W' || ow !== oh) {
                d.width = String(oh);
                d.height = String(ow);
            } else {
                d.rotation = String((parseInt(d.rotation || '0', 10) + 90) % 360);
            }
            updateSvgElementGeometry(selectedSvgGroup);
            renderAdminInspector();
            serializeFloorPlanJson();
            pushHistory();
            hideObjContextMenu();
        },
        duplicateSelected: function () {
            if (!selectedSvgGroup || selectedSvgGroup.dataset.locked === 'true') return;
            var svg = document.getElementById('admin-floor-stage');
            var layer = document.getElementById('admin-floor-items-layer');
            if (!svg || !layer) return;
            var d = selectedSvgGroup.dataset;
            var copy = {
                type: d.itemType,
                label: d.itemType === 'T' ? (d.label + 'B') : (d.label + ' (bản sao)'),
                x: Math.min(1080, parseInt(d.posX || '100', 10) + 30),
                y: Math.min(580, parseInt(d.posY || '100', 10) + 30),
                w: parseInt(d.width || '72', 10),
                h: parseInt(d.height || '72', 10),
                r: parseInt(d.rotation || '0', 10),
                color: d.color,
                privacy: d.privacy,
                wallType: d.wallType,
                shape: d.shape,
                capacity: parseInt(d.capacity || '2', 10),
                surcharge: parseFloat(d.surcharge || '0'),
                status: 'AVAILABLE',
                viewDesc: d.viewDesc || ''
            };
            if (copy.type === 'T') {
                var pos = findValidPointInsideBoundary(svg, null, copy.w, copy.h);
                copy.x = pos.x;
                copy.y = pos.y;
            }
            var g = createVirtualSvgNode(copy);
            if (copy.type === 'A') {
                var fw = layer.querySelector('g[data-item-type="W"], g[data-item-type="T"]');
                if (fw) layer.insertBefore(g, fw); else layer.appendChild(g);
            } else if (copy.type === 'W') {
                var ft = layer.querySelector('g[data-item-type="T"]');
                if (ft) layer.insertBefore(g, ft); else layer.appendChild(g);
            } else {
                layer.appendChild(g);
            }
            selectSvgElement(g);
            serializeFloorPlanJson();
            pushHistory();
            hideObjContextMenu();
        },
        deleteSelected: function () {
            if (!selectedSvgGroup || selectedSvgGroup.dataset.locked === 'true') return;
            selectedSvgGroup.remove();
            selectedSvgGroup = null;
            hideObjContextMenu();
            renderAdminInspector();
            serializeFloorPlanJson();
            pushHistory();
        },
        undo: function () {
            if (undoStack.length <= 1) return;
            var cur = undoStack.pop();
            redoStack.push(cur);
            restoreSnapshot(undoStack[undoStack.length - 1]);
        },
        redo: function () {
            if (redoStack.length === 0) return;
            var next = redoStack.pop();
            undoStack.push(next);
            restoreSnapshot(next);
        },
        selectFloor: function (f) {
            currentFloor = parseInt(f, 10) || 1;
            hideObjContextMenu();
            applyFloorFilter();
        },
        addFloor: function () {
            var floors = collectFloors();
            var next = (floors.length ? floors[floors.length - 1] : 0) + 1;
            var name = window.prompt('Tên tầng mới:', 'Tầng ' + next);
            if (name === null) return;
            floorNames[String(next)] = (name || '').trim() || ('Tầng ' + next);
            currentFloor = next;
            applyFloorFilter();
            // Moi tang can it nhat 1 khu vuc de gan ban
            window.SvgFloorPlan.quickAdd('area');
        },
        renameFloor: function () {
            var key = String(currentFloor);
            var name = window.prompt('Đổi tên tầng:', floorNames[key] || ('Tầng ' + currentFloor));
            if (name === null) return;
            floorNames[key] = (name || '').trim() || ('Tầng ' + currentFloor);
            var stage = document.getElementById('admin-floor-stage');
            if (stage) {
                stage.querySelectorAll('g[data-item-type="A"]').forEach(function (a) {
                    if (parseInt(a.dataset.floor || '1', 10) === currentFloor) a.dataset.floorName = floorNames[key];
                });
            }
            renderFloorTabs();
            serializeFloorPlanJson();
            pushHistory();
        },
        submitLayoutForm: function () {
            isSubmittingLayout = true;
            setDirtyState(false);
            serializeFloorPlanJson();
            var form = document.getElementById('svgFloorPlanSaveForm');
            if (form) form.submit();
        }
    };

    document.addEventListener('DOMContentLoaded', function () {
        initAdminDesigner();
        initGuestFloorMap();
    });
})();
