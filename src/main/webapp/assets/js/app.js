const App = (() => {
    const metaCtx = document.querySelector('meta[name="context-path"]');
    const contextPath = metaCtx ? metaCtx.getAttribute('content') : '';

    function url(path) {
        if (!path) return contextPath || '/';
        if (/^https?:\/\//i.test(path)) return path;
        const normalized = path.startsWith('/') ? path : '/' + path;
        return contextPath + normalized;
    }

    function formatVND(amount) {
        const num = Number(amount || 0);
        return new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND', maximumFractionDigits: 0 }).format(num);
    }

    /** Thoi luong toi da hien thong bao (ms): loi hien lau hon mot chut nhung luon tu an. */
    const TOAST_MAX_MS = 6000;

    function toast(message, type = 'info', durationMs) {
        if (durationMs === undefined || durationMs === null || durationMs <= 0) {
            durationMs = type === 'error' || type === 'warning' ? TOAST_MAX_MS : 4000;
        }
        durationMs = Math.min(durationMs, TOAST_MAX_MS);
        // Khong chong qua 3 thong bao cung luc
        const existing = document.querySelectorAll('#toastContainer .toast');
        if (existing.length >= 3) existing[0].remove();
        let container = document.getElementById('toastContainer');
        if (!container) {
            container = document.createElement('div');
            container.id = 'toastContainer';
            container.className = 'toast-container';
            document.body.appendChild(container);
        }
        const icons = { success: 'fa-circle-check', error: 'fa-circle-exclamation', warning: 'fa-triangle-exclamation', info: 'fa-circle-info' };
        const colors = { success: 'var(--color-success)', error: 'var(--color-danger)', warning: 'var(--color-warning)', info: 'var(--color-info)' };
        const el = document.createElement('div');
        el.className = `toast toast-${type}`;
        el.setAttribute('role', 'alert');

        const icon = document.createElement('i');
        icon.className = `fa-solid ${icons[type] || icons.info}`;
        icon.style.color = colors[type] || colors.info;
        icon.style.marginTop = '2px';

        const body = document.createElement('div');
        body.className = 'toast-body';
        body.textContent = message;

        const closeBtn = document.createElement('button');
        closeBtn.type = 'button';
        closeBtn.className = 'toast-close';
        closeBtn.innerHTML = '&times;';
        closeBtn.addEventListener('click', () => el.remove());

        el.appendChild(icon);
        el.appendChild(body);
        el.appendChild(closeBtn);
        const timer = document.createElement('span');
        timer.className = 'toast-timer';
        timer.style.color = colors[type] || colors.info;
        timer.style.transition = `transform ${durationMs}ms linear`;
        el.appendChild(timer);
        container.appendChild(el);
        requestAnimationFrame(() => requestAnimationFrame(() => { timer.style.transform = 'scaleX(0)'; }));

        if (durationMs > 0) {
            setTimeout(() => {
                if (el.parentNode) {
                    el.style.opacity = '0';
                    el.style.transform = 'translateX(20px)';
                    el.style.transition = 'all 0.25s ease';
                    setTimeout(() => el.remove(), 260);
                }
            }, durationMs);
        }
    }

    async function fetchJson(path, options = {}) {
        const headers = Object.assign({ 'X-Requested-With': 'XMLHttpRequest', 'Accept': 'application/json' }, options.headers || {});
        const resp = await fetch(url(path), Object.assign({}, options, { headers }));
        let payload = null;
        try { payload = await resp.json(); } catch (e) { payload = { success: false, message: 'Phản hồi từ máy chủ không hợp lệ.' }; }
        if (resp.status === 401) {
            toast(payload.message || 'Phiên đăng nhập đã hết hạn.', 'warning');
            // Dang nhap lai xong quay ve dung trang dang thao tac (khong ve trang chu)
            const back = location.pathname.substring(contextPath.length) + location.search;
            const login = back.startsWith('/admin') ? '/admin/login' : (back.startsWith('/staff') ? '/admin/login?portal=staff' : '/auth/login');
            setTimeout(() => { window.location.href = url(login + (login.indexOf('?') >= 0 ? '&' : '?') + 'returnUrl=' + encodeURIComponent(back)); }, 900);
            throw new Error(payload.message || 'Unauthorized');
        }
        if (resp.status === 403) {
            toast(payload.message || 'Bạn không có quyền thực hiện thao tác này.', 'error');
            throw new Error(payload.message || 'Forbidden');
        }
        if (!resp.ok || payload.success === false) {
            throw new Error(payload.message || 'Có lỗi xảy ra, vui lòng thử lại.');
        }
        return payload;
    }

    /**
     * Phan trang phia trinh duyet (10 dong / trang) cho bang danh sach.
     * - Bang co data-pager (= ten tham so URL, mac dinh "page"): bang danh sach chinh cua man quan ly,
     *   luon hien thanh phan trang, trang dang xem ghi vao URL (?page=N) va giu nguyen cac tham so loc khac.
     *   Sau thao tac (POST roi quay lai cung man, cung bo loc) hoac trang tu cap nhat -> tu mo lai dung trang.
     * - Bang khac co tren PAGE_SIZE dong: tu phan trang nhu cu (khong ghi URL).
     * - Dong co data-pager-skip (bi bo loc phia trinh duyet an di) khong tinh; goi table.pagerShow(1) sau khi loc.
     * Bo qua bang co data-no-paging, bang trong modal/ban in.
     */
    const PAGE_SIZE = 10;
    let pagerRestore = false;
    const pagerFromSamePage = (() => {
        try { const r = new URL(document.referrer); return r.origin === location.origin && r.pathname === location.pathname; } catch (e) { return false; }
    })();
    function pagerMemoKey(param) {
        const p = new URLSearchParams(location.search);
        Array.from(p.keys()).forEach(k => { if (/^page(\d+|_\w+)?$/.test(k)) p.delete(k); });
        p.sort();
        return 'pager:' + location.pathname + '?' + p.toString() + '#' + param;
    }
    function pagerInitial(param) {
        const fromUrl = parseInt(new URLSearchParams(location.search).get(param), 10);
        if (fromUrl > 0) return fromUrl;
        if (pagerRestore || pagerFromSamePage) {
            try { const v = parseInt(sessionStorage.getItem(pagerMemoKey(param)), 10); if (v > 0) return v; } catch (e) { /* bo qua */ }
        }
        return 1;
    }
    function pagerSave(param, page) {
        try { sessionStorage.setItem(pagerMemoKey(param), String(page)); } catch (e) { /* bo qua */ }
        if (!history.replaceState) return;
        const p = new URLSearchParams(location.search);
        if (p.get(param) === String(page)) return;
        p.set(param, String(page));
        try { history.replaceState(history.state, '', location.pathname + '?' + p.toString() + location.hash); } catch (e) { /* bo qua */ }
    }

    function paginateTable(table) {
        if (table.dataset.paged === '1' || table.hasAttribute('data-no-paging')) return;
        if (table.closest('.modal-backdrop, .no-paging, .invoice-sheet')) return;
        if (table.classList.contains('cg-recap') || table.classList.contains('gb-table')) return;
        const tbody = table.tBodies[0];
        if (!tbody) return;
        const allRows = Array.from(tbody.rows).filter(r => !(r.cells.length === 1 && r.cells[0].colSpan > 1));
        const param = table.hasAttribute('data-pager') ? (table.getAttribute('data-pager') || 'page') : null;
        if (param ? allRows.length === 0 : allRows.length <= PAGE_SIZE) return;
        table.dataset.paged = '1';
        let rows = allRows;

        const pager = document.createElement('div');
        pager.className = 'table-pager';
        const info = document.createElement('span');
        info.className = 'pager-info';
        const buttons = document.createElement('div');
        buttons.className = 'pager-buttons';
        pager.appendChild(info);
        pager.appendChild(buttons);
        const anchor = table.closest('.table-responsive') || table;
        anchor.insertAdjacentElement('afterend', pager);

        let pages = 1;
        let current = 1;

        function button(label, page, opts = {}) {
            const b = document.createElement('button');
            b.type = 'button';
            b.innerHTML = label;
            if (opts.active) b.className = 'active';
            if (opts.disabled) b.disabled = true;
            if (opts.title) b.title = opts.title;
            b.addEventListener('click', () => { show(page); if (param) pagerSave(param, current); });
            return b;
        }

        function show(page) {
            rows = allRows.filter(r => !r.hasAttribute('data-pager-skip'));
            pages = Math.max(1, Math.ceil(rows.length / PAGE_SIZE));
            current = Math.max(1, Math.min(pages, page));
            const from = (current - 1) * PAGE_SIZE;
            allRows.forEach(r => { if (r.hasAttribute('data-pager-skip')) r.hidden = true; });
            rows.forEach((r, idx) => { r.hidden = idx < from || idx >= from + PAGE_SIZE; });
            pager.hidden = !param && rows.length <= PAGE_SIZE;
            info.innerHTML = rows.length
                ? `Hiển thị <strong>${from + 1}–${Math.min(from + PAGE_SIZE, rows.length)}</strong> trong <strong>${rows.length}</strong> dòng`
                : 'Không có dòng nào phù hợp';
            buttons.innerHTML = '';
            buttons.appendChild(button('<i class="fa-solid fa-chevron-left"></i>', current - 1, { disabled: current === 1, title: 'Trang trước' }));
            const windowStart = Math.max(1, Math.min(current - 2, pages - 4));
            const windowEnd = Math.min(pages, windowStart + 4);
            if (windowStart > 1) {
                buttons.appendChild(button('1', 1));
                if (windowStart > 2) { const s = document.createElement('span'); s.className = 'pager-gap'; s.textContent = '…'; buttons.appendChild(s); }
            }
            for (let p = windowStart; p <= windowEnd; p++) buttons.appendChild(button(String(p), p, { active: p === current }));
            if (windowEnd < pages) {
                if (windowEnd < pages - 1) { const s = document.createElement('span'); s.className = 'pager-gap'; s.textContent = '…'; buttons.appendChild(s); }
                buttons.appendChild(button(String(pages), pages));
            }
            buttons.appendChild(button('<i class="fa-solid fa-chevron-right"></i>', current + 1, { disabled: current === pages, title: 'Trang sau' }));
        }
        table.pagerShow = function (page) { show(page); if (param) pagerSave(param, current); };
        show(param ? pagerInitial(param) : 1);
        // Trang ghi trong URL / bo nho vuot qua so trang hien co (vd. vua xu ly het dong o trang cuoi) -> sua lai cho dung
        if (param && (current > 1 || new URLSearchParams(location.search).has(param))) pagerSave(param, current);
    }

    /**
     * Ma trang thai tieng Anh trong badge -> nhan tieng Viet + mau thong nhat tren moi trang.
     * Chi doi badge ma noi dung CHINH XAC la mot ma (vd. "CANCELLED"), khong dong vao chu khac.
     */
    const STATUS_LABELS = {
        PENDING: ['Chờ xử lý', 'warning'], CONFIRMED: ['Đã xác nhận', 'info'], ARRIVED: ['Đang phục vụ', 'gold'],
        COMPLETED: ['Hoàn tất', 'success'], CANCELLED: ['Đã hủy', 'danger'], NO_SHOW: ['Không đến', 'neutral'],
        PAID: ['Đã thanh toán', 'success'], UNPAID: ['Chưa thanh toán', 'warning'], FAILED: ['Thất bại', 'danger'],
        REFUNDED: ['Đã hoàn tiền', 'info'], PROCESSED: ['Đã xử lý', 'success'], REJECTED: ['Từ chối', 'danger'],
        APPROVED: ['Đã duyệt', 'success'], ACTIVE: ['Đang hoạt động', 'success'], INACTIVE: ['Ngừng hoạt động', 'neutral'],
        LOCKED: ['Đã khóa', 'danger'], AVAILABLE: ['Trống', 'success'], BOOKED: ['Đã đặt', 'primary'],
        BLOCKED: ['Bảo trì', 'neutral'], MAINTENANCE: ['Bảo trì', 'neutral'], HOLD_TEMPORARY: ['Đang giữ chỗ', 'warning'], HOLD: ['Đang giữ chỗ', 'warning'],
        OCCUPIED: ['Có khách', 'gold'], OPEN: ['Mới tiếp nhận', 'warning'], INVESTIGATING: ['Đang xác minh', 'info'],
        RESOLVED: ['Đã giải quyết', 'success'], IN_PROGRESS: ['Đang xử lý', 'info'], EXPIRED: ['Hết hạn', 'neutral'], EXHAUSTED: ['Hết lượt', 'neutral'], UPCOMING: ['Sắp diễn ra', 'info'], DISABLED: ['Đã tắt', 'neutral'],
        SERVED: ['Đã lên món', 'success'], PREPARING: ['Đang chuẩn bị', 'warning'], DONE: ['Xong', 'success'],
        SENT: ['Đã gửi', 'success'], DEPOSIT: ['Tiền cọc', 'info'], FULL: ['Thanh toán đủ', 'success'],
        CASH: ['Tiền mặt', 'neutral'], QR: ['Chuyển khoản QR', 'neutral'], BANK_TRANSFER: ['Chuyển khoản', 'neutral'],
        PERCENT: ['Giảm theo %', 'neutral'], FIXED: ['Giảm số tiền', 'neutral'],
        REMAINING_AT_STORE: ['Thanh toán phần còn lại tại quầy', 'neutral'], FULL_PREPAY: ['Thanh toán trước toàn bộ', 'neutral'],
        REMAINING: ['Phần còn lại', 'neutral'], VNPAY: ['VNPAY', 'neutral'], MOMO: ['MoMo', 'neutral'], ZALOPAY: ['ZaloPay', 'neutral'],
        CARD: ['Thẻ', 'neutral'], REFUND: ['Hoàn tiền', 'info'], SURCHARGE: ['Phụ phí', 'neutral']
    };
    const BADGE_TONES = ['primary', 'gold', 'success', 'warning', 'danger', 'info', 'neutral'];

    function translateStatuses(root = document) {
        root.querySelectorAll('.badge, [data-status-code]').forEach(node => {
            if (node.dataset.statusDone || node.children.length > 0) return;
            const code = (node.dataset.statusCode || node.textContent).trim().toUpperCase();
            const hit = STATUS_LABELS[code];
            if (!hit || !/^[A-Z_]+$/.test(code)) return;
            node.dataset.statusDone = '1';
            node.title = node.title || code;
            node.textContent = hit[0];
            if (node.classList.contains('badge')) {
                BADGE_TONES.forEach(t => node.classList.remove('badge-' + t));
                node.classList.add('badge-' + hit[1]);
            }
        });
    }

    // Doi chuoi ngay gio dang ISO (2026-12-07T03:59:52.84) in tho tu LocalDateTime sang dd/MM/yyyy HH:mm
    const ISO_DT = /\b(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::\d{2}(?:\.\d+)?)?/g;
    function formatIsoDates(root = document.body) {
        if (!root) return;
        const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, {
            acceptNode(n) {
                const p = n.parentNode;
                if (!p || /^(SCRIPT|STYLE|TEXTAREA|OPTION)$/.test(p.nodeName)) return NodeFilter.FILTER_REJECT;
                return n.nodeValue.indexOf('T') > 0 && /\d{4}-\d{2}-\d{2}T\d{2}:\d{2}/.test(n.nodeValue)
                    ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_SKIP;
            }
        });
        const nodes = [];
        while (walker.nextNode()) nodes.push(walker.currentNode);
        nodes.forEach(n => { n.nodeValue = n.nodeValue.replace(ISO_DT, (m, y, mo, d, h, mi) => d + '/' + mo + '/' + y + ' ' + h + ':' + mi); });
    }

    /** Phan trang tu dong (10 muc/trang) cho luoi/danh sach card lon chua co phan trang rieng. */
    function paginateCardContainer(container) {
        if (container.dataset.paged === '1' || container.hasAttribute('data-no-paging')) return;
        if (container.id === 'themesGrid' || container.id === 'decorServiceGrid') return;
        if (container.closest('.modal-backdrop, .no-paging, .invoice-sheet, form[data-keep-draft]')) return;
        const cards = Array.from(container.children).filter(el => el.classList && (el.classList.contains('card') || el.classList.contains('menu-card') || el.classList.contains('voucher-card') || el.classList.contains('bk-card')));
        if (cards.length <= PAGE_SIZE) return;
        container.dataset.paged = '1';

        const pager = document.createElement('div');
        pager.className = 'table-pager';
        const info = document.createElement('span');
        info.className = 'pager-info';
        const buttons = document.createElement('div');
        buttons.className = 'pager-buttons';
        pager.appendChild(info);
        pager.appendChild(buttons);
        container.insertAdjacentElement('afterend', pager);

        const pages = Math.ceil(cards.length / PAGE_SIZE);
        let current = 1;
        function btn(label, page, opts = {}) {
            const b = document.createElement('button');
            b.type = 'button';
            b.innerHTML = label;
            if (opts.active) b.className = 'active';
            if (opts.disabled) b.disabled = true;
            if (opts.title) b.title = opts.title;
            b.addEventListener('click', () => show(page));
            return b;
        }
        function show(page) {
            current = Math.max(1, Math.min(pages, page));
            const from = (current - 1) * PAGE_SIZE;
            cards.forEach((c, idx) => { c.hidden = idx < from || idx >= from + PAGE_SIZE; });
            info.innerHTML = `Hiển thị <strong>${from + 1}–${Math.min(from + PAGE_SIZE, cards.length)}</strong> trong <strong>${cards.length}</strong> mục`;
            buttons.innerHTML = '';
            buttons.appendChild(btn('<i class="fa-solid fa-chevron-left"></i>', current - 1, { disabled: current === 1, title: 'Trang trước' }));
            const windowStart = Math.max(1, Math.min(current - 2, pages - 4));
            const windowEnd = Math.min(pages, windowStart + 4);
            if (windowStart > 1) {
                buttons.appendChild(btn('1', 1));
                if (windowStart > 2) { const s = document.createElement('span'); s.className = 'pager-gap'; s.textContent = '…'; buttons.appendChild(s); }
            }
            for (let p = windowStart; p <= windowEnd; p++) buttons.appendChild(btn(String(p), p, { active: p === current }));
            if (windowEnd < pages) {
                if (windowEnd < pages - 1) { const s = document.createElement('span'); s.className = 'pager-gap'; s.textContent = '…'; buttons.appendChild(s); }
                buttons.appendChild(btn(String(pages), pages));
            }
            buttons.appendChild(btn('<i class="fa-solid fa-chevron-right"></i>', current + 1, { disabled: current === pages, title: 'Trang sau' }));
        }
        show(1);
    }

    function paginateAll(root = document) {
        root.querySelectorAll('table').forEach(paginateTable);
        root.querySelectorAll('.grid, .bk-list, .card-list, .menu-grid').forEach(paginateCardContainer);
    }

    /** Loi validate duoi o nhap tu an sau thoi luong toi da. */
    function autoHideFieldErrors() {
        const seen = new WeakMap();
        const observer = new MutationObserver(muts => {
            muts.forEach(m => {
                const node = m.target.nodeType === 1 ? m.target : m.target.parentElement;
                const err = node && node.closest ? node.closest('.form-error') : null;
                if (!err || !err.textContent.trim()) return;
                clearTimeout(seen.get(err));
                seen.set(err, setTimeout(() => { err.textContent = ''; }, TOAST_MAX_MS));
            });
        });
        observer.observe(document.body, { childList: true, subtree: true, characterData: true });
    }

    function openModal(id) { const modal = document.getElementById(id); if (modal) modal.classList.add('open'); }
    function closeModal(id) { const modal = document.getElementById(id); if (modal) modal.classList.remove('open'); }

    /**
     * Dong bo thoi gian thuc: trang Admin / Nhan vien / Don cua khach hoi /api/live/version vai giay mot lan.
     * Du lieu doi (khach dat / huy / thanh toan, nhan vien check-in, len mon...) -> trang tu cap nhat.
     * Dang nhap lieu / mo hop thoai -> khong tu tai, hien nut "Có cập nhật mới" de nguoi dung tu bam.
     */
    function liveSync() {
        const body = document.body;
        if (!body || body.hasAttribute('data-no-live')) return;
        const path = location.pathname.substring(contextPath.length) || '/';
        const isOps = body.classList.contains('dashboard-body');
        const isCustomer = /^\/booking\/(my-bookings|detail)/.test(path) || path === '/account' || path.startsWith('/account/');
        if (!isOps && !isCustomer) return;
        // Trang nhap lieu dai: khong tu tai de tranh mat du lieu dang go
        if (/\/bookings\/new|\/parameters|\/login|\/checkout|\/menu-combos|\/decor|\/events\/new/.test(path)) return;

        const scope = isOps ? 'ops' : 'user';
        const INTERVAL = 4000;
        let base = null;
        let dirty = false;
        let pending = false;
        let pill = null;
        document.addEventListener('input', e => { if (e.target && e.target.closest && e.target.closest('form')) dirty = true; }, true);

        function busy() {
            const a = document.activeElement;
            if (a && (a.tagName === 'TEXTAREA' || (a.tagName === 'INPUT' && !/^(button|submit|checkbox|radio|reset)$/i.test(a.type)))) return true;
            if (dirty) return true;
            if (document.querySelector('.modal-backdrop.open, .ux-pop, .dropdown-menu.open, [data-live-busy]')) return true;
            const sel = window.getSelection && String(window.getSelection());
            return !!(sel && sel.length);
        }
        function refresh() {
            // Trang van hanh (check-in, hang cho, chi tiet don): chi thay noi dung, khong tai lai ca trang
            if (softRegion()) { if (pill) { pill.remove(); pill = null; } softReload(); return; }
            try { sessionStorage.setItem('liveScrollY:' + location.href, String(window.scrollY)); } catch (e) { /* bo qua */ }
            location.reload();
        }
        liveReset = function () {
            base = null;
            dirty = false;
            pending = false;
            if (pill) { pill.remove(); pill = null; }
        };
        function showPill() {
            if (pill) return;
            pill = document.createElement('button');
            pill.type = 'button';
            pill.className = 'live-update-pill';
            pill.innerHTML = '<i class="fa-solid fa-arrows-rotate"></i> Có cập nhật mới · Tải lại';
            pill.addEventListener('click', refresh);
            body.appendChild(pill);
        }
        async function tick() {
            if (document.hidden) return;
            try {
                const res = await fetch(url('/api/live/version?scope=' + scope), { headers: { 'Accept': 'application/json' }, cache: 'no-store' });
                if (!res.ok) return;
                const json = await res.json();
                const v = json && json.data ? json.data.version : null;
                if (!v) return;
                if (base === null) { base = v; return; }
                if (v !== base || pending) {
                    pending = true;
                    if (busy()) showPill(); else refresh();
                }
            } catch (e) { /* mat mang tam thoi: thu lai lan sau */ }
        }
        // Khoi phuc vi tri cuon sau khi tu cap nhat
        try {
            const key = 'liveScrollY:' + location.href;
            const y = sessionStorage.getItem(key);
            if (y !== null) { sessionStorage.removeItem(key); window.scrollTo(0, Number(y) || 0); }
        } catch (e) { /* bo qua */ }
        tick();
        setInterval(tick, INTERVAL);
        document.addEventListener('visibilitychange', () => { if (!document.hidden) tick(); });
    }

    function init() {
        document.querySelectorAll('[data-dropdown-toggle]').forEach(btn => {
            const panel = document.getElementById(btn.getAttribute('data-dropdown-toggle'));
            if (!panel) return;
            btn.addEventListener('click', e => { e.stopPropagation(); panel.classList.toggle('open'); });
            document.addEventListener('click', e => { if (!panel.contains(e.target) && !btn.contains(e.target)) panel.classList.remove('open'); });
        });

        const mobileBtn = document.getElementById('mobileNavToggle');
        const mobileDrawer = document.getElementById('mobileNavDrawer');
        if (mobileBtn && mobileDrawer) {
            mobileBtn.addEventListener('click', () => mobileDrawer.classList.toggle('open'));
            mobileDrawer.addEventListener('click', e => { if (e.target === mobileDrawer) mobileDrawer.classList.remove('open'); });
        }

        const sidebarBtn = document.getElementById('sidebarToggleBtn');
        const sidebar = document.getElementById('adminSidebar');
        const sidebarOverlay = document.getElementById('sidebarOverlay');
        if (sidebar) {
            const isMobileViewport = () => window.innerWidth <= 1024;
            if (!isMobileViewport() && localStorage.getItem('lamour_sidebar_collapsed') === '1') {
                document.body.classList.add('sidebar-collapsed');
            }
            const sidebarScroll = sidebar.querySelector('.sidebar-scroll');
            if (sidebarScroll) {
                const savedScroll = sessionStorage.getItem('lamour_sidebar_scroll');
                if (savedScroll) sidebarScroll.scrollTop = parseInt(savedScroll, 10) || 0;
                sidebar.querySelectorAll('.sidebar-link').forEach(link => {
                    link.addEventListener('click', () => {
                        sessionStorage.setItem('lamour_sidebar_scroll', String(sidebarScroll.scrollTop));
                    });
                });
            }
            if (sidebarBtn) {
                const toggleSidebar = () => {
                    if (isMobileViewport()) {
                        sidebar.classList.toggle('open');
                        if (sidebarOverlay) sidebarOverlay.classList.toggle('open');
                    } else {
                        const collapsed = document.body.classList.toggle('sidebar-collapsed');
                        localStorage.setItem('lamour_sidebar_collapsed', collapsed ? '1' : '0');
                    }
                };
                sidebarBtn.addEventListener('click', toggleSidebar);
                if (sidebarOverlay) {
                    sidebarOverlay.addEventListener('click', () => {
                        sidebar.classList.remove('open');
                        sidebarOverlay.classList.remove('open');
                    });
                }
            }
        }

        document.querySelectorAll('input[type="password"]').forEach(pwd => {
            if (pwd.dataset.eyeAttached) return;
            pwd.dataset.eyeAttached = '1';
            const wrap = document.createElement('div');
            wrap.style.position = 'relative';
            pwd.parentNode.insertBefore(wrap, pwd);
            wrap.appendChild(pwd);
            pwd.style.paddingRight = '40px';
            const eye = document.createElement('button');
            eye.type = 'button';
            eye.tabIndex = -1;
            eye.setAttribute('aria-label', 'Hiện hoặc ẩn mật khẩu');
            eye.innerHTML = '<i class="fa-regular fa-eye"></i>';
            eye.style.cssText = 'position:absolute;right:10px;top:50%;transform:translateY(-50%);border:none;background:none;color:var(--color-text-muted);cursor:pointer;padding:4px;';
            eye.addEventListener('click', () => {
                const show = pwd.type === 'password';
                pwd.type = show ? 'text' : 'password';
                eye.innerHTML = show ? '<i class="fa-regular fa-eye-slash"></i>' : '<i class="fa-regular fa-eye"></i>';
            });
            wrap.appendChild(eye);
        });

        document.querySelectorAll('[data-modal-close]').forEach(btn => {
            btn.addEventListener('click', () => {
                const backdrop = btn.closest('.modal-backdrop');
                if (backdrop) backdrop.classList.remove('open');
            });
        });
        document.querySelectorAll('.modal-backdrop').forEach(backdrop => {
            backdrop.addEventListener('click', e => { if (e.target === backdrop && !backdrop.classList.contains('fp-mode')) backdrop.classList.remove('open'); });
        });
        if (!window.__feEscModal) {
            window.__feEscModal = true;
            document.addEventListener('keydown', e => {
                if (e.key !== 'Escape' || e.defaultPrevented) return;
                const openModals = document.querySelectorAll('.modal-backdrop.open:not(.fp-mode)');
                if (openModals.length) {
                    openModals[openModals.length - 1].classList.remove('open');
                }
            });
        }
        setupFormPages();
        // Thong bao cua thao tac vua gui ngam truoc khi chuyen sang trang nay
        try {
            const sf = sessionStorage.getItem('softFlash');
            if (sf) { sessionStorage.removeItem('softFlash'); JSON.parse(sf).forEach(x => toast(x[1], x[0])); }
        } catch (e) { /* bo qua */ }

        document.querySelectorAll('[data-flash-toast]').forEach(node => {
            const type = node.getAttribute('data-flash-type') || 'info';
            const msg = node.getAttribute('data-flash-message');
            if (msg) toast(msg, type);
            node.remove();
        });

        formatIsoDates();
        translateStatuses();
        paginateAll();
        autoHideFieldErrors();
        liveSync();
    }

    // Xac nhan truoc thao tac quan trong: <form data-confirm="..."> hoac nut submit <button data-confirm="...">
    // (nut uu tien hon form). Chay o pha capture de chan luon cac handler submit khac khi nguoi dung bam Huy.
    // Form check-in co o chon ban (select[name=targetTableId]): cau xac nhan ghi ro neu doi sang ban khac.
    function checkinConfirmMessage(f) {
        const guest = f.getAttribute('data-checkin-guest');
        if (guest == null) return null;
        const code = f.getAttribute('data-checkin-code') || '';
        const orig = f.getAttribute('data-checkin-table') || '';
        const sel = f.querySelector('select[name="targetTableId"]');
        let target = orig, moved = false, price = '';
        if (sel && sel.selectedIndex >= 0) {
            const o = sel.options[sel.selectedIndex];
            target = o.getAttribute('data-table') || orig;
            moved = o.getAttribute('data-current') !== '1';
            price = o.getAttribute('data-price') || '';
        }
        return 'Check-in khách ' + guest + ' vào Bàn ' + target + (moved ? ' (đổi từ Bàn ' + orig + ')' : '')
            + ' — đơn ' + code + '?'
            + (moved ? '\nĐổi bàn không mất phí đổi, chỉ tính chênh lệch phụ thu so với bàn đã đặt'
                + (price ? ': ' + price + '.' : '.') : '');
    }

    // ---------------------------------------------------------------- hop xac nhan / thong bao dep (thay confirm / alert cua trinh duyet)
    const DANGER_WORDS = /(xóa|hủy|huỷ|khóa|khoá|từ chối|gỡ|bỏ về|trả lại bàn|kết thúc|tách)/i;
    let dialogOpen = null;

    /** Mo hop thoai. opts: { title, okText, cancelText, danger, alertOnly }. Tra ve Promise<boolean>. */
    function dialog(message, opts = {}) {
        if (dialogOpen) dialogOpen(false);
        return new Promise(resolve => {
            const danger = opts.danger != null ? opts.danger : (!opts.alertOnly && DANGER_WORDS.test(String(message)));
            const back = document.createElement('div');
            back.className = 'fe-dialog-backdrop';
            const box = document.createElement('div');
            box.className = 'fe-dialog' + (danger ? ' is-danger' : '');
            box.setAttribute('role', opts.alertOnly ? 'alertdialog' : 'dialog');
            box.setAttribute('aria-modal', 'true');
            const icon = opts.alertOnly ? 'fa-circle-info' : (danger ? 'fa-triangle-exclamation' : 'fa-circle-question');
            box.innerHTML = '<div class="fe-dialog-body"><div class="fe-dialog-icon"><i class="fa-solid ' + icon + '"></i></div>'
                + '<div style="min-width: 0;"><div class="fe-dialog-title"></div><p class="fe-dialog-msg"></p></div></div>'
                + '<div class="fe-dialog-actions">'
                + (opts.alertOnly ? '' : '<button type="button" class="btn btn-ghost fe-dialog-cancel"></button>')
                + '<button type="button" class="btn btn-primary fe-dialog-ok"></button></div>';
            box.querySelector('.fe-dialog-title').textContent = opts.title || (opts.alertOnly ? 'Thông báo' : 'Xác nhận thao tác');
            box.querySelector('.fe-dialog-msg').textContent = String(message == null ? '' : message);
            box.querySelector('.fe-dialog-ok').textContent = opts.okText || (opts.alertOnly ? 'Đã hiểu' : 'Đồng ý');
            const cancelBtn = box.querySelector('.fe-dialog-cancel');
            if (cancelBtn) cancelBtn.textContent = opts.cancelText || 'Quay lại';
            back.appendChild(box);
            const prevFocus = document.activeElement;
            let done = false;
            function close(result) {
                if (done) return;
                done = true;
                dialogOpen = null;
                document.removeEventListener('keydown', onKey, true);
                back.remove();
                try { if (prevFocus && prevFocus.focus) prevFocus.focus({ preventScroll: true }); } catch (err) { /* bo qua */ }
                resolve(result);
            }
            function onKey(e) {
                if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); close(!!opts.alertOnly); }
                else if (e.key === 'Enter') { e.preventDefault(); e.stopPropagation(); close(true); }
            }
            box.querySelector('.fe-dialog-ok').addEventListener('click', () => close(true));
            if (cancelBtn) cancelBtn.addEventListener('click', () => close(false));
            back.addEventListener('mousedown', e => { if (e.target === back) close(!!opts.alertOnly); });
            document.addEventListener('keydown', onKey, true);
            dialogOpen = close;
            document.body.appendChild(back);
            box.querySelector('.fe-dialog-ok').focus();
        });
    }
    function confirmDialog(message, opts) { return dialog(message, opts); }
    function alertDialog(message, opts) { return dialog(message, Object.assign({ alertOnly: true }, opts || {})); }

    /** Gui lai form sau khi nguoi dung bam Dong y (chay lai validate va cac handler submit khac). */
    function resubmit(f, btn) {
        f.dataset.feConfirmed = '1';
        if (f.requestSubmit) {
            try { f.requestSubmit(btn && btn.form === f ? btn : undefined); return; } catch (err) { /* nut khong hop le -> submit thuong */ }
        }
        if (btn && btn.name) {
            const h = document.createElement('input');
            h.type = 'hidden'; h.name = btn.name; h.value = btn.value;
            f.appendChild(h);
        }
        f.submit();
    }

    /** Dung trong onsubmit: onsubmit="return App.confirmSubmit(this, 'Cau hoi?')". */
    function confirmSubmit(f, message, opts) {
        if (f.dataset.feConfirmed === '1') { delete f.dataset.feConfirmed; return true; }
        confirmDialog(message, opts).then(ok => { if (ok) resubmit(f, null); });
        return false;
    }

    // alert() cu trong cac trang -> hop thong bao dep (khong chan trang)
    window.alert = function (message) { alertDialog(message); };

    // ---------------------------------------------------------------- hop nhap thong tin -> giao dien nhap rieng (data-form-page)
    // Cac hop tao / sua (ban, khu vuc, mon, combo, ma giam gia, nhan su...) khong bat len de len danh sach nua:
    // mo thanh mot man nhap rieng chiem ca vung noi dung, co nut "Quay lai danh sach" (nut Back cua trinh duyet cung dong duoc).
    function fpPageTitle() {
        const h = document.querySelector('.admin-page-title');
        return h ? h.textContent.trim() : '';
    }
    function fpEnter(modal) {
        let inherited = false;
        document.querySelectorAll('.modal-backdrop.fp-mode.open').forEach(m => {
            if (m === modal) return;
            if (m._fpPushed) inherited = true;
            m._fpSilent = true;
            m._fpPushed = false;
            m.classList.remove('open');
        });
        modal._fpOpen = true;
        if (!inherited) modal._fpScroll = window.scrollY;
        document.body.classList.add('fp-open');
        const crumb = modal.querySelector('.fp-crumb');
        const head = modal.querySelector('.modal-header h3, .modal-header h4');
        if (crumb) crumb.textContent = fpPageTitle() + (head ? '  ›  ' + head.textContent.trim() : '');
        window.scrollTo(0, 0);
        if (inherited) {
            modal._fpPushed = true;
        } else {
            try { history.pushState({ fp: modal.id || '1' }, ''); modal._fpPushed = true; } catch (e) { modal._fpPushed = false; }
        }
        const first = modal.querySelector('.modal-body input:not([type=hidden]):not([readonly]):not([disabled]):not([type=checkbox]):not([type=radio]):not([type=file]), .modal-body select, .modal-body textarea');
        if (first) setTimeout(() => { try { first.focus({ preventScroll: true }); } catch (e) { /* bo qua */ } }, 40);
    }
    function fpLeave(modal) {
        modal._fpOpen = false;
        const silent = modal._fpSilent;
        modal._fpSilent = false;
        if (silent) return;
        if (!document.querySelector('.modal-backdrop.fp-mode.open')) document.body.classList.remove('fp-open');
        const popped = modal._fpPopped;
        modal._fpPopped = false;
        if (modal._fpPushed && !popped) {
            modal._fpPushed = false;
            try { history.back(); } catch (e) { /* bo qua */ }
        }
        modal._fpPushed = false;
        const y = modal._fpScroll || 0;
        setTimeout(() => window.scrollTo(0, y), 0);
    }
    function setupFormPages() {
        const host = document.querySelector('.admin-content');
        if (!host) return;
        document.querySelectorAll('.modal-backdrop[data-form-page]').forEach(modal => {
            if (modal._fpReady) return;
            modal._fpReady = true;
            modal.classList.add('fp-mode');
            if (modal.parentNode !== host) host.insertBefore(modal, host.firstChild);
            const dlg = modal.querySelector('.modal-dialog');
            if (dlg && !modal.querySelector('.fp-back')) {
                const bar = document.createElement('div');
                bar.className = 'fp-back';
                bar.innerHTML = '<button type="button" class="btn btn-outline btn-sm"><i class="fa-solid fa-arrow-left"></i> Quay lại danh sách</button><span class="fp-crumb"></span>';
                bar.querySelector('button').addEventListener('click', () => modal.classList.remove('open'));
                modal.insertBefore(bar, dlg);
            }
            new MutationObserver(() => {
                const open = modal.classList.contains('open');
                if (open && !modal._fpOpen) fpEnter(modal);
                else if (!open && modal._fpOpen) fpLeave(modal);
            }).observe(modal, { attributes: true, attributeFilter: ['class'] });
            if (modal.classList.contains('open')) fpEnter(modal);
        });
        if (!fpPopBound) {
            fpPopBound = true;
            window.addEventListener('popstate', () => {
                document.querySelectorAll('.modal-backdrop.fp-mode.open').forEach(m => { m._fpPopped = true; m.classList.remove('open'); });
            });
        }
    }
    let fpPopBound = false;

    // ---------------------------------------------------------------- thao tac khong tai lai trang (trang co [data-soft-region])
    // Form POST duoc gui ngam: may chu xu ly va chuyen huong nhu cu, trang chi thay noi dung vung [data-soft-region]
    // nen giu nguyen cho dang xem (khong nhay len dau, khong chop trang). Ket qua o trang khac -> chuyen trang nhu thuong.
    let softBusy = false;
    let liveReset = null;
    function softRegion() { return document.querySelector('[data-soft-region]'); }
    function softEligible(f) {
        if (!softRegion() || !window.fetch || !window.DOMParser || !window.URLSearchParams) return false;
        if (f.hasAttribute('data-no-soft') || (f.closest && f.closest('[data-no-soft]'))) return false;
        const target = f.getAttribute('target');
        if (target && target !== '_self') return false;
        if ((f.getAttribute('method') || 'GET').toUpperCase() !== 'POST') return false;
        try { if (new URL(f.action || location.href, location.href).origin !== location.origin) return false; } catch (e) { return false; }
        return true;
    }
    function softBody(f, btn) {
        let fd;
        try { fd = btn ? new FormData(f, btn) : new FormData(f); } catch (e) {
            fd = new FormData(f);
            if (btn && btn.name) fd.append(btn.name, btn.value);
        }
        if ((f.getAttribute('enctype') || '').toLowerCase().indexOf('multipart') >= 0) return fd;
        const p = new URLSearchParams();
        fd.forEach((v, k) => { if (typeof v === 'string') p.append(k, v); });
        return p;
    }
    function flashList(doc) {
        const list = [];
        doc.querySelectorAll('[data-flash-toast]').forEach(n => {
            const msg = n.getAttribute('data-flash-message');
            if (msg) list.push([n.getAttribute('data-flash-type') || 'info', msg]);
        });
        return list;
    }
    function softGo(res, doc) {
        // Sang trang khac: giu thong bao cua may chu de hien o trang moi
        try { const l = doc ? flashList(doc) : []; if (l.length) sessionStorage.setItem('softFlash', JSON.stringify(l)); } catch (e) { /* bo qua */ }
        location.href = res.url;
    }
    function runRegionScripts(root, loaded) {
        root.querySelectorAll('script').forEach(old => {
            const src = old.getAttribute('src');
            if (src) {
                let abs = src;
                try { abs = new URL(src, location.href).href; } catch (e) { /* bo qua */ }
                if (loaded.has(abs)) return;
            }
            const s = document.createElement('script');
            Array.prototype.forEach.call(old.attributes, a => s.setAttribute(a.name, a.value));
            if (!src) s.textContent = old.textContent;
            old.replaceWith(s);
        });
    }
    function enhanceRegion(root) {
        root.querySelectorAll('[data-modal-close]').forEach(btn => {
            btn.addEventListener('click', () => { const b = btn.closest('.modal-backdrop'); if (b) b.classList.remove('open'); });
        });
        root.querySelectorAll('.modal-backdrop').forEach(backdrop => {
            backdrop.addEventListener('click', e => { if (e.target === backdrop && !backdrop.classList.contains('fp-mode')) backdrop.classList.remove('open'); });
        });
        if (typeof FormValidator !== 'undefined' && FormValidator.attach) {
            root.querySelectorAll('form[data-validate="true"]').forEach(f => { try { FormValidator.attach(f); } catch (e) { /* bo qua */ } });
        }
        formatIsoDates(root);
        translateStatuses(root);
        paginateAll(root);
        setupFormPages();
    }
    function swapRegion(doc, finalUrl) {
        const region = softRegion();
        const next = doc.querySelector('[data-soft-region]');
        if (!region || !next) return false;
        const y = window.scrollY;
        const loaded = new Set(Array.prototype.map.call(document.querySelectorAll('script[src]'), s => s.src));
        document.querySelectorAll('.modal-backdrop.open').forEach(m => { if (!m.classList.contains('fp-mode')) m.classList.remove('open'); });
        if (dialogOpen) dialogOpen(false);
        region.innerHTML = next.innerHTML;
        if (doc.title) document.title = doc.title;
        if (finalUrl && history.replaceState) {
            try {
                const u = new URL(finalUrl);
                if (u.pathname === location.pathname) history.replaceState(history.state, '', u.pathname + u.search + location.hash);
            } catch (e) { /* bo qua */ }
        }
        runRegionScripts(region, loaded);
        // Noi dung vua thay sau thao tac: bang danh sach mo lai dung trang dang xem
        pagerRestore = true;
        try { enhanceRegion(region); } finally { pagerRestore = false; }
        window.scrollTo(0, y);
        flashList(doc).forEach(x => toast(x[1], x[0]));
        if (liveReset) liveReset();
        try { document.dispatchEvent(new CustomEvent('app:soft-swap', { detail: { region: region } })); } catch (e) { /* bo qua */ }
        return true;
    }
    function softFetch(target, init) {
        return fetch(target, Object.assign({ credentials: 'same-origin', redirect: 'follow', cache: 'no-store',
            headers: { 'X-Soft-Request': '1' } }, init)).then(res => {
            const ct = res.headers.get('content-type') || '';
            if (ct.indexOf('text/html') < 0) return { res: res, doc: null };
            return res.text().then(html => ({ res: res, doc: new DOMParser().parseFromString(html, 'text/html') }));
        });
    }
    function softApply(r) {
        let u = null;
        try { u = new URL(r.res.url); } catch (e) { /* bo qua */ }
        if (!r.doc || !r.res.ok || !u || u.pathname !== location.pathname || !r.doc.querySelector('[data-soft-region]')) {
            softGo(r.res, r.doc);
            return;
        }
        if (!swapRegion(r.doc, r.res.url)) softGo(r.res, r.doc);
    }
    function softSubmit(f, btn) {
        if (softBusy) return;
        const region = softRegion();
        let body;
        try { body = softBody(f, btn); } catch (e) { f.dataset.noSoftOnce = '1'; f.submit(); return; }
        softBusy = true;
        region.classList.add('soft-loading');
        const buttons = Array.prototype.filter.call(f.querySelectorAll('button, input[type=submit]'), b => !b.disabled);
        if (btn && buttons.indexOf(btn) < 0 && !btn.disabled) buttons.push(btn);
        buttons.forEach(b => { b.disabled = true; });
        let target = location.href;
        try { target = new URL(f.getAttribute('action') || location.href, location.href).href; } catch (e) { /* bo qua */ }
        softFetch(target, { method: 'POST', body: body })
            .then(softApply)
            .catch(() => { toast('Mất kết nối khi gửi thao tác. Kiểm tra mạng rồi thử lại (tải lại trang để xem kết quả).', 'error'); })
            .finally(() => {
                softBusy = false;
                region.classList.remove('soft-loading');
                buttons.forEach(b => { if (b.isConnected) b.disabled = false; });
            });
    }
    /** Tai lai du lieu cua trang ma khong tai lai ca trang (dung cho cap nhat tu dong). */
    function softReload() {
        if (!softRegion() || !window.fetch || !window.DOMParser) { location.reload(); return; }
        if (softBusy) return;
        softBusy = true;
        softFetch(location.href, { method: 'GET' })
            .then(softApply)
            .catch(() => { /* mat mang tam thoi: lan cap nhat sau thu lai */ })
            .finally(() => { softBusy = false; });
    }
    // Pha bubble: chay sau xac nhan (capture), validate va handler submit rieng cua trang; ai da chan (preventDefault) thi bo qua
    document.addEventListener('submit', function (e) {
        const f = e.target;
        if (e.defaultPrevented || !f || !f.getAttribute || !softEligible(f)) return;
        if (f.dataset.noSoftOnce === '1') { delete f.dataset.noSoftOnce; return; }
        e.preventDefault();
        try { sessionStorage.removeItem('scrollY:' + location.pathname); } catch (err) { /* bo qua */ }
        softSubmit(f, e.submitter || null);
    });

    document.addEventListener('submit', function (e) {
        const f = e.target;
        if (!f || !f.getAttribute) return;
        const btn = e.submitter;
        const msg = (btn && btn.getAttribute && btn.getAttribute('data-confirm')) || checkinConfirmMessage(f) || f.getAttribute('data-confirm');
        if (msg) {
            if (f.dataset.feConfirmed === '1') {
                delete f.dataset.feConfirmed;
            } else {
                e.preventDefault();
                e.stopImmediatePropagation();
                const okText = (btn && btn.getAttribute && btn.getAttribute('data-confirm-ok')) || f.getAttribute('data-confirm-ok') || null;
                confirmDialog(msg, { okText: okText }).then(ok => { if (ok) resubmit(f, btn); });
                return;
            }
        }
        try {
            if ((f.method || 'GET').toUpperCase() === 'POST') {
                sessionStorage.setItem('scrollY:' + location.pathname, String(window.scrollY || 0));
            }
        } catch (err) {}
    }, true);

    document.addEventListener('submit', function (e) {
        const f = e.target;
        if (f && f.classList && f.classList.contains('logout-form')) {
            try { Object.keys(sessionStorage).forEach(k => { if (k.indexOf('bk_') === 0) sessionStorage.removeItem(k); }); } catch (err) {}
        }
    });

    document.addEventListener('click', function (e) {
        const logoutLink = e.target && e.target.closest ? e.target.closest('a[href*="/auth/logout"]') : null;
        if (logoutLink) {
            try { Object.keys(sessionStorage).forEach(k => { if (k.indexOf('bk_') === 0) sessionStorage.removeItem(k); }); } catch (err) {}
        }
    });

    document.addEventListener('DOMContentLoaded', function () {
        init();
        try {
            const key = 'scrollY:' + location.pathname;
            const savedY = sessionStorage.getItem(key);
            if (savedY !== null) {
                sessionStorage.removeItem(key);
                const y = parseInt(savedY, 10);
                if (!isNaN(y) && y > 0) setTimeout(function () { window.scrollTo(0, y); }, 40);
            }
        } catch (err) {}
    });
    return { contextPath, url, formatVND, toast, fetchJson, openModal, closeModal, paginateAll, translateStatuses, formatIsoDates, PAGE_SIZE,
        confirm: confirmDialog, alert: alertDialog, confirmSubmit, softReload };
})();
