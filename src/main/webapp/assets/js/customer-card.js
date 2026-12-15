/**
 * Avatar + the thong tin khach trong cac danh sach quan tri / nhan vien.
 * Danh dau ten khach bang data-cust-uid="userId" hoac data-cust-bid="bookingId":
 *  - Khach co tai khoan web: chen avatar truoc ten, bam avatar (hoac ten) mo the thong tin + voucher.
 *  - Khach vang lai / khong co tai khoan: giu nguyen chi ten.
 * Tu quet lai khi danh sach ve lai bang JS (chat, loc, phan trang).
 */
(function () {
    if (!window.App || !window.App.fetchJson) return;
    var CTX = App.contextPath || '';
    var BASE = (location.pathname.indexOf(CTX + '/staff') === 0 ? '/staff' : '/admin') + '/bookings/customer-lookup';
    var users = {}, bookings = {}, asked = { u: {}, b: {} };

    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function imgUrl(u) { return !u ? '' : (/^(https?:)?\/\//.test(u) ? u : CTX + (u.charAt(0) === '/' ? '' : '/') + u); }
    function initials(name) {
        var p = String(name || '?').trim().split(/\s+/);
        return (p.length > 1 ? p[0].charAt(0) + p[p.length - 1].charAt(0) : p[0].charAt(0)).toUpperCase();
    }
    function avatarHtml(card, cls) {
        var ini = esc(initials(card.fullName));
        return '<span class="avatar-circle ' + cls + '">' + (card.avatarUrl
            ? '<img src="' + esc(imgUrl(card.avatarUrl)) + '" alt="" onerror="this.parentElement.textContent=\'' + ini + '\'">'
            : ini) + '</span>';
    }
    function uidOf(el) { return el.dataset.custUid || (el.dataset.custBid ? bookings[el.dataset.custBid] : null); }

    function decorate(el) {
        var uid = uidOf(el);
        var card = uid ? users[uid] : null;
        el.dataset.custDone = '1';
        if (!card) return;
        el.insertAdjacentHTML('afterbegin', avatarHtml(card, 'cust-av'));
        var av = el.firstElementChild;
        av.setAttribute('role', 'button');
        av.tabIndex = 0;
        av.title = 'Xem thông tin khách';
        // Ten nam trong nut / link (vd. muc chat) thi chi avatar mo the, tranh chan thao tac cua dong
        var target = el.closest('a, button') ? av : el;
        target.classList.add('cust-link');
        target.addEventListener('click', function (e) { e.preventDefault(); e.stopPropagation(); openCard(uid); });
        av.addEventListener('keydown', function (e) { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); openCard(uid); } });
    }

    var timer = null;
    function scan() {
        var els = Array.prototype.slice.call(document.querySelectorAll('[data-cust-uid]:not([data-cust-done]), [data-cust-bid]:not([data-cust-done])'));
        if (!els.length) return;
        var u = [], b = [];
        els.forEach(function (el) {
            var id = el.dataset.custUid, bid = el.dataset.custBid;
            if (id && !asked.u[id]) { asked.u[id] = 1; u.push(id); }
            if (!id && bid && !asked.b[bid]) { asked.b[bid] = 1; b.push(bid); }
        });
        if (!u.length && !b.length) { els.forEach(decorate); return; }
        App.fetchJson(BASE + '?cards=1&u=' + u.join(',') + '&b=' + b.join(','))
            .then(function (res) {
                var d = res.data || {};
                Object.assign(users, d.users || {});
                Object.assign(bookings, d.bookings || {});
            })
            .catch(function () { /* loi mang: giu nguyen chi ten */ })
            .then(function () { els.forEach(function (el) { if (!el.dataset.custDone) decorate(el); }); });
    }
    function schedule() { clearTimeout(timer); timer = setTimeout(scan, 120); }

    var modal = null;
    function ensureModal() {
        if (modal) return modal;
        document.body.insertAdjacentHTML('beforeend',
            '<div class="modal-backdrop" id="custCardModal"><div class="modal-dialog" style="max-width: 440px;">'
            + '<div class="modal-header"><h3 class="mb-0">Thông tin khách hàng</h3>'
            + '<button type="button" class="toast-close" data-cust-close aria-label="Đóng" style="font-size: 1.4rem;">&times;</button></div>'
            + '<div class="modal-body" id="custCardBody"></div></div></div>');
        modal = document.getElementById('custCardModal');
        modal.addEventListener('click', function (e) {
            if (e.target === modal || e.target.closest('[data-cust-close]')) modal.classList.remove('open');
        });
        return modal;
    }
    function row(label, value) {
        return value == null || value === '' ? '' : '<div class="cust-card-row"><span>' + label + '</span><strong>' + esc(value) + '</strong></div>';
    }
    function vnDate(iso) { return iso ? iso.split('-').reverse().join('/') : ''; }
    function openCard(uid) {
        var m = ensureModal(), body = document.getElementById('custCardBody');
        body.innerHTML = '<div class="text-muted">Đang tải...</div>';
        m.classList.add('open');
        App.fetchJson(BASE + '?card=1&id=' + encodeURIComponent(uid)).then(function (res) {
            var c = res.data;
            var v = (c.vouchers || []).map(function (x) {
                return '<li><code>' + esc(x.code) + '</code> ' + esc(x.label) + (x.endDate ? ' <span class="text-muted">· hết hạn ' + esc(x.endDate) + '</span>' : '') + '</li>';
            }).join('');
            body.innerHTML = '<div class="cust-card-head">' + avatarHtml(c, 'cust-card-av')
                + '<div><div class="cust-card-name">' + esc(c.fullName) + '</div><div class="text-muted">Tài khoản web · #' + esc(c.userId) + '</div></div></div>'
                + row('Số điện thoại', c.phone) + row('Email', c.email) + row('Ngày sinh', vnDate(c.dob))
                + row('Ngày đăng ký', vnDate(c.createdAt))
                + row('Số đơn đặt bàn', c.bookingCount + ' đơn (' + c.completedCount + ' hoàn tất)')
                + row('Lần đến gần nhất', vnDate(c.lastVisit))
                + '<div class="cust-card-vouchers"><div class="form-label">Voucher đang dùng được</div>'
                + (v ? '<ul>' + v + '</ul>' : '<div class="text-muted">Chưa có voucher.</div>') + '</div>'
                + (c.detailUrl ? '<a class="btn btn-outline btn-sm w-full mt-2" href="' + esc(c.detailUrl) + '">Xem hồ sơ đầy đủ</a>' : '');
        }).catch(function (err) {
            body.innerHTML = '<div class="text-muted">' + esc(err && err.message ? err.message : 'Không tải được thông tin khách.') + '</div>';
        });
    }

    document.addEventListener('DOMContentLoaded', function () {
        scan();
        new MutationObserver(schedule).observe(document.body, { childList: true, subtree: true });
    });
})();
