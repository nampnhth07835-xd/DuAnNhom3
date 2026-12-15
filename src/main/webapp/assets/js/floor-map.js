/*
 * Quan ly khong gian ban (thay so do 2D SVG) - dung chung cho Quay check-in (Nhan vien / Admin) va trang Khach.
 *
 *   LiveFloorMap.render(container, data, options)
 *     data    = { areas: [...], tables: [...], openTime, closeTime, openMin, closeMin, bufferMinutes, freeStayHours,
 *                 mapDate, mapTime, isToday, defaultImageUrl }
 *     options = { staffMode, onTableClick(table, status) -> false de tu choi chon, selectedTableId, guestCount, floor,

 *                 ctx, postUrl, newBookingUrl, mapDate, mapTime,
 *                 checkinMode (quay check-in: chi luoi ban, khong o tim rieng, mac dinh chi ban co don hom nay),
 *                 onSlotClick(table, date, hhmm) (bam khoang trong tren Dong thoi gian: thay vi chuyen trang dat ban) }
 *     tra ve  { select(tableId), setGuestCount(n), update(newData) }
 *
 *   Che do Nhan vien (staffMode: true):
 *     - Luoi ban thong minh (gom theo khu vuc, keo-tha doi ban / gop don)
 *     - Dong thoi gian theo gio (Gantt): thanh don + vung don ban, vach gio hien tai, bam khoang trong de dat nhanh
 *   Che do Khach (staffMode: false): the khu vuc co anh + the ban hen ho, chip loc tieu chi, goi y ban tot nhat.
 */
