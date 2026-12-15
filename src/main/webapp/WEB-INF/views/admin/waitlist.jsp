<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content" data-soft-region>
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
                                <%-- SDT trung tai khoan khach -> tu chon tai khoan (ten theo tai khoan); SDT dang giu so cho -> bao trung --%>
                                <div id="wlAccount" style="display: none; margin-top: 6px; font-size: .8rem; padding: 7px 10px; border-radius: 8px;"></div>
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
                                     data-code="<c:out value='${e.ticketCode}'/>" data-name="<c:out value='${e.customerName}'/>" data-guests="${e.guestCount}" data-phone="<c:out value='${e.phone}'/>">
                                    <div class="wl-code">
                                        <c:if test="${e.priority}">★</c:if><c:out value="${e.ticketCode}"/>
                                        <small>#${e.position} · ${e.waitedMin}'</small>
                                    </div>
                                    <div>
                                        <div class="wl-name"><c:out value="${e.customerName}"/> <span class="badge badge-neutral">${e.guestCount} khách</span>
                                            <c:if test="${e.priority}"><span class="badge badge-gold">Ưu tiên · <c:out value="${e.priorityBookingCode}"/></span></c:if>
                                            <c:if test="${not empty e.wantedTableNumber}">
                                                <c:set var="wantFree" value="false"/>
                                                <c:forEach var="ft" items="${freeTables}"><c:if test="${ft.tableId == e.wantedTableId and empty ft.cleaningUntil}"><c:set var="wantFree" value="true"/></c:if></c:forEach>
                                                <span class="badge ${wantFree ? 'badge-success' : 'badge-info'}"><i class="fa-solid fa-chair"></i> Chờ đúng Bàn <c:out value="${e.wantedTableNumber}"/>${wantFree ? ' · đã trống' : ''}</span>
                                            </c:if>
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
                                                    <option value="${ft.tableId}" data-cap="${ft.capacity}" ${e.assignedTableId == ft.tableId or (empty e.assignedTableId and e.wantedTableId == ft.tableId) ? 'selected' : ''}>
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
                        <table class="data-table" data-pager="page">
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

