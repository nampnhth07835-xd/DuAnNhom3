<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body ch-page">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <style>
            /* Trang chat cao dung bang man hinh: vung chinh = 1 man hinh (--ux-vh bu zoom 0.8 trong ui.css),
               noi dung la cot flex, 2 khung gian het phan con lai; chi danh sach / khung tin nhan tu cuon ben trong */
            body.ch-page .admin-main { flex: none; height: var(--ux-vh, 100vh); min-height: 0; }
            body.ch-page .admin-content { display: flex; flex-direction: column; min-height: 0; padding-bottom: 16px; }
            .ch-wrap { display: grid; grid-template-columns: minmax(260px, 330px) 1fr; grid-template-rows: minmax(0, 1fr); gap: 16px; flex: 1; min-height: 460px; }
            @media (max-width: 900px) {
                body.ch-page .admin-main { flex: 1; height: auto; }
                .ch-wrap { grid-template-columns: 1fr; grid-template-rows: auto; flex: none; }
                .ch-list { max-height: 260px; }
                .ch-panel { height: calc(var(--ux-vh, 100vh) * 0.7); }
            }
            .ch-list, .ch-panel { background: #fff; border: 1px solid #EADFD8; border-radius: 16px; overflow: hidden; display: flex; flex-direction: column; min-height: 0; }
            .ch-list-head, .ch-panel-head, .ch-form { flex: none; }
            .ch-list-head, .ch-panel-head { padding: 12px 14px; border-bottom: 1px solid #F0E6E0; display: flex; justify-content: space-between; align-items: center; gap: 8px; }
            .ch-list-head h3, .ch-panel-head h3 { margin: 0; font-size: 1rem; color: #3A0D1D; }
            .ch-items { overflow-y: auto; flex: 1; min-height: 0; overscroll-behavior: contain; }
            .ch-item { display: block; width: 100%; text-align: left; border: 0; background: none; padding: 11px 14px; border-bottom: 1px solid #F6EEE9; cursor: pointer; font: inherit; }
            .ch-item:hover { background: #FBF6F3; }
            .ch-item.active { background: #F6E9EE; box-shadow: inset 3px 0 0 #7B1E3B; }
            .ch-item .row1 { display: flex; justify-content: space-between; gap: 6px; align-items: center; }
            .ch-item b { color: #2B1D22; font-size: .92rem; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
            .ch-item small { color: #8A7A72; font-size: .74rem; white-space: nowrap; }
            .ch-item .snip { color: #6B5B57; font-size: .8rem; margin-top: 2px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
            .ch-tag { display: inline-block; font-size: .68rem; font-weight: 700; border-radius: 999px; padding: 1px 8px; margin-top: 4px; }
            .ch-tag.live { background: #FEE2E2; color: #B91C1C; }
            .ch-tag.bot { background: #EEF2FF; color: #3730A3; }
            .ch-tag.closed { background: #F3F4F6; color: #6B7280; }
            .ch-unread { background: #DC2626; color: #fff; border-radius: 999px; font-size: .7rem; font-weight: 800; padding: 1px 7px; }
            .ch-msgs { flex: 1; min-height: 0; overflow-y: auto; overscroll-behavior: contain; padding: 14px; background: #FBF8F6; display: flex; flex-direction: column; gap: 8px; }
            .ch-msg { max-width: 76%; padding: 8px 12px; border-radius: 14px; font-size: .9rem; white-space: pre-line; word-wrap: break-word; line-height: 1.45; }
            .ch-msg .who { display: block; font-size: .7rem; font-weight: 700; opacity: .75; margin-bottom: 2px; }
            .ch-msg.CUSTOMER { align-self: flex-start; background: #fff; border: 1px solid #EADFD8; }
            .ch-msg.BOT { align-self: flex-start; background: #EEF2FF; color: #1E1B4B; }
            .ch-msg.STAFF { align-self: flex-end; background: #7B1E3B; color: #fff; }
            .ch-msg.SYSTEM { align-self: center; background: none; color: #8A7A72; font-size: .78rem; font-style: italic; padding: 2px 6px; }
            .ch-form { display: flex; gap: 8px; padding: 10px; border-top: 1px solid #F0E6E0; }
            .ch-form textarea { flex: 1; resize: none; height: 54px; border: 1px solid #E0D3CB; border-radius: 12px; padding: 8px 10px; font: inherit; }
            .ch-empty { margin: auto; color: #8A7A72; text-align: center; padding: 30px; }
            .ch-sub { font-size: .78rem; color: #8A7A72; }
            .ch-form[hidden], .ch-panel-head .btn[hidden] { display: none; }
        </style>

        <div class="ch-wrap" id="chatApp" data-base="${ctx}${portalBase}/chat" data-initial="${initialConv}">
            <section class="ch-list">
                <div class="ch-list-head">
                    <h3><i class="fa-regular fa-comments"></i> Cuộc trò chuyện</h3>
                    <span class="ch-sub" id="chTotal"></span>
                </div>
                <div class="ch-items" id="chItems"><div class="ch-empty">Đang tải…</div></div>
            </section>
            <section class="ch-panel">
                <div class="ch-panel-head">
                    <div>
                        <h3 id="chTitle">Chọn một cuộc trò chuyện</h3>
                        <div class="ch-sub" id="chSub">Khách bấm "Gặp nhân viên tư vấn" sẽ hiện ở đầu danh sách (nhãn đỏ).</div>
                    </div>
                    <button type="button" class="btn btn-outline btn-sm" id="chClose" hidden><i class="fa-solid fa-circle-xmark"></i> Kết thúc</button>
                </div>
                <div class="ch-msgs" id="chMsgs"><div class="ch-empty"><i class="fa-regular fa-comment-dots fa-2x"></i><br>Chưa chọn cuộc trò chuyện.</div></div>
                <form class="ch-form" id="chForm" hidden>
                    <textarea id="chText" maxlength="2000" placeholder="Nhập câu trả lời… (Enter để gửi, Shift+Enter xuống dòng)"></textarea>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-paper-plane"></i> Gửi</button>
                </form>
            </section>
        </div>
    </main>
</div>

<script>
(function () {
    var app = document.getElementById('chatApp');
    var BASE = app.getAttribute('data-base');
    var current = parseInt(app.getAttribute('data-initial'), 10) || null;
    var lastId = 0, busy = false, convs = [];
    var itemsEl = document.getElementById('chItems'), msgsEl = document.getElementById('chMsgs');
    var titleEl = document.getElementById('chTitle'), subEl = document.getElementById('chSub');
    var formEl = document.getElementById('chForm'), textEl = document.getElementById('chText');
    var closeBtn = document.getElementById('chClose'), totalEl = document.getElementById('chTotal');

    function esc(s) { return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
    function tag(c) {
        if (c.status !== 'OPEN') return '<span class="ch-tag closed">Đã kết thúc</span>';
        return c.mode === 'LIVE' ? '<span class="ch-tag live">Cần nhân viên</span>' : '<span class="ch-tag bot">Trợ lý tự động</span>';
    }
    var lastListHtml = '';
    function renderList() {
        var html = !convs.length ? '<div class="ch-empty">Chưa có cuộc trò chuyện nào trong 3 ngày gần đây.</div>' : convs.map(function (c) {
            return '<button type="button" class="ch-item' + (c.id === current ? ' active' : '') + '" data-id="' + c.id + '">'
                + '<div class="row1"><b data-cust-uid="' + esc(c.customerId || '') + '">' + esc(c.displayName) + '</b><small>' + esc(c.updatedAtText) + '</small></div>'
                + '<div class="snip">' + esc(c.lastContent || '') + '</div>'
                + '<div class="row1">' + tag(c) + (c.staffUnread > 0 ? '<span class="ch-unread">' + c.staffUnread + '</span>' : '') + '</div>'
                + '</button>';
        }).join('');
        // Chi ve lai khi danh sach thay doi de khong mat cu bam cua nhan vien
        if (html !== lastListHtml) { itemsEl.innerHTML = html; lastListHtml = html; }
    }
    function appendMsgs(list) {
        if (!list || !list.length) return;
        var atBottom = msgsEl.scrollHeight - msgsEl.scrollTop - msgsEl.clientHeight < 60;
        if (lastId === 0) msgsEl.innerHTML = '';
        list.forEach(function (m) {
            if (m.id <= lastId) return;
            lastId = m.id;
            var who = m.sender === 'BOT' ? 'Trợ lý tự động' : (m.sender === 'SYSTEM' ? '' : (m.name || ''));
            var div = document.createElement('div');
            div.className = 'ch-msg ' + m.sender;
            div.innerHTML = (who ? '<span class="who">' + esc(who) + ' · ' + esc(m.time) + '</span>' : '');
            div.appendChild(document.createTextNode(m.content));
            msgsEl.appendChild(div);
        });
        if (atBottom || list.length > 3) msgsEl.scrollTop = msgsEl.scrollHeight;
    }
    function apply(d) {
        convs = d.conversations || [];
        totalEl.textContent = d.totalUnread > 0 ? d.totalUnread + ' tin chưa đọc' : '';
        renderList();
        var c = d.conversation;
        if (c && c.id === current) {
            titleEl.textContent = c.displayName;
            subEl.textContent = (c.customerPhone ? 'SĐT ' + c.customerPhone + ' · ' : '')
                + (c.status !== 'OPEN' ? 'Đã kết thúc' : (c.mode === 'LIVE' ? 'Đang chờ nhân viên trả lời' : 'Đang trò chuyện với trợ lý tự động (trả lời sẽ chuyển sang nhân viên)'));
            formEl.hidden = c.status !== 'OPEN';
            closeBtn.hidden = c.status !== 'OPEN';
            appendMsgs(d.messages);
            if (lastId === 0 && !(d.messages || []).length) msgsEl.innerHTML = '<div class="ch-empty">Chưa có tin nhắn.</div>';
        }
    }
    function poll() {
        if (busy) return;
        busy = true;
        var url = BASE + '/poll' + (current ? '?conv=' + current + '&after=' + lastId : '');
        fetch(url, { headers: { 'Accept': 'application/json' } })
            .then(function (r) { return r.json(); })
            .then(function (j) { if (j && j.success) apply(j.data); })
            .catch(function () {})
            .then(function () { busy = false; });
    }
    function open(id) {
        current = id; lastId = 0;
        msgsEl.innerHTML = '<div class="ch-empty">Đang tải…</div>';
        if (window.history && history.replaceState) history.replaceState(null, '', BASE + '?conv=' + id);
        busy = false; poll();
    }
    function act(path, extra) {
        var body = 'conv=' + current + '&after=' + lastId + (extra || '');
        return fetch(BASE + path, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded', 'Accept': 'application/json' }, body: body })
            .then(function (r) { return r.json(); })
            .then(function (j) {
                if (j && j.success) apply(j.data);
                else if (j && j.message) alert(j.message);
            });
    }
    itemsEl.addEventListener('click', function (e) {
        var b = e.target.closest('.ch-item');
        if (b) open(parseInt(b.getAttribute('data-id'), 10));
    });
    formEl.addEventListener('submit', function (e) {
        e.preventDefault();
        var t = textEl.value.trim();
        if (!t || !current) return;
        textEl.value = '';
        act('/send', '&text=' + encodeURIComponent(t)).catch(function () { textEl.value = t; alert('Không gửi được, vui lòng thử lại.'); });
    });
    textEl.addEventListener('keydown', function (e) {
        if (e.key === 'Enter' && !e.shiftKey) { e.preventDefault(); formEl.requestSubmit ? formEl.requestSubmit() : formEl.dispatchEvent(new Event('submit')); }
    });
    closeBtn.addEventListener('click', function () {
        if (current) App.confirm('Kết thúc cuộc trò chuyện này? Khách sẽ thấy thông báo đã kết thúc.').then(function (ok) { if (ok) act('/close'); });
    });
    if (current) open(current); else poll();
    setInterval(poll, 2500);
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
