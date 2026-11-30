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

    function toast(message, type = 'info', durationMs = 4200) {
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
        container.appendChild(el);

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
        if (sidebarBtn && sidebar) {
            const toggleSidebar = () => {
                sidebar.classList.toggle('open');
                if (sidebarOverlay) sidebarOverlay.classList.toggle('open');
            };
            sidebarBtn.addEventListener('click', toggleSidebar);
            if (sidebarOverlay) sidebarOverlay.addEventListener('click', toggleSidebar);
        }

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
    }

    document.addEventListener('DOMContentLoaded', init);
    return { contextPath, url, formatVND, toast, fetchJson, openModal, closeModal };
})();