<script>
(function () {
    var POST_URL = '${ctx}${portalBase}/waitlist';
    var voiceBox = document.getElementById('wlVoice');
    try { if (localStorage.getItem('wl_voice') === '0') voiceBox.checked = false; } catch (e) { /* bo qua */ }
    voiceBox.addEventListener('change', function () { try { localStorage.setItem('wl_voice', voiceBox.checked ? '1' : '0'); } catch (e) { /* bo qua */ } });

    function pickVoice(lang) {
        if (!window.speechSynthesis) return null;
        var vs = window.speechSynthesis.getVoices() || [];
        var re = lang === 'en' ? /^en/i : /^vi/i;
        // Tieng Anh: uu tien giong en-US / en-GB cho de nghe
        if (lang === 'en') {
            for (var j = 0; j < vs.length; j++) { if (/^en[-_](US|GB)/i.test(vs[j].lang)) return vs[j]; }
        }
        for (var i = 0; i < vs.length; i++) { if (re.test(vs[i].lang)) return vs[i]; }
        return null;
    }
    if (window.speechSynthesis) window.speechSynthesis.onvoiceschanged = pickVoice;

    /*
     * Doc loa goi khach. Truoc day hay bi ngat giua chung vi:
     *  - goi khach lam doi du lieu -> vai giay sau trang tu cap nhat -> giong doc bi cat;
     *  - trinh duyet don rac mat cau dang doc (khong giu tham chieu) / Chrome tu dung cau dai qua ~15 giay.
     * Nay: danh dau "dang doc" de trang khong tu cap nhat, giu tham chieu tung doan, chia cau ngan va doc noi tiep.
     */
    var SPEECH = window.__wlSpeech || (window.__wlSpeech = { refs: [], timer: null, keep: null });
    function speechStart() {
        document.body.setAttribute('data-live-busy', 'speech');
        clearTimeout(SPEECH.timer);
        SPEECH.timer = setTimeout(speechEnd, 45000); // an toan: toi da 45 giay
    }
    function speechEnd() {
        clearTimeout(SPEECH.timer);
        clearInterval(SPEECH.keep);
        SPEECH.keep = null;
        SPEECH.refs = [];
        if (document.body.getAttribute('data-live-busy') === 'speech') document.body.removeAttribute('data-live-busy');
    }
    function chunks(text) {
        var parts = String(text || '').replace(/\s+/g, ' ').trim().split(/(?<=[.!?,;:])\s+/);
        var out = [], cur = '';
        parts.forEach(function (p) {
            if ((cur + ' ' + p).trim().length > 160 && cur) { out.push(cur.trim()); cur = p; } else { cur = (cur + ' ' + p).trim(); }
        });
        if (cur) out.push(cur.trim());
        return out.length ? out : [String(text || '')];
    }
    // segs: [{ text, lang: 'vi' | 'en' }] -> danh sach doan ngan, giu thu tu (tieng Viet truoc, tieng Anh sau)
    function toList(segs) {
        var out = [];
        segs.forEach(function (s) {
            if (!s || !s.text) return;
            chunks(s.text).forEach(function (c) { out.push({ text: c, lang: s.lang }); });
        });
        return out;
    }
    function speakNative(list, useVoices) {
        var ss = window.speechSynthesis;
        var gen = (SPEECH.gen = (SPEECH.gen || 0) + 1);
        ss.cancel();
        SPEECH.refs = [];
        speechStart();
        // Su kien cua lan doc cu (bi cancel) khong duoc tat lan doc moi
        function done() { if (gen === SPEECH.gen) speechEnd(); }
        list.forEach(function (part, idx) {
            var u = new SpeechSynthesisUtterance(part.text);
            u.lang = part.lang === 'en' ? 'en-US' : 'vi-VN';
            var voice = useVoices ? pickVoice(part.lang) : null;
            if (voice) u.voice = voice;
            u.rate = part.lang === 'en' ? 0.95 : 0.92;
            if (idx === list.length - 1) { u.onend = done; u.onerror = done; }
            SPEECH.refs.push(u);
            ss.speak(u);
        });
        // Chrome tu tam dung giong doc dai: nhac tiep moi 10 giay
        clearInterval(SPEECH.keep);
        SPEECH.keep = setInterval(function () {
            if (gen !== SPEECH.gen) return;
            if (!ss.speaking) { speechEnd(); return; }
            ss.pause(); ss.resume();
        }, 10000);
    }
    function speakAudio(list, onFail) {
        var gen = (SPEECH.gen = (SPEECH.gen || 0) + 1);
        var failed = false;
        speechStart();
        var i = 0;
        function fail() {
            if (failed || gen !== SPEECH.gen) return;
            failed = true;
            onFail();
        }
        function next() {
            if (gen !== SPEECH.gen) return;
            if (i >= list.length) { speechEnd(); return; }
            var part = list[i++];
            var a = new Audio('https://translate.google.com/translate_tts?ie=UTF-8&tl=' + (part.lang === 'en' ? 'en' : 'vi')
                    + '&client=tw-ob&q=' + encodeURIComponent(part.text));
            SPEECH.refs.push(a);
            a.onended = next;
            a.onerror = fail;
            a.play().catch(fail);
        }
        next();
    }
    // May khong co giong tieng Viet va khong phat duoc qua Google: bao cach cai, khong doc bang giong tieng Anh
    function noViVoice() {
        speechEnd();
        var msg = 'Máy này chưa có giọng đọc tiếng Việt nên chưa đọc được. Cài giọng Tiếng Việt trong Windows (Cài đặt → Thời gian & ngôn ngữ → Giọng nói → Thêm giọng nói) rồi tải lại trang, hoặc mở trang bằng Microsoft Edge.';
        if (typeof App !== 'undefined' && App.toast) App.toast(msg, 'warning'); else alert(msg);
    }
    // Goi khach: chi doc tieng Viet
    function speak(textVi) {
        if (!voiceBox.checked) return false;
        var hasNative = !!(window.speechSynthesis && window.SpeechSynthesisUtterance);
        var list = toList([{ text: textVi, lang: 'vi' }]);
        if (!list.length) return false;
        if (pickVoice('vi') && hasNative) { speakNative(list, true); return true; }
        if (hasNative && (window.speechSynthesis.getVoices() || []).length === 0) {
            // Danh sach giong chua tai xong: cho mot chut roi doc (khong doc vo giong mac dinh bi cat)
            speechStart();
            setTimeout(function () {
                if (pickVoice('vi')) speakNative(list, true);
                else speakAudio(list, noViVoice);
            }, 600);
            return true;
        }
        try {
            // May khong co giong tieng Viet: doc qua dich vu doc cua Google, loi thi bao cach cai giong
            speakAudio(list, noViVoice);
            return true;
        } catch (e) {
            noViVoice();
            return false;
        }
    }

    // Khach vang lai chuyen tu trang Dat nhanh tai quay sang: dien san ten / SDT / so khach
    try {
        var pre = sessionStorage.getItem('wlPrefill');
        if (pre) {
            sessionStorage.removeItem('wlPrefill');
            pre = JSON.parse(pre);
            var nm = document.getElementById('wlName'), pn = document.getElementById('wlPhone'), gs = document.getElementById('wlGuests');
            if (nm && !nm.value && pre.name) nm.value = pre.name;
            if (pn && !pn.value && pre.phone) pn.value = pre.phone;
            if (gs && pre.guests) gs.value = pre.guests;
            if (typeof App !== 'undefined' && App.toast) App.toast('Đã điền sẵn thông tin khách vãng lai. Kiểm tra lại rồi bấm Cấp số.', 'info');
            if (nm) nm.focus();
        }
    } catch (e) { /* bo qua */ }

    window.validateWaitlistForm = function () {
        var name = (document.getElementById('wlName')?.value || '').trim();
        var phone = (document.getElementById('wlPhone')?.value || '').replace(/\s+/g, '');
        if (name.length < 2) {
            if (typeof App !== 'undefined' && App.toast) App.toast('Vui lòng nhập tên khách (tối thiểu 2 ký tự).', 'error');
            return false;
        }
        if (!/^0\d{9}$/.test(phone)) {
            if (typeof App !== 'undefined' && App.toast) App.toast('Số điện thoại không hợp lệ (10 chữ số, VD: 0901234567).', 'error');
            return false;
        }
        var dup = waitingByPhone(phone);
        if (dup) {
            if (typeof App !== 'undefined' && App.toast) App.toast('SĐT ' + phone + ' đang giữ số ' + dup.code + ' (khách ' + dup.name + '). Mỗi số điện thoại chỉ lấy 1 số chờ.', 'error');
            return false;
        }
        return true;
    };

    /** Phieu dang cho cua SDT nay tren trang (moi SDT chi giu 1 so). */
    function waitingByPhone(phone) {
        var cards = document.querySelectorAll('.wl-ticket[data-phone]');
        for (var i = 0; i < cards.length; i++) {
            if ((cards[i].getAttribute('data-phone') || '').replace(/\s+/g, '') === phone) {
                return { code: cards[i].getAttribute('data-code'), name: cards[i].getAttribute('data-name') };
            }
        }
        return null;
    }

    // Nhap SDT: trung so dang cho -> bao ngay; trung tai khoan khach -> chon tai khoan do (ten lay theo tai khoan)
    (function () {
        var pn = document.getElementById('wlPhone'), nm = document.getElementById('wlName'), box = document.getElementById('wlAccount');
        if (!pn || !nm || !box) return;
        var seq = 0, autoName = false;
        function show(html, bg, color) {
            box.innerHTML = html; box.style.background = bg; box.style.color = color; box.style.display = '';
        }
        function hide() { box.style.display = 'none'; box.innerHTML = ''; }
        function esc(s) { var d = document.createElement('div'); d.textContent = s == null ? '' : String(s); return d.innerHTML; }
        function releaseName() {
            if (autoName) { nm.readOnly = false; nm.value = ''; autoName = false; }
        }
        async function check() {
            var phone = pn.value.replace(/\s+/g, '');
            if (!/^0\d{9}$/.test(phone)) { hide(); releaseName(); return; }
            var dup = waitingByPhone(phone);
            if (dup) {
                show('<i class="fa-solid fa-triangle-exclamation"></i> SĐT này đang giữ số <strong>' + esc(dup.code) + '</strong> (khách ' + esc(dup.name)
                    + '). Mỗi số điện thoại chỉ lấy 1 số chờ.', '#FEF2F2', '#B91C1C');
                return;
            }
            var my = ++seq;
            try {
                var res = await fetch('${ctx}${portalBase}/bookings/customer-lookup?check=1&email=&phone=' + encodeURIComponent(phone), { headers: { 'Accept': 'application/json' } });
                var json = await res.json();
                if (my !== seq || !json.success) return;
                var d = json.data || {};
                if (d.registered && d.fullName) {
                    nm.value = d.fullName; nm.readOnly = true; autoName = true;
                    var html = '<i class="fa-solid fa-user-check"></i> Đã có tài khoản khách: <strong>' + esc(d.fullName) + '</strong>. Phiếu chờ và đơn khi vào bàn sẽ gắn vào tài khoản này.';
                    if (d.openBooking) html += '<br><i class="fa-solid fa-circle-exclamation"></i> Khách đang có đơn <strong>' + esc(d.openBooking.bookingCode) + '</strong>: nếu đến theo đơn đó, cấp số ưu tiên ở mục bên dưới.';
                    show(html, '#F0FDF4', '#166534');
                } else if (d.staffAccount) {
                    releaseName();
                    show('<i class="fa-solid fa-circle-exclamation"></i> SĐT này thuộc tài khoản nhân viên, vui lòng dùng SĐT của khách.', '#FFFBEB', '#B45309');
                } else {
                    releaseName();
                    hide();
                }
            } catch (e) { /* may chu se kiem tra lai khi cap so */ }
        }
        pn.addEventListener('input', check);
        pn.addEventListener('change', check);
        if (pn.value) check();
    })();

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
                    if (!res || !res.success) { if (typeof App !== 'undefined' && App.toast) App.toast((res && res.message) || 'Không gọi được khách.', 'error'); return; }
                    var spoke = speak(res.data.speech, res.data.speechEn);
                    card.classList.add('called');
                    card.querySelector('.wl-calls').textContent = 'đã gọi ' + res.data.callCount + ' lần';
                    btn.innerHTML = '<i class="fa-solid fa-bullhorn"></i> Gọi lại';
                    if (typeof App !== 'undefined' && App.toast) App.toast(res.data.speech + (spoke ? '' : ' (trình duyệt không hỗ trợ đọc loa)'), 'info');
                })
                .catch(function () { if (typeof App !== 'undefined' && App.toast) App.toast('Lỗi kết nối khi gọi khách.', 'error'); })
                .finally(function () { btn.disabled = false; });
        });

        card.querySelector('.wl-seat-form').addEventListener('submit', function (e) {
            if (!sel.value) {
                e.preventDefault();
                if (typeof App !== 'undefined' && App.toast) App.toast('Chọn bàn trống cho khách trước.', 'warning');
                sel.focus();
                return;
            }
            this.querySelector('input[name=tableId]').value = sel.value;
        });
    });
})();
</script>
    </main>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
