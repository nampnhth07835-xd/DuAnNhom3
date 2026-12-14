/**
 * Bo chon mon dang thuc don khoa hoc (dung cho [data-menu-picker]):
 *  - Chia theo nhom: Khai vi, Mon chinh, Trang mieng, Do uong, Ruou vang (tab loc nhanh + tieu de dinh khi cuon)
 *  - Gom mon cung loai theo ten: "Banh mi" -> banh mi, banh mi chao... (them mon moi tu dong vao dung nhom)
 *  - Tim kiem khong dau, nut +/- so luong, dem so mon da chon.
 * Giu nguyen input name="menuItemId" / "menuItemQty" nen form gui len khong doi.
 */
(function () {
    'use strict';
    var CATS = [
        ['APPETIZER', 'Khai vị', 'fa-bowl-food'],
        ['MAIN_COURSE', 'Món chính', 'fa-utensils'],
        ['DESSERT', 'Tráng miệng', 'fa-ice-cream'],
        ['DRINK', 'Đồ uống', 'fa-mug-hot'],
        ['WINE', 'Rượu vang', 'fa-wine-glass'],
        ['OTHER', 'Món khác', 'fa-plate-wheat']
    ];
    var CAT_OPTIONS = {
        APPETIZER: ['Ít cay', 'Không cay', 'Không hành/tỏi', 'Sốt riêng'],
        MAIN_COURSE: ['Chín vừa', 'Chín kỹ', 'Ít cay', 'Không cay', 'Không hành/tỏi'],
        DESSERT: ['Ít ngọt', 'Sốt riêng', 'Mang ra cùng lúc'],
        DRINK: ['Ít đá', 'Không đá', 'Ít ngọt', 'Ướp lạnh'],
        WINE: ['Ướp lạnh', 'Khui tại bàn', 'Ly pha lê'],
        OTHER: ['Ít cay', 'Không cay', 'Ít gia vị']
    };
    var fold = function (s) {
        return String(s || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/đ/g, 'd')
            .replace(/\s+/g, ' ').trim();
    };
    var cap = function (s) { s = String(s || '').trim(); return s ? s.charAt(0).toUpperCase() + s.slice(1) : s; };
    var collator = new Intl.Collator('vi', { sensitivity: 'base' });

    function enhance(root) {
        if (root.dataset.mpReady) return;
        root.dataset.mpReady = '1';
        var list = root.querySelector('[data-mp-list]');
        var tabsBox = root.querySelector('[data-mp-tabs]');
        var picked = root.querySelector('[data-mp-picked]');
        var search = root.querySelector('input[type="search"]');
        var rows = Array.prototype.slice.call(list.querySelectorAll('.mp-row'));
        if (!rows.length) { if (tabsBox) tabsBox.hidden = true; return; }
        var submitBtn = root.querySelector('[data-mp-submit]');
        var totalEl = root.querySelector('[data-mp-total]');
        var isPos = root.classList.contains('mp-pos');
        var ctx = root.dataset.ctx || '';

        // ---- Gan anh thu nho cho mon (neu co mp-pos hoac data-img) + hop chon tuy chon ----
        rows.forEach(function (r) {
            if ((isPos || r.hasAttribute('data-img')) && !r.querySelector('.mp-thumb')) {
                var thumb = document.createElement('span');
                var rawImg = String(r.dataset.img || '').trim();
                if (rawImg) {
                    var src = /^(https?:)?\/\//.test(rawImg) ? rawImg : (ctx + rawImg);
                    thumb.className = 'mp-thumb';
                    var img = document.createElement('img');
                    img.src = src;
                    img.alt = r.dataset.name || '';
                    img.loading = 'lazy';
                    img.onerror = function () {
                        thumb.className = 'mp-thumb is-empty';
                        thumb.innerHTML = '<i class="fa-solid fa-utensils"></i>';
                    };
                    thumb.appendChild(img);
                } else {
                    thumb.className = 'mp-thumb is-empty';
                    thumb.innerHTML = '<i class="fa-solid fa-utensils"></i>';
                }
                r.insertBefore(thumb, r.firstChild);
            }
            if (r.querySelector('.mp-opts')) return;
            var cat = (r.dataset.cat || '').toUpperCase();
            if (!CAT_OPTIONS[cat]) cat = 'OTHER';
            var opts = document.createElement('div');
            opts.className = 'mp-opts';
            opts.hidden = true;
            var chips = document.createElement('div');
            chips.className = 'mp-opt-chips';
            CAT_OPTIONS[cat].forEach(function (label) {
                var btn = document.createElement('button');
                btn.type = 'button';
                btn.className = 'mp-opt-chip';
                btn.textContent = label;
                btn.dataset.opt = label;
                chips.appendChild(btn);
            });
            var note = document.createElement('input');
            note.type = 'text';
            note.name = 'menuItemOption';
            note.maxLength = 150;
            note.className = 'form-control mp-opt-note';
            note.placeholder = 'Ghi chú tùy chọn cho món này...';
            opts.appendChild(chips);
            opts.appendChild(note);
            r.appendChild(opts);
        });

        // ---- Nhom theo danh muc ----
        var byCat = {};
        rows.forEach(function (r) {
            var cat = (r.dataset.cat || '').toUpperCase();
            if (!CATS.some(function (c) { return c[0] === cat; })) cat = 'OTHER';
            (byCat[cat] = byCat[cat] || []).push(r);
            var nm = r.querySelector('.mp-name');
            if (nm && nm.firstChild && nm.firstChild.nodeType === 3) nm.firstChild.nodeValue = cap(nm.firstChild.nodeValue);
        });

        list.innerHTML = '';
        var sections = [];
        CATS.forEach(function (c) {
            var items = byCat[c[0]];
            if (!items || !items.length) return;
            var sec = document.createElement('section');
            sec.className = 'mp-section';
            sec.dataset.cat = c[0];
            var head = document.createElement('div');
            head.className = 'mp-section-head';
            head.innerHTML = '<i class="fa-solid ' + c[2] + '"></i><span>' + c[1] + '</span><em>' + items.length + ' món</em>';
            sec.appendChild(head);

            var secBody = document.createElement('div');
            secBody.className = isPos ? 'mp-grid' : 'mp-section-body';
            sec.appendChild(secBody);

            // ---- Gom mon cung loai: ten ngan nhat la tien to (theo tu) cua ten khac -> ten nhom ----
            var keyed = items.map(function (r) { return { row: r, key: fold(r.dataset.name) }; });
            keyed.forEach(function (it) {
                var fam = it.key;
                keyed.forEach(function (o) {
                    if (o.key.length < fam.length && (it.key === o.key || it.key.indexOf(o.key + ' ') === 0)) fam = o.key;
                });
                it.fam = fam;
            });
            var fams = {};
            keyed.forEach(function (it) { (fams[it.fam] = fams[it.fam] || []).push(it); });
            Object.keys(fams).sort(function (a, b) { return collator.compare(a, b); }).forEach(function (fk) {
                var group = fams[fk].sort(function (a, b) {
                    if (a.key === fk && b.key !== fk) return -1;
                    if (b.key === fk && a.key !== fk) return 1;
                    return collator.compare(a.key, b.key);
                });
                if (group.length > 1) {
                    var fam = document.createElement('div');
                    fam.className = 'mp-family';
                    var label = document.createElement('div');
                    label.className = 'mp-family-head';
                    var title = group.filter(function (g) { return g.key === fk; })[0];
                    var famName = cap(title ? title.row.dataset.name : group[0].row.dataset.name);
                    var famWords = fk.split(' ').length;
                    var prices = group.map(function (g) { return Number(g.row.querySelector('.js-qty').dataset.price) || 0; });
                    var lo = Math.min.apply(null, prices), hi = Math.max.apply(null, prices);
                    var money = function (n) { return Math.round(n).toLocaleString('vi-VN') + 'đ'; };
                    label.innerHTML = '<i class="fa-solid fa-layer-group"></i><strong></strong><em>' + group.length + ' lựa chọn</em>'
                        + '<span class="mp-family-price">' + (lo === hi ? money(lo) : money(lo) + ' – ' + money(hi)) + '</span>'
                        + '<i class="fa-solid fa-chevron-down" style="font-size: 0.72rem; margin-left: 4px;"></i>';
                    label.querySelector('strong').textContent = famName;
                    fam.appendChild(label);
                    var famGrid = document.createElement('div');
                    famGrid.className = isPos ? 'mp-family-grid' : 'mp-family-rows';
                    group.forEach(function (g) {
                        // Trong nhom chi hien phan khac biet: "Banh mi chao" -> "Chảo"; mon goc -> "Loại thường"
                        var nm = g.row.querySelector('.mp-name');
                        var words = String(g.row.dataset.name || '').trim().split(/\s+/);
                        var variant = g.key === fk ? 'Loại thường' : cap(words.slice(famWords).join(' '));
                        if (nm && nm.firstChild && nm.firstChild.nodeType === 3) nm.firstChild.nodeValue = variant;
                        if (nm) nm.title = cap(g.row.dataset.name);
                        g.row.classList.add('mp-sub');
                        famGrid.appendChild(g.row);
                    });
                    fam.appendChild(famGrid);
                    secBody.appendChild(fam);
                } else {
                    secBody.appendChild(group[0].row);
                }
            });
            list.appendChild(sec);
            sections.push({ cat: c[0], label: c[1], el: sec, rows: items });
        });

        // ---- Tab nhom ----
        var current = 'ALL';
        function renderTabs() {
            if (!tabsBox) return;
            var html = '<button type="button" class="mp-tab' + (current === 'ALL' ? ' is-active' : '') + '" data-cat="ALL">Tất cả<em>' + rows.length + '</em></button>';
            sections.forEach(function (s) {
                var chosen = s.rows.filter(function (r) { return Number(r.querySelector('.js-qty').value) > 0; }).length;
                html += '<button type="button" class="mp-tab' + (current === s.cat ? ' is-active' : '') + '" data-cat="' + s.cat + '">'
                    + s.label + '<em' + (chosen ? ' class="has-pick"' : '') + '>' + (chosen ? chosen + ' đã chọn' : s.rows.length) + '</em></button>';
            });
            tabsBox.innerHTML = html;
        }
        if (tabsBox) {
            tabsBox.addEventListener('click', function (e) {
                var b = e.target.closest('.mp-tab');
                if (!b) return;
                current = b.dataset.cat;
                if (search) search.value = '';
                applyFilter();
                list.scrollTop = 0;
            });
        }

        // ---- Loc: tab + tu khoa ----
        function applyFilter() {
            var kw = search ? fold(search.value) : '';
            var anyShown = false;
            sections.forEach(function (s) {
                var secShown = 0;
                s.el.querySelectorAll('.mp-row').forEach(function (r) {
                    var ok = (kw ? fold(r.dataset.name).indexOf(kw) >= 0 : current === 'ALL' || current === s.cat);
                    r.hidden = !ok;
                    if (ok) secShown++;
                });
                s.el.querySelectorAll('.mp-family').forEach(function (f) {
                    f.hidden = !f.querySelector('.mp-row:not([hidden])');
                });
                s.el.hidden = secShown === 0;
                if (secShown) anyShown = true;
            });
            var empty = list.querySelector('.mp-empty');
            if (!anyShown) {
                if (!empty) { empty = document.createElement('div'); empty.className = 'mp-empty'; list.appendChild(empty); }
                empty.textContent = 'Không có món nào khớp "' + (search ? search.value.trim() : '') + '".';
                empty.hidden = false;
            } else if (empty) {
                empty.hidden = true;
            }
            if (kw) current = 'ALL';
            renderTabs();
        }
        if (search) search.addEventListener('input', applyFilter);

        // ---- So luong +/- , option mon & dem mon da chon ----
        function syncChipState(row) {
            var note = row.querySelector('.mp-opt-note');
            if (!note) return;
            var parts = note.value.split(',').map(function (s) { return s.trim().toLowerCase(); }).filter(Boolean);
            row.querySelectorAll('.mp-opt-chip').forEach(function (b) {
                b.classList.toggle('is-on', parts.indexOf(b.dataset.opt.toLowerCase()) >= 0);
            });
        }
        function refreshPicked() {
            var n = 0, dishes = 0, sum = 0;
            rows.forEach(function (r) {
                var inp = r.querySelector('.js-qty');
                var q = Number(inp ? inp.value : 0) || 0;
                var price = Number(inp ? inp.dataset.price : 0) || 0;
                r.classList.toggle('is-picked', q > 0);
                var opts = r.querySelector('.mp-opts');
                if (opts) opts.hidden = q <= 0;
                if (q > 0) { n += q; dishes++; sum += q * price; }
            });
            if (picked) picked.textContent = dishes ? 'Đã chọn ' + dishes + ' món · ' + n + ' phần' : 'Chưa chọn món nào';
            if (totalEl) totalEl.textContent = Math.round(sum).toLocaleString('vi-VN') + ' đ';
            if (submitBtn) submitBtn.disabled = dishes === 0;
            renderTabs();
        }
        list.addEventListener('click', function (e) {
            var famHead = e.target.closest('.mp-family-head');
            if (famHead) {
                var fam = famHead.closest('.mp-family');
                if (fam) fam.classList.toggle('is-collapsed');
                return;
            }
            var chip = e.target.closest('.mp-opt-chip');
            if (chip) {
                var row = chip.closest('.mp-row');
                var note = row ? row.querySelector('.mp-opt-note') : null;
                if (!note) return;
                var val = chip.dataset.opt;
                var listVals = note.value.split(',').map(function (s) { return s.trim(); }).filter(Boolean);
                var idx = listVals.findIndex(function (s) { return s.toLowerCase() === val.toLowerCase(); });
                if (idx >= 0) listVals.splice(idx, 1); else listVals.push(val);
                note.value = listVals.join(', ');
                syncChipState(row);
                return;
            }
            var b = e.target.closest('.mp-step');
            if (b) {
                var inp = b.parentNode.querySelector('.js-qty');
                var max = Number(inp.max) || 50;
                var v = Math.max(0, Math.min(max, (Number(inp.value) || 0) + Number(b.dataset.step)));
                inp.value = v;
                inp.dispatchEvent(new Event('input', { bubbles: true }));
                inp.dispatchEvent(new Event('change', { bubbles: true }));
                return;
            }
            // Click vao than mon (.mp-row) giong label for -> tang/chon nhanh +1 phan
            if (e.target.closest('.mp-qty, .mp-opts, input, button')) return;
            var clickedRow = e.target.closest('.mp-row');
            if (clickedRow) {
                var rInp = clickedRow.querySelector('.js-qty');
                if (!rInp) return;
                var rMax = Number(rInp.max) || 50;
                rInp.value = Math.min(rMax, (Number(rInp.value) || 0) + 1);
                rInp.dispatchEvent(new Event('input', { bubbles: true }));
                rInp.dispatchEvent(new Event('change', { bubbles: true }));
            }
        });
        list.addEventListener('input', function (e) {
            if (e.target.classList.contains('js-qty')) refreshPicked();
            else if (e.target.classList.contains('mp-opt-note')) syncChipState(e.target.closest('.mp-row'));
        });
        list.addEventListener('change', function (e) {
            if (!e.target.classList.contains('js-qty')) return;
            var max = Number(e.target.max) || 50;
            var v = Math.max(0, Math.min(max, Math.round(Number(e.target.value) || 0)));
            if (String(v) !== e.target.value) e.target.value = v;
            refreshPicked();
        });
        applyFilter();
        refreshPicked();
    }

    function enhanceCardPicker(sel) {
        if (sel.dataset.cpReady) return;
        sel.dataset.cpReady = '1';
        var ctx = sel.dataset.ctx || '';
        var defIcon = sel.dataset.icon || 'fa-sparkles';
        var noneLabel = sel.dataset.none || 'Không chọn';

        var wrap = document.createElement('div');
        wrap.className = 'svc-pick-wrap';
        sel.parentNode.insertBefore(wrap, sel);
        sel.style.display = 'none';
        wrap.appendChild(sel);

        var opts = Array.prototype.slice.call(sel.options);
        var realCount = opts.filter(function (o) { return o.value; }).length;
        var searchInp = null;
        if (realCount > 5) {
            var top = document.createElement('div');
            top.className = 'svc-pick-top';
            searchInp = document.createElement('input');
            searchInp.type = 'search';
            searchInp.className = 'form-control svc-pick-search';
            searchInp.placeholder = 'Tìm nhanh...';
            searchInp.setAttribute('data-no-hint', '');
            searchInp.addEventListener('keydown', function (e) { if (e.key === 'Enter') e.preventDefault(); });
            top.appendChild(searchInp);
            wrap.appendChild(top);
        }

        var grid = document.createElement('div');
        grid.className = 'svc-pick-grid';
        wrap.appendChild(grid);

        var cards = [];
        opts.forEach(function (opt) {
            var btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'svc-pick-card' + (opt.value ? '' : ' is-none');
            btn.dataset.val = opt.value;

            var thumb = document.createElement('span');
            thumb.className = 'svc-pick-thumb';
            var rawImg = String(opt.dataset.img || '').trim();
            if (opt.value && rawImg) {
                var img = document.createElement('img');
                img.src = /^(https?:)?\/\//.test(rawImg) ? rawImg : (ctx + rawImg);
                img.alt = opt.textContent.trim();
                img.loading = 'lazy';
                img.onerror = function () { thumb.innerHTML = '<i class="fa-solid ' + defIcon + '"></i>'; };
                thumb.appendChild(img);
            } else {
                thumb.innerHTML = '<i class="fa-solid ' + (opt.value ? defIcon : 'fa-ban') + '"></i>';
            }

            var rawText = String(opt.dataset.label || opt.textContent || '').trim();
            var priceText = String(opt.dataset.priceText || '').trim();
            if (!priceText && opt.value) {
                var parts = rawText.split(/\s*[·—]\s*/);
                if (parts.length > 1) {
                    priceText = parts.pop().trim();
                    rawText = parts.join(' · ');
                }
            }
            if (!opt.value) {
                rawText = noneLabel;
                priceText = 'Bỏ chọn';
            }

            var nameEl = document.createElement('span');
            nameEl.className = 'svc-pick-name';
            nameEl.textContent = rawText;

            var metaEl = document.createElement('span');
            metaEl.className = 'svc-pick-meta';
            metaEl.textContent = opt.dataset.sub ? (priceText ? (priceText + ' · ' + opt.dataset.sub) : opt.dataset.sub) : (priceText || '');

            btn.appendChild(thumb);
            btn.appendChild(nameEl);
            btn.appendChild(metaEl);

            btn.addEventListener('click', function () {
                if (sel.disabled) return;
                sel.value = opt.value;
                sel.dispatchEvent(new Event('change', { bubbles: true }));
                sync();
            });
            btn.dataset.fold = fold(rawText + ' ' + (opt.dataset.sub || ''));
            grid.appendChild(btn);
            cards.push({ btn: btn, opt: opt });
        });

        function sync() {
            var q = searchInp ? fold(searchInp.value) : '';
            cards.forEach(function (c) {
                var hiddenOpt = c.opt.hidden || c.opt.disabled;
                var match = !q || !c.opt.value || c.btn.dataset.fold.indexOf(q) >= 0;
                c.btn.style.display = (!hiddenOpt && match) ? '' : 'none';
                c.btn.classList.toggle('is-picked', sel.value === c.opt.value);
            });
        }
        if (searchInp) searchInp.addEventListener('input', sync);
        sel.addEventListener('change', sync);
        sel._cpSync = sync;
        sync();
    }

    function init() {
        document.querySelectorAll('[data-menu-picker]').forEach(enhance);
        document.querySelectorAll('select[data-card-picker]').forEach(enhanceCardPicker);
    }
    function syncPickers() {
        document.querySelectorAll('select[data-card-picker]').forEach(function (s) {
            if (typeof s._cpSync === 'function') s._cpSync();
        });
    }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
    window.MenuPicker = { init: init, syncPickers: syncPickers };
})();
