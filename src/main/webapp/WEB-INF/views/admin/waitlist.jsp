<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <style>
            .wl-stats { display: grid; grid-template-columns: repeat(auto-fit, minmax(140px, 1fr)); gap: 12px; margin-bottom: 16px; }
            .wl-stat { background: #fff; border: 1px solid var(--color-border, #E8DDD6); border-radius: 14px; padding: 12px 14px; }
            .wl-stat b { display: block; font-size: 1.5rem; color: #3A0D1D; line-height: 1.2; }
            .wl-stat span { font-size: .8rem; color: #8A7A72; }
            .wl-grid { display: grid; grid-template-columns: minmax(280px, 360px) 1fr; gap: 16px; align-items: start; }
            @media (max-width: 1100px) { .wl-grid { grid-template-columns: 1fr; } }
            .wl-ticket { display: grid; grid-template-columns: 86px 1fr; gap: 14px; padding: 14px; border: 1px solid #EADFD8; border-radius: 14px; background: #fff; margin-bottom: 10px; }
            .wl-ticket.prio { border-color: #D4A017; background: #FFFBEB; }
            .wl-ticket.called { box-shadow: inset 4px 0 0 #2563EB; }
            .wl-code { display: flex; flex-direction: column; align-items: center; justify-content: center; border-radius: 12px; background: #7B1E3B; color: #fff; font-weight: 800; font-size: 1.5rem; padding: 8px 4px; }
            .wl-ticket.prio .wl-code { background: #B7791F; }
            .wl-code small { font-size: .68rem; font-weight: 600; opacity: .85; }
            .wl-name { font-weight: 700; font-size: 1.02rem; color: #2B1D22; }
            .wl-meta { font-size: .84rem; color: #6B5B57; margin-top: 2px; }
            .wl-deposit { font-size: .84rem; color: #9B1C1C; background: #FDECEC; border: 1px solid #F5C2C2; border-radius: 8px; padding: 6px 10px; margin-top: 6px; }
            .wl-actions { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 10px; align-items: center; }
            .wl-actions select { max-width: 230px; }
            .wl-actions form { display: inline; margin: 0; }
            .wl-empty { padding: 26px; text-align: center; color: #8A7A72; }
            .wl-free { display: flex; flex-wrap: wrap; gap: 6px; }
            .wl-free span { border: 1px solid #CFE6D6; background: #F0FAF3; color: #1A6B37; border-radius: 999px; padding: 3px 10px; font-size: .8rem; font-weight: 600; }
            .wl-free span.cleaning { border-color: #F3D9A4; background: #FFF8E6; color: #8A5300; }
            .wl-cand { display: flex; justify-content: space-between; align-items: center; gap: 8px; padding: 8px 0; border-bottom: 1px dashed #EADFD8; font-size: .86rem; }
            .wl-cand:last-child { border-bottom: 0; }
            .wl-print { display: flex; justify-content: space-between; align-items: center; gap: 10px; flex-wrap: wrap; }
        </style>

        <c:if test="${not empty param.printId}">
            <c:forEach var="e" items="${entries}">
                <c:if test="${e.id == param.printId}">
                    <div class="alert alert-success wl-print">
                        <span><i class="fa-solid fa-ticket"></i> Đã cấp số <strong><c:out value="${e.ticketCode}"/></strong> cho <c:out value="${e.customerName}"/>.</span>
                        <a class="btn btn-primary btn-sm" href="${ctx}${portalBase}/waitlist/ticket?id=${e.id}" target="_blank"><i class="fa-solid fa-print"></i> In phiếu chờ</a>
                    </div>
                </c:if>
            </c:forEach>
        </c:if>

        <div class="wl-stats">
            <div class="wl-stat"><b>${stats.waiting}</b><span>Đang chờ</span></div>
            <div class="wl-stat"><b>${stats.total}</b><span>Số đã cấp hôm nay (${stats.priority} ưu tiên)</span></div>
            <div class="wl-stat"><b>${stats.seated}</b><span>Đã vào bàn</span></div>
            <div class="wl-stat"><b>${stats.skipped + stats.cancelled}</b><span>Quá lượt / bỏ về</span></div>
            <div class="wl-stat"><b>${empty stats.avgWait ? '-' : stats.avgWait}<c:if test="${not empty stats.avgWait}"> phút</c:if></b><span>Chờ trung bình<c:if test="${not empty stats.maxWait}"> (lâu nhất ${stats.maxWait} phút)</c:if></span></div>
        </div>

        <div class="wl-grid">
            <div>
                <div class="card">
                    <div class="card-header"><strong><i class="fa-solid fa-ticket"></i> Lấy số chờ bàn</strong></div>
                    <div class="card-body">
                        <form method="post" action="${ctx}${portalBase}/waitlist" autocomplete="off" onsubmit="return validateWaitlistForm()">
                            <input type="hidden" name="action" value="create">
                            <div class="form-group">
                                <label class="form-label" for="wlName">Tên khách <span class="required">*</span></label>
                                <input id="wlName" name="customerName" class="form-control" maxlength="150" required value="${fn:escapeXml(param.name)}" placeholder="VD: Nguyễn Văn An">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="wlPhone">Số điện thoại <span class="required">*</span></label>
                                <input id="wlPhone" name="phone" class="form-control" maxlength="15" required pattern="0[0-9]{9}" title="Nhập 10 chữ số bắt đầu bằng 0 (VD: 0901234567)" value="${fn:escapeXml(param.phone)}" placeholder="0901234567" inputmode="tel">
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="wlGuests">Số khách <span class="required">*</span></label>
                                <input id="wlGuests" name="guestCount" type="number" min="1" max="30" value="${empty param.guests ? 2 : fn:escapeXml(param.guests)}" class="form-control" required>
                            </div>
                            <div class="form-group">
                                <label class="form-label" for="wlNote">Ghi chú (tùy chọn)</label>
                                <input id="wlNote" name="note" class="form-control" maxlength="500" placeholder="VD: muốn ngồi gần cửa sổ">
                            </div>
                            <button type="submit" class="btn btn-primary" style="width: 100%;"><i class="fa-solid fa-plus"></i> Cấp số thường (W..)</button>
                        </form>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><strong><i class="fa-solid fa-star" style="color: #B7791F;"></i> Khách đặt trước chưa có bàn</strong></div>
                    <div class="card-body">
                        <div class="text-muted" style="font-size: .8rem; margin-bottom: 6px;">Đơn hẹn hôm nay chưa vào bàn. Bàn của khách chưa sẵn sàng → cấp số ưu tiên ★ P.. (luôn được gọi trước).</div>
                        <c:choose>
                            <c:when test="${empty priorityCandidates}"><div class="text-muted" style="font-size: .85rem;">Không có đơn nào đang đến giờ.</div></c:when>
                            <c:otherwise>
                                <c:forEach var="pc" items="${priorityCandidates}">
                                    <div class="wl-cand">
                                        <div>
                                            <strong><c:out value="${pc.bookerName}"/></strong> · ${pc.guestCount} khách<br>
                                            <span class="text-muted"><c:out value="${pc.bookingCode}"/> · hẹn ${pc.time}<c:if test="${not empty pc.tableNumber}"> · bàn <c:out value="${pc.tableNumber}"/></c:if></span>
                                            <c:if test="${not empty pc.depositDue}"><br><span class="badge badge-danger" style="font-size: .7rem;">Chưa cọc <fmt:formatNumber value="${pc.depositDue}" type="number" groupingUsed="true"/>đ</span></c:if>
                                        </div>
                                        <form method="post" action="${ctx}${portalBase}/waitlist" style="margin: 0;">
                                            <input type="hidden" name="action" value="create">
                                            <input type="hidden" name="priorityBookingId" value="${pc.bookingId}">
                                            <button type="submit" class="btn btn-gold btn-sm" title="Cấp số ưu tiên"><i class="fa-solid fa-star"></i> Cấp số</button>
                                        </form>
                                    </div>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><strong><i class="fa-solid fa-chair"></i> Bàn trống ngay bây giờ (${fn:length(freeTables)})</strong></div>
                    <div class="card-body">
                        <c:choose>
                            <c:when test="${empty freeTables}"><div class="text-muted" style="font-size: .85rem;">Hiện chưa có bàn trống.</div></c:when>
                            <c:otherwise>
                                <div class="wl-free">
                                    <c:forEach var="ft" items="${freeTables}">
                                        <span class="${not empty ft.cleaningUntil ? 'cleaning' : ''}" title="${ft.floorName} · ${ft.areaName}<c:if test='${not empty ft.nextBooking}'> · có khách đặt lúc ${ft.nextBooking}</c:if>">
                                            <c:out value="${ft.tableNumber}"/> · ${ft.capacity} chỗ<c:if test="${not empty ft.cleaningUntil}"> · dọn đến ${ft.cleaningUntil}</c:if>
                                        </span>
                                    </c:forEach>
                                </div>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </div>
            </div>

            <div>
                <div class="card">
                    <div class="card-header" style="display: flex; justify-content: space-between; align-items: center; gap: 8px; flex-wrap: wrap;">
                        <strong><i class="fa-solid fa-people-line"></i> Đang chờ (${stats.waiting})</strong>
                        <label style="font-size: .82rem; display: flex; align-items: center; gap: 6px; cursor: pointer;">
                            <input type="checkbox" id="wlVoice" checked> Đọc loa khi gọi
                        </label>
                    </div>
                    <div class="card-body" id="wlList">
                        <c:set var="anyWaiting" value="false"/>
                        <c:forEach var="e" items="${entries}">
                            <c:if test="${e.status == 'WAITING'}">
                                <c:set var="anyWaiting" value="true"/>
                                <div class="wl-ticket ${e.priority ? 'prio' : ''} ${e.callCount > 0 ? 'called' : ''}" data-id="${e.id}"
                                     data-code="<c:out value='${e.ticketCode}'/>" data-name="<c:out value='${e.customerName}'/>" data-guests="${e.guestCount}">
                                    <div class="wl-code">
                                        <c:if test="${e.priority}">★</c:if><c:out value="${e.ticketCode}"/>
                                        <small>#${e.position} · ${e.waitedMin}'</small>
                                    </div>
                                    <div>
                                        <div class="wl-name"><c:out value="${e.customerName}"/> <span class="badge badge-neutral">${e.guestCount} khách</span>
                                            <c:if test="${e.priority}"><span class="badge badge-gold">Ưu tiên · <c:out value="${e.priorityBookingCode}"/></span></c:if>
                                        </div>
                                        <div class="wl-meta">
                                            <c:out value="${e.phone}"/> · lấy số ${e.createdAtText} · đã chờ ${e.waitedMin} phút
                                            · <span class="wl-calls"><c:choose><c:when test="${e.callCount > 0}">đã gọi ${e.callCount} lần</c:when><c:otherwise>chưa gọi</c:otherwise></c:choose></span>
                                            <c:if test="${not empty e.assignedTableNumber}"> · mời vào bàn <strong><c:out value="${e.assignedTableNumber}"/></strong></c:if>
                                        </div>
                                        <c:if test="${not empty e.note}"><div class="wl-meta"><i class="fa-regular fa-note-sticky"></i> <c:out value="${e.note}"/></div></c:if>
                                        <c:if test="${e.preorderQty > 0}"><div class="wl-meta" style="color: #7B1E3B;"><i class="fa-solid fa-utensils"></i> Khách đã gọi trước <strong>${e.preorderQty} món</strong> qua QR (tự chuyển vào đơn khi cho vào bàn)</div></c:if>
                                        <c:if test="${not empty e.depositDue}">
                                            <div class="wl-deposit">
                                                <i class="fa-solid fa-triangle-exclamation"></i>
                                                Đơn <strong><c:out value="${e.priorityBookingCode}"/></strong> chưa trả tiền cọc
                                                <strong><fmt:formatNumber value="${e.depositDue}" type="number" groupingUsed="true"/>đ</strong><c:if test="${not empty e.depositDeadline}"> (hạn chuyển khoản ${e.depositDeadline}, quá hạn đơn tự hủy)</c:if>.
                                                Khách đã có mặt: thu cọc tại quầy rồi mới cho vào bàn.
                                            </div>
                                        </c:if>
                                        <c:if test="${e.priority and not e.priorityTableFree and not empty e.priorityTableNumber}"><div class="wl-meta"><i class="fa-solid fa-circle-info"></i> Bàn đã đặt <strong><c:out value="${e.priorityTableNumber}"/></strong> đang có khách ngồi: chọn bàn trống khác, đơn sẽ tự đổi sang bàn mới.</div></c:if>
                                        <div class="wl-actions">
                                            <select class="form-select form-select-sm wl-table" aria-label="Chọn bàn cho khách">
                                                <option value="">-- Chọn bàn trống --</option>
                                                <c:if test="${e.priority and e.priorityTableFree and not empty e.priorityTableId}">
                                                    <option value="${e.priorityTableId}" data-own="1" ${empty e.assignedTableId or e.assignedTableId == e.priorityTableId ? 'selected' : ''}>
                                                        <c:out value="${e.priorityTableNumber}"/> (bàn khách đã đặt - đang trống)
                                                    </option>
                                                </c:if>
                                                <c:forEach var="ft" items="${freeTables}">
                                                    <c:if test="${not (e.priority and e.priorityTableFree and ft.tableId == e.priorityTableId)}">
                                                    <option value="${ft.tableId}" data-cap="${ft.capacity}" ${e.assignedTableId == ft.tableId ? 'selected' : ''}>
                                                        <c:out value="${ft.tableNumber}"/> (${ft.capacity} chỗ<c:if test="${not empty ft.cleaningUntil}">, dọn đến ${ft.cleaningUntil}</c:if>)
                                                    </option>
                                                    </c:if>
                                                </c:forEach>
                                            </select>
                                            <button type="button" class="btn btn-outline btn-sm wl-call"><i class="fa-solid fa-bullhorn"></i> ${e.callCount > 0 ? 'Gọi lại' : 'Gọi khách'}</button>
                                            <c:choose>
                                                <c:when test="${not empty e.depositDue}">
                                                    <fmt:formatNumber var="dueText" value="${e.depositDue}" type="number" groupingUsed="true"/>
                                                    <form method="post" action="${ctx}${portalBase}/waitlist" class="wl-seat-form"
                                                          data-confirm="Thu ${dueText}đ tiền cọc bằng tiền mặt của khách ${fn:escapeXml(e.customerName)} rồi cho vào bàn?">
                                                        <input type="hidden" name="action" value="seat">
                                                        <input type="hidden" name="id" value="${e.id}">
                                                        <input type="hidden" name="tableId" value="">
                                                        <input type="hidden" name="collectDeposit" value="1">
                                                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-money-bill-wave"></i> Thu cọc tiền mặt &amp; vào bàn</button>
                                                    </form>
                                                    <form method="post" action="${ctx}${portalBase}/waitlist">
                                                        <input type="hidden" name="action" value="depositQr">
                                                        <input type="hidden" name="id" value="${e.id}">
                                                        <button type="submit" class="btn btn-outline btn-sm" title="Khách chuyển khoản cọc tại quầy; trả xong quay lại bấm Cho vào bàn"><i class="fa-solid fa-qrcode"></i> Mã QR cọc</button>
                                                    </form>
                                                </c:when>
                                                <c:otherwise>
                                                    <form method="post" action="${ctx}${portalBase}/waitlist" class="wl-seat-form">
                                                        <input type="hidden" name="action" value="seat">
                                                        <input type="hidden" name="id" value="${e.id}">
                                                        <input type="hidden" name="tableId" value="">
                                                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-chair"></i> Cho vào bàn</button>
                                                    </form>
                                                </c:otherwise>
                                            </c:choose>
                                            <form method="post" action="${ctx}${portalBase}/waitlist" data-confirm="Chuyển phiếu ${e.ticketCode} sang Quá lượt?">
                                                <input type="hidden" name="action" value="skip"><input type="hidden" name="id" value="${e.id}">
                                                <button type="submit" class="btn btn-ghost btn-sm" title="Gọi nhiều lần không thấy khách">Quá lượt</button>
                                            </form>
                                            <form method="post" action="${ctx}${portalBase}/waitlist" data-confirm="Ghi nhận khách số ${e.ticketCode} đã bỏ về?">
                                                <input type="hidden" name="action" value="cancel"><input type="hidden" name="id" value="${e.id}">
                                                <button type="submit" class="btn btn-ghost btn-sm">Bỏ về</button>
                                            </form>
                                            <a class="btn btn-ghost btn-sm" href="${ctx}${portalBase}/waitlist/ticket?id=${e.id}" target="_blank" title="In phiếu chờ"><i class="fa-solid fa-print"></i></a>
                                        </div>
                                    </div>
                                </div>
                            </c:if>
                        </c:forEach>
                        <c:if test="${not anyWaiting}"><div class="wl-empty"><i class="fa-regular fa-face-smile"></i> Không có khách nào đang chờ.</div></c:if>
                    </div>
                </div>

                <div class="card">
                    <div class="card-header"><strong><i class="fa-solid fa-clock-rotate-left"></i> Đã xử lý hôm nay</strong></div>
                    <div class="card-body" style="overflow-x: auto;">
                        <table class="data-table">
                            <thead><tr><th>Số</th><th>Khách</th><th>Lấy số</th><th>Xử lý</th><th>Kết quả</th><th></th></tr></thead>
                            <tbody>
                                <c:set var="anyDone" value="false"/>
                                <c:forEach var="e" items="${entries}">
                                    <c:if test="${e.status != 'WAITING'}">
                                        <c:set var="anyDone" value="true"/>
                                        <tr>
                                            <td><strong><c:if test="${e.priority}">★</c:if><c:out value="${e.ticketCode}"/></strong></td>
                                            <td><c:out value="${e.customerName}"/> · ${e.guestCount} khách</td>
                                            <td>${e.createdAtText}</td>
                                            <td>${e.updatedAtText} <span class="text-muted">(${e.waitedMin} phút)</span></td>
                                            <td>
                                                <c:choose>
                                                    <c:when test="${e.status == 'SEATED'}"><span class="badge badge-success">Đã vào bàn <c:out value="${e.assignedTableNumber}"/></span>
                                                        <c:if test="${not empty e.seatedBookingId}"> <a href="${opsDetailUrl}?id=${e.seatedBookingId}"><c:out value="${e.seatedBookingCode}"/></a></c:if></c:when>
                                                    <c:when test="${e.status == 'SKIPPED'}"><span class="badge badge-warning">Quá lượt</span></c:when>
                                                    <c:otherwise><span class="badge badge-neutral">Bỏ về</span></c:otherwise>
                                                </c:choose>
                                            </td>
                                            <td>
                                                <c:if test="${e.status == 'SKIPPED'}">
                                                    <form method="post" action="${ctx}${portalBase}/waitlist" style="display: inline;">
                                                        <input type="hidden" name="action" value="restore"><input type="hidden" name="id" value="${e.id}">
                                                        <button type="submit" class="btn btn-ghost btn-sm">Khôi phục</button>
                                                    </form>
                                                </c:if>
                                            </td>
                                        </tr>
                                    </c:if>
                                </c:forEach>
                                <c:if test="${not anyDone}"><tr><td colspan="6" class="text-muted" style="text-align: center;">Chưa có phiếu nào được xử lý.</td></tr></c:if>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </div>
    </main>
</div>

<script>
(function () {
    var POST_URL = '${ctx}${portalBase}/waitlist';
    var voiceBox = document.getElementById('wlVoice');
    try { if (localStorage.getItem('wl_voice') === '0') voiceBox.checked = false; } catch (e) { /* bo qua */ }
    voiceBox.addEventListener('change', function () { try { localStorage.setItem('wl_voice', voiceBox.checked ? '1' : '0'); } catch (e) { /* bo qua */ } });

    function pickVoice() {
        if (!window.speechSynthesis) return null;
        var vs = window.speechSynthesis.getVoices() || [];
        for (var i = 0; i < vs.length; i++) { if (/^vi/i.test(vs[i].lang)) return vs[i]; }
        return null;
    }
    if (window.speechSynthesis) window.speechSynthesis.onvoiceschanged = pickVoice;

    function speak(text) {
        if (!voiceBox.checked) return false;
        var v = pickVoice();
        if (v && window.speechSynthesis && window.SpeechSynthesisUtterance) {
            var u = new SpeechSynthesisUtterance(text);
            u.lang = 'vi-VN';
            u.voice = v;
            u.rate = 0.92;
            window.speechSynthesis.cancel();
            window.speechSynthesis.speak(u);
            return true;
        }
        try {
            var audio = new Audio('https://translate.google.com/translate_tts?ie=UTF-8&tl=vi&client=tw-ob&q=' + encodeURIComponent(text));
            audio.play().catch(function () {
                if (window.speechSynthesis && window.SpeechSynthesisUtterance) {
                    var u = new SpeechSynthesisUtterance(text);
                    u.lang = 'vi-VN';
                    u.rate = 0.92;
                    window.speechSynthesis.cancel();
                    window.speechSynthesis.speak(u);
                }
            });
            return true;
        } catch (e) {
            return false;
        }
    }

    window.validateWaitlistForm = function () {
        var name = (document.getElementById('wlName')?.value || '').trim();
        var phone = (document.getElementById('wlPhone')?.value || '').replace(/\s+/g, '');
        if (name.length < 2) {
            if (window.App && App.toast) App.toast('Vui lòng nhập tên khách (tối thiểu 2 ký tự).', 'error');
            return false;
        }
        if (!/^0\d{9}$/.test(phone)) {
            if (window.App && App.toast) App.toast('Số điện thoại không hợp lệ (10 chữ số, VD: 0901234567).', 'error');
            return false;
        }
        return true;
    };

    // Chi hien bàn du cho cho so khach cua tung phieu
    document.querySelectorAll('.wl-ticket').forEach(function (card) {
        var guests = Number(card.getAttribute('data-guests')) || 1;
        var sel = card.querySelector('.wl-table');
        Array.prototype.forEach.call(sel.options, function (o) {
            if (o.value && !o.hasAttribute('data-own') && Number(o.getAttribute('data-cap')) < guests) { o.hidden = true; if (o.selected) sel.value = ''; }
        });
        sel.addEventListener('focus', function () { card.setAttribute('data-live-busy', '1'); });
        sel.addEventListener('change', function () { card.setAttribute('data-live-busy', '1'); });

        card.querySelector('.wl-call').addEventListener('click', function () {
            var btn = this;
            var body = 'action=call&id=' + encodeURIComponent(card.getAttribute('data-id')) + '&tableId=' + encodeURIComponent(sel.value || '');
            btn.disabled = true;
            fetch(POST_URL, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded', 'Accept': 'application/json' }, body: body })
                .then(function (r) { return r.json(); })
                .then(function (res) {
                    if (!res || !res.success) { if (window.App && App.toast) App.toast((res && res.message) || 'Không gọi được khách.', 'error'); return; }
                    var spoke = speak(res.data.speech);
                    card.classList.add('called');
                    card.querySelector('.wl-calls').textContent = 'đã gọi ' + res.data.callCount + ' lần';
                    btn.innerHTML = '<i class="fa-solid fa-bullhorn"></i> Gọi lại';
                    if (window.App && App.toast) App.toast(res.data.speech + (spoke ? '' : ' (trình duyệt không hỗ trợ đọc loa)'), 'info');
                })
                .catch(function () { if (window.App && App.toast) App.toast('Lỗi kết nối khi gọi khách.', 'error'); })
                .finally(function () { btn.disabled = false; });
        });

        card.querySelector('.wl-seat-form').addEventListener('submit', function (e) {
            if (!sel.value) {
                e.preventDefault();
                if (window.App && App.toast) App.toast('Chọn bàn trống cho khách trước.', 'warning');
                sel.focus();
                return;
            }
            this.querySelector('input[name=tableId]').value = sel.value;
        });
    });
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
