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
            setTimeout(() => { window.location.href = url('/auth/login'); }, 900);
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
     * Phan trang phia trinh duyet cho moi bang .data-table co tren PAGE_SIZE dong.
     * Bo qua bang co data-no-paging, bang trong modal/ban in.
     */
    const PAGE_SIZE = 10;

    function paginateTable(table) {
        if (table.dataset.paged === '1' || table.hasAttribute('data-no-paging')) return;
        if (table.closest('.modal-backdrop, .no-paging')) return;
        const tbody = table.tBodies[0];
        if (!tbody) return;
        const rows = Array.from(tbody.rows).filter(r => !(r.cells.length === 1 && r.cells[0].colSpan > 1));
        if (rows.length <= PAGE_SIZE) return;
        table.dataset.paged = '1';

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

        const pages = Math.ceil(rows.length / PAGE_SIZE);
        let current = 1;

        function button(label, page, opts = {}) {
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
            rows.forEach((r, idx) => { r.hidden = idx < from || idx >= from + PAGE_SIZE; });
            info.innerHTML = `Hiển thị <strong>${from + 1}–${Math.min(from + PAGE_SIZE, rows.length)}</strong> trong <strong>${rows.length}</strong> dòng`;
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
        table.pagerShow = show;
        show(1);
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
        RESOLVED: ['Đã giải quyết', 'success'], IN_PROGRESS: ['Đang xử lý', 'info'], EXPIRED: ['Hết hạn', 'neutral'],
        SERVED: ['Đã lên món', 'success'], PREPARING: ['Đang chuẩn bị', 'warning'], DONE: ['Xong', 'success'],
        SENT: ['Đã gửi', 'success'], DEPOSIT: ['Tiền cọc', 'info'], FULL: ['Thanh toán đủ', 'success'],
        CASH: ['Tiền mặt', 'neutral'], QR: ['Chuyển khoản QR', 'neutral'], BANK_TRANSFER: ['Chuyển khoản', 'neutral'],
        PERCENT: ['Theo %', 'neutral'], FIXED: ['Số tiền cố định', 'neutral']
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

    function paginateAll(root = document) {
        root.querySelectorAll('table.data-table').forEach(paginateTable);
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
            backdrop.addEventListener('click', e => { if (e.target === backdrop) backdrop.classList.remove('open'); });
        });

        document.querySelectorAll('[data-flash-toast]').forEach(node => {
            const type = node.getAttribute('data-flash-type') || 'info';
            const msg = node.getAttribute('data-flash-message');
            if (msg) toast(msg, type);
            node.remove();
        });

        translateStatuses();
        paginateAll();
        autoHideFieldErrors();
    }

    document.addEventListener('DOMContentLoaded', init);
    return { contextPath, url, formatVND, toast, fetchJson, openModal, closeModal, paginateAll, translateStatuses, PAGE_SIZE };
})();
