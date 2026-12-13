/*
 * Xem anh lon (lightbox) cho toan du an: bam vao anh nho -> hien anh lon giua man hinh.
 * - Tu ap dung cho moi <img> dang hien nho hon anh goc (thumbnail, anh mon, anh chu de, anh ban...).
 * - Bo qua anh nam trong phan tu da co hanh dong rieng (link, nut, label chon, the co onclick...) de khong pha luong cu,
 *   anh qua nho (icon/logo < 48px) va anh co data-no-zoom. Them data-zoom de luon cho phong to.
 * - data-full="..." tren <img> = duong dan anh goc (neu khac src).
 * Dong: bam nen toi, nut x hoac phim Esc. Mui ten trai/phai: xem anh khac cung khung (cung .card / .modal-dialog).
 */
(function () {
    'use strict';
    if (window.ImageLightbox) return;

    var INTERACTIVE = 'a, button, label, select, input, textarea, summary, [onclick], [role="button"], [data-action], [data-href], .cd-pick';
    var overlay, imgEl, capEl, prevBtn, nextBtn, group = [], index = 0;

    function isZoomable(img) {
        if (!img || img.tagName !== 'IMG') return false;
        if (img.hasAttribute('data-no-zoom') || img.closest('[data-no-zoom]')) return false;
        if (img.closest('.ilb-overlay')) return false;
        if (img.hasAttribute('data-zoom')) return true;
        if (!img.complete || !img.naturalWidth) return false;
        var r = img.getBoundingClientRect();
        if (r.width < 24 || r.height < 24) return false;             // qua nho de bam
        if (img.naturalWidth < 80 && img.naturalHeight < 80) return false; // icon / anh goc nho: phong to vo nghia
        if (img.closest(INTERACTIVE)) return false;                    // da co hanh dong rieng khi bam
        if (img.closest('header, nav, .sidebar, .site-header, .navbar, .brand, .avatar, [class*="avatar"]')) return false;
        // Chi phong to khi anh dang bi thu nho (hoac khung nho)
        return img.naturalWidth > r.width * 1.15 || img.naturalHeight > r.height * 1.15 || r.width < 360;
    }

    function srcOf(img) {
        return img.getAttribute('data-full') || img.currentSrc || img.src;
    }

    function build() {
        if (overlay) return;
        var css = document.createElement('style');
        css.textContent =
            '.ilb-overlay{position:fixed;inset:0;z-index:20000;background:rgba(18,6,11,.88);display:flex;align-items:center;justify-content:center;padding:28px;opacity:0;transition:opacity .18s}' +
            '.ilb-overlay[hidden],.ilb-btn[hidden],.ilb-cap[hidden]{display:none}' +
            '.ilb-overlay.open{opacity:1}' +
            '.ilb-figure{margin:0;max-width:94vw;max-height:90vh;display:flex;flex-direction:column;align-items:center;gap:10px}' +
            '.ilb-figure img{max-width:94vw;max-height:82vh;object-fit:contain;border-radius:10px;box-shadow:0 20px 60px rgba(0,0,0,.5);background:#1b0b12;cursor:zoom-out}' +
            '.ilb-cap{color:#F5E6DA;font-size:.9rem;text-align:center;max-width:80vw}' +
            '.ilb-btn{position:absolute;border:0;background:rgba(255,255,255,.12);color:#fff;width:44px;height:44px;border-radius:50%;font-size:1.4rem;line-height:44px;text-align:center;cursor:pointer}' +
            '.ilb-btn:hover{background:rgba(255,255,255,.24)}' +
            '.ilb-close{top:16px;right:18px}.ilb-prev{left:18px;top:50%;margin-top:-22px}.ilb-next{right:18px;top:50%;margin-top:-22px}' +
            'img.ilb-can{cursor:zoom-in}';
        document.head.appendChild(css);

        overlay = document.createElement('div');
        overlay.className = 'ilb-overlay';
        overlay.setAttribute('role', 'dialog');
        overlay.setAttribute('aria-modal', 'true');
        overlay.setAttribute('aria-label', 'Xem ảnh lớn');
        overlay.hidden = true;

        var fig = document.createElement('figure');
        fig.className = 'ilb-figure';
        imgEl = document.createElement('img');
        imgEl.alt = '';
        capEl = document.createElement('figcaption');
        capEl.className = 'ilb-cap';
        fig.appendChild(imgEl);
        fig.appendChild(capEl);

        var close = document.createElement('button');
        close.type = 'button';
        close.className = 'ilb-btn ilb-close';
        close.setAttribute('aria-label', 'Đóng');
        close.innerHTML = '&times;';
        prevBtn = document.createElement('button');
        prevBtn.type = 'button';
        prevBtn.className = 'ilb-btn ilb-prev';
        prevBtn.setAttribute('aria-label', 'Ảnh trước');
        prevBtn.innerHTML = '&#8249;';
        nextBtn = document.createElement('button');
        nextBtn.type = 'button';
        nextBtn.className = 'ilb-btn ilb-next';
        nextBtn.setAttribute('aria-label', 'Ảnh sau');
        nextBtn.innerHTML = '&#8250;';

        overlay.appendChild(fig);
        overlay.appendChild(close);
        overlay.appendChild(prevBtn);
        overlay.appendChild(nextBtn);
        document.body.appendChild(overlay);

        overlay.addEventListener('click', function (e) {
            if (e.target === prevBtn) { show(index - 1); return; }
            if (e.target === nextBtn) { show(index + 1); return; }
            hide();
        });
        document.addEventListener('keydown', function (e) {
            if (overlay.hidden) return;
            if (e.key === 'Escape') { e.preventDefault(); e.stopPropagation(); hide(); }
            else if (e.key === 'ArrowLeft') show(index - 1);
            else if (e.key === 'ArrowRight') show(index + 1);
        }, true);
    }

    function show(i) {
        if (!group.length) return;
        index = (i + group.length) % group.length;
        var img = group[index];
        imgEl.src = srcOf(img);
        imgEl.alt = img.alt || '';
        capEl.textContent = img.getAttribute('data-caption') || img.alt || img.title || '';
        capEl.hidden = !capEl.textContent;
        prevBtn.hidden = nextBtn.hidden = group.length < 2;
    }

    function open(img) {
        build();
        var scope = img.closest('.card, .modal-dialog, section, main') || document.body;
        group = Array.prototype.filter.call(scope.querySelectorAll('img'), isZoomable);
        if (group.indexOf(img) < 0) group = [img];
        show(group.indexOf(img));
        overlay.hidden = false;
        document.documentElement.style.overflow = 'hidden';
        requestAnimationFrame(function () { overlay.classList.add('open'); });
    }

    function hide() {
        if (!overlay || overlay.hidden) return;
        overlay.classList.remove('open');
        overlay.hidden = true;
        imgEl.removeAttribute('src');
        document.documentElement.style.overflow = '';
    }

    // Con tro kinh lup khi re chuot len anh phong to duoc
    document.addEventListener('mouseover', function (e) {
        var t = e.target;
        if (t && t.tagName === 'IMG' && !t.classList.contains('ilb-can') && isZoomable(t)) t.classList.add('ilb-can');
    });
    document.addEventListener('click', function (e) {
        var t = e.target;
        if (!t || t.tagName !== 'IMG' || e.defaultPrevented || e.button !== 0) return;
        if (!isZoomable(t)) return;
        e.preventDefault();
        open(t);
    });

    window.ImageLightbox = { open: open, close: hide };
})();
