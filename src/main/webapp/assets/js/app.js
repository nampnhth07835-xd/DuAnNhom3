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
    }

    document.addEventListener('DOMContentLoaded', init);
    return { contextPath, url, formatVND, toast, fetchJson, openModal, closeModal };
})();
