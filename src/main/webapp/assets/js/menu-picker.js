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
                        + '<span class="mp-family-price">' + (lo === hi ? money(lo) : money(lo) + ' – ' + money(hi)) + '</span>';
                    label.querySelector('strong').textContent = famName;
                    fam.appendChild(label);
                    group.forEach(function (g) {
                        // Trong nhom chi hien phan khac biet: "Banh mi chao" -> "Chảo"; mon goc -> "Loại thường"
                        var nm = g.row.querySelector('.mp-name');
                        var words = String(g.row.dataset.name || '').trim().split(/\s+/);
                        var variant = g.key === fk ? 'Loại thường' : cap(words.slice(famWords).join(' '));
                        if (nm && nm.firstChild && nm.firstChild.nodeType === 3) nm.firstChild.nodeValue = variant;
                        if (nm) nm.title = cap(g.row.dataset.name);
                        g.row.classList.add('mp-sub');
                        fam.appendChild(g.row);
                    });
                    sec.appendChild(fam);
                } else {
                    sec.appendChild(group[0].row);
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

        // ---- So luong +/- & dem mon da chon ----
        function refreshPicked() {
            var n = 0, dishes = 0;
            rows.forEach(function (r) {
                var q = Number(r.querySelector('.js-qty').value) || 0;
                r.classList.toggle('is-picked', q > 0);
                if (q > 0) { n += q; dishes++; }
            });
            if (picked) picked.textContent = dishes ? 'Đã chọn ' + dishes + ' món · ' + n + ' phần' : 'Chưa chọn món nào';
            renderTabs();
        }
        list.addEventListener('click', function (e) {
            var b = e.target.closest('.mp-step');
            if (!b) return;
            var inp = b.parentNode.querySelector('.js-qty');
            var max = Number(inp.max) || 50;
            var v = Math.max(0, Math.min(max, (Number(inp.value) || 0) + Number(b.dataset.step)));
            inp.value = v;
            inp.dispatchEvent(new Event('input', { bubbles: true }));
            inp.dispatchEvent(new Event('change', { bubbles: true }));
        });
        list.addEventListener('input', function (e) { if (e.target.classList.contains('js-qty')) refreshPicked(); });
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

    function init() { document.querySelectorAll('[data-menu-picker]').forEach(enhance); }
    if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
    window.MenuPicker = { init: init };
})();