(function () {
    var STATUS = {
        AVAILABLE: { fill: '#1E7E57', soft: '#E7F5EE', label: 'Trống' },
        HOLD: { fill: '#B76E15', soft: '#FDF1E2', label: 'Đang giữ chỗ' },
        PENDING: { fill: '#D97706', soft: '#FEF3E2', label: 'Chờ cọc' },
        BOOKED: { fill: '#7B1E3B', soft: '#FBEFF3', label: 'Đã đặt' },
        OCCUPIED: { fill: '#2563EB', soft: '#E8F0FE', label: 'Đang ngồi' },
        CLEANING: { fill: '#CA8A04', soft: '#FEF9C3', label: 'Đang dọn' },
        BLOCKED: { fill: '#6B7280', soft: '#F1F2F4', label: 'Bảo trì' },
        COMPLETED: { fill: '#64748B', soft: '#F1F5F9', label: 'Đã hoàn tất' }
    };
    var BOOKING_STATUS_MAP = { ARRIVED: 'OCCUPIED', PENDING: 'PENDING', CONFIRMED: 'BOOKED', COMPLETED: 'COMPLETED' };

    var STATUS_FILTERS = [
        { key: 'ALL', label: 'Tất cả trạng thái' },
        { key: 'AVAILABLE', label: 'Trống' },
        { key: 'OCCUPIED', label: 'Đang ngồi' },
        { key: 'BOOKED', label: 'Đã đặt' },
        { key: 'PENDING', label: 'Chờ cọc' },
        { key: 'CLEANING', label: 'Đang dọn' }
    ];
    var PRIVACY_FILTERS = [
        { key: 'ALL', label: 'Mọi riêng tư' },
        { key: 'STANDARD', label: 'Tiêu chuẩn' },
        { key: 'HIGH', label: 'Góc riêng tư' },
        { key: 'EXCLUSIVE_PRIVATE', label: 'Phòng riêng' }
    ];
    var FONT_SCALES = [[0.85, 'Chữ nhỏ'], [1, 'Chữ vừa'], [1.15, 'Chữ lớn'], [1.3, 'Chữ rất lớn'], [1.5, 'Chữ cực lớn']];

    /* ------------------------------------------------------------ tien ich */
    function h(tag, cls, text) {
        var n = document.createElement(tag);
        if (cls) n.className = cls;
        if (text != null) n.textContent = text;
        return n;
    }
    function store(key, val) {
        try {
            if (val === undefined) return localStorage.getItem(key);
            localStorage.setItem(key, val);
        } catch (e) { /* trinh duyet chan localStorage */ }
        return null;
    }
    function vnd(n) { return Number(n || 0).toLocaleString('vi-VN') + 'đ'; }
    // Hop xac nhan dep cua App (neu co), khong thi dung confirm cua trinh duyet
    function ask(msg, onOk) {
        if (typeof App !== 'undefined' && App.confirm) App.confirm(msg).then(function (ok) { if (ok) onOk(); });
        else if (window.confirm(msg)) onOk();
    }
    function hm(min) {
        var m = ((Math.round(min) % 1440) + 1440) % 1440;
        return (m < 600 ? '0' : '') + Math.floor(m / 60) + ':' + (m % 60 < 10 ? '0' : '') + (m % 60);
    }
    function floorOf(item) { return parseInt(item.floorNumber || 1, 10) || 1; }
    function sizeKey(cap) { return String(Number(cap || 0)); }
    /* Loc co ban theo dung suc chua cac ban dang co (VD 2, 4, 6, 7) */
    function sizeFilters(tables, allLabel, unit) {
        var caps = {};
        (tables || []).forEach(function (t) { var c = Number(t.capacity || 0); if (c > 0) caps[c] = true; });
        return [{ key: 'ALL', label: allLabel }].concat(Object.keys(caps).map(Number).sort(function (a, b) { return a - b; })
            .map(function (c) { return { key: String(c), label: unit === 'chỗ' ? c + ' chỗ' : 'Bàn ' + c }; }));
    }
    function imgUrl(ctx, url) {
        if (!url) return '';
        if (/^(https?:)?\/\//.test(url) || url.indexOf('data:') === 0) return url;
        var clean = url.charAt(0) === '/' ? url : '/' + url;
        return (ctx && clean.indexOf(ctx + '/') === 0) ? clean : (ctx || '') + clean;
    }
    function norm(s) {
        s = String(s == null ? '' : s).toLowerCase();
        return s.normalize ? s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd') : s;
    }
    function minsSince(ms) { return ms ? Math.max(0, Math.floor((Date.now() - Number(ms)) / 60000)) : null; }
    function durLabel(mins) {
        if (mins == null) return '';
        var hh = Math.floor(mins / 60), mm = mins % 60;
        return hh > 0 ? hh + 'g ' + (mm < 10 ? '0' : '') + mm + 'p' : mm + ' phút';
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

    function floorList(data) {
        var map = {};
        (data.areas || []).forEach(function (a) { var f = floorOf(a); if (!map[f]) map[f] = a.floorName || ('Tầng ' + f); });
        (data.tables || []).forEach(function (t) { var f = floorOf(t); if (!map[f]) map[f] = t.floorName || ('Tầng ' + f); });
        if (!Object.keys(map).length) map[1] = 'Tầng 1';
        return Object.keys(map).map(function (k) { return { floor: parseInt(k, 10), name: map[k] }; })
            .sort(function (a, b) { return a.floor - b.floor; });
    }

    function areaIndex(data) {
        var idx = {};
        (data.areas || []).forEach(function (a) { idx[a.areaId] = a; });
        return idx;
    }

    /* Dong ho song: the ban dang an, dem nguoc dang don (cap nhat moi 30 giay) */
    var FREE_STAY_MIN = 120;
    function refreshClocks() {
        document.querySelectorAll('[data-lfm-since]').forEach(function (n) {
            var m = minsSince(Number(n.getAttribute('data-lfm-since')));
            n.textContent = '⏱ Đang ăn ' + durLabel(m);
            n.classList.toggle('is-over', m != null && m > Number(n.getAttribute('data-lfm-limit') || FREE_STAY_MIN));
        });
        document.querySelectorAll('[data-lfm-clean-until]').forEach(function (n) {
            var left = Math.ceil((Number(n.getAttribute('data-lfm-clean-until')) - Date.now()) / 60000);
            n.textContent = left > 0 ? 'Đang dọn · còn ' + left + ' phút' : 'Dọn xong, có thể xếp khách';
        });
    }
    setInterval(refreshClocks, 30000);

    /* Gui form an (POST) cho thao tac nhanh tren so do */
    function submitPost(url, fields) {
        var f = document.createElement('form');
        f.method = 'post';
        f.action = url;
        f.style.display = 'none';
        Object.keys(fields).forEach(function (k) {
            if (fields[k] == null) return;
            var i = document.createElement('input');
            i.type = 'hidden';
            i.name = k;
            i.value = String(fields[k]);
            f.appendChild(i);
        });
        document.body.appendChild(f);
        if (f.requestSubmit) f.requestSubmit(); else f.submit(); // qua su kien submit -> trang van hanh gui ngam, khong tai lai
    }

    /* ============================================================ RENDER */
    function render(container, data, options) {
        if (!container) return null;
        options = options || {};
        data = data || {};
        var staff = !!options.staffMode;
        var ctx = options.ctx != null ? options.ctx : (typeof App !== 'undefined' && App.contextPath ? App.contextPath : '');
        var state = {
            floor: options.floor || null,
            area: 'ALL',
            // Check-in: mac dinh chi ban can check-in / dang an; bam "Toan bo so do" de thay ca ban trong, dang don
            showAll: !!options.checkinMode && store('lfmCkAll') === '1',
            status: options.checkinMode && store('lfmCkAll') !== '1' ? 'ACTIVE' : 'ALL',
            size: 'ALL',
            privacy: 'ALL',
            query: '',
            feats: {},
            hideEmpty: store('lfmHideEmpty') === '1',
            view: options.checkinMode ? 'grid' : (options.view === 'timeline' || options.view === 'grid' ? options.view : (staff ? (store('lfmView') === 'timeline' ? 'timeline' : 'grid') : 'grid')),
            fontScale: parseFloat(store('lfmFontScale')) || 1,
            selectedTableId: options.selectedTableId != null && options.selectedTableId !== '' ? String(options.selectedTableId) : null
        };
        if (data.freeStayHours) FREE_STAY_MIN = Number(data.freeStayHours) * 60;
        var floors, areasById;

        function isIncoming(t) {
            return !!((t.booking && (t.booking.status === 'CONFIRMED' || t.booking.status === 'PENDING')) || t.upcoming);
        }
        // Ban dang phuc vu (khach da check-in, ke ca ban gop / ban khach den them) -> quay check-in cung phai thay
        function isServing(t) {
            return tableStatus(t) === 'OCCUPIED' || !!(t.booking && t.booking.status === 'ARRIVED');
        }

        function prepare() {
            floors = floorList(data);
            areasById = areaIndex(data);
            if (!state.floor || !floors.some(function (f) { return f.floor === state.floor; })) {
                var sel = (data.tables || []).filter(function (t) { return String(t.tableId) === state.selectedTableId; })[0];
                if (sel) {
                    state.floor = floorOf(sel);
                } else if (options.checkinMode) {
                    var withInc = floors.filter(function (f) {
                        return (data.tables || []).some(function (t) { return floorOf(t) === f.floor && (isIncoming(t) || isServing(t)); });
                    })[0];
                    state.floor = withInc ? withInc.floor : floors[0].floor;
                } else {
                    state.floor = floors[0].floor;
                }
            }
        }
        prepare();

        container.innerHTML = '';
        container.classList.add('live-floor-map');
        container.classList.toggle('lfm-guest', !staff);
        container.classList.toggle('lfm-staff', staff);

        /* ---------- thanh cong cu ---------- */
        var toolbar = h('div', 'lfm-toolbar');
        var floorTabs = h('div', 'lfm-floor-tabs');
        toolbar.appendChild(floorTabs);
        var tools = h('div', 'lfm-tools');
        toolbar.appendChild(tools);
        container.appendChild(toolbar);

        var areaBar = h('div', staff ? 'lfm-area-chips' : 'lfm-area-tiles');
        container.appendChild(areaBar);
        var chipBar = h('div', staff ? 'lfm-chips' : 'lfm-gfilters');
        container.appendChild(chipBar);
        var body = h('div', 'lfm-body');
        container.appendChild(body);
        var summary = h('div', 'lfm-summary');
        container.appendChild(summary);

        function makeSelect(items, value, onChange, icon, title) {
            var wrap = h('label', 'lfm-select');
            if (title) wrap.title = title;
            if (icon) wrap.appendChild(h('i', icon));
            var s = document.createElement('select');
            items.forEach(function (it) {
                var o = document.createElement('option');
                o.value = String(it.key != null ? it.key : it[0]);
                o.textContent = it.label != null ? it.label : it[1];
                s.appendChild(o);
            });
            s.value = String(value);
            if (!s.value && s.options.length) s.selectedIndex = 0;
            s.addEventListener('change', function () { onChange(s.value); });
            wrap.appendChild(s);
            return wrap;
        }

        var checkin = staff && !!options.checkinMode;
        var compact = !!options.compactToolbar;
        if (staff && !checkin) {
            var search = document.createElement('input');
            search.type = 'search';
            search.className = 'lfm-search';
            search.placeholder = 'Tìm số bàn, tên khách, SĐT...';
            search.setAttribute('aria-label', 'Tìm nhanh bàn');
            search.addEventListener('input', function () { state.query = search.value.trim(); draw(); });
            tools.appendChild(search);
            if (!compact) {
                var filterWrap = h('div', 'lfm-filter-wrap');
                var filterBtn = h('button', 'lfm-filter-btn');
                filterBtn.type = 'button';
                filterBtn.innerHTML = '<i class="fa-solid fa-sliders"></i> <span>Bộ lọc</span>';
                var filterPop = h('div', 'lfm-filter-pop');
                filterPop.hidden = true;
                function syncFilterBadge() {
                    var cnt = (state.status !== 'ALL' ? 1 : 0) + (state.size !== 'ALL' ? 1 : 0) + (state.privacy !== 'ALL' ? 1 : 0) + (state.fontScale !== 1 ? 1 : 0);
                    filterBtn.classList.toggle('is-dirty', cnt > 0);
                    filterBtn.innerHTML = '<i class="fa-solid fa-sliders"></i> <span>Bộ lọc' + (cnt ? ' (' + cnt + ')' : '') + '</span>';
                }
                var r1 = h('div', 'lfm-filter-row', 'Trạng thái bàn');
                r1.appendChild(makeSelect(STATUS_FILTERS, state.status, function (v) { state.status = v; syncFilterBadge(); draw(); }, 'fa-solid fa-filter', 'Lọc trạng thái'));
                var r2 = h('div', 'lfm-filter-row', 'Loại bàn');
                r2.appendChild(makeSelect(sizeFilters(data.tables, 'Mọi cỡ bàn'), state.size, function (v) { state.size = v; syncFilterBadge(); draw(); }, 'fa-solid fa-chair', 'Lọc loại bàn'));
                var r2b = h('div', 'lfm-filter-row', 'Độ riêng tư');
                r2b.appendChild(makeSelect(PRIVACY_FILTERS, state.privacy, function (v) { state.privacy = v; syncFilterBadge(); draw(); }, 'fa-solid fa-door-closed', 'Lọc độ riêng tư'));
                var r3 = h('div', 'lfm-filter-row', 'Cỡ chữ hiển thị');
                r3.appendChild(makeSelect(FONT_SCALES, state.fontScale, function (v) {
                    state.fontScale = parseFloat(v) || 1;
                    store('lfmFontScale', String(state.fontScale));
                    applyFont();
                    syncFilterBadge();
                }, 'fa-solid fa-text-height', 'Cỡ chữ'));
                filterPop.appendChild(r1);
                filterPop.appendChild(r2);
                filterPop.appendChild(r2b);
                filterPop.appendChild(r3);
                filterBtn.addEventListener('click', function (e) {
                    e.stopPropagation();
                    filterPop.hidden = !filterPop.hidden;
                });
                document.addEventListener('click', function (e) {
                    if (!filterWrap.contains(e.target)) filterPop.hidden = true;
                });
                syncFilterBadge();
                filterWrap.appendChild(filterBtn);
                filterWrap.appendChild(filterPop);
                tools.appendChild(filterWrap);
            }
            var views = h('div', 'lfm-views');
            [['grid', 'fa-solid fa-table-cells-large', 'Lưới bàn'], ['timeline', 'fa-solid fa-chart-gantt', 'Dòng thời gian']].forEach(function (v) {
                var b = h('button', 'lfm-view-btn');
                b.type = 'button';
                b.setAttribute('data-view', v[0]);
                b.appendChild(h('i', v[1]));
                b.appendChild(document.createTextNode(' ' + v[2]));
                b.addEventListener('click', function () { state.view = v[0]; store('lfmView', v[0]); draw(); });
                views.appendChild(b);
            });
            tools.appendChild(views);
        } else if (checkin) {
            var allBtn = h('button', 'lfm-view-btn');
            allBtn.type = 'button';
            function syncAllBtn() {
                allBtn.classList.toggle('is-active', state.showAll);
                allBtn.innerHTML = state.showAll
                    ? '<i class="fa-solid fa-door-open"></i> Chỉ bàn cần check-in / đang ăn'
                    : '<i class="fa-solid fa-map"></i> Xem toàn bộ sơ đồ (trống, đang ăn, đang dọn)';
            }
            allBtn.addEventListener('click', function () {
                state.showAll = !state.showAll;
                state.status = state.showAll ? 'ALL' : 'ACTIVE';
                store('lfmCkAll', state.showAll ? '1' : '0');
                syncAllBtn();
                draw();
            });
            syncAllBtn();
            var allWrap = h('div', 'lfm-views');
            allWrap.appendChild(allBtn);
            tools.appendChild(allWrap);
        }

        function applyFont() {
            container.style.setProperty('--lfm-fs', String(state.fontScale));
        }
        applyFont();

        /* ---------- loc ---------- */
        function activeFeatKeys() {
            return Object.keys(state.feats).filter(function (k) { return !!state.feats[k]; });
        }
        function prefScore(t) {
            var n = 0;
            if (state.feats.window && t.isWindowSide) n++;
            if (state.feats.city && t.hasCityView) n++;
            if (state.feats.curtain && t.hasCurtainDivider) n++;
            if (state.feats.quiet && t.isQuietZone) n++;
            return n;
        }
        function matches(t) {
            var st = tableStatus(t);
            if (floorOf(t) !== state.floor) return false;
            if (checkin && !state.showAll) return isIncoming(t) || isServing(t);
            if (state.area !== 'ALL' && String(t.areaId) !== String(state.area)) return false;
            if (state.privacy !== 'ALL' && String(t.privacyLevel || 'STANDARD').toUpperCase() !== state.privacy) return false;
            if (state.size !== 'ALL' && sizeKey(t.capacity) !== state.size) return false;
            if (staff && state.status === 'ACTIVE') {
                if (st === 'BLOCKED' || (st === 'AVAILABLE' && !t.upcoming)) return false;
            } else if (staff && state.status !== 'ALL') {
                if (state.status === 'BOOKED' ? (st !== 'BOOKED' && st !== 'HOLD') : st !== state.status) return false;
            }
            var fk = activeFeatKeys();
            if (fk.length > 0 && prefScore(t) < fk.length) return false;
            if (state.query) {
                var q = norm(state.query);
                var b = t.booking || {};
                var hay = norm(t.tableNumber) + ' ' + norm(b.bookerName) + ' ' + norm(b.bookerPhone) + ' ' + norm(b.bookingCode);
                (t.schedule || []).forEach(function (s) { hay += ' ' + norm(s.bookerName) + ' ' + norm(s.bookerPhone) + ' ' + norm(s.bookingCode); });
                if (hay.indexOf(q) < 0 && hay.replace(/\s/g, '').indexOf(q.replace(/\s/g, '')) < 0) return false;
            }
            return true;
        }

        function guestCount() { return parseInt(options.guestCount || 0, 10) || 0; }
        function tooSmall(t) { var g = guestCount(); return g > 0 && t.capacity > 0 && t.capacity < g; }

        /* Chi 1 ban "Goi y tot nhat": con trong, vua so khach nhat, nhieu tieu chi hen ho nhat, phu phi thap hon */
        function bestFitIds(list) {
            var g = guestCount();
            if (!g) return {};
            var pick = null;
            function better(a, b) {
                var da = a.capacity - g, db = b.capacity - g;
                if (da !== db) return da < db;
                var fa = featureTags(a).length, fb = featureTags(b).length;
                if (fa !== fb) return fa > fb;
                var sa = Number(a.surcharge || 0), sb = Number(b.surcharge || 0);
                if (sa !== sb) return sa < sb;
                return String(a.tableNumber).localeCompare(String(b.tableNumber), 'vi', { numeric: true }) < 0;
            }
            list.forEach(function (t) {
                if (tableStatus(t) !== 'AVAILABLE' || t.capacity < g) return;
                if (!pick || better(t, pick)) pick = t;
            });
            var ids = {};
            if (pick) ids[pick.tableId] = true;
            return ids;
        }

        /* ---------- tang ---------- */
        function drawFloorTabs() {
            floorTabs.innerHTML = '';
            floors.forEach(function (f) {
                var b = h('button', 'lfm-tab' + (f.floor === state.floor ? ' is-active' : ''));
                b.type = 'button';
                b.appendChild(h('span', 'lfm-tab-name', f.name));
                if (checkin) {
                    var inc = (data.tables || []).filter(function (t) { return floorOf(t) === f.floor && isIncoming(t); }).length;
                    var srv = (data.tables || []).filter(function (t) { return floorOf(t) === f.floor && isServing(t); }).length;
                    b.appendChild(h('em', 'lfm-tab-count' + (inc || srv ? '' : ' is-zero'),
                        (inc || srv) ? [inc ? inc + ' sắp đến' : '', srv ? srv + ' đang ăn' : ''].filter(Boolean).join(' · ') : '0 đơn'));
                } else {
                    var free = (data.tables || []).filter(function (t) { return floorOf(t) === f.floor && tableStatus(t) === 'AVAILABLE'; }).length;
                    b.appendChild(h('em', 'lfm-tab-count' + (free ? '' : ' is-zero'), free + ' trống'));
                }
                b.setAttribute('aria-pressed', f.floor === state.floor ? 'true' : 'false');
                b.addEventListener('click', function () { state.floor = f.floor; state.area = 'ALL'; draw(); });
                floorTabs.appendChild(b);
            });
            floorTabs.style.display = floors.length > 1 || staff ? '' : 'none';
        }

        function floorAreas() {
            var list = (data.areas || []).filter(function (a) { return floorOf(a) === state.floor; });
            // Khu vuc chi co trong du lieu ban (khong nam trong danh sach khu vuc)
            (data.tables || []).forEach(function (t) {
                if (floorOf(t) === state.floor && !list.some(function (a) { return String(a.areaId) === String(t.areaId); })) {
                    list.push({ areaId: t.areaId, areaName: t.areaName || 'Khu vực', privacyLevel: t.privacyLevel, floorNumber: t.floorNumber });
                }
            });
            return list;
        }

        function areaStats(a) {
            var ts = (data.tables || []).filter(function (t) { return String(t.areaId) === String(a.areaId); });
            return {
                total: ts.length,
                free: ts.filter(function (t) { return tableStatus(t) === 'AVAILABLE'; }).length,
                incoming: ts.filter(isIncoming).length
            };
        }

        function privacyText(a) {
            if (a.privacyLabel) return a.privacyLabel;
            var p = String(a.privacyLevel || '').toUpperCase();
            return p === 'EXCLUSIVE_PRIVATE' ? 'Phòng riêng' : (p === 'HIGH' ? 'Góc riêng tư' : 'Tiêu chuẩn');
        }

        function drawAreaBar() {
            areaBar.innerHTML = '';
            if (checkin) { areaBar.style.display = 'none'; return; }
            var list = floorAreas();
            if (staff) {
                var all = h('button', 'lfm-chip' + (state.area === 'ALL' ? ' is-on' : ''), 'Tất cả khu vực');
                all.type = 'button';
                all.addEventListener('click', function () { state.area = 'ALL'; draw(); });
                areaBar.appendChild(all);
                list.forEach(function (a) {
                    var s = areaStats(a);
                    var c = h('button', 'lfm-chip' + (String(state.area) === String(a.areaId) ? ' is-on' : ''), (a.areaName || 'Khu vực') + ' · ' + s.free + '/' + s.total);
                    c.type = 'button';
                    c.addEventListener('click', function () { state.area = String(state.area) === String(a.areaId) ? 'ALL' : String(a.areaId); draw(); });
                    areaBar.appendChild(c);
                });
                areaBar.style.display = list.length > 1 ? '' : 'none';
                return;
            }
            // Khach: o khu vuc dang anh (anh bia khu vuc, chu nam tren anh)
            function areaTile(a, on, title, sub, free, onClick) {
                var tile = h('button', 'lfm-atile' + (on ? ' is-on' : ''));
                tile.type = 'button';
                tile.setAttribute('aria-pressed', on ? 'true' : 'false');
                if (a && a.description) tile.title = a.description;
                var src = a ? imgUrl(ctx, a.coverImageUrl) : '';
                if (src) {
                    var img = document.createElement('img');
                    img.src = src;
                    img.alt = '';
                    img.loading = 'lazy';
                    img.onerror = function () { img.remove(); tile.classList.add('is-plain'); };
                    tile.appendChild(img);
                } else {
                    tile.classList.add('is-plain');
                }
                var txt = h('span', 'lfm-atile-text');
                if (sub) txt.appendChild(h('span', 'lfm-atile-sub', sub));
                txt.appendChild(h('strong', 'lfm-atile-name', title));
                txt.appendChild(h('span', 'lfm-atile-free' + (free ? '' : ' is-zero'), free));
                tile.appendChild(txt);
                tile.addEventListener('click', onClick);
                return tile;
            }
            var floorFree = 0, floorTotal = 0;
            list.forEach(function (a) { var s = areaStats(a); floorFree += s.free; floorTotal += s.total; });
            if (list.length > 1) {
                areaBar.appendChild(areaTile(null, state.area === 'ALL', 'Tất cả khu vực', list.length + ' khu vực',
                    floorFree + '/' + floorTotal + ' bàn trống', function () { state.area = 'ALL'; draw(); }));
            }
            list.forEach(function (a) {
                var s = areaStats(a);
                var on = String(state.area) === String(a.areaId);
                areaBar.appendChild(areaTile(a, on, a.areaName || 'Khu vực', privacyText(a),
                    s.free ? s.free + '/' + s.total + ' bàn trống' : 'Hết bàn trống',
                    function () {
                        state.area = on ? 'ALL' : String(a.areaId);
                        if (!on && state.privacy !== 'ALL' && String(a.privacyLevel || 'STANDARD').toUpperCase() !== state.privacy) {
                            state.privacy = 'ALL';
                        }
                        draw();
                    }));
            });
            areaBar.style.display = list.length ? '' : 'none';
        }

        function drawChips() {
            chipBar.innerHTML = '';
            if (staff) { chipBar.style.display = 'none'; return; }
            chipBar.style.display = '';
            // Luon hien du 3 muc chuan; muc chua co ban tren tang nay thi mo di, khong bam duoc
            var levels = {};
            (data.tables || []).forEach(function (t) {
                if (floorOf(t) === state.floor) levels[String(t.privacyLevel || 'STANDARD').toUpperCase()] = true;
            });
            if (state.privacy !== 'ALL' && !levels[state.privacy]) state.privacy = 'ALL';
            var privOpts = PRIVACY_FILTERS;
            var privRow = h('div', 'lfm-gfeats');
            privRow.appendChild(h('span', 'lfm-gfilter-label', 'Độ riêng tư'));
            var privSeg = h('div', 'lfm-seg');
            privSeg.setAttribute('role', 'group');
            privSeg.setAttribute('aria-label', 'Mức độ riêng tư (chọn 1)');
            privOpts.forEach(function (pf) {
                var b = h('button', 'lfm-seg-btn' + (state.privacy === pf.key ? ' is-on' : ''), pf.label);
                b.type = 'button';
                if (pf.key !== 'ALL' && !levels[pf.key]) {
                    b.disabled = true;
                    b.title = 'Tầng này chưa có khu ' + pf.label.toLowerCase();
                }
                b.setAttribute('aria-pressed', state.privacy === pf.key ? 'true' : 'false');
                b.addEventListener('click', function () {
                    state.privacy = pf.key;
                    if (pf.key !== 'ALL' && state.area !== 'ALL') {
                        var curArea = areasById[state.area];
                        if (curArea && String(curArea.privacyLevel || 'STANDARD').toUpperCase() !== pf.key) {
                            state.area = 'ALL';
                        }
                    }
                    draw();
                });
                privSeg.appendChild(b);
            });
            privRow.appendChild(privSeg);
            chipBar.appendChild(privRow);

            var feats = h('div', 'lfm-gfeats');
            feats.appendChild(h('span', 'lfm-gfilter-label', 'Tiện ích bàn'));
            [['window', 'fa-solid fa-window-maximize', 'Cửa sổ'], ['city', 'fa-solid fa-city', 'View phố'],
             ['curtain', 'fa-solid fa-person-booth', 'Rèm riêng tư'], ['quiet', 'fa-solid fa-volume-xmark', 'Yên tĩnh']].forEach(function (f) {
                var c = h('button', 'lfm-chip' + (state.feats[f[0]] ? ' is-on' : ''));
                c.type = 'button';
                c.setAttribute('aria-pressed', state.feats[f[0]] ? 'true' : 'false');
                c.appendChild(h('i', f[1]));
                c.appendChild(document.createTextNode(' ' + f[2]));
                c.addEventListener('click', function () { state.feats[f[0]] = !state.feats[f[0]]; draw(); });
                feats.appendChild(c);
            });
            chipBar.appendChild(feats);
            var seg = h('div', 'lfm-seg');
            seg.setAttribute('role', 'group');
            seg.setAttribute('aria-label', 'Cỡ bàn');
            sizeFilters(data.tables, 'Mọi cỡ', 'chỗ').forEach(function (s) {
                var b = h('button', 'lfm-seg-btn' + (state.size === s.key ? ' is-on' : ''), s.label);
                b.type = 'button';
                b.setAttribute('aria-pressed', state.size === s.key ? 'true' : 'false');
                b.addEventListener('click', function () { state.size = s.key; draw(); });
                seg.appendChild(b);
            });
            chipBar.appendChild(seg);
        }

        function featureTags(t) {
            var tags = [];
            if (t.isWindowSide) tags.push('Cửa sổ');
            if (t.hasCityView) tags.push('View');
            if (t.hasCurtainDivider) tags.push('Rèm');
            if (t.isQuietZone) tags.push('Yên tĩnh');
            return tags;
        }

        function choose(t, st) {
            if (options.onTableClick) {
                var accepted = options.onTableClick(t, st);
                if (accepted === false) return;
            }
            state.selectedTableId = String(t.tableId);
            container.querySelectorAll('.lfm-card.is-selected').forEach(function (n) { n.classList.remove('is-selected'); });
            container.querySelectorAll('.lfm-card[data-table-id="' + t.tableId + '"]').forEach(function (n) { n.classList.add('is-selected'); });
            container.querySelectorAll('.lfm-tl-row.is-selected').forEach(function (n) { n.classList.remove('is-selected'); });
            container.querySelectorAll('.lfm-tl-row[data-table-id="' + t.tableId + '"]').forEach(function (n) { n.classList.add('is-selected'); });
        }

        /* ============================================================ LUOI BAN (nhan vien) */
        var dragSrc = null;

        function staffCard(t) {
            var st = tableStatus(t);
            var meta = STATUS[st] || STATUS.AVAILABLE;
            var b = t.booking;
            var card = h('div', 'lfm-card lfm-st-' + st.toLowerCase() + (String(t.tableId) === state.selectedTableId ? ' is-selected' : ''));
            card.setAttribute('data-table-id', t.tableId);
            card.setAttribute('role', 'button');
            card.tabIndex = 0;
            card.style.setProperty('--st', meta.fill);
            card.style.setProperty('--st-soft', meta.soft);

            var top = h('div', 'lfm-card-top');
            top.appendChild(h('strong', 'lfm-card-no', t.tableNumber));
            top.appendChild(h('span', 'lfm-cap', t.capacity + ' chỗ'));
            top.appendChild(h('span', 'lfm-badge', meta.label));
            card.appendChild(top);

            var mid = h('div', 'lfm-card-mid');
            if (b && (st === 'OCCUPIED' || st === 'BOOKED' || st === 'PENDING')) {
                var name = h('div', 'lfm-guest-name');
                name.textContent = (b.linkLabel || (b.extraTableNumbers && b.extraTableNumbers.length) || b.extra ? '🔗 ' : '') + (b.bookerName || 'Khách');
                mid.appendChild(name);
                if (st === 'OCCUPIED') {
                    var since = t.checkedInAtMs || b.checkedInAtMs || b.checkedInAt;
                    var clock = h('div', 'lfm-clock');
                    if (since) {
                        clock.setAttribute('data-lfm-since', String(since));
                        clock.setAttribute('data-lfm-limit', String(FREE_STAY_MIN));
                        var m = minsSince(since);
                        clock.textContent = '⏱ Đang ăn ' + durLabel(m);
                        if (m > FREE_STAY_MIN) clock.classList.add('is-over');
                    } else {
                        clock.textContent = '⏱ Đang dùng bữa';
                    }
                    mid.appendChild(clock);
                    var line = h('div', 'lfm-card-line');
                    var pend = Number(t.pendingServicesCount || b.pendingServicesCount || 0);
                    if (pend > 0) line.appendChild(h('span', 'lfm-pill is-warn', pend + ' món/dịch vụ chưa lên'));
                    if (Number(b.remaining) > 0) line.appendChild(h('span', 'lfm-pill', 'Còn ' + vnd(b.remaining)));
                    if (line.childNodes.length) mid.appendChild(line);
                } else {
                    mid.appendChild(h('div', 'lfm-card-time', (b.awaitingDeposit ? 'Chờ cọc · ' : '') + (b.time || '')));
                }
                if (b.extra && b.mainTableNumber) {
                    mid.appendChild(h('div', 'lfm-link', '🔗 Bàn gộp của bàn ' + b.mainTableNumber));
                } else if (b.extraTableNumbers && b.extraTableNumbers.length) {
                    mid.appendChild(h('div', 'lfm-link', '🔗 Gộp với bàn ' + b.extraTableNumbers.join(', ')));
                } else if (b.linkLabel) {
                    mid.appendChild(h('div', 'lfm-link', '🔗 ' + b.linkLabel));
                }
            } else if (st === 'CLEANING') {
                var cd = h('div', 'lfm-clean');
                cd.setAttribute('data-lfm-clean-until', String(t.cleaningUntilMs || 0));
                var left = Math.ceil((Number(t.cleaningUntilMs || 0) - Date.now()) / 60000);
                cd.textContent = left > 0 ? 'Đang dọn · còn ' + left + ' phút' : 'Dọn xong, có thể xếp khách';
                mid.appendChild(cd);
                if (options.postUrl) {
                    var done = h('button', 'lfm-mini-btn', 'Dọn xong');
                    done.type = 'button';
                    done.addEventListener('click', function (e) {
                        e.stopPropagation();
                        ask('Xác nhận Bàn ' + t.tableNumber + ' đã dọn xong, sẵn sàng đón khách?', function () {
                            submitPost(options.postUrl, { action: 'finishCleaning', tableId: t.tableId, mapDate: options.mapDate, mapTime: options.mapTime });
                        });
                    });
                    mid.appendChild(done);
                }
            } else {
                var tags = featureTags(t);
                if (tags.length) {
                    var tg = h('div', 'lfm-tags');
                    tags.forEach(function (x) { tg.appendChild(h('span', 'lfm-tag', x)); });
                    mid.appendChild(tg);
                }
                if (st === 'HOLD') mid.appendChild(h('div', 'lfm-card-time', 'Đang giữ chỗ' + (t.holdExpiresAt ? ' đến ' + t.holdExpiresAt : '')));
                if (st === 'BLOCKED') mid.appendChild(h('div', 'lfm-card-time', 'Tạm ngưng phục vụ'));
            }
            if (t.upcomingLabel && st !== 'BOOKED' && st !== 'PENDING') {
                mid.appendChild(h('div', 'lfm-upcoming', t.upcomingLabel));
            }
            card.appendChild(mid);
            card.title = 'Bàn ' + t.tableNumber + ' · ' + (t.areaName || '') + ' · ' + meta.label
                + (b ? ' · ' + b.bookingCode + ' ' + (b.time || '') : '') + (t.upcomingLabel ? ' · ' + t.upcomingLabel : '');

            card.addEventListener('click', function () { choose(t, st); });
            card.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); choose(t, st); } });

            // Keo tha: ban dang co don (khong phai ban gop phu) keo sang ban trong (doi ban) hoac ban co don (gop don)
            // Don co trang tri chu de tai ban: khong keo sang ban khac (trang tri khong chuyen duoc)
            var draggable = staff && options.postUrl && b && !b.extra && !b.hasDecor && (st === 'OCCUPIED' || st === 'BOOKED' || st === 'PENDING');
            if (draggable) {
                card.draggable = true;
                card.classList.add('is-draggable');
                card.addEventListener('dragstart', function (e) {
                    dragSrc = t;
                    card.classList.add('is-dragging');
                    container.classList.add('is-dragging');
                    try { e.dataTransfer.setData('text/plain', String(t.tableId)); e.dataTransfer.effectAllowed = 'move'; } catch (x) { /* IE */ }
                });
                card.addEventListener('dragend', function () {
                    dragSrc = null;
                    card.classList.remove('is-dragging');
                    container.classList.remove('is-dragging');
                    container.querySelectorAll('.is-drop-ok').forEach(function (n) { n.classList.remove('is-drop-ok'); });
                });
            }
            card.addEventListener('dragover', function (e) {
                if (!dropAllowed(dragSrc, t)) return;
                e.preventDefault();
                card.classList.add('is-drop-ok');
            });
            card.addEventListener('dragleave', function () { card.classList.remove('is-drop-ok'); });
            card.addEventListener('drop', function (e) {
                e.preventDefault();
                card.classList.remove('is-drop-ok');
                var src = dragSrc;
                dragSrc = null;
                if (src && dropAllowed(src, t)) handleDrop(src, t);
            });
            return card;
        }

        function dropAllowed(src, target) {
            if (!src || !target || src.tableId === target.tableId) return false;
            var st = tableStatus(target);
            if (st === 'AVAILABLE') return true;
            var tb = target.booking;
            return !!tb && !tb.extra && (st === 'OCCUPIED' || st === 'BOOKED' || st === 'PENDING')
                && String(tb.bookingId) !== String(src.booking.bookingId);
        }

        function handleDrop(src, target) {
            var sb = src.booking;
            var common = { returnTo: 'floormap', mapDate: options.mapDate, mapTime: options.mapTime };
            var st = tableStatus(target);
            if (st === 'AVAILABLE') {
                if (sb.status === 'ARRIVED') {
                    ask('Chuyển khách ' + (sb.bookerName || '') + ' (đơn ' + sb.bookingCode + ', ' + sb.guestCount + ' khách)\n'
                        + 'từ Bàn ' + src.tableNumber + ' sang Bàn ' + target.tableNumber + ' (' + target.capacity + ' chỗ, phụ phí ' + vnd(target.surcharge) + ')?\n\n'
                        + 'Hóa đơn sẽ tính lại phụ phí bàn; Bàn ' + src.tableNumber + ' chuyển sang "Đang dọn".', function () {
                        submitPost(options.postUrl, Object.assign({ action: 'moveTable', bookingId: sb.bookingId, targetTableId: target.tableId }, common));
                    });
                    return;
                }
                // Don chua check-in: check-in va doi sang ban moi (chi trong ngay)
                if (!data.isToday && !options.isToday) {
                    window.alert('Đơn ' + sb.bookingCode + ' chưa check-in. Chỉ đổi bàn khi check-in trong ngày hôm nay — mở chi tiết đơn để đổi bàn trước.');
                    return;
                }
                if (sb.awaitingDeposit) {
                    window.alert('Đơn ' + sb.bookingCode + ' đang chờ chuyển khoản cọc, chưa thể check-in đổi bàn.');
                    return;
                }
                ask('Đơn ' + sb.bookingCode + ' (' + (sb.bookerName || '') + ') chưa check-in.\n'
                    + 'Check-in khách và đổi từ Bàn ' + src.tableNumber + ' sang Bàn ' + target.tableNumber + '?\n'
                    + 'Chỉ tính chênh lệch phụ phí bàn, không mất phí đổi.', function () {
                    var phone = null;
                    if (sb.channel !== 'WALK_IN') {
                        phone = window.prompt('Nhập SĐT khách để đối chiếu khi check-in (đơn ' + sb.bookingCode + '):', '');
                        if (phone == null || !phone.trim()) return;
                    }
                    submitPost(options.postUrl, Object.assign({
                        action: 'updateStatus', bookingId: sb.bookingId, bookingStatus: 'ARRIVED',
                        targetTableId: target.tableId, confirmPhone: phone ? phone.trim() : null
                    }, common));
                });
                return;
            }
            var tb = target.booking;
            ask('Gộp đơn Bàn ' + src.tableNumber + ' (' + sb.bookingCode + ', ' + (sb.bookerName || '') + ')\n'
                + 'vào Bàn ' + target.tableNumber + ' (' + tb.bookingCode + ', ' + (tb.bookerName || '') + ') thành chung 1 hóa đơn?\n\n'
                + 'Món, dịch vụ và tiền đã trả của đơn ' + sb.bookingCode + ' chuyển về đơn ' + tb.bookingCode + '.', function () {
                submitPost(options.postUrl, Object.assign({ action: 'mergeBooking', bookingId: tb.bookingId, sourceBookingId: sb.bookingId }, common));
            });
        }

        function drawGrid(list) {
            var wrap = h('div', 'lfm-grid-wrap');
            var groups = groupByArea(list);
            if (!groups.length) wrap.appendChild(h('div', 'lfm-empty', checkin && !state.showAll
                ? 'Tầng này hiện không có bàn nào sắp đến để check-in.'
                : (state.status === 'ACTIVE'
                    ? 'Tầng này chưa có bàn nào có đơn hôm nay. Chọn "Tất cả bàn" ở ô lọc để xem cả bàn trống.'
                    : 'Không có bàn nào khớp bộ lọc.')));
            groups.forEach(function (g) {
                var sec = h('section', 'lfm-area-group');
                var head = h('div', 'lfm-area-head');
                head.appendChild(h('strong', null, g.area.areaName || 'Khu vực'));
                head.appendChild(h('span', 'lfm-area-privacy-pill', privacyText(g.area)));
                var s = areaStats(g.area);
                head.appendChild(h('span', 'lfm-area-count', checkin && !state.showAll ? (s.incoming + ' đơn sắp đến') : (s.free + '/' + s.total + ' trống')));
                sec.appendChild(head);
                var grid = h('div', 'lfm-grid');
                g.tables.forEach(function (t) { grid.appendChild(staffCard(t)); });
                sec.appendChild(grid);
                wrap.appendChild(sec);
            });
            if (staff && options.postUrl && !checkin) {
                wrap.appendChild(h('div', 'lfm-hint', 'Mẹo: kéo thẻ bàn đang có khách / đã đặt thả vào bàn trống để đổi bàn, thả vào bàn có đơn khác để gộp chung hóa đơn.'
                    + (state.status === 'ACTIVE' ? ' Muốn kéo sang bàn trống: chọn "Tất cả bàn" ở ô lọc (hoặc dùng "Đổi sang bàn trống" trong khung Thông tin bàn).' : '')));
            }
            return wrap;
        }

        function groupByArea(list) {
            var order = floorAreas();
            var groups = order.map(function (a) { return { area: a, tables: [] }; });
            var byId = {};
            groups.forEach(function (g) { byId[g.area.areaId] = g; });
            list.forEach(function (t) {
                var g = byId[t.areaId];
                if (!g) { g = { area: { areaId: t.areaId, areaName: t.areaName }, tables: [] }; byId[t.areaId] = g; groups.push(g); }
                g.tables.push(t);
            });
            var fk = activeFeatKeys();
            groups.forEach(function (g) {
                g.tables.sort(function (a, b) {
                    if (!staff && fk.length) {
                        var pa = prefScore(a), pb = prefScore(b);
                        if (pa !== pb) return pb - pa;
                    }
                    return String(a.tableNumber).localeCompare(String(b.tableNumber), 'vi', { numeric: true });
                });
            });
            return groups.filter(function (g) { return g.tables.length; });
        }

        /* ============================================================ DONG THOI GIAN */
        function drawTimeline(list) {
            var openMin = data.openMin != null ? Number(data.openMin) : toMin(data.openTime, 600);
            var closeMin = data.closeMin != null ? Number(data.closeMin) : toMin(data.closeTime, 1380);
            if (closeMin <= openMin) closeMin += 1440;
            list.forEach(function (t) {
                (t.schedule || []).forEach(function (s) {
                    if (s.startMin == null) return;
                    if (s.startMin < openMin && s.startMin >= openMin - 180) openMin = Math.floor(s.startMin / 60) * 60;
                    var end = s.endMin + Number(s.bufferMin || 0);
                    if (end > closeMin && end <= openMin + 1440) closeMin = Math.ceil(end / 60) * 60;
                });
            });
            openMin = Math.floor(openMin / 60) * 60;
            closeMin = Math.ceil(closeMin / 60) * 60;
            var span = Math.max(120, closeMin - openMin);
            var availW = Math.max(760, (container.clientWidth || 980) - 126);
            var pxPerMin = Math.max(1.35, Math.min(2.2, availW / span));
            var trackW = Math.round(span * pxPerMin);
            var buffer = Number(data.bufferMinutes || 0);

            var wrap = h('div', 'lfm-tl-wrap');
            var opts = h('label', 'lfm-tl-opt');
            var cb = document.createElement('input');
            cb.type = 'checkbox';
            cb.checked = state.hideEmpty;
            cb.addEventListener('change', function () { state.hideEmpty = cb.checked; store('lfmHideEmpty', cb.checked ? '1' : '0'); draw(); });
            opts.appendChild(cb);
            opts.appendChild(document.createTextNode(' Ẩn bàn trống cả ngày'));
            var legend = h('span', 'lfm-tl-legend');
            ['OCCUPIED', 'BOOKED', 'PENDING', 'COMPLETED'].forEach(function (k) {
                var item = h('span', 'lfm-tl-leg-item');
                var i = h('i', 'lfm-dot');
                i.style.background = STATUS[k].fill;
                item.appendChild(i);
                item.appendChild(document.createTextNode(STATUS[k].label));
                legend.appendChild(item);
            });
            var bufItem = h('span', 'lfm-tl-leg-item');
            bufItem.appendChild(h('i', 'lfm-dot lfm-dot-buffer'));
            bufItem.appendChild(document.createTextNode('Dọn ' + buffer + 'p'));
            legend.appendChild(bufItem);
            var optRow = h('div', 'lfm-tl-options');
            optRow.appendChild(opts);
            optRow.appendChild(legend);
            wrap.appendChild(optRow);

            var scroller = h('div', 'lfm-tl-scroll');
            var grid = h('div', 'lfm-tl');
            grid.style.setProperty('--tl-w', trackW + 'px');
            grid.style.setProperty('--tl-hour-w', (60 * pxPerMin) + 'px');

            // Truc gio
            var axis = h('div', 'lfm-tl-row lfm-tl-axis');
            axis.appendChild(h('div', 'lfm-tl-label', 'Bàn'));
            var axisTrack = h('div', 'lfm-tl-track');
            for (var m = openMin; m <= closeMin; m += 60) {
                var isFirst = m === openMin, isLast = m + 60 > closeMin;
                var tick = h('span', 'lfm-tl-tick' + (isFirst ? ' is-first' : (isLast ? ' is-last' : '')), hm(m));
                tick.style.left = isFirst ? '4px' : (((m - openMin) * pxPerMin) + 'px');
                axisTrack.appendChild(tick);
            }
            axis.appendChild(axisTrack);
            grid.appendChild(axis);

            var nowMin = null;
            if (data.isToday || options.isToday) {
                var d = new Date();
                nowMin = d.getHours() * 60 + d.getMinutes();
                if (nowMin < openMin && nowMin + 1440 <= closeMin) nowMin += 1440;
                if (nowMin < openMin || nowMin > closeMin) nowMin = null;
            }

            var groups = groupByArea(list);
            var rows = 0;
            groups.forEach(function (g) {
                var tables = g.tables.filter(function (t) {
                    return !state.hideEmpty || (t.schedule || []).some(function (s) { return s.status !== 'CANCELLED'; });
                });
                if (!tables.length) return;
                var head = h('div', 'lfm-tl-group');
                head.appendChild(h('span', null, (g.area.areaName || 'Khu vực') + ' · ' + privacyText(g.area)));
                grid.appendChild(head);
                tables.forEach(function (t) {
                    rows++;
                    var st = tableStatus(t);
                    var row = h('div', 'lfm-tl-row' + (String(t.tableId) === state.selectedTableId ? ' is-selected' : ''));
                    row.setAttribute('data-table-id', t.tableId);
                    var label = h('div', 'lfm-tl-label');
                    label.appendChild(h('strong', null, t.tableNumber));
                    label.appendChild(h('span', null, t.capacity + ' chỗ'));
                    var dot = h('i', 'lfm-dot');
                    dot.style.background = (STATUS[st] || STATUS.AVAILABLE).fill;
                    dot.title = (STATUS[st] || {}).label || st;
                    label.insertBefore(dot, label.firstChild);
                    label.addEventListener('click', function () { choose(t, st); });
                    row.appendChild(label);

                    var track = h('div', 'lfm-tl-track');
                    track.title = 'Bấm vào khoảng trống để đặt bàn ' + t.tableNumber + ' tại giờ đó';
                    (t.schedule || []).forEach(function (s) {
                        if (s.startMin == null || s.status === 'CANCELLED') return;
                        var sMin = Math.max(openMin, s.startMin), eMin = Math.min(closeMin, s.endMin);
                        if (eMin <= openMin || sMin >= closeMin) return;
                        var bst = BOOKING_STATUS_MAP[s.status] || 'BOOKED';
                        var barW = Math.max(24, Math.round((eMin - sMin) * pxPerMin));
                        var bar = h('div', 'lfm-tl-bar lfm-st-' + bst.toLowerCase() + (s.extra ? ' is-extra' : ''));
                        bar.style.left = Math.round((sMin - openMin) * pxPerMin) + 'px';
                        bar.style.width = barW + 'px';
                        bar.style.background = (STATUS[bst] || STATUS.BOOKED).fill;
                        var shortCode = String(s.bookingCode || '').replace(/^BK\d{8}-?/, '#');
                        var topTxt = (s.extra ? '🔗 ' : '') + (barW >= 115 ? s.bookingCode : shortCode) + (s.time ? ' · ' + s.time : '');
                        bar.appendChild(h('strong', null, topTxt));
                        if (barW >= 75) {
                            bar.appendChild(h('small', null, (s.bookerName || 'Khách') + ' · ' + (s.guestCount || 0) + 'K'));
                        }
                        bar.title = s.bookingCode + ' · ' + (s.bookerName || '') + ' · ' + s.guestCount + ' khách · ' + (s.time || '')
                            + ' · ' + (STATUS[bst] || {}).label + (s.extra ? ' · bàn gộp' : '') + (s.nextDay ? ' · ngày mai' : '');
                        bar.addEventListener('click', function (e) {
                            e.stopPropagation();
                            var view = Object.assign({}, t, { booking: s });
                            choose(view, bst);
                        });
                        track.appendChild(bar);
                        var bmin = Number(s.bufferMin != null ? s.bufferMin : buffer);
                        if (bmin > 0 && s.endMin < closeMin) {
                            var buf = h('div', 'lfm-tl-buffer');
                            buf.style.left = ((s.endMin - openMin) * pxPerMin) + 'px';
                            buf.style.width = (Math.min(bmin, closeMin - s.endMin) * pxPerMin) + 'px';
                            buf.title = 'Dọn bàn ' + bmin + ' phút';
                            track.appendChild(buf);
                        }
                    });
                    if (st === 'CLEANING' && t.cleaningUntilMs && nowMin != null) {
                        var left = Math.max(0, Math.ceil((Number(t.cleaningUntilMs) - Date.now()) / 60000));
                        var cl = h('div', 'lfm-tl-buffer is-cleaning');
                        cl.style.left = ((nowMin - openMin) * pxPerMin) + 'px';
                        cl.style.width = Math.max(6, left * pxPerMin) + 'px';
                        cl.title = 'Đang dọn · còn ' + left + ' phút';
                        track.appendChild(cl);
                    }
                    if (st === 'BLOCKED') track.classList.add('is-blocked');
                    track.addEventListener('click', function (e) {
                        if ((!options.newBookingUrl && !options.onSlotClick) || st === 'BLOCKED') return;
                        var rect = track.getBoundingClientRect();
                        var minute = openMin + (e.clientX - rect.left) / pxPerMin;
                        minute = Math.round(minute / 15) * 15;
                        var dayShift = minute >= 1440 ? 1 : 0;
                        var date = options.mapDate || data.mapDate || '';
                        if (dayShift && date) {
                            var dt = new Date(date + 'T00:00:00');
                            dt.setDate(dt.getDate() + 1);
                            date = dt.getFullYear() + '-' + (dt.getMonth() < 9 ? '0' : '') + (dt.getMonth() + 1) + '-' + (dt.getDate() < 10 ? '0' : '') + dt.getDate();
                        }
                        if (options.onSlotClick) { options.onSlotClick(t, date, hm(minute)); return; }
                        ask('Đặt bàn ' + t.tableNumber + ' lúc ' + hm(minute) + (date ? ' ngày ' + date.split('-').reverse().join('/') : '') + '?', function () {
                            window.location.href = options.newBookingUrl + (options.newBookingUrl.indexOf('?') >= 0 ? '&' : '?')
                                + 'mode=customer&tableId=' + encodeURIComponent(t.tableId)
                                + '&bookingDate=' + encodeURIComponent(date) + '&date=' + encodeURIComponent(date)
                                + '&arrivalTime=' + encodeURIComponent(hm(minute));
                        });
                    });
                    row.appendChild(track);
                    grid.appendChild(row);
                });
            });
            if (!rows) grid.appendChild(h('div', 'lfm-empty', 'Không có bàn nào khớp bộ lọc.'));
            if (nowMin != null) {
                var line = h('div', 'lfm-tl-now');
                line.style.left = 'calc(var(--tl-label-w) + ' + ((nowMin - openMin) * pxPerMin) + 'px)';
                line.title = 'Bây giờ ' + hm(nowMin);
                grid.appendChild(line);
            }
            scroller.appendChild(grid);
            wrap.appendChild(scroller);
            // Cuon toi gio hien tai / gio dang xem
            // Ngay khac hom nay: cuon toi don som nhat trong ngay (khong de don buoi sang bi khuat ben trai)
            var firstMin = null;
            list.forEach(function (t) {
                (t.schedule || []).forEach(function (s) {
                    if (s.startMin == null || s.status === 'CANCELLED') return;
                    if (firstMin == null || s.startMin < firstMin) firstMin = s.startMin;
                });
            });
            setTimeout(function () {
                var focus = nowMin != null ? nowMin
                    : (firstMin != null ? Math.max(openMin, firstMin) : toMin(options.mapTime || data.mapTime, openMin));
                if (focus < openMin) focus += 1440;
                scroller.scrollLeft = Math.max(0, (focus - openMin) * pxPerMin - 160);
            }, 0);
            return wrap;
        }

        function toMin(s, def) {
            if (!s || !/^\d{1,2}:\d{2}/.test(String(s))) return def;
            var p = String(s).split(':');
            return parseInt(p[0], 10) * 60 + parseInt(p[1], 10);
        }

        /* ============================================================ THE BAN CHO KHACH */
        function guestCard(t, isBest) {
            var st = tableStatus(t);
            var meta = STATUS[st] || STATUS.AVAILABLE;
            var small = tooSmall(t);
            var off = st !== 'AVAILABLE' || small;
            var card = h('div', 'lfm-card lfm-gcard lfm-st-' + st.toLowerCase() + (off ? ' is-off' : '')
                + (isBest ? ' is-best' : '') + (String(t.tableId) === state.selectedTableId ? ' is-selected' : ''));
            card.setAttribute('data-table-id', t.tableId);
            card.setAttribute('role', 'button');
            card.tabIndex = 0;
            card.style.setProperty('--st', meta.fill);
            card.style.setProperty('--st-soft', meta.soft);

            // Anh nho ben trai: anh rieng cua ban; chua co anh -> o so cho ngoi
            var thumb = h('div', 'lfm-gthumb');
            var src = imgUrl(ctx, t.primaryPhotoUrl);
            function seatBlock() {
                thumb.classList.add('is-plain');
                thumb.appendChild(h('strong', 'lfm-gthumb-num', String(t.capacity || '?')));
                thumb.appendChild(h('span', 'lfm-gthumb-unit', 'chỗ ngồi'));
            }
            if (src) {
                var img = document.createElement('img');
                img.src = src;
                img.alt = 'Bàn ' + t.tableNumber;
                img.loading = 'lazy';
                img.onerror = function () { img.remove(); seatBlock(); };
                // Bam anh -> xem anh lon (khong chon ban); bam phan con lai cua the van chon ban
                img.setAttribute('data-zoom', '');
                img.addEventListener('click', function (e) {
                    if (!window.ImageLightbox) return;
                    e.stopPropagation();
                    window.ImageLightbox.open(img);
                });
                thumb.appendChild(img);
                thumb.appendChild(h('span', 'lfm-gthumb-cap', t.capacity + ' chỗ'));
            } else {
                seatBlock();
            }
            card.appendChild(thumb);

            var info = h('div', 'lfm-gbody');
            var head = h('div', 'lfm-ghead');
            head.appendChild(h('strong', 'lfm-gname', 'Bàn ' + t.tableNumber));
            var fk = activeFeatKeys();
            var ps = fk.length ? prefScore(t) : 0;
            if (fk.length > 1 && ps > 0) {
                head.appendChild(h('span', 'lfm-best', (ps >= fk.length ? '★ Đủ ' : 'Khớp ') + ps + '/' + fk.length));
            } else if (isBest) {
                head.appendChild(h('span', 'lfm-best', '★ Gợi ý'));
            }
            info.appendChild(head);
            info.appendChild(h('div', 'lfm-garea', (t.areaName || 'Khu vực') + ' · ' + privacyText(t) + (t.floorName ? ' · ' + t.floorName : '')));
            if (t.viewDescription) {
                info.appendChild(h('div', 'lfm-gdesc', t.viewDescription));
            } else {
                var tags = featureTags(t);
                if (tags.length) {
                    var tg = h('div', 'lfm-tags');
                    tags.forEach(function (x) { tg.appendChild(h('span', 'lfm-tag', x)); });
                    info.appendChild(tg);
                }
            }
            var foot = h('div', 'lfm-gfoot');
            var stateText = st === 'AVAILABLE' ? (small ? 'Không đủ chỗ' : 'Còn trống')
                : (st === 'HOLD' ? 'Đang được giữ' : (st === 'CLEANING' ? 'Đang dọn bàn' : (st === 'BLOCKED' ? 'Tạm khóa' : 'Đã có khách')));
            foot.appendChild(h('span', 'lfm-gstate' + (off ? ' is-off' : ''), stateText));
            var fee = Number(t.surcharge || 0);
            foot.appendChild(h('span', 'lfm-gprice' + (fee > 0 ? '' : ' is-free'), fee > 0 ? '+' + vnd(fee) : 'Miễn phí bàn'));
            info.appendChild(foot);
            card.appendChild(info);
            if (t.viewDescription) card.title = featureTags(t).join(' · ');
            card.appendChild(h('span', 'lfm-gcheck', '✓'));

            card.addEventListener('click', function () { choose(t, st); });
            card.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); choose(t, st); } });
            return card;
        }

        function drawGuest(list) {
            var wrap = h('div', 'lfm-guest-grid');
            var best = bestFitIds(list);
            var g = guestCount();
            var sorted = list.slice().sort(function (a, b) {
                var ra = best[a.tableId] ? 0 : (tableStatus(a) === 'AVAILABLE' && !tooSmall(a) ? 1 : 2);
                var rb = best[b.tableId] ? 0 : (tableStatus(b) === 'AVAILABLE' && !tooSmall(b) ? 1 : 2);
                if (ra !== rb) return ra - rb;
                if (g && ra === 1) return (a.capacity - g) - (b.capacity - g);
                return String(a.tableNumber).localeCompare(String(b.tableNumber), 'vi', { numeric: true });
            });
            if (!sorted.length) wrap.appendChild(h('div', 'lfm-empty', 'Không có bàn nào khớp tiêu chí đã chọn.'));
            sorted.forEach(function (t) { wrap.appendChild(guestCard(t, !!best[t.tableId])); });
            return wrap;
        }

        /* ============================================================ VE */
        function draw() {
            drawFloorTabs();
            drawAreaBar();
            drawChips();
            container.querySelectorAll('.lfm-view-btn').forEach(function (b) {
                b.classList.toggle('is-active', b.getAttribute('data-view') === state.view);
            });
            var list = (data.tables || []).filter(matches);
            body.innerHTML = '';
            if (!staff) body.appendChild(drawGuest(list));
            else body.appendChild(state.view === 'timeline' ? drawTimeline(list) : drawGrid(list));

            var floorName = (floors.filter(function (f) { return f.floor === state.floor; })[0] || {}).name || '';
            var free = list.filter(function (t) { return tableStatus(t) === 'AVAILABLE' && !tooSmall(t); }).length;
            summary.textContent = checkin && !state.showAll
                ? (floorName + ': ' + list.filter(isIncoming).length + ' đơn sắp đến cần check-in'
                    + (list.filter(isServing).length ? ', ' + list.filter(isServing).length + ' bàn đang ăn' : '') + '.')
                : (floorName + ': ' + list.length + ' bàn hiển thị, ' + free + ' bàn trống'
                    + (guestCount() ? ' đủ chỗ cho ' + guestCount() + ' khách' : '') + '.');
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
            update: function (newData) { data = newData || data; prepare(); draw(); }
        };
    }

    window.LiveFloorMap = { render: render, STATUS: STATUS, tableStatus: tableStatus };
})();
