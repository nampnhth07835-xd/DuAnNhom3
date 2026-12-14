/**
 * Bo chon NGAY / GIO / DANH SACH dong bo voi giao dien L'Amour (thay popup mac dinh cua trinh duyet).
 * Giu nguyen the <input type="date|time"> va <select> goc: form, validate, onchange va JS cu cua tung trang
 * van chay binh thuong; chi thay phan popup khi bam vao.
 * Bo qua: <select multiple>, select co size > 1, phan tu co data-native hoac nam trong [data-native].
 */
(function () {
    'use strict';

    const MONTHS = ['Tháng 1', 'Tháng 2', 'Tháng 3', 'Tháng 4', 'Tháng 5', 'Tháng 6',
        'Tháng 7', 'Tháng 8', 'Tháng 9', 'Tháng 10', 'Tháng 11', 'Tháng 12'];
    const DOW = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

    let pop = null;
    let owner = null;
    let teardown = null;

    const pad = n => String(n).padStart(2, '0');
    const iso = d => d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate());
    const parseIso = s => {
        const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s || '');
        return m ? new Date(+m[1], +m[2] - 1, +m[3]) : null;
    };
    const plain = s => (s || '').normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D').toLowerCase();

    function isNative(el) {
        return el.hasAttribute('data-native') || !!el.closest('[data-native]');
    }

    function fire(el) {
        el.dispatchEvent(new Event('input', { bubbles: true }));
        el.dispatchEvent(new Event('change', { bubbles: true }));
    }

    // ------------------------------------------------------------------ popup chung

    function closePop() {
        if (teardown) { teardown(); teardown = null; }
        if (pop) { pop.remove(); pop = null; }
        if (owner) { owner.classList.remove('ux-open'); owner.removeAttribute('aria-expanded'); }
        owner = null;
    }

    let zoomScaleCache = null;
    function fixedScale() {
        if (zoomScaleCache) return zoomScaleCache;
        const probe = document.createElement('div');
        probe.style.cssText = 'position:fixed;left:100px;top:100px;width:1px;height:1px;pointer-events:none;visibility:hidden;';
        document.body.appendChild(probe);
        const pr = probe.getBoundingClientRect();
        probe.remove();
        zoomScaleCache = { x: pr.left > 0 ? pr.left / 100 : 1, y: pr.top > 0 ? pr.top / 100 : 1 };
        return zoomScaleCache;
    }

    function place(anchor, el, matchWidth) {
        const sc = fixedScale();
        const r = anchor.getBoundingClientRect();
        if (matchWidth) el.style.minWidth = Math.max(r.width / sc.x, 200) + 'px';
        el.style.maxHeight = '';
        const er = el.getBoundingClientRect();
        const w = er.width;
        const h = er.height;
        const below = window.innerHeight - r.bottom - 10;
        const above = r.top - 10;
        let top = r.bottom + 6;
        if (h > below && above > below) {
            top = Math.max(8, r.top - h - 6);
            el.classList.add('ux-pop-up');
        } else {
            el.classList.remove('ux-pop-up');
        }
        let left = Math.min(r.left, window.innerWidth - w - 8);
        el.style.top = (top / sc.y) + 'px';
        el.style.left = (Math.max(8, left) / sc.x) + 'px';
        el.style.maxHeight = (Math.max(220, (top > r.top ? below : above) - 6) / sc.y) + 'px';
    }

    function openPop(anchor, el, opts) {
        closePop();
        pop = el;
        owner = anchor;
        anchor.classList.add('ux-open');
        anchor.setAttribute('aria-expanded', 'true');
        el.classList.add('ux-pop');
        document.body.appendChild(el);
        place(anchor, el, opts.matchWidth);

        const onDown = e => {
            if (el.contains(e.target) || e.target === anchor) return;
            closePop();
        };
        const onScroll = e => {
            if (el.contains(e.target)) return;
            if (!anchor.isConnected || anchor.offsetParent === null) { closePop(); return; }
            place(anchor, el, opts.matchWidth);
        };
        const onKey = e => {
            if (e.key === 'Escape') { e.preventDefault(); closePop(); anchor.focus(); return; }
            if (e.key === 'Tab') { closePop(); return; }
            if (opts.onKey) opts.onKey(e);
        };
        const onResize = () => { zoomScaleCache = null; if (anchor.isConnected && anchor.offsetParent !== null) place(anchor, el, opts.matchWidth); else closePop(); };
        document.addEventListener('mousedown', onDown, true);
        document.addEventListener('touchstart', onDown, { capture: true, passive: true });
        window.addEventListener('scroll', onScroll, true);
        window.addEventListener('resize', onResize);
        document.addEventListener('keydown', onKey, true);
        teardown = () => {
            document.removeEventListener('mousedown', onDown, true);
            document.removeEventListener('touchstart', onDown, { capture: true });
            window.removeEventListener('scroll', onScroll, true);
            window.removeEventListener('resize', onResize);
            document.removeEventListener('keydown', onKey, true);
        };
    }

    // ------------------------------------------------------------------ danh sach chon (select)

    function selectEligible(sel) {
        return sel && sel.tagName === 'SELECT' && !sel.multiple && !(sel.size > 1) && !sel.disabled && !isNative(sel);
    }

    function openSelect(sel) {
        const panel = document.createElement('div');
        panel.className = 'ux-select-pop';
        panel.setAttribute('role', 'listbox');

        const entries = [];
        let search = null;
        if (sel.options.length > 9 || sel.dataset.cascade === 'floor-area') {
            const box = document.createElement('div');
            box.className = 'ux-search';
            box.innerHTML = '<i class="fa-solid fa-magnifying-glass"></i>';
            search = document.createElement('input');
            search.type = 'text';
            search.placeholder = 'Tìm nhanh…';
            search.setAttribute('autocomplete', 'off');
            box.appendChild(search);
            panel.appendChild(box);
        }
        const list = document.createElement('div');
        list.className = 'ux-list';
        panel.appendChild(list);

        const addOption = (opt, cls) => {
            if (opt.hidden || opt.style.display === 'none') return null;
            const item = document.createElement('div');
            item.className = 'ux-opt' + (cls ? ' ' + cls : '');
            item.setAttribute('role', 'option');
            const label = (opt.textContent || '').trim();
            if (opt.value === '' || /^--.*--$/.test(label)) item.classList.add('is-placeholder');
            item.innerHTML = '<span class="ux-opt-text"></span><i class="fa-solid fa-check ux-opt-check"></i>';
            item.firstChild.textContent = label.replace(/^--\s*/, '').replace(/\s*--$/, '');
            if (opt.disabled) item.classList.add('is-disabled');
            if (opt.selected) { item.classList.add('is-selected'); item.setAttribute('aria-selected', 'true'); }
            const entry = { opt, item, key: plain(label + ' ' + (opt.dataset.floor || '') + ' ' + (opt.dataset.area || '')) };
            item.addEventListener('mousedown', e => e.preventDefault());
            item.addEventListener('click', () => { if (!opt.disabled) choose(entry); });
            item.addEventListener('mousemove', () => setActive(entries.indexOf(entry), false));
            entries.push(entry);
            return item;
        };

        const accHeads = [];
        const isCascade = sel.dataset.cascade === 'floor-area' && Array.from(sel.options).some(o => o.value && (o.dataset.floor || o.dataset.area));
        if (isCascade) {
            const floorMap = new Map();
            let firstOpenDone = false;
            Array.from(sel.options).forEach(opt => {
                if (!opt.value) {
                    const el = addOption(opt, '');
                    if (el) list.appendChild(el);
                    return;
                }
                const fl = opt.dataset.floor || 'Tầng 1';
                const ar = opt.dataset.area || 'Khu vực chung';
                if (!floorMap.has(fl)) floorMap.set(fl, new Map());
                const areaMap = floorMap.get(fl);
                if (!areaMap.has(ar)) areaMap.set(ar, []);
                areaMap.get(ar).push(opt);
            });
            floorMap.forEach((areaMap, floorName) => {
                let floorCount = 0, floorHasSel = false;
                areaMap.forEach(opts => opts.forEach(o => { if (!o.disabled) floorCount++; if (o.selected) floorHasSel = true; }));
                const flOpen = floorHasSel || (!firstOpenDone && floorCount > 0);
                if (flOpen) firstOpenDone = true;

                const flWrap = document.createElement('div');
                flWrap.className = 'ux-acc-floor';
                const flBtn = document.createElement('button');
                flBtn.type = 'button';
                flBtn.className = 'ux-acc-btn' + (flOpen ? ' is-open' : '');
                flBtn.innerHTML = '<i class="fa-solid fa-layer-group"></i><span></span><span class="ux-acc-count"></span><i class="fa-solid fa-chevron-right ux-acc-chev"></i>';
                flBtn.children[1].textContent = floorName;
                flBtn.children[2].textContent = floorCount + ' trống';
                const flList = document.createElement('div');
                flList.className = 'ux-acc-list';
                flList.hidden = !flOpen;
                flBtn.addEventListener('mousedown', e => e.preventDefault());
                flBtn.addEventListener('click', () => {
                    const open = flList.hidden;
                    flList.hidden = !open;
                    flBtn.classList.toggle('is-open', open);
                });
                flWrap.appendChild(flBtn);
                flWrap.appendChild(flList);

                let firstAreaOpened = false;
                areaMap.forEach((opts, areaName) => {
                    let areaCount = 0, areaHasSel = false;
                    opts.forEach(o => { if (!o.disabled) areaCount++; if (o.selected) areaHasSel = true; });
                    const arOpen = areaHasSel || (flOpen && !firstAreaOpened && areaCount > 0);
                    if (arOpen) firstAreaOpened = true;

                    const arBtn = document.createElement('button');
                    arBtn.type = 'button';
                    arBtn.className = 'ux-acc-area' + (arOpen ? ' is-open' : '');
                    arBtn.innerHTML = '<i class="fa-solid fa-location-dot" style="opacity:.65;"></i><span></span><span class="ux-acc-count"></span><i class="fa-solid fa-chevron-right ux-acc-chev"></i>';
                    arBtn.children[1].textContent = areaName;
                    arBtn.children[2].textContent = areaCount + '/' + opts.length;
                    const arItems = document.createElement('div');
                    arItems.className = 'ux-acc-items';
                    arItems.hidden = !arOpen;
                    arBtn.addEventListener('mousedown', e => e.preventDefault());
                    arBtn.addEventListener('click', () => {
                        const open = arItems.hidden;
                        arItems.hidden = !open;
                        arBtn.classList.toggle('is-open', open);
                    });

                    const areaEntries = [];
                    opts.forEach(o => {
                        const item = addOption(o, 'in-acc');
                        if (item) {
                            arItems.appendChild(item);
                            areaEntries.push(entries[entries.length - 1]);
                        }
                    });
                    flList.appendChild(arBtn);
                    flList.appendChild(arItems);
                    accHeads.push({ flWrap, flBtn, flList, flDefault: flOpen, arBtn, arItems, arDefault: arOpen, areaEntries });
                });
                list.appendChild(flWrap);
            });
        } else {
            Array.from(sel.children).forEach(node => {
                if (node.tagName === 'OPTGROUP') {
                    const head = document.createElement('div');
                    head.className = 'ux-group';
                    head.textContent = node.label;
                    list.appendChild(head);
                    Array.from(node.children).forEach(o => { const el = addOption(o, 'in-group'); if (el) list.appendChild(el); });
                } else if (node.tagName === 'OPTION') {
                    const el = addOption(node, '');
                    if (el) list.appendChild(el);
                }
            });
        }
        if (!entries.length) {
            list.innerHTML = '<div class="ux-empty">Không có lựa chọn</div>';
        }

        let active = -1;
        const visible = () => entries.filter(en => !en.item.hidden && !en.opt.disabled);
        function setActive(idx, scroll) {
            entries.forEach(en => en.item.classList.remove('is-active'));
            active = idx;
            const en = entries[idx];
            if (!en) return;
            en.item.classList.add('is-active');
            if (scroll) en.item.scrollIntoView({ block: 'nearest' });
        }
        function move(step) {
            const vis = visible();
            if (!vis.length) return;
            let pos = vis.indexOf(entries[active]);
            pos = pos < 0 ? (step > 0 ? 0 : vis.length - 1) : Math.min(vis.length - 1, Math.max(0, pos + step));
            setActive(entries.indexOf(vis[pos]), true);
        }
        function choose(entry) {
            const changed = !entry.opt.selected;
            entry.opt.selected = true;
            closePop();
            sel.focus();
            if (changed) fire(sel);
        }

        if (search) {
            search.addEventListener('input', () => {
                const q = plain(search.value.trim());
                let any = false;
                entries.forEach(en => {
                    en.item.hidden = q !== '' && !en.key.includes(q);
                    if (!en.item.hidden) any = true;
                });
                list.querySelectorAll('.ux-group').forEach(g => { g.hidden = q !== ''; });
                if (accHeads.length) {
                    const floorVisible = new Map();
                    accHeads.forEach(a => {
                        const matchCount = a.areaEntries.filter(en => !en.item.hidden).length;
                        a.arBtn.hidden = q !== '' && matchCount === 0;
                        a.arItems.hidden = q !== '' ? matchCount === 0 : !a.arDefault;
                        a.arBtn.classList.toggle('is-open', !a.arItems.hidden);
                        floorVisible.set(a.flWrap, (floorVisible.get(a.flWrap) || 0) + matchCount);
                    });
                    accHeads.forEach(a => {
                        const cnt = floorVisible.get(a.flWrap) || 0;
                        a.flWrap.hidden = q !== '' && cnt === 0;
                        a.flList.hidden = q !== '' ? cnt === 0 : !a.flDefault;
                        a.flBtn.classList.toggle('is-open', !a.flList.hidden);
                    });
                }
                let empty = list.querySelector('.ux-empty');
                if (!any && !empty) {
                    empty = document.createElement('div');
                    empty.className = 'ux-empty';
                    empty.textContent = 'Không tìm thấy kết quả';
                    list.appendChild(empty);
                } else if (any && empty) {
                    empty.remove();
                }
                const vis = visible();
                setActive(vis.length ? entries.indexOf(vis[0]) : -1, true);
            });
        }

        openPop(sel, panel, {
            matchWidth: true,
            onKey: e => {
                if (e.key === 'ArrowDown') { e.preventDefault(); move(1); }
                else if (e.key === 'ArrowUp') { e.preventDefault(); move(-1); }
                else if (e.key === 'Enter') {
                    e.preventDefault();
                    if (entries[active] && !entries[active].opt.disabled) choose(entries[active]);
                } else if (!search && e.key === ' ') { e.preventDefault(); }
            }
        });
        const selIdx = entries.findIndex(en => en.opt.selected);
        setActive(selIdx, false);
        if (selIdx >= 0) {
            const it = entries[selIdx].item;
            list.scrollTop = Math.max(0, it.offsetTop - list.clientHeight / 2 + it.offsetHeight / 2);
        }
        if (search) setTimeout(() => search.focus({ preventScroll: true }), 0);
    }

    // ------------------------------------------------------------------ chon ngay

    function dateEligible(inp) {
        return inp && inp.tagName === 'INPUT' && inp.type === 'date' && !inp.disabled && !inp.readOnly && !isNative(inp);
    }

    function openDate(inp) {
        const min = parseIso(inp.min);
        const max = parseIso(inp.max);
        const today = new Date();
        today.setHours(0, 0, 0, 0);
        const selected = parseIso(inp.value);
        let cursor = selected || (min && min > today ? min : (max && max < today ? max : today));
        let view = new Date(cursor.getFullYear(), cursor.getMonth(), 1);
        let mode = 'day'; // day | month | year

        const panel = document.createElement('div');
        panel.className = 'ux-date-pop';
        const inRange = d => !(min && d < min) && !(max && d > max);
        const monthOk = (y, m) => !(min && new Date(y, m + 1, 0) < min) && !(max && new Date(y, m, 1) > max);
        const yearOk = y => !(min && y < min.getFullYear()) && !(max && y > max.getFullYear());

        function head(prevOk, nextOk, title) {
            return '<div class="ux-cal-head">'
                + '<button type="button" class="ux-cal-nav" data-nav="-1" aria-label="Trước"' + (prevOk ? '' : ' disabled') + '><i class="fa-solid fa-chevron-left"></i></button>'
                + '<div class="ux-cal-title">' + title + '</div>'
                + '<button type="button" class="ux-cal-nav" data-nav="1" aria-label="Sau"' + (nextOk ? '' : ' disabled') + '><i class="fa-solid fa-chevron-right"></i></button>'
                + '</div>';
        }

        function render() {
            const y = view.getFullYear();
            const m = view.getMonth();
            let html = '';
            if (mode === 'year') {
                const start = y - (y % 12);
                html += head(yearOk(start - 1), yearOk(start + 12), '<button type="button" class="ux-cal-pick" data-mode="day">' + start + ' – ' + (start + 11) + '</button>');
                html += '<div class="ux-cal-big">';
                for (let yy = start; yy < start + 12; yy++) {
                    const cls = ['ux-big'];
                    if (yy === y) cls.push('is-selected');
                    if (yy === today.getFullYear()) cls.push('is-today');
                    html += '<button type="button" class="' + cls.join(' ') + '" data-year="' + yy + '"' + (yearOk(yy) ? '' : ' disabled') + '>' + yy + '</button>';
                }
                html += '</div>';
            } else if (mode === 'month') {
                html += head(yearOk(y - 1), yearOk(y + 1), '<button type="button" class="ux-cal-pick" data-mode="year">Năm ' + y + ' <i class="fa-solid fa-caret-down"></i></button>');
                html += '<div class="ux-cal-big">';
                for (let mm = 0; mm < 12; mm++) {
                    const cls = ['ux-big'];
                    if (mm === m) cls.push('is-selected');
                    if (mm === today.getMonth() && y === today.getFullYear()) cls.push('is-today');
                    html += '<button type="button" class="' + cls.join(' ') + '" data-month="' + mm + '"' + (monthOk(y, mm) ? '' : ' disabled') + '>' + MONTHS[mm] + '</button>';
                }
                html += '</div>';
            } else {
                const first = new Date(y, m, 1);
                const offset = (first.getDay() + 6) % 7; // thu 2 dau tuan
                const start = new Date(y, m, 1 - offset);
                const prevOk = !min || new Date(y, m, 0) >= min;
                const nextOk = !max || new Date(y, m + 1, 1) <= max;
                html += head(prevOk, nextOk,
                    '<button type="button" class="ux-cal-pick" data-mode="month">' + MONTHS[m] + ' <i class="fa-solid fa-caret-down"></i></button>'
                    + '<button type="button" class="ux-cal-pick" data-mode="year">' + y + ' <i class="fa-solid fa-caret-down"></i></button>');
                html += '<div class="ux-cal-grid">';
                DOW.forEach((d, i) => { html += '<span class="ux-cal-dow' + (i === 6 ? ' is-sun' : '') + '">' + d + '</span>'; });
                for (let i = 0; i < 42; i++) {
                    const d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
                    const cls = ['ux-day'];
                    if (d.getMonth() !== m) cls.push('is-out');
                    if (d.getTime() === today.getTime()) cls.push('is-today');
                    if (selected && d.getTime() === selected.getTime()) cls.push('is-selected');
                    if (d.getTime() === cursor.getTime()) cls.push('is-cursor');
                    if (i % 7 === 6) cls.push('is-sun');
                    html += '<button type="button" class="' + cls.join(' ') + '" data-date="' + iso(d) + '"' + (inRange(d) ? '' : ' disabled') + '>' + d.getDate() + '</button>';
                }
                html += '</div>';
            }
            html += '<div class="ux-cal-foot">';
            html += (inp.required ? '<span></span>' : '<button type="button" class="ux-cal-link" data-act="clear">Xóa</button>');
            html += '<button type="button" class="ux-cal-link is-strong" data-act="today"' + (inRange(today) ? '' : ' disabled') + '>Hôm nay</button></div>';
            panel.innerHTML = html;
        }

        function pick(d) {
            if (!inRange(d)) return;
            const v = iso(d);
            closePop();
            inp.focus();
            if (inp.value !== v) { inp.value = v; fire(inp); }
        }

        panel.addEventListener('mousedown', e => e.preventDefault());
        panel.addEventListener('click', e => {
            const btn = e.target.closest('button');
            if (!btn || btn.disabled) return;
            if (btn.dataset.nav) {
                const step = Number(btn.dataset.nav);
                if (mode === 'day') view = new Date(view.getFullYear(), view.getMonth() + step, 1);
                else if (mode === 'month') view = new Date(view.getFullYear() + step, view.getMonth(), 1);
                else view = new Date(view.getFullYear() + step * 12, view.getMonth(), 1);
                render();
            } else if (btn.dataset.mode) {
                mode = btn.dataset.mode;
                render();
            } else if (btn.dataset.year) {
                view = new Date(Number(btn.dataset.year), view.getMonth(), 1);
                mode = 'month';
                render();
            } else if (btn.dataset.month) {
                view = new Date(view.getFullYear(), Number(btn.dataset.month), 1);
                mode = 'day';
                render();
            } else if (btn.dataset.date) {
                pick(parseIso(btn.dataset.date));
            } else if (btn.dataset.act === 'today') {
                pick(today);
            } else if (btn.dataset.act === 'clear') {
                closePop();
                if (inp.value !== '') { inp.value = ''; fire(inp); }
            }
        });

        render();
        openPop(inp, panel, {
            onKey: e => {
                const steps = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 };
                if (mode === 'day' && e.key in steps) {
                    e.preventDefault();
                    const next = new Date(cursor.getFullYear(), cursor.getMonth(), cursor.getDate() + steps[e.key]);
                    if (!inRange(next)) return;
                    cursor = next;
                    view = new Date(cursor.getFullYear(), cursor.getMonth(), 1);
                    render();
                } else if (mode === 'day' && e.key === 'Enter') {
                    e.preventDefault();
                    pick(cursor);
                }
            }
        });
    }

    // ------------------------------------------------------------------ chon gio

    function timeEligible(inp) {
        return inp && inp.tagName === 'INPUT' && inp.type === 'time' && !inp.disabled && !inp.readOnly && !isNative(inp);
    }

    function openTime(inp) {
        const toMin = s => { const m = /^(\d{2}):(\d{2})/.exec(s || ''); return m ? (+m[1]) * 60 + (+m[2]) : null; };
        let min = toMin(inp.min);
        const max = toMin(inp.max);
        const stepSec = parseInt(inp.step, 10);
        const stepMin = stepSec >= 60 && stepSec % 60 === 0 && stepSec / 60 <= 30 && stepSec / 60 > 1 ? stepSec / 60 : 5;
        // data-no-past: neu ngay dat la hom nay thi khong cho chon gio da qua (+ so phut dat truoc data-lead)
        if (inp.hasAttribute('data-no-past')) {
            const dateEl = inp.dataset.dateInput ? document.getElementById(inp.dataset.dateInput) : null;
            if (!dateEl || !dateEl.value || dateEl.value === iso(new Date())) {
                const now = new Date();
                const lead = Math.max(1, parseInt(inp.dataset.lead, 10) || 0);
                const earliest = Math.ceil((now.getHours() * 60 + now.getMinutes() + lead) / stepMin) * stepMin;
                min = min == null ? earliest : Math.max(min, earliest);
            }
        }
        let cur = toMin(inp.value);
        let hour = cur != null ? Math.floor(cur / 60) : null;
        // data-ranges="00:00-02:00,03:00-05:00": chi cho chon gio nam trong cac khung (gio ket thuc khong tinh, khung qua nua dem duoc)
        const ranges = (inp.dataset.ranges || '').split(',').map(r => {
            const p = r.split('-'); const a = toMin(p[0] && p[0].trim()), b = toMin(p[1] && p[1].trim());
            return a != null && b != null ? [a, b] : null;
        }).filter(Boolean);
        const inRanges = v => (!ranges.length && !inp.hasAttribute('data-ranges')) || ranges.some(r => r[1] > r[0] ? (v >= r[0] && v < r[1]) : (v >= r[0] || v < r[1]));
        // min > max: khung gio qua nua dem (VD 22:00 -> 01:00)
        const okRange = v => inRanges(v) && ((min != null && max != null && min > max)
            ? (v >= min || v <= max)
            : (min == null || v >= min) && (max == null || v <= max));

        const panel = document.createElement('div');
        panel.className = 'ux-time-pop';

        function render() {
            let html = '<div class="ux-time-head"><span>Giờ</span><span>Phút</span></div><div class="ux-time-cols"><div class="ux-time-col" data-col="h">';
            for (let h = 0; h < 24; h++) {
                const anyOk = [...Array(60 / stepMin).keys()].some(i => okRange(h * 60 + i * stepMin));
                html += '<button type="button" data-h="' + h + '" class="ux-time-cell' + (h === hour ? ' is-selected' : '') + '"' + (anyOk ? '' : ' disabled') + '>' + pad(h) + '</button>';
            }
            html += '</div><div class="ux-time-col" data-col="m">';
            const curMin = cur != null ? cur % 60 : null;
            const mins = [];
            for (let mm = 0; mm < 60; mm += stepMin) mins.push(mm);
            if (curMin != null && !mins.includes(curMin)) { mins.push(curMin); mins.sort((a, b) => a - b); }
            mins.forEach(mm => {
                const ok = hour == null || okRange(hour * 60 + mm);
                html += '<button type="button" data-m="' + mm + '" class="ux-time-cell' + (cur != null && mm === curMin && hour === Math.floor(cur / 60) ? ' is-selected' : '') + '"' + (ok ? '' : ' disabled') + '>' + pad(mm) + '</button>';
            });
            html += '</div></div>';
            if (![...Array(24).keys()].some(h => [...Array(60 / stepMin).keys()].some(i => okRange(h * 60 + i * stepMin)))) {
                html = '<div class="ux-time-empty">Không còn giờ nào hợp lệ để chọn.</div>';
            }
            panel.innerHTML = html;
            panel.querySelectorAll('.ux-time-col').forEach(col => {
                // Chua chon gio: cuon toi o dau tien duoc phep (VD khung 19:00 - 21:00 thi hien ngay 19)
                const s = col.querySelector('.is-selected')
                    || (col.dataset.col === 'h' && min != null ? col.querySelector('[data-h="' + Math.floor(min / 60) + '"]:not([disabled])') : null)
                    || col.querySelector('.ux-time-cell:not([disabled])');
                if (s) col.scrollTop = s.offsetTop - col.clientHeight / 2 + s.offsetHeight / 2;
            });
        }

        function set(v, close) {
            const val = pad(Math.floor(v / 60)) + ':' + pad(v % 60);
            cur = v;
            if (inp.value !== val) { inp.value = val; fire(inp); }
            if (close) { closePop(); inp.focus(); } else { render(); }
        }

        panel.addEventListener('mousedown', e => e.preventDefault());
        panel.addEventListener('click', e => {
            const btn = e.target.closest('button');
            if (!btn || btn.disabled) return;
            if (btn.dataset.h != null) {
                hour = +btn.dataset.h;
                let mm = cur != null ? cur % 60 : 0;
                if (!okRange(hour * 60 + mm)) {
                    for (let x = 0; x < 60; x += stepMin) { if (okRange(hour * 60 + x)) { mm = x; break; } }
                }
                set(hour * 60 + mm, false);
            } else if (btn.dataset.m != null) {
                if (hour == null) hour = cur != null ? Math.floor(cur / 60) : 12;
                set(hour * 60 + (+btn.dataset.m), true);
            }
        });

        openPop(inp, panel, {});
        render();
    }

    // ------------------------------------------------------------------ gan su kien (uy quyen, ap dung ca phan tu them sau)

    document.addEventListener('mousedown', e => {
        if (e.button !== 0) return;
        let sel = e.target.closest ? e.target.closest('select') : null;
        if (!sel && e.target.closest) {
            const lbl = e.target.closest('label');
            if (lbl && !e.target.closest('input, button, a')) sel = lbl.querySelector('select');
        }
        if (!selectEligible(sel)) return;
        e.preventDefault();
        if (owner === sel) { closePop(); return; }
        sel.focus({ preventScroll: true });
        openSelect(sel);
    }, true);

    document.addEventListener('click', e => {
        const inp = e.target;
        if (owner === inp) return;
        if (dateEligible(inp)) openDate(inp);
        else if (timeEligible(inp)) openTime(inp);
    });

    document.addEventListener('keydown', e => {
        const el = e.target;
        if (!el || owner === el) return;
        const openKey = (e.altKey && e.key === 'ArrowDown') || e.key === 'F4';
        if (selectEligible(el) && (openKey || e.key === ' ' || e.key === 'Enter')) {
            e.preventDefault();
            openSelect(el);
        } else if (openKey && dateEligible(el)) {
            e.preventDefault();
            openDate(el);
        } else if (openKey && timeEligible(el)) {
            e.preventDefault();
            openTime(el);
        }
    }, true);

    // Chan popup mac dinh cua trinh duyet (Chrome/Edge mo bang showPicker khi bam icon)
    if (window.HTMLInputElement && HTMLInputElement.prototype.showPicker) {
        const native = HTMLInputElement.prototype.showPicker;
        HTMLInputElement.prototype.showPicker = function () {
            if (dateEligible(this)) return openDate(this);
            if (timeEligible(this)) return openTime(this);
            return native.call(this);
        };
    }

    // ------------------------------------------------------------------ bo loc tu loc ngay khi chon

    /**
     * Form tim kiem / loc (method="get"): doi danh sach chon, ngay, gio -> loc luon, khong can bam nut "Loc".
     * Form khong co o go chu thi an luon nut loc. Bo qua: form co data-no-auto, select da co onchange rieng.
     */
    function isFilterForm(form) {
        return form && (form.getAttribute('method') || '').toLowerCase() === 'get' && !form.hasAttribute('data-no-auto');
    }
    document.addEventListener('change', e => {
        const el = e.target;
        if (!el || !el.form || !isFilterForm(el.form)) return;
        const auto = el.tagName === 'SELECT' || (el.tagName === 'INPUT' && /^(date|time|month|checkbox|radio)$/.test(el.type));
        if (!auto || el.hasAttribute('onchange') || el.hasAttribute('data-no-auto')) return;
        if (el.type === 'date' && el.value && !/^\d{4}-\d{2}-\d{2}$/.test(el.value)) return;
        const form = el.form;
        clearTimeout(form._uxAuto);
        form._uxAuto = setTimeout(() => {
            if (form.requestSubmit) {
                let prevented = false;
                const checkPrevent = ev => { prevented = ev.defaultPrevented; };
                form.addEventListener('submit', checkPrevent, { once: true });
                form.classList.add('is-filtering');
                form.requestSubmit();
                if (prevented) form.classList.remove('is-filtering');
            } else {
                form.classList.add('is-filtering');
                form.submit();
            }
        }, 120);
    });
    function tidyFilterForms() {
        document.querySelectorAll('form').forEach(form => {
            if (!isFilterForm(form) || form.dataset.uxTidy) return;
            form.dataset.uxTidy = '1';
            const typing = form.querySelector('input[type="text"], input[type="search"], input:not([type])');
            if (typing) return; // con o go chu -> giu nut (hoac Enter) de tim
            form.querySelectorAll('button[type="submit"], button:not([type])').forEach(btn => {
                if (!btn.name) btn.classList.add('ux-auto-hidden');
            });
        });
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', tidyFilterForms);
    else tidyFilterForms();

    window.UxControls = { close: closePop };
})();
