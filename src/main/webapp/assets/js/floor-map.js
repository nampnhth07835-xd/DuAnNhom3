/*
 * So do ban truc tiep nhieu tang (dung chung cho Khach dat ban va Nhan vien / Admin check-in).
 *   LiveFloorMap.render(container, data, options)
 *     data    = { boundary: [[x,y],...], areas: [...], walls: [...], tables: [...] }
 *     options = { onTableClick(table), selectedTableId, guestCount, staffMode, floor }
 *   FloorTabs.attach(svgId, tabsBoxId) : loc theo tang cho so do SVG render san tren server (data-floor).
 */
(function () {
    var SVG_NS = 'http://www.w3.org/2000/svg';

    var STATUS = {
        AVAILABLE: { fill: '#1E7E57', label: 'Trống' },
        HOLD: { fill: '#B76E15', label: 'Đang giữ chỗ' },
        PENDING: { fill: '#D97706', label: 'Chờ cọc / chờ duyệt' },
        BOOKED: { fill: '#7B1E3B', label: 'Đã đặt' },
        OCCUPIED: { fill: '#2563EB', label: 'Khách đang ngồi' },
        BLOCKED: { fill: '#9CA3AF', label: 'Bảo trì' }
    };

    var TYPES = [
        { key: 'ALL', label: 'Tất cả loại bàn' },
        { key: 'TWO_SEAT', label: 'Bàn đôi (2 người)' },
        { key: 'FOUR_SEAT', label: 'Bàn 4 người' },
        { key: 'SIX_PLUS', label: 'Bàn nhóm 6+' }
    ];

    function el(tag, attrs, text) {
        var n = document.createElementNS(SVG_NS, tag);
        Object.keys(attrs || {}).forEach(function (k) { n.setAttribute(k, attrs[k]); });
        if (text != null) n.textContent = text;
        return n;
    }

    function html(tag, cls, text) {
        var n = document.createElement(tag);
        if (cls) n.className = cls;
        if (text != null) n.textContent = text;
        return n;
    }

    function tableStatus(t) {
        if (t.mapStatus) return t.mapStatus;
        if (t.status && t.status !== 'AVAILABLE') return 'BLOCKED';
        var s = t.currentSlotStatus || 'AVAILABLE';
        if (s === 'HOLD_TEMPORARY') return 'HOLD';
        if (s === 'BOOKED') return 'BOOKED';
        if (s === 'BLOCKED') return 'BLOCKED';
        return 'AVAILABLE';
    }

    function floorOf(item) { return parseInt(item.floorNumber || 1, 10) || 1; }

    function floorList(data) {
        var map = {};
        (data.areas || []).forEach(function (a) {
            var f = floorOf(a);
            if (!map[f]) map[f] = a.floorName || ('Tầng ' + f);
        });
        (data.tables || []).forEach(function (t) {
            var f = floorOf(t);
            if (!map[f]) map[f] = t.floorName || ('Tầng ' + f);
        });
        if (!Object.keys(map).length) map[1] = 'Tầng 1';
        return Object.keys(map).map(function (k) { return { floor: parseInt(k, 10), name: map[k] }; })
            .sort(function (a, b) { return a.floor - b.floor; });
    }

    function render(container, data, options) {
        if (!container) return null;
        options = options || {};
        var state = {
            floor: options.floor || null,
            type: 'ALL',
            selectedTableId: options.selectedTableId != null ? String(options.selectedTableId) : null
        };
        var floors = floorList(data);
        if (!state.floor || !floors.some(function (f) { return f.floor === state.floor; })) {
            // Mac dinh: tang cua ban dang chon, neu khong thi tang dau tien
            var sel = (data.tables || []).filter(function (t) { return String(t.tableId) === state.selectedTableId; })[0];
            state.floor = sel ? floorOf(sel) : floors[0].floor;
        }

        container.innerHTML = '';
        container.classList.add('live-floor-map');

        var toolbar = html('div', 'lfm-toolbar');
        var floorTabs = html('div', 'lfm-floor-tabs');
        var typeSel = document.createElement('select');
        typeSel.className = 'form-select lfm-type-select';
        TYPES.forEach(function (tp) {
            var o = document.createElement('option');
            o.value = tp.key;
            o.textContent = tp.label;
            typeSel.appendChild(o);
        });
        typeSel.addEventListener('change', function () { state.type = typeSel.value; draw(); });
        var typeWrap = html('label', 'lfm-type');
        var typeIcon = html('i', 'fa-solid fa-chair');
        typeWrap.appendChild(typeIcon);
        typeWrap.appendChild(typeSel);
        toolbar.appendChild(floorTabs);
        toolbar.appendChild(typeWrap);
        container.appendChild(toolbar);

        var stageWrap = html('div', 'svg-stage-wrap lfm-stage');
        var svg = el('svg', { viewBox: '0 0 1200 700', class: 'plan-svg' });
        stageWrap.appendChild(svg);
        container.appendChild(stageWrap);

        var legend = html('div', 'svg-legend-row lfm-legend');
        var legendKeys = options.staffMode
            ? ['AVAILABLE', 'PENDING', 'BOOKED', 'OCCUPIED', 'HOLD', 'BLOCKED']
            : ['AVAILABLE', 'HOLD', 'BOOKED', 'BLOCKED'];
        legendKeys.forEach(function (k) {
            var s = html('span');
            var dot = html('i', 'svg-legend-dot');
            dot.style.background = STATUS[k].fill;
            s.appendChild(dot);
            s.appendChild(document.createTextNode(' ' + STATUS[k].label));
            legend.appendChild(s);
        });
        if (options.staffMode) {
            // Ban con trong luc nay nhung da co don sap toi (trong 24 gio)
            var up = html('span');
            var ring = html('i', 'svg-legend-dot');
            ring.style.background = 'transparent';
            ring.style.border = '2px dashed #7B1E3B';
            up.appendChild(ring);
            up.appendChild(document.createTextNode(' Có đơn sắp tới'));
            legend.appendChild(up);
        }
        var summary = html('span', 'lfm-summary text-muted');
        legend.appendChild(summary);
        container.appendChild(legend);

        function drawFloorTabs() {
            floorTabs.innerHTML = '';
            floors.forEach(function (f) {
                var b = html('button', 'lfm-tab' + (f.floor === state.floor ? ' is-active' : ''));
                b.type = 'button';
                var count = (data.tables || []).filter(function (t) {
                    return floorOf(t) === f.floor && tableStatus(t) === 'AVAILABLE';
                }).length;
                var nm = html('span', 'lfm-tab-name');
                nm.textContent = f.name;
                var ct = html('em', 'lfm-tab-count' + (count ? '' : ' is-zero'));
                ct.textContent = count + ' trống';
                b.appendChild(nm);
                b.appendChild(ct);
                b.setAttribute('aria-pressed', f.floor === state.floor ? 'true' : 'false');
                b.addEventListener('click', function () { state.floor = f.floor; draw(); });
                floorTabs.appendChild(b);
            });
        }

        function draw() {
            drawFloorTabs();
            while (svg.firstChild) svg.removeChild(svg.firstChild);
            var boundary = data.boundary && data.boundary.length >= 3 ? data.boundary : [[30, 30], [1160, 30], [1160, 660], [30, 660]];
            svg.appendChild(el('polygon', {
                points: boundary.map(function (p) { return p[0] + ',' + p[1]; }).join(' '),
                class: 'svg-floor-polygon'
            }));

            (data.areas || []).filter(function (a) { return floorOf(a) === state.floor; }).forEach(function (a) {
                svg.appendChild(el('rect', {
                    x: a.posX, y: a.posY, width: a.width, height: a.height, rx: 12,
                    fill: a.colorTheme || '#FCE4EC', class: 'svg-area-rect'
                }));
                svg.appendChild(el('text', { x: a.posX + 12, y: a.posY + 24, class: 'svg-area-text' }, a.areaName || ''));
            });

            (data.walls || []).filter(function (w) { return floorOf(w) === state.floor; }).forEach(function (w) {
                var cx = w.posX + w.width / 2, cy = w.posY + w.height / 2;
                var g = el('g', { transform: 'rotate(' + (w.rotation || 0) + ' ' + cx + ' ' + cy + ')' });
                g.appendChild(el('rect', { x: w.posX, y: w.posY, width: w.width, height: w.height, rx: 3, fill: w.color || '#6E2B42' }));
                if (w.label) g.appendChild(el('text', { x: cx, y: w.posY < 60 ? w.posY + w.height + 14 : w.posY - 6, 'text-anchor': 'middle', class: 'svg-wall-label' }, w.label));
                svg.appendChild(g);
            });

            var shown = 0, free = 0;
            var guests = parseInt(options.guestCount || 0, 10);
            (data.tables || []).filter(function (t) { return floorOf(t) === state.floor; }).forEach(function (t) {
                var typeMatch = state.type === 'ALL' || t.tableType === state.type;
                var st = tableStatus(t);
                var tooSmall = guests > 0 && t.capacity > 0 && t.capacity < guests;
                shown++;
                if (st === 'AVAILABLE') free++;
                var cx = t.posX + t.width / 2, cy = t.posY + t.height / 2;
                var g = el('g', {
                    transform: 'rotate(' + (t.rotation || 0) + ' ' + cx + ' ' + cy + ')',
                    class: 'svg-table-group lfm-table' + (String(t.tableId) === state.selectedTableId ? ' lfm-selected' : '')
                });
                g.style.cursor = 'pointer';
                g.style.opacity = (typeMatch && !tooSmall) ? '1' : '0.28';
                var fill = STATUS[st] ? STATUS[st].fill : STATUS.AVAILABLE.fill;
                var shape = t.shapeType === 'ROUND'
                    ? el('ellipse', { cx: cx, cy: cy, rx: t.width / 2, ry: t.height / 2 })
                    : el('rect', { x: t.posX, y: t.posY, width: t.width, height: t.height, rx: t.shapeType === 'SOFA' ? 18 : 8 });
                shape.setAttribute('fill', fill);
                shape.setAttribute('stroke', String(t.tableId) === state.selectedTableId ? '#FFD166' : '#FFFFFF');
                shape.setAttribute('stroke-width', String(t.tableId) === state.selectedTableId ? '5' : '2.5');
                g.appendChild(shape);
                if (t.upcomingLabel && !t.booking) {
                    var ring = t.shapeType === 'ROUND'
                        ? el('ellipse', { cx: cx, cy: cy, rx: t.width / 2 + 5, ry: t.height / 2 + 5 })
                        : el('rect', { x: t.posX - 5, y: t.posY - 5, width: t.width + 10, height: t.height + 10, rx: 12 });
                    ring.setAttribute('fill', 'none');
                    ring.setAttribute('stroke', '#7B1E3B');
                    ring.setAttribute('stroke-width', '2.5');
                    ring.setAttribute('stroke-dasharray', '5 3');
                    ring.style.pointerEvents = 'none';
                    g.appendChild(ring);
                }
                var label = el('text', { x: cx, y: cy + 2, 'text-anchor': 'middle', 'font-size': '12.5', 'font-weight': '800', fill: '#FFFFFF' }, t.tableNumber);
                label.style.pointerEvents = 'none';
                g.appendChild(label);
                var sub = el('text', { x: cx, y: cy + 16, 'text-anchor': 'middle', 'font-size': '9.5', fill: 'rgba(255,255,255,0.9)' },
                    t.booking && t.booking.bookerName ? t.booking.bookerName : (t.upcomingLabel || (t.capacity + ' khách')));
                sub.style.pointerEvents = 'none';
                g.appendChild(sub);
                var title = el('title', {}, 'Bàn ' + t.tableNumber + ' · ' + (t.tableTypeLabel || '') + ' · ' + (STATUS[st] ? STATUS[st].label : st)
                    + (t.booking ? ' · ' + t.booking.bookingCode + ' ' + (t.booking.time || '') : '') + (t.upcomingLabel ? ' · ' + t.upcomingLabel : ''));
                g.appendChild(title);
                g.addEventListener('click', function () {
                    if (options.onTableClick) {
                        var accepted = options.onTableClick(t, st);
                        if (accepted !== false) {
                            state.selectedTableId = String(t.tableId);
                            draw();
                        }
                    }
                });
                svg.appendChild(g);
            });
            summary.textContent = (floors.filter(function (f) { return f.floor === state.floor; })[0] || {}).name
                + ': ' + shown + ' bàn, ' + free + ' bàn trống';
        }

        draw();
        return {
            select: function (tableId) {
                state.selectedTableId = tableId != null && tableId !== '' ? String(tableId) : null;
                var t = (data.tables || []).filter(function (x) { return String(x.tableId) === state.selectedTableId; })[0];
                if (t) state.floor = floorOf(t);
                draw();
            },
            setGuestCount: function (n) { options.guestCount = n; draw(); },
            update: function (newData) { data = newData || data; floors = floorList(data); draw(); }
        };
    }

    /* Loc theo tang cho so do SVG da render san (cac phan tu co data-floor). */
    function attach(svgId, tabsBoxId) {
        var svg = document.getElementById(svgId);
        var box = document.getElementById(tabsBoxId);
        if (!svg || !box) return;
        var names = {};
        svg.querySelectorAll('[data-floor]').forEach(function (n) {
            var f = parseInt(n.getAttribute('data-floor') || '1', 10) || 1;
            if (!names[f]) names[f] = n.getAttribute('data-floor-name') || ('Tầng ' + f);
            else if (n.getAttribute('data-floor-name') && names[f] === 'Tầng ' + f) names[f] = n.getAttribute('data-floor-name');
        });
        var floors = Object.keys(names).map(function (k) { return parseInt(k, 10); }).sort(function (a, b) { return a - b; });
        if (floors.length <= 1) { box.style.display = 'none'; return; }
        var current = floors[0];
        function apply() {
            svg.querySelectorAll('[data-floor]').forEach(function (n) {
                n.style.display = (parseInt(n.getAttribute('data-floor') || '1', 10) === current) ? '' : 'none';
            });
            box.innerHTML = '';
            floors.forEach(function (f) {
                var b = html('button', 'btn btn-sm ' + (f === current ? 'btn-primary' : 'btn-outline'), names[f]);
                b.type = 'button';
                b.addEventListener('click', function () { current = f; apply(); });
                box.appendChild(b);
            });
        }
        apply();
    }

    window.LiveFloorMap = { render: render, STATUS: STATUS };
    window.FloorTabs = { attach: attach };
})();
