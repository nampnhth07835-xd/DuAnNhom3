/*
 * Chon ban bang so do (thay cho mo dropdown) o cac o chon ban khi check-in: select.ck-table-select.
 * Bam vao o chon -> mo so do ban hom nay (dang an, dang don, trong...). Bam ban trong co trong danh sach -> chon ban do.
 * Ban dang ban + o chon co data-booking-id -> cho cap so uu tien "cho dung ban nay" (bao nhan vien khi ban trong).
 * Can floor-map.js (tu nap neu trang chua co) va du lieu ?floorMap=1 cua trang Dat ban.
 */
(function () {
    'use strict';
    var SELF = document.currentScript ? document.currentScript.src : '';
    var VER = (SELF.split('?')[1] || '');
    function ctxUrl(p) { return typeof App !== 'undefined' && App.url ? App.url(p) : p; }
    function portal() { return /\/staff(\/|$)/.test(location.pathname) ? '/staff' : '/admin'; }
    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }

    function needMap() {
        if (typeof LiveFloorMap !== 'undefined') return Promise.resolve();
        return new Promise(function (ok, fail) {
            var s = document.createElement('script');
            s.src = ctxUrl('/assets/js/floor-map.js') + (VER ? '?' + VER : '');
            s.onload = ok; s.onerror = fail;
            document.head.appendChild(s);
        });
    }

    var BUSY_LABEL = { OCCUPIED: 'đang có khách', CLEANING: 'đang dọn', BOOKED: 'đã có đơn', PENDING: 'đang chờ cọc', HOLD: 'đang được giữ', BLOCKED: 'tạm khóa' };

    function open(sel) {
        var overlay = document.createElement('div');
        overlay.setAttribute('data-live-busy', '1');
        overlay.style.cssText = 'position:fixed;inset:0;z-index:2000;background:rgba(31,25,28,.45);display:flex;align-items:center;justify-content:center;padding:16px;';
        var box = document.createElement('div');
        box.setAttribute('role', 'dialog');
        box.setAttribute('aria-modal', 'true');
        box.setAttribute('aria-label', 'Chọn bàn trên sơ đồ');
        box.style.cssText = 'background:#fff;border-radius:16px;width:min(1100px,100%);max-height:92vh;display:flex;flex-direction:column;overflow:hidden;box-shadow:0 18px 48px rgba(0,0,0,.25);';
        box.innerHTML = '<div style="display:flex;justify-content:space-between;align-items:center;gap:8px;padding:12px 16px;border-bottom:1px solid #E8DDD6;">'
            + '<strong><i class="fa-solid fa-map"></i> Chọn bàn trên sơ đồ</strong>'
            + '<span class="text-muted" style="font-size:.8rem;flex:1;">Bấm bàn trống để xếp khách. Bàn đang ăn / đang dọn: xem để biết, có thể cho khách chờ đúng bàn.</span>'
            + '<button type="button" class="btn btn-ghost btn-sm" data-tp-close aria-label="Đóng">✕</button></div>'
            + '<div data-tp-hint style="display:none;padding:8px 16px;font-size:.85rem;background:#FEF9C3;border-bottom:1px solid #E8DDD6;"></div>'
            + '<div data-tp-map style="overflow:auto;padding:12px 16px;"><div class="text-muted">Đang tải sơ đồ bàn...</div></div>';
        overlay.appendChild(box);
        document.body.appendChild(overlay);
        var hintEl = box.querySelector('[data-tp-hint]');
        var mapEl = box.querySelector('[data-tp-map]');
        function close() { overlay.remove(); document.removeEventListener('keydown', onKey); sel.focus(); }
        function onKey(e) { if (e.key === 'Escape') close(); }
        document.addEventListener('keydown', onKey);
        overlay.addEventListener('click', function (e) { if (e.target === overlay || e.target.closest('[data-tp-close]')) close(); });

        function hint(html) { hintEl.innerHTML = html; hintEl.style.display = html ? '' : 'none'; }
        function pick(t, status) {
            var opt = Array.prototype.find.call(sel.options, function (o) { return o.value === String(t.tableId); });
            if (opt && !opt.disabled) {
                sel.value = opt.value;
                sel.dispatchEvent(new Event('change', { bubbles: true }));
                if (typeof App !== 'undefined' && App.toast) App.toast('Đã chọn Bàn ' + t.tableNumber + '.', 'success');
                close();
                return true;
            }
            var why = BUSY_LABEL[status] ? ('Bàn ' + esc(t.tableNumber) + ' ' + BUSY_LABEL[status] + ', chưa xếp được.')
                : ('Bàn ' + esc(t.tableNumber) + ' không hợp với đơn này (không đủ chỗ hoặc vướng đơn khác trong giờ ngồi).');
            var bid = sel.getAttribute('data-booking-id');
            if (bid && BUSY_LABEL[status] && status !== 'BLOCKED') {
                why += ' <form method="post" action="' + ctxUrl(portal() + '/waitlist') + '" style="display:inline;"'
                    + ' data-confirm="' + esc('Khách muốn ngồi đúng Bàn ' + t.tableNumber + ': cấp số chờ ưu tiên? Bàn trống sẽ có thông báo cho nhân viên.') + '">'
                    + '<input type="hidden" name="action" value="create">'
                    + '<input type="hidden" name="priorityBookingId" value="' + esc(bid) + '">'
                    + '<input type="hidden" name="wantedTableId" value="' + esc(t.tableId) + '">'
                    + '<button type="submit" class="btn btn-outline btn-sm" style="margin-left:6px;"><i class="fa-solid fa-hourglass-half"></i> Khách chờ đúng Bàn ' + esc(t.tableNumber) + '</button></form>';
            }
            hint(why);
            return false;
        }

        needMap().then(function () {
            return fetch(ctxUrl(portal() + '/bookings/new?floorMap=1'), { headers: { 'Accept': 'application/json' } }).then(function (r) { return r.json(); });
        }).then(function (data) {
            mapEl.innerHTML = '';
            LiveFloorMap.render(mapEl, data, {
                staffMode: true,
                compactToolbar: true,
                ctx: ctxUrl(''),
                mapDate: data.mapDate,
                mapTime: data.mapTime,
                isToday: data.isToday,
                guestCount: Number(sel.getAttribute('data-guests') || 0),
                selectedTableId: sel.value,
                onTableClick: function (t, status) { return pick(t, status || LiveFloorMap.tableStatus(t)); }
            });
        }).catch(function () {
            mapEl.innerHTML = '<div class="text-muted">Không tải được sơ đồ bàn. Đóng lại và chọn bàn trong danh sách.</div>';
        });
    }

    // Bam (chuot / cham) vao o chon ban -> mo so do thay vi dropdown; ban phim van chon duoc trong o nhu cu
    document.addEventListener('mousedown', function (e) {
        var sel = e.target.closest && e.target.closest('select.ck-table-select');
        if (!sel || e.button !== 0) return;
        e.preventDefault();
        open(sel);
    });
    window.TablePicker = { open: open };
})();
