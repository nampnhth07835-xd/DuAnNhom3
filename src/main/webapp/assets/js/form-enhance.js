/*
 * Nang cap o nhap dung chung cho ca 3 cong (Admin / Nhan vien / Khach):
 *  1. O tien (VND): hien dau cham hang nghin (400.000), chi nhan chu so, co muc toi thieu / toi da.
 *     Gia tri gui len server van la so tran (400000). Doc / gan .value trong JS cung la so tran.
 *     Nhan dien: input[data-money] hoac input number co ten la gia / so tien (price, amount, surcharge...).
 *  2. O so nguyen (so luong, so khach...): them nut - / + to, giu nut de tang giam lien tuc.
 *  3. O ngay: data-no-past (khong cho chon ngay da qua), data-no-future (ngay sinh), data-after="#id" (sau ngay khac).
 *  4. O bat buoc (required / data-rules="required"): tu them dau * do vao nhan.
 * Ap dung ca cho o them sau khi tai trang (MutationObserver).
 */
(function () {
    'use strict';

    var MONEY_NAME = /(price|amount|surcharge|cashreceived|cashpart|budget|minordervalue|maxdiscount|fee)$/i;
    var NOT_MONEY_NAME = /(percent|percentage|count|qty|quantity|minutes|hours|days)/i;
    var DEFAULT_MONEY_MAX = 1000000000; // 1 ty
    var valueDesc = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value');

    function vnd(n) { return Number(n || 0).toLocaleString('vi-VN'); }

    // ------------------------------------------------------------------ o tien
    /** "150000.00" (gia tri tu server) -> 150000; "1.500.000" (da dinh dang) -> 1500000. */
    function parseMoney(s) {
        s = String(s == null ? '' : s).trim();
        if (s === '') return '';
        if (/^\d+(\.\d{1,2})?$/.test(s)) return String(Math.round(parseFloat(s)));
        var d = s.replace(/\D/g, '').replace(/^0+(?=\d)/, '');
        return d;
    }
    function groupDigits(d) { return d === '' ? '' : d.replace(/\B(?=(\d{3})+(?!\d))/g, '.'); }

    function isMoney(el) {
        if (el.hasAttribute('data-no-money')) return false;
        if (el.hasAttribute('data-money')) return true;
        if (el.type !== 'number') return false;
        var n = el.name || el.id || '';
        return MONEY_NAME.test(n) && !NOT_MONEY_NAME.test(n);
    }

    function moneyBounds(el) {
        var min = el.getAttribute('min');
        var max = el.getAttribute('max');
        return {
            min: min !== null && min !== '' ? Number(min) : 0,
            max: max !== null && max !== '' ? Number(max) : DEFAULT_MONEY_MAX
        };
    }

    function moneyMessage(el) {
        var raw = el.value;
        if (raw === '') return el.required ? 'Vui lòng nhập số tiền.' : '';
        var v = Number(raw);
        var b = moneyBounds(el);
        if (v < b.min) return 'Số tiền tối thiểu là ' + vnd(b.min) + ' đ.';
        if (v > b.max) return 'Số tiền tối đa là ' + vnd(b.max) + ' đ.';
        // Gia / phi trong danh muc: tron nghin (step >= 1000). O tien khach dua co data-no-thousand.
        var step = Number(el.getAttribute('step'));
        if (step >= 1000 && !el.hasAttribute('data-no-thousand') && v % 1000 !== 0) return 'Số tiền phải tròn nghìn (VD: ' + vnd(Math.round(v / 1000) * 1000 || 1000) + ' đ).';
        return '';
    }

    function checkMoney(el) {
        var msg = moneyMessage(el);
        el.setCustomValidity(msg);
        el.classList.toggle('is-invalid', !!msg && el.value !== '');
        var hint = el._feHint;
        if (hint) {
            hint.textContent = msg && el.value !== '' ? msg : hint.getAttribute('data-default');
            hint.classList.toggle('fe-hint-error', !!msg && el.value !== '');
        }
        return !msg;
    }

    function addHint(el, text) {
        var group = el.closest('.form-group');
        if (!group || el.hasAttribute('data-no-hint')) return;
        if (group.querySelector('small, .form-hint, .fe-hint')) return;
        var form = el.form;
        if (form && (form.getAttribute('method') || 'get').toLowerCase() !== 'post') return;
        var hint = document.createElement('small');
        hint.className = 'fe-hint';
        hint.setAttribute('data-default', text);
        hint.textContent = text;
        var anchor = el.closest('.fe-step') || el;
        anchor.insertAdjacentElement('afterend', hint);
        el._feHint = hint;
    }

    function bindFormData(form) {
        if (!form || form._feBound) return;
        form._feBound = true;
        // Gui so tran len server (o hien thi "1.500.000")
        form.addEventListener('formdata', function (e) {
            var names = {};
            Array.prototype.forEach.call(form.elements, function (x) {
                if (x._feMoney && x.name && !x.disabled) names[x.name] = true;
            });
            Object.keys(names).forEach(function (name) {
                var all = Array.prototype.filter.call(form.elements, function (x) { return x.name === name && !x.disabled; });
                if (!all.every(function (x) { return x._feMoney; })) return;
                e.formData.delete(name);
                all.forEach(function (x) { e.formData.append(name, x.value); });
            });
        });
    }

    function enhanceMoney(el) {
        if (el._feMoney) return;
        var initial = parseMoney(valueDesc.get.call(el));
        el._feMoney = true;
        el.type = 'text';
        el.setAttribute('inputmode', 'numeric');
        el.setAttribute('autocomplete', 'off');
        el.classList.add('fe-money');
        if (el.placeholder) el.placeholder = el.placeholder.replace(/\d{4,}/g, function (m) { return groupDigits(m); });
        Object.defineProperty(el, 'value', {
            configurable: true,
            get: function () { return parseMoney(valueDesc.get.call(el)); },
            set: function (v) { valueDesc.set.call(el, groupDigits(parseMoney(v))); checkMoney(el); }
        });
        valueDesc.set.call(el, groupDigits(initial));
        el.addEventListener('input', function () {
            var shown = valueDesc.get.call(el);
            var caret = el.selectionStart == null ? shown.length : el.selectionStart;
            var digitsBefore = shown.slice(0, caret).replace(/\D/g, '').length;
            var d = parseMoney(shown);
            if (d.length > 12) d = d.slice(0, 12);
            var next = groupDigits(d);
            if (next !== shown) {
                valueDesc.set.call(el, next);
                var pos = 0, seen = 0;
                while (pos < next.length && seen < digitsBefore) { if (/\d/.test(next[pos])) seen++; pos++; }
                try { el.setSelectionRange(pos, pos); } catch (err) { /* bo qua */ }
            }
            checkMoney(el);
        });
        el.addEventListener('blur', function () { checkMoney(el); });
        var b = moneyBounds(el);
        addHint(el, 'Nhập từ ' + vnd(b.min) + ' đ đến ' + vnd(b.max) + ' đ.');
        bindFormData(el.form);
        checkMoney(el);
        el.classList.remove('is-invalid');
    }

    /** Bat / tat che do o tien (VD o "Gia tri giam" doi giua % va so tien co dinh). */
    function setMoney(el, on) {
        if (!el) return;
        if (on && !el._feMoney) { el.setAttribute('data-money', ''); el.removeAttribute('data-no-money'); unwrapStepper(el); enhanceMoney(el); return; }
        if (!on && el._feMoney) {
            var raw = el.value;
            delete el.value; // bo getter/setter rieng, quay ve value goc
            el._feMoney = false;
            el.removeAttribute('data-money');
            el.setAttribute('data-no-money', '');
            el.classList.remove('fe-money', 'is-invalid');
            el.setCustomValidity('');
            el.type = 'number';
            el.value = raw;
            if (el._feHint) { el._feHint.remove(); el._feHint = null; }
            enhanceStepper(el);
        }
        if (el._feMoney) { var b = moneyBounds(el); if (el._feHint) el._feHint.setAttribute('data-default', 'Nhập từ ' + vnd(b.min) + ' đ đến ' + vnd(b.max) + ' đ.'); checkMoney(el); }
    }

    // ------------------------------------------------------------------ nut - / +
    function stepOf(el) {
        var s = Number(el.getAttribute('step'));
        return s > 0 ? s : 1;
    }

    function stepperEligible(el) {
        if (el.type !== 'number' || el._feStep || el._feMoney) return false;
        if (el.hasAttribute('data-no-stepper') || el.readOnly) return false;
        if (el.closest('.mp-qty, .fe-step, [data-no-stepper]')) return false;
        var s = el.getAttribute('step');
        if (s && (s === 'any' || Number(s) !== Math.floor(Number(s)))) return false;
        // Da co nut tang / giam rieng ngay canh o
        var prev = el.previousElementSibling, next = el.nextElementSibling;
        if ((prev && prev.tagName === 'BUTTON') || (next && next.tagName === 'BUTTON')) return false;
        return true;
    }

    function bump(el, dir) {
        var step = stepOf(el);
        var min = el.getAttribute('min'), max = el.getAttribute('max');
        var cur = el.value === '' ? null : Number(el.value);
        var v;
        if (cur === null || isNaN(cur)) v = dir > 0 ? (min !== null && min !== '' ? Number(min) : 0) + (min !== null && min !== '' ? 0 : step) : (min !== null && min !== '' ? Number(min) : 0);
        else v = cur + dir * step;
        if (min !== null && min !== '' && v < Number(min)) v = Number(min);
        if (max !== null && max !== '' && v > Number(max)) v = Number(max);
        if (String(v) === el.value) return false;
        el.value = v;
        el.dispatchEvent(new Event('input', { bubbles: true }));
        el.dispatchEvent(new Event('change', { bubbles: true }));
        return true;
    }

    function syncStepButtons(el) {
        var w = el._feStep;
        if (!w) return;
        var min = el.getAttribute('min'), max = el.getAttribute('max');
        var v = el.value === '' ? null : Number(el.value);
        w.querySelector('.fe-step-down').disabled = el.disabled || (v !== null && min !== null && min !== '' && v <= Number(min));
        w.querySelector('.fe-step-up').disabled = el.disabled || (v !== null && max !== null && max !== '' && v >= Number(max));
    }

    function makeStepButton(el, dir) {
        var b = document.createElement('button');
        b.type = 'button';
        b.className = 'fe-step-btn ' + (dir > 0 ? 'fe-step-up' : 'fe-step-down');
        b.setAttribute('aria-label', dir > 0 ? 'Tăng' : 'Giảm');
        b.setAttribute('tabindex', '-1');
        b.innerHTML = dir > 0 ? '+' : '&minus;';
        var timer = null, repeat = null;
        function stop() { clearTimeout(timer); clearInterval(repeat); timer = repeat = null; }
        b.addEventListener('pointerdown', function (e) {
            if (b.disabled || e.button > 0) return;
            e.preventDefault();
            bump(el, dir);
            syncStepButtons(el);
            timer = setTimeout(function () {
                repeat = setInterval(function () { if (!bump(el, dir)) stop(); syncStepButtons(el); }, 90);
            }, 420);
        });
        ['pointerup', 'pointerleave', 'pointercancel'].forEach(function (ev) { b.addEventListener(ev, stop); });
        // Ban phim (Enter / Space khi dung Tab toi nut)
        b.addEventListener('click', function (e) { if (e.detail === 0) { bump(el, dir); syncStepButtons(el); } });
        return b;
    }

    function enhanceStepper(el) {
        if (!stepperEligible(el)) return;
        var wrap = document.createElement('span');
        wrap.className = 'fe-step';
        if (el.style.width) {
            var wNum = parseFloat(el.style.width);
            wrap.style.width = (!isNaN(wNum) && el.style.width.trim().endsWith('px') && wNum < 126) ? '126px' : el.style.width;
            el.style.width = '';
        }
        if (el.style.maxWidth) { wrap.style.maxWidth = el.style.maxWidth; el.style.maxWidth = ''; }
        if (el.classList.contains('form-control-sm') || el.closest('table')) wrap.classList.add('fe-step-sm');
        el.parentNode.insertBefore(wrap, el);
        wrap.appendChild(makeStepButton(el, -1));
        wrap.appendChild(el);
        wrap.appendChild(makeStepButton(el, 1));
        el._feStep = wrap;
        el.classList.add('fe-step-input');
        // Mot so trinh duyet (Firefox) van cho go chu vao o so -> chi nhan chu so (va dau - khi min am)
        el.addEventListener('beforeinput', function (e) {
            var d = e.data != null ? e.data : (e.dataTransfer ? e.dataTransfer.getData('text') : '');
            var neg = Number(el.getAttribute('min')) < 0;
            if (d && (/[^0-9-]/.test(d) || (!neg && d.indexOf('-') >= 0))) e.preventDefault();
        });
        el.addEventListener('input', function () { syncStepButtons(el); });
        el.addEventListener('change', function () { syncStepButtons(el); });
        // Nhap tay vuot gioi han -> keo ve trong khoang khi roi o
        el.addEventListener('blur', function () {
            if (el.value === '') return;
            var v = Number(el.value), min = el.getAttribute('min'), max = el.getAttribute('max');
            var fixed = v;
            if (max !== null && max !== '' && v > Number(max)) fixed = Number(max);
            if (min !== null && min !== '' && v < Number(min)) fixed = Number(min);
            if (fixed !== v) {
                el.value = fixed;
                el.dispatchEvent(new Event('input', { bubbles: true }));
                el.dispatchEvent(new Event('change', { bubbles: true }));
                if (typeof App !== 'undefined' && App.toast) App.toast('Chỉ nhập được từ ' + vnd(min || 0) + ' đến ' + vnd(max) + '. Đã chỉnh về ' + vnd(fixed) + '.', 'warning');
            }
        });
        syncStepButtons(el);
        var min = el.getAttribute('min'), max = el.getAttribute('max');
        if (!el.hasAttribute('data-no-hint') && min !== null && min !== '' && max !== null && max !== '') addHint(el, 'Từ ' + vnd(min) + ' đến ' + vnd(max) + '.');
    }

    function unwrapStepper(el) {
        var w = el._feStep;
        if (!w) return;
        w.parentNode.insertBefore(el, w);
        if (w.style.width) el.style.width = w.style.width;
        w.remove();
        el._feStep = null;
        el.classList.remove('fe-step-input');
        if (el._feHint) { el._feHint.remove(); el._feHint = null; }
    }

    // ------------------------------------------------------------------ o ngay
    function localDate(d) {
        return d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
    }
    function fmtDate(iso) { var p = String(iso).split('-'); return p.length === 3 ? p[2] + '/' + p[1] + '/' + p[0] : iso; }

    function checkDate(el) {
        var v = el.value, msg = '';
        if (v) {
            if (el.min && v < el.min) msg = 'Ngày không được trước ' + fmtDate(el.min) + '.';
            else if (el.max && v > el.max) msg = 'Ngày không được sau ' + fmtDate(el.max) + '.';
        }
        el.setCustomValidity(msg);
        el.classList.toggle('is-invalid', !!msg);
        return !msg;
    }

    function applyDateRules(el) {
        var today = localDate(new Date());
        if (el.hasAttribute('data-no-past') && (!el.min || el.min < today)) el.min = today;
        if (el.hasAttribute('data-no-future') && (!el.max || el.max > today)) el.max = today;
        var afterSel = el.getAttribute('data-after');
        if (afterSel) {
            var other = document.querySelector(afterSel);
            if (other && other.value) {
                var base = el.hasAttribute('data-no-past') && today > other.value ? today : other.value;
                el.min = base;
            }
        }
    }

    function enhanceDate(el) {
        if (el._feDate) return;
        if (!el.hasAttribute('data-no-past') && !el.hasAttribute('data-no-future') && !el.hasAttribute('data-after')) return;
        el._feDate = true;
        applyDateRules(el);
        el.addEventListener('change', function () { applyDateRules(el); checkDate(el); });
        el.addEventListener('focus', function () { applyDateRules(el); });
        var afterSel = el.getAttribute('data-after');
        if (afterSel) {
            document.addEventListener('change', function (e) {
                if (e.target && e.target.matches && e.target.matches(afterSel)) { applyDateRules(el); if (el.value) checkDate(el); }
            });
        }
        if (el.form) el.form.addEventListener('submit', function () { applyDateRules(el); checkDate(el); }, true);
    }

    // ------------------------------------------------------------------ dau * cho o bat buoc
    function labelOf(el) {
        if (el.id) {
            var l = document.querySelector('label[for="' + el.id.replace(/"/g, '\\"') + '"]');
            if (l) return l;
        }
        var group = el.closest('.form-group');
        if (group) {
            var first = group.querySelector('label.form-label, .form-label');
            if (first && !first.contains(el)) return first;
        }
        return null;
    }

    function markRequired(el) {
        if (el._feReq || el.type === 'hidden' || el.type === 'checkbox' || el.type === 'radio') return;
        var req = el.required || /(^|\|)required(\||$)/.test(el.getAttribute('data-rules') || '');
        if (!req) return;
        el._feReq = true;
        var label = labelOf(el);
        if (!label || label.querySelector('.required') || label.textContent.indexOf('*') >= 0) return;
        var star = document.createElement('span');
        star.className = 'required';
        star.textContent = '*';
        star.setAttribute('aria-hidden', 'true');
        label.appendChild(document.createTextNode(' '));
        label.appendChild(star);
    }

    // ------------------------------------------------------------------ quet trang
    function scan(root) {
        if (!root || !root.querySelectorAll) return;
        var list = root.matches && root.matches('input, select, textarea') ? [root] : [];
        list = list.concat(Array.prototype.slice.call(root.querySelectorAll('input, select, textarea')));
        list.forEach(function (el) {
            if (el.tagName === 'INPUT') {
                if (isMoney(el)) enhanceMoney(el);
                else if (el.type === 'number') enhanceStepper(el);
                else if (el.type === 'date') enhanceDate(el);
            }
            markRequired(el);
        });
    }

    // ------------------------------------------------------------------ chan gui form khi o nhap sai (ke ca form novalidate)
    function visible(el) { return !!(el.offsetParent || el.getClientRects().length); }

    function problemOf(el) {
        if (el.disabled || !visible(el)) return '';
        if (el._feMoney) { checkMoney(el); return el.validationMessage; }
        if (el._feDate) { applyDateRules(el); checkDate(el); return el.validationMessage; }
        if (el._feStep && el.value !== '') {
            var v = Number(el.value), min = el.getAttribute('min'), max = el.getAttribute('max');
            if (isNaN(v)) return 'Vui lòng nhập số.';
            if (min !== null && min !== '' && v < Number(min)) return 'Giá trị tối thiểu là ' + vnd(min) + '.';
            if (max !== null && max !== '' && v > Number(max)) return 'Giá trị tối đa là ' + vnd(max) + '.';
        }
        return '';
    }

    // Pha capture tren window: chay truoc hop xac nhan (app.js) va cac handler submit cua trang
    window.addEventListener('submit', function (e) {
        var form = e.target;
        if (!form || !form.elements) return;
        for (var i = 0; i < form.elements.length; i++) {
            var el = form.elements[i];
            if (!el._feMoney && !el._feDate && !el._feStep) continue;
            var msg = problemOf(el);
            if (!msg) continue;
            e.preventDefault();
            e.stopImmediatePropagation();
            delete form.dataset.feConfirmed;
            var label = labelOf(el);
            var name = label ? label.textContent.replace(/\*/g, '').replace(/\s+/g, ' ').trim() : '';
            if (typeof App !== 'undefined' && App.toast) App.toast((name ? name + ': ' : '') + msg, 'warning');
            el.classList.add('is-invalid');
            try { el.focus({ preventScroll: true }); } catch (err) { el.focus(); }
            el.scrollIntoView({ block: 'center', behavior: 'smooth' });
            return;
        }
    }, true);

    // ------------------------------------------------------------------ giu lua chon chua luu khi trang tai lai
    // form[data-keep-draft]: luu tam gia tri dang chon vao sessionStorage; trang tai lai (loc, xoa 1 muc, them mon...)
    // thi dien lai nhung o ma may chu van tra ve gia tri cu (o nao may chu da doi thi lay gia tri moi cua may chu).
    function keepFields(form) {
        return Array.prototype.filter.call(form.elements, function (el) {
            if (!el.name && !(el.id && el.hasAttribute('data-keep'))) return false;
            if (/^(file|submit|button|reset|password|image)$/.test(el.type)) return false;
            if (el.type === 'hidden' && !el.hasAttribute('data-keep')) return false;
            if (el.hasAttribute('data-keep-skip')) return false;
            return true;
        });
    }
    function keepSnapshot(form) {
        var out = {}, seen = {};
        keepFields(form).forEach(function (el) {
            var base = (el.name || '#' + el.id) + ((el.type === 'radio' || el.type === 'checkbox') ? '=' + el.value : '');
            seen[base] = (seen[base] || 0) + 1;
            var key = base + '@' + seen[base];
            out[key] = (el.type === 'radio' || el.type === 'checkbox') ? (el.checked ? '1' : '0') : String(el.value);
            el._feKeepKey = key;
        });
        return out;
    }
    function keepDraft(form) {
        var storeKey = 'feKeep:' + location.pathname + ':' + (form.id || form.getAttribute('action') || '');
        var base = keepSnapshot(form);
        var saved = null;
        try { saved = JSON.parse(sessionStorage.getItem(storeKey) || 'null'); } catch (e) { saved = null; }
        var restored = 0;
        if (saved && saved.ts && Date.now() - saved.ts > 2 * 3600 * 1000) saved = null;
        if (saved && saved.base && saved.cur) {
            keepFields(form).forEach(function (el) {
                var k = el._feKeepKey;
                if (!(k in saved.cur) || saved.base[k] !== base[k] || saved.cur[k] === base[k]) return;
                if (el.type === 'radio' || el.type === 'checkbox') el.checked = saved.cur[k] === '1';
                else el.value = saved.cur[k];
                restored++;
                el.dispatchEvent(new Event('input', { bubbles: true }));
                el.dispatchEvent(new Event('change', { bubbles: true }));
            });
            // Gia tri goc moi cua may chu lam moc cho lan sau
            Object.keys(base).forEach(function (k) { if (saved.base[k] !== base[k]) delete saved.cur[k]; });
        }
        if (restored && typeof App !== 'undefined' && App.toast) {
            App.toast('Đã giữ lại các lựa chọn bạn chưa lưu trên trang này.', 'info', 3000);
        }
        function save() {
            var cur = keepSnapshot(form), changed = false;
            Object.keys(cur).forEach(function (k) { if (cur[k] !== base[k]) changed = true; });
            try {
                if (changed) sessionStorage.setItem(storeKey, JSON.stringify({ base: base, cur: cur, ts: Date.now() }));
                else sessionStorage.removeItem(storeKey);
            } catch (e) {}
        }
        // Chinh form nay duoc gui di (luu thanh cong / that bai deu do may chu tra ve) -> bo ban luu tam
        function sent() {
            form._feKeepSent = true;
            try { sessionStorage.removeItem(storeKey); } catch (e) {}
        }
        form.addEventListener('submit', function (e) {
            setTimeout(function () { if (!e.defaultPrevented) sent(); }, 0);
        });
        var nativeSubmit = form.submit;
        form.submit = function () { sent(); return nativeSubmit.call(form); };
        var rawSave = save;
        save = function () { if (!form._feKeepSent) rawSave(); };
        if (restored) save();
        form.addEventListener('input', save);
        form.addEventListener('change', save);
        window.addEventListener('pagehide', save);
        form._feKeepSave = save;
    }

    function start() {
        Array.prototype.forEach.call(document.querySelectorAll('form[data-keep-draft]'), keepDraft);
        scan(document.body);
        var pending = [];
        var queued = false;
        new MutationObserver(function (muts) {
            muts.forEach(function (m) { m.addedNodes.forEach(function (n) { if (n.nodeType === 1) pending.push(n); }); });
            if (pending.length && !queued) {
                queued = true;
                (window.requestAnimationFrame || setTimeout)(function () {
                    queued = false;
                    var nodes = pending; pending = [];
                    nodes.forEach(function (n) { if (n.isConnected) scan(n); });
                });
            }
        }).observe(document.body, { childList: true, subtree: true });
        // Nut +/- cap nhat khi JS trang tu gan gia tri
        document.addEventListener('input', function (e) { if (e.target && e.target._feStep) syncStepButtons(e.target); }, true);
    }

    window.FormEnhance = { scan: scan, setMoney: setMoney, parseMoney: parseMoney, refreshDate: function (el) { applyDateRules(el); checkDate(el); }, localDate: localDate };
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
    else start();
})();
