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

    function place(anchor, el, matchWidth) {
        const r = anchor.getBoundingClientRect();
        if (matchWidth) el.style.minWidth = Math.max(r.width, 200) + 'px';
        const w = el.offsetWidth;
        const h = el.offsetHeight;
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
        el.style.top = top + 'px';
        el.style.left = Math.max(8, left) + 'px';
        el.style.maxHeight = Math.max(220, (top > r.top ? below : above) - 6) + 'px';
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
        const onResize = () => { if (anchor.isConnected && anchor.offsetParent !== null) place(anchor, el, opts.matchWidth); else closePop(); };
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
        if (sel.options.length > 9) {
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

        const addOption = (opt, inGroup) => {
            if (opt.hidden || opt.style.display === 'none') return;
            const item = document.createElement('div');
            item.className = 'ux-opt' + (inGroup ? ' in-group' : '');
            item.setAttribute('role', 'option');
            const label = (opt.textContent || '').trim();
            if (opt.value === '' || /^--.*--$/.test(label)) item.classList.add('is-placeholder');
            item.innerHTML = '<span class="ux-opt-text"></span><i class="fa-solid fa-check ux-opt-check"></i>';
            item.firstChild.textContent = label.replace(/^--\s*/, '').replace(/\s*--$/, '');
            if (opt.disabled) item.classList.add('is-disabled');
            if (opt.selected) { item.classList.add('is-selected'); item.setAttribute('aria-selected', 'true'); }
            const entry = { opt, item, key: plain(label) };
            item.addEventListener('mousedown', e => e.preventDefault());
            item.addEventListener('click', () => { if (!opt.disabled) choose(entry); });
            item.addEventListener('mousemove', () => setActive(entries.indexOf(entry), false));
            entries.push(entry);
            list.appendChild(item);
        };
        Array.from(sel.children).forEach(node => {
            if (node.tagName === 'OPTGROUP') {
                const head = document.createElement('div');
                head.className = 'ux-group';
                head.textContent = node.label;
                list.appendChild(head);
                Array.from(node.children).forEach(o => addOption(o, true));
            } else if (node.tagName === 'OPTION') {
                addOption(node, false);
            }
        });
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

        const panel = document.createElement('div');
        panel.className = 'ux-date-pop';
        const inRange = d => !(min && d < min) && !(max && d > max);

        function render() {
            const y = view.getFullYear();
            const m = view.getMonth();
            const first = new Date(y, m, 1);
            const offset = (first.getDay() + 6) % 7; // thu 2 dau tuan
            const start = new Date(y, m, 1 - offset);
            const prevOk = !min || new Date(y, m, 0) >= min;
            const nextOk = !max || new Date(y, m + 1, 1) <= max;
            let html = '<div class="ux-cal-head">'
                + '<button type="button" class="ux-cal-nav" data-nav="-1" aria-label="Tháng trước"' + (prevOk ? '' : ' disabled') + '><i class="fa-solid fa-chevron-left"></i></button>'
                + '<div class="ux-cal-title">' + MONTHS[m] + ', ' + y + '</div>'
                + '<button type="button" class="ux-cal-nav" data-nav="1" aria-label="Tháng sau"' + (nextOk ? '' : ' disabled') + '><i class="fa-solid fa-chevron-right"></i></button>'
                + '</div><div class="ux-cal-grid">';
            DOW.forEach((d, i) => { html += '<span class="ux-cal-dow' + (i === 6 ? ' is-sun' : '') + '">' + d + '</span>'; });
            for (let i = 0; i < 42; i++) {
                const d = new Date(start.getFullYear(), start.getMonth(), start.getDate() + i);
                const cls = ['ux-day'];
                if (d.getMonth() !== m) cls.push('is-out');
                if (d.getTime() === today.getTime()) cls.push('is-today');
                if (selected && d.getTime() === selected.getTime()) cls.push('is-selected');
                if (d.getTime() === cursor.getTime()) cls.push('is-cursor');
                if (i % 7 === 6) cls.push('is-sun');
                const ok = inRange(d);
                html += '<button type="button" class="' + cls.join(' ') + '" data-date="' + iso(d) + '"' + (ok ? '' : ' disabled') + '>' + d.getDate() + '</button>';
            }
            html += '</div><div class="ux-cal-foot">';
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
                view = new Date(view.getFullYear(), view.getMonth() + Number(btn.dataset.nav), 1);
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
                if (e.key in steps) {
                    e.preventDefault();
                    const next = new Date(cursor.getFullYear(), cursor.getMonth(), cursor.getDate() + steps[e.key]);
                    if (!inRange(next)) return;
                    cursor = next;
                    view = new Date(cursor.getFullYear(), cursor.getMonth(), 1);
                    render();
                } else if (e.key === 'Enter') {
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
        const min = toMin(inp.min);
        const max = toMin(inp.max);
        const stepSec = parseInt(inp.step, 10);
        const stepMin = stepSec >= 60 && stepSec % 60 === 0 && stepSec / 60 <= 30 && stepSec / 60 > 1 ? stepSec / 60 : 5;
        let cur = toMin(inp.value);
        let hour = cur != null ? Math.floor(cur / 60) : null;
        const okRange = v => (min == null || v >= min) && (max == null || v <= max);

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
            panel.innerHTML = html;
            panel.querySelectorAll('.ux-time-col').forEach(col => {
                const s = col.querySelector('.is-selected');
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
        const sel = e.target.closest ? e.target.closest('select') : null;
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

    window.UxControls = { close: closePop };
})();
