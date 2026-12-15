<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%--
  Dat ban do nhan su thuc hien:
   - Cong Quan ly  : "Dat ban cho khach" - khach da co tai khoan; co dich vu -> can coc (hoac bam "Khong can coc" khi khach dang o quan).
   - Cong Nhan vien: "Dat ban nhanh tai quay" - khach vao an ngay, chon ban + dich vu, thanh toan luon, khong coc.
--%>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>
<%-- isStaffPortal = che do "Dat nhanh tai quay" (ca Quan ly va Nhan vien deu chon duoc 2 che do) --%>
<c:set var="isStaffPortal" value="${walkInMode}"/>

<style>
    .nb-grid { display: grid; grid-template-columns: 1.5fr 0.8fr; gap: 20px; align-items: start; }
    @media (max-width: 1000px) { .nb-grid { grid-template-columns: 1fr; } }
    .nb-sum-row { display: flex; justify-content: space-between; padding: 6px 0; font-size: 0.9rem; }
    .nb-sum-info { display: grid; gap: 4px; padding: 10px 12px; margin-bottom: 12px; border-radius: 10px; background: var(--color-bg-soft, #FAF6F2); font-size: 0.84rem; }
    .nb-sum-info div { display: flex; gap: 8px; }
    .nb-sum-info .k { color: var(--color-text-muted, #8a7f78); min-width: 74px; }
    .nb-sum-info .v { font-weight: 600; word-break: break-word; }
    .nb-sum-head { font-size: 0.8rem; font-weight: 700; letter-spacing: 0; color: var(--color-text-muted, #8a7f78); margin-bottom: 4px; }
    .nb-sum-lines { max-height: 340px; overflow-y: auto; }
    .nb-line { display: flex; justify-content: space-between; gap: 10px; padding: 6px 0; border-bottom: 1px dashed var(--color-border); font-size: 0.86rem; }
    .nb-line:last-child { border-bottom: 0; }
    .nb-swap-box { margin-top: 10px; padding: 10px 12px; border: 1px dashed var(--color-border); border-radius: 10px; display: grid; gap: 8px; }
    .nb-swap-title { font-weight: 600; font-size: 0.86rem; }
    .nb-swap-row { display: grid; grid-template-columns: minmax(140px, 1fr) 2fr; gap: 8px; align-items: center; }
    .nb-swap-label { font-size: 0.84rem; margin: 0; }
    @media (max-width: 640px) { .nb-swap-row { grid-template-columns: 1fr; } }
    .nb-wait-box { margin-top: 8px; padding: 10px 12px; border-radius: 10px; background: #FFF8E6; border: 1px solid #F1D79B; display: flex; gap: 10px; align-items: center; justify-content: space-between; flex-wrap: wrap; font-size: 0.84rem; }
    .nb-opt-box { margin-top: 8px; padding: 10px 12px; border: 1px dashed var(--color-border); border-radius: 10px; }
    .nb-opt-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(150px, 1fr)); gap: 8px 10px; }
    .nb-opt-grid .form-label { font-size: 0.8rem; margin-bottom: 2px; }
    .nb-opt-box .form-text, .nb-swap-box .form-text { font-size: 0.76rem; line-height: 1.4; margin-top: 6px; color: var(--color-text-muted, #8a7f7a); }
    .nb-line .nm { min-width: 0; }
    .nb-line .nm small { display: block; color: var(--color-text-muted, #8a7f78); font-size: 0.76rem; }
    .nb-line .pr { white-space: nowrap; font-weight: 700; }
    .nb-sum-empty { color: var(--color-text-muted, #8a7f78); font-size: 0.84rem; padding: 4px 0 8px; }
    .nb-lookup-ok { color: var(--color-success); }
    .nb-lookup-err { color: var(--color-danger); }
    .nb-account-msg { display: flex; gap: 8px; align-items: flex-start; margin-top: 12px; padding: 10px 12px; border-radius: 10px;
                      font-size: 0.85rem; background: #F5F3FF; border: 1px solid #DDD6FE; color: #4C1D95; }
    .nb-account-msg[hidden] { display: none; }
    .nb-account-msg.ok { background: #F0FDF4; border-color: #BBF7D0; color: #166534; }
    .nb-account-msg.guest { background: #FFFBEB; border-color: #FDE68A; color: #92400E; }
    .nb-account-msg.block { background: #FEF2F2; border-color: #FECACA; color: #991B1B; }
    #nbName[readonly], #nbEmail[readonly] { background: var(--color-surface-alt); cursor: not-allowed; }
    .nb-lookup-wrap { position: relative; flex: 1; }
    .nb-guest-toggle { display: flex; align-items: flex-start; gap: 10px; margin-top: 12px; padding: 11px 14px; border: 1px dashed var(--adm-line, #E6D9D1); border-radius: 12px; cursor: pointer; background: #FFFCFA; transition: border-color .15s ease, background .15s ease; }
    .nb-guest-toggle:hover { border-color: #D9C3B5; }
    .nb-guest-toggle input { margin-top: 3px; width: 16px; height: 16px; accent-color: var(--color-primary); flex: none; }
    .nb-guest-toggle strong { display: block; font-size: 0.86rem; }
    .nb-guest-toggle small { display: block; font-size: 0.76rem; color: var(--color-text-muted); margin-top: 2px; line-height: 1.45; }
    .nb-guest-toggle:has(input:checked) { border-style: solid; border-color: var(--color-primary); background: var(--color-primary-soft); }
    .nb-suggest { position: absolute; z-index: 50; top: calc(100% + 4px); left: 0; right: 0; background: #FFF; border: 1px solid var(--color-border); border-radius: 12px; box-shadow: 0 12px 28px rgba(60, 20, 30, 0.14); max-height: 300px; overflow-y: auto; padding: 4px; }
    .nb-suggest-item { display: flex; align-items: center; gap: 10px; padding: 8px 10px; border-radius: 8px; cursor: pointer; }
    .nb-suggest-item.active, .nb-suggest-item:hover { background: var(--color-primary-soft); }
    .nb-suggest-avatar { width: 32px; height: 32px; flex: none; border-radius: 50%; overflow: hidden; display: inline-flex; align-items: center; justify-content: center; background: var(--color-primary); color: #FFF; font-weight: 700; font-size: 0.85rem; }
    .nb-suggest-text { display: flex; flex-direction: column; min-width: 0; line-height: 1.3; }
    .nb-suggest-text strong { font-size: 0.88rem; color: var(--color-text); }
    .nb-suggest-text small { font-size: 0.78rem; color: var(--color-text-muted); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    .nb-suggest-empty { padding: 10px 12px; font-size: 0.84rem; color: var(--color-text-muted); }
    .nb-mode-tabs { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin-top: 12px; }
    @media (max-width: 700px) { .nb-mode-tabs { grid-template-columns: 1fr; } }
    .nb-mode { display: flex; gap: 12px; align-items: flex-start; padding: 12px 14px; border: 1px solid var(--color-border); border-radius: 12px; background: #FFF; color: var(--color-text); text-decoration: none; }
    .nb-mode i { font-size: 1.2rem; color: var(--color-primary); margin-top: 2px; }
    .nb-mode strong { display: block; font-size: 0.92rem; }
    .nb-mode small { display: block; font-size: 0.78rem; color: var(--color-text-muted); }
    .nb-mode.active { border-color: var(--color-primary); background: var(--color-primary-soft); box-shadow: 0 0 0 2px var(--color-primary-soft); }
    .nb-queue { border: 1px solid #F3D9A4; background: #FFFBEB; border-radius: 14px; padding: 14px 16px; margin-bottom: 16px; display: grid; gap: 10px; }
    .nb-queue-head { display: flex; gap: 12px; align-items: flex-start; }
    .nb-queue-head > i { font-size: 1.3rem; color: #B7791F; margin-top: 2px; }
    .nb-queue-head strong { color: #7A4B00; }
    .nb-queue-sub { font-size: 0.84rem; color: #6B5B57; }
    .nb-queue-list { display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }
    .nb-queue-item { border: 1px solid #F3D9A4; background: #FFF; border-radius: 999px; padding: 3px 10px; font-size: 0.8rem; color: #4A3B36; }
    .nb-queue-item.prio { border-color: #D4A017; background: #FEF3C7; }
    .nb-queue-actions { display: flex; flex-wrap: wrap; gap: 10px 16px; align-items: center; }
    .nb-queue-override { display: inline-flex; gap: 6px; align-items: center; font-size: 0.84rem; margin: 0; cursor: pointer; }
</style>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="mb-3">
            <a href="${ctx}${bookingListPath}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-arrow-left"></i> Quay lại</a>
            <div class="nb-mode-tabs">
                <a href="${ctx}${portalBase}/bookings/new?mode=customer${not empty param.tableId ? '&tableId='.concat(fn:escapeXml(param.tableId)) : ''}" class="nb-mode ${isStaffPortal ? '' : 'active'}">
                    <i class="fa-regular fa-calendar-check"></i><span><strong>Đặt bàn cho khách</strong><small>Khách gọi điện / nhờ đặt trước, chọn ngày giờ, có cọc</small></span></a>
                <a href="${ctx}${portalBase}/bookings/new?mode=walkin${not empty param.tableId ? '&tableId='.concat(fn:escapeXml(param.tableId)) : ''}" class="nb-mode ${isStaffPortal ? 'active' : ''}">
                    <i class="fa-solid fa-person-walking-arrow-right"></i><span><strong>Đặt nhanh tại quầy</strong><small>Khách đến trực tiếp, vào bàn ngay, thanh toán sau bữa</small></span></a>
            </div>
        </div>

        <form method="post" action="${ctx}${portalBase}/bookings" id="newBookingForm" novalidate>
            <input type="hidden" name="action" value="counterBooking">
            <input type="hidden" name="depositMode" id="nbDepositMode" value="REQUIRED">
            <input type="hidden" name="bookingMode" value="${isStaffPortal ? 'walkin' : 'customer'}">

            <%-- Khach vang lai va hang cho: khach lay so truoc duoc xep ban truoc --%>
            <c:if test="${isStaffPortal and not empty waitingQueue}">
                <div class="nb-queue" id="nbQueue">
                    <div class="nb-queue-head">
                        <i class="fa-solid fa-people-line"></i>
                        <div>
                            <strong>Hàng chờ đang có ${fn:length(waitingQueue)} khách</strong>
                            <div class="nb-queue-sub">Khách vãng lai đến sau phải lấy số chờ sau họ. Chỉ xếp bàn ngay khi bàn này không vừa khách nào đang chờ, hoặc chính khách này đang cầm số chờ.</div>
                        </div>
                    </div>
                    <div class="nb-queue-list">
                        <c:forEach var="w" items="${waitingQueue}" varStatus="ws">
                            <c:if test="${ws.index < 6}">
                                <span class="nb-queue-item ${w.priority ? 'prio' : ''}" data-phone="<c:out value='${w.phone}'/>" data-guests="${w.guestCount}" data-code="<c:out value='${w.ticketCode}'/>" data-wait="${w.waitedMin}">
                                    <strong><c:if test="${w.priority}">★</c:if><c:out value="${w.ticketCode}"/></strong> · <c:out value="${w.customerName}"/> · ${w.guestCount} khách · chờ ${w.waitedMin} phút
                                </span>
                            </c:if>
                        </c:forEach>
                        <c:forEach var="w" items="${waitingQueue}" varStatus="ws">
                            <c:if test="${ws.index >= 6}"><span class="nb-queue-item" hidden data-phone="<c:out value='${w.phone}'/>" data-guests="${w.guestCount}" data-code="<c:out value='${w.ticketCode}'/>" data-wait="${w.waitedMin}"></span></c:if>
                        </c:forEach>
                        <c:if test="${fn:length(waitingQueue) > 6}"><span class="text-muted" style="font-size: 0.8rem;">và ${fn:length(waitingQueue) - 6} khách khác</span></c:if>
                    </div>
                    <div class="nb-queue-actions">
                        <button type="button" class="btn btn-gold btn-sm" id="nbToWaitlist"><i class="fa-solid fa-ticket"></i> Cấp số chờ cho khách này</button>
                        <label class="nb-queue-override"><input type="checkbox" name="waitlistOverride" value="1" id="nbWaitOverride">
                            Vẫn xếp bàn ngay (đã báo khách đang chờ, hoặc bàn này không hợp với họ)</label>
                    </div>
                </div>
            </c:if>

            <div class="nb-grid">
                <div style="display: grid; gap: 16px;">
                    <!-- KHACH HANG -->
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-regular fa-user"></i> Khách hàng</h3></div>
                        <div class="card-body">
                            <c:if test="${not isStaffPortal}">
                                <div class="form-group">
                                    <label class="form-label" for="nbLookup">Tìm tài khoản khách <span class="required">*</span></label>
                                    <div style="display: flex; gap: 8px;">
                                        <div class="nb-lookup-wrap">
                                            <input id="nbLookup" type="search" class="form-control" placeholder="Gõ tên, email hoặc số điện thoại khách" autocomplete="off" spellcheck="false" role="combobox" aria-controls="nbSuggest">
                                            <div id="nbSuggest" class="nb-suggest" role="listbox" hidden></div>
                                        </div>
                                        <button type="button" class="btn btn-outline" id="nbLookupBtn"><i class="fa-solid fa-magnifying-glass"></i> Tìm</button>
                                    </div>
                                    <div id="nbLookupMsg" class="mt-1" style="font-size: 0.84rem;">Tìm tài khoản theo tên, email hoặc số điện thoại. Khách chưa có tài khoản web thì tích ô bên dưới.</div>
                                    <label class="nb-guest-toggle" for="nbGuestMode">
                                        <input type="checkbox" id="nbGuestMode" name="guestMode" value="1">
                                        <span><strong>Khách chưa có tài khoản web</strong><small>Nhập họ tên, số điện thoại và email của khách. Hệ thống vẫn tạo đơn và gửi email xác nhận tới khách.</small></span>
                                    </label>
                                </div>
                            </c:if>
                            <div class="grid grid-3" style="gap: 12px;">
                                <div class="form-group mb-0">
                                    <label class="form-label" for="nbName">Họ tên <span class="required">*</span></label>
                                    <input id="nbName" name="customerName" type="text" class="form-control" autocomplete="off" ${isStaffPortal ? '' : 'readonly placeholder="Tự điền sau khi tìm"'}>
                                </div>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="nbPhone">Số điện thoại <span class="required">*</span></label>
                                    <input id="nbPhone" name="customerPhone" type="tel" class="form-control" placeholder="090xxxxxxx" autocomplete="off">
                                </div>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="nbEmail">Email${isStaffPortal ? ' (không bắt buộc)' : ' <span class="required" id="nbEmailReq" hidden>*</span>'}</label>
                                    <input id="nbEmail" name="customerEmail" type="email" class="form-control" autocomplete="off" ${isStaffPortal ? '' : 'readonly placeholder="Tự điền sau khi tìm"'}>
                                    <%-- Canh bao go nham ten mien (vd gmial.com): Gmail se tra thu "Khong tim thay dia chi" --%>
                                    <div id="nbEmailHint" class="mt-1" style="font-size: 0.8rem; color: #9A5B00;" hidden></div>
                                </div>
                            </div>
                            <div id="nbAccountMsg" class="nb-account-msg" ${isStaffPortal ? '' : 'hidden'}>
                                <i class="fa-solid fa-circle-info"></i>
                                <span>Khách chưa có tài khoản chỉ cần Họ tên + SĐT (thêm Email để nhận xác nhận &amp; đánh giá).</span>
                            </div>
                            <div class="form-group mb-0 mt-3">
                                <label class="form-label" for="nbNotes">Ghi chú đơn đặt</label>
                                <input id="nbNotes" name="specialNotes" type="text" class="form-control" placeholder="Lưu ý chung cho nhân viên phục vụ...">
                            </div>
                        </div>
                    </div>

                    <!-- BAN -->
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chair"></i> Bàn</h3></div>
                        <div class="card-body">
                            <div class="grid grid-4" style="gap: 12px;">
                                <c:set var="prefDate" value="${not empty param.bookingDate ? param.bookingDate : param.date}"/>
                                <c:choose>
                                    <c:when test="${isStaffPortal}">
                                        <input type="hidden" id="nbDate" name="bookingDate" value="${todayDate}">
                                        <input type="hidden" id="nbTime" name="arrivalTime">
                                        <div class="form-group mb-0">
                                            <span class="form-label">Giờ vào bàn</span>
                                            <div class="form-control" style="background: var(--color-surface-alt);"><i class="fa-regular fa-clock"></i> Hôm nay · <strong id="nbArriveAt">--:--</strong> (vào ngay)</div>
                                        </div>
                                    </c:when>
                                    <c:otherwise>
                                        <div class="form-group mb-0">
                                            <label class="form-label" for="nbDate">Ngày <span class="required">*</span></label>
                                            <input id="nbDate" name="bookingDate" type="date" class="form-control" value="${not empty prefDate and prefDate >= todayDate.toString() ? fn:escapeXml(fn:substring(prefDate, 0, 10)) : todayDate}" min="${todayDate}" max="${maxDate}">
                                        </div>
                                        <div class="form-group mb-0">
                                            <label class="form-label" for="nbTime">Giờ đến <span class="required">*</span></label>
                                            <input id="nbTime" name="arrivalTime" type="time" step="300" class="form-control" data-no-past data-date-input="nbDate" data-lead="<c:out value='${minLeadMinutes}'/>">
                                            <c:if test="${minLeadMinutes > 0}">
                                                <div class="text-muted" style="font-size: 0.78rem; margin-top: 4px;"><i class="fa-regular fa-clock"></i> <span id="nbLeadHint">Đặt trước ≥ <strong>${minLeadMinutes} phút</strong></span></div>
                                                <label style="display: flex; gap: 6px; align-items: center; margin-top: 6px; font-size: 0.8rem; cursor: pointer;">
                                                    <input type="checkbox" id="nbArriveSoon" name="arriveSoon" value="1">
                                                    <span><strong>Khách đang tới ngay</strong> (bỏ mốc ${minLeadMinutes}p)</span>
                                                </label>
                                            </c:if>
                                        </div>
                                    </c:otherwise>
                                </c:choose>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="nbGuests">Số người</label>
                                    <input id="nbGuests" name="guestCount" type="number" min="1" max="20" value="2" class="form-control" data-no-hint>
                                </div>
                                <c:choose>
                                    <c:when test="${isStaffPortal}">
                                        <input type="hidden" id="nbDuration" name="durationHours" value="${freeStayHours}">
                                    </c:when>
                                    <c:otherwise>
                                        <div class="form-group mb-0">
                                            <label class="form-label" for="nbDuration">Thời gian dùng bữa</label>
                                            <select id="nbDuration" name="durationHours" class="form-select">
                                                <c:forEach var="h" items="1.0,1.5,2.0,2.5,3.0,3.5,4.0,4.5,5.0,6.0,7.0,8.0,10.0,12.0">
                                                    <c:if test="${h <= maxStayHours}"><option value="${h}" ${h == freeStayHours ? 'selected' : ''}>${h} giờ</option></c:if>
                                                </c:forEach>
                                            </select>
                                            <div id="nbDurationNote" class="bk-duration-note"></div>
                                        </div>
                                    </c:otherwise>
                                </c:choose>
                            </div>
                            <div class="form-group mb-0 mt-2">
                                <label class="form-label" for="nbTable">Bàn <span class="required">*</span></label>
                                <select id="nbTable" name="tableId" class="form-select" data-cascade="floor-area">
                                    <option value="" data-surcharge="0">-- Chọn ngày giờ để xem bàn trống --</option>
                                </select>
                                <div id="nbTableHint" class="text-muted mt-1" style="font-size: 0.8rem;"></div>
                                <%-- Chon ban tren so do: luoi ban / dong thoi gian --%>
                                <details class="nb-map-box" open>
                                    <summary><i class="fa-solid fa-map-location-dot"></i> Chọn bàn trên sơ đồ
                                        <span class="text-muted" style="font-weight: 400; font-size: 0.78rem;">Bấm thẻ bàn hoặc khung giờ trống</span></summary>
                                    <div id="nbFloorMap" class="nb-floor-map"><div class="text-muted" style="padding: 12px; font-size: 0.82rem;">Đang tải sơ đồ bàn...</div></div>
                                </details>
                                <style>
                                    .nb-map-box { margin-top: 10px; border: 1px solid var(--color-border); border-radius: 10px; padding: 8px 12px; background: var(--color-surface); }
                                    .nb-map-box > summary { cursor: pointer; font-weight: 600; font-size: 0.88rem; display: flex; gap: 8px; align-items: baseline; flex-wrap: wrap; }
                                    .nb-floor-map { margin-top: 8px; }
                                </style>
                                <%-- Dat nhanh tai quay ma het ban: chuyen khach sang hang cho, dien san ten / SDT / so khach --%>
                                <div id="nbWaitBox" class="nb-wait-box" style="display: none;">
                                    <div><i class="fa-solid fa-people-line"></i> <strong>Hết bàn trống cho khách.</strong>
                                        Cho khách lấy số chờ: có bàn trống sẽ gọi khách, khách quét QR trên phiếu để xem lượt và gọi món trước.</div>
                                    <a id="nbWaitLink" href="${ctx}${portalBase}/waitlist" class="btn btn-gold btn-sm"><i class="fa-solid fa-ticket"></i> Cho khách lấy số chờ</a>
                                </div>
                                <div id="nbExtraBox" class="nb-extra" style="display: none;">
                                    <div class="nb-extra-head">
                                        <strong><i class="fa-solid fa-table-cells-large"></i> Ghép thêm bàn cho đoàn đông</strong>
                                        <span id="nbExtraSeats" class="nb-extra-seats"></span>
                                    </div>
                                    <div class="text-muted" style="font-size: 0.78rem;">Chỉ hiện bàn trống cùng tầng với bàn chính, nhân viên sẽ kê sát lại thành 1 bàn dài. Phụ thu của từng bàn ghép được cộng vào hóa đơn.</div>
                                    <div id="nbExtraList" class="nb-extra-list"></div>
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- DICH VU -->
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-bell-concierge"></i> Dịch vụ (tùy chọn)</h3></div>
                        <div class="card-body">
                            <style>
                                /* 5 the dich vu deu nhau: moi hang cao bang nhau (grid-auto-rows 1fr), tieu de va mo ta giu cho du 2 dong
                                   de dong mo ta thang hang, nut day xuong day the, cung chieu cao va chu tren 1 dong */
                                .nb-svc-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(175px, 1fr)); grid-auto-rows: 1fr; gap: 12px; }
                                @media (max-width: 720px) { .nb-svc-grid { grid-template-columns: 1fr; grid-auto-rows: auto; } }
                                .nb-svc-tile {
                                    border: 1px solid #ECE2DB; border-radius: 14px; padding: 14px; background: #FFFDFB;
                                    display: flex; flex-direction: column; height: 100%; min-width: 0; box-sizing: border-box;
                                    transition: border-color .15s ease, box-shadow .15s ease;
                                }
                                .nb-svc-tile:hover { border-color: #D0A9B5; box-shadow: 0 4px 12px rgba(123, 30, 59, 0.07); }
                                .nb-svc-tile-head { display: flex; align-items: center; gap: 10px; min-height: 2.6rem; }
                                .nb-svc-tile-head strong { font-size: 0.95rem; line-height: 1.35; }
                                .nb-svc-icon { width: 38px; height: 38px; border-radius: 10px; background: #F8E8EE; color: var(--color-primary, #7B1E3B); display: flex; align-items: center; justify-content: center; flex: none; font-size: 1rem; }
                                .nb-svc-badge {
                                    font-size: 0.8rem; color: var(--color-text-muted); line-height: 1.4; min-height: 2.8em; margin: 8px 0 12px;
                                    display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 2; line-clamp: 2; overflow: hidden;
                                }
                                .nb-svc-badge.has-val { color: var(--color-primary, #7B1E3B); font-weight: 600; }
                                .nb-svc-tile .btn.w-full { margin-top: auto; height: 36px; min-height: 36px; padding: 0 10px; white-space: nowrap; flex: none; }
                            </style>
                            <div class="nb-svc-grid">
                                <div class="nb-svc-tile">
                                    <div>
                                        <div class="nb-svc-tile-head">
                                            <span class="nb-svc-icon"><i class="fa-solid fa-utensils"></i></span>
                                            <strong>Thực đơn &amp; Combo</strong>
                                        </div>
                                        <div id="nbMenuBadge" class="nb-svc-badge">Chưa chọn món hoặc combo</div>
                                    </div>
                                    <button type="button" class="btn btn-outline btn-sm w-full" onclick="App.openModal('nbMenuModal')"><i class="fa-solid fa-plus"></i> Chọn thực đơn</button>
                                </div>
                                <div class="nb-svc-tile">
                                    <div>
                                        <div class="nb-svc-tile-head">
                                            <span class="nb-svc-icon"><i class="fa-solid fa-palette"></i></span>
                                            <strong>Chủ đề &amp; trang trí</strong>
                                        </div>
                                        <div id="nbDecorBadge" class="nb-svc-badge">Chưa chọn chủ đề / kiểu bàn</div>
                                    </div>
                                    <button type="button" class="btn btn-outline btn-sm w-full" onclick="App.openModal('nbDecorModal')"><i class="fa-solid fa-wand-magic-sparkles"></i> Chọn trang trí</button>
                                </div>
                                <div class="nb-svc-tile">
                                    <div>
                                        <div class="nb-svc-tile-head">
                                            <span class="nb-svc-icon"><i class="fa-solid fa-cake-candles"></i></span>
                                            <strong>Bánh sự kiện</strong>
                                        </div>
                                        <div id="nbCakeBadge" class="nb-svc-badge">Chưa chọn bánh</div>
                                    </div>
                                    <button type="button" class="btn btn-outline btn-sm w-full" onclick="App.openModal('nbCakeModal')"><i class="fa-solid fa-cake-candles"></i> Chọn bánh</button>
                                </div>
                                <div class="nb-svc-tile">
                                    <div>
                                        <div class="nb-svc-tile-head">
                                            <span class="nb-svc-icon"><i class="fa-solid fa-gift"></i></span>
                                            <strong>Hoa tươi &amp; quà tặng</strong>
                                        </div>
                                        <div id="nbGiftBadge" class="nb-svc-badge">Chưa chọn hoa / quà</div>
                                    </div>
                                    <button type="button" class="btn btn-outline btn-sm w-full" onclick="App.openModal('nbGiftModal')"><i class="fa-solid fa-gift"></i> Chọn hoa / quà</button>
                                </div>
                                <div class="nb-svc-tile">
                                    <div>
                                        <div class="nb-svc-tile-head">
                                            <span class="nb-svc-icon"><i class="fa-solid fa-heart"></i></span>
                                            <strong>Kịch bản &amp; Chụp ảnh</strong>
                                        </div>
                                        <div id="nbSurpriseBadge" class="nb-svc-badge">Chưa chọn kịch bản bất ngờ</div>
                                    </div>
                                    <button type="button" class="btn btn-outline btn-sm w-full" onclick="App.openModal('nbSurpriseModal')"><i class="fa-solid fa-camera"></i> Chọn kịch bản</button>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>

                <!-- TAM TINH -->
                <aside style="position: sticky; top: 88px;">
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-file-invoice-dollar"></i> Tạm tính</h3></div>
                        <div class="card-body">
                            <%-- Thong tin dat ban + tung muc da chon (cap nhat ngay khi nhap / chon) --%>
                            <div id="nbSumInfo" class="nb-sum-info"></div>
                            <div class="nb-sum-head">Chi tiết đã chọn</div>
                            <div id="nbSumLines" class="nb-sum-lines"></div>
                            <div class="nb-sum-row" style="border-top: 1px solid var(--color-border); margin-top: 6px; padding-top: 10px;">
                                <span>Tổng tạm tính</span><strong id="sumTotal" style="color: var(--color-primary); font-size: 1.2rem;">0 đ</strong>
                            </div>
                            <div class="nb-sum-row" id="nbSumDepositRow" style="display: none;">
                                <span>Cọc cần chuyển (<fmt:formatNumber value="${depositPercent}" maxFractionDigits="0"/>%)</span>
                                <strong id="sumDeposit" style="color: var(--color-warning);">0 đ</strong>
                            </div>
                            <div id="nbDepositNotice" class="alert mt-2 mb-2" style="font-size: 0.85rem;"></div>

                            <c:choose>
                                <c:when test="${isStaffPortal}">
                                    <button type="submit" class="btn btn-primary w-full" data-deposit="NONE">
                                        <i class="fa-solid fa-cash-register"></i> Đặt bàn &amp; thanh toán
                                    </button>
                                </c:when>
                                <c:otherwise>
                                    <button type="submit" class="btn btn-primary w-full" id="nbSubmitMain" data-deposit="REQUIRED">
                                        <i class="fa-solid fa-check"></i> <span id="nbSubmitLabel">Đặt bàn &amp; xác nhận</span>
                                    </button>
                                    <button type="submit" class="btn btn-outline w-full mt-2" id="nbSubmitNoDeposit" data-deposit="NONE" style="display: none;">
                                        <i class="fa-solid fa-handshake"></i> Không cần cọc (khách đang ở quán)
                                    </button>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </div>
                </aside>
            </div>

            <%-- POPUP 1: Thuc don & Combo --%>
            <div id="nbMenuModal" class="modal-backdrop">
                <div class="modal-dialog" style="max-width: 1040px; width: 95vw;">
                    <div class="modal-header">
                        <h3 class="mb-0"><i class="fa-solid fa-utensils" style="color: var(--color-primary);"></i> Thực đơn &amp; Món gọi thêm</h3>
                        <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
                    </div>
                    <div class="modal-body" style="display: grid; gap: 14px; padding: 16px 20px;">
                        <div>
                            <label class="form-label" for="nbCombo">Combo đôi (chọn 1 bộ món — món chính cố định, món phụ có thể đổi nếu cho phép)</label>
                            <select id="nbCombo" name="comboId" class="form-select js-price" style="display: none;">
                                <option value="" data-price="0">Không chọn</option>
                                <c:forEach var="cb" items="${combos}">
                                    <option value="${cb.comboId}" data-price="${cb.effectivePrice}">
                                        <c:out value="${cb.comboName}"/> · <fmt:formatNumber value="${cb.effectivePrice}" type="number" groupingUsed="true"/>đ
                                    </option>
                                </c:forEach>
                            </select>
                            <div class="nb-combo-cards" id="nbComboCards">
                                <button type="button" class="nb-combo-card is-picked" data-combo-pick="">
                                    <div class="nb-combo-head">
                                        <span class="nb-combo-thumb"><i class="fa-solid fa-ban"></i></span>
                                        <div>
                                            <strong style="font-size: 0.9rem;">Không chọn combo</strong>
                                            <div class="text-muted" style="font-size: 0.76rem;">Chỉ gọi món lẻ hoặc chọn bàn</div>
                                        </div>
                                        <span class="badge badge-neutral">0 đ</span>
                                    </div>
                                </button>
                                <c:forEach var="cb" items="${combos}">
                                    <c:set var="cbImg" value="${cb.imageUrl}"/>
                                    <c:if test="${not empty cbImg and not fn:startsWith(cbImg, 'http') and not fn:startsWith(cbImg, '//')}">
                                        <c:set var="cbImg" value="${ctx}${cbImg}"/>
                                    </c:if>
                                    <button type="button" class="nb-combo-card" data-combo-pick="${cb.comboId}">
                                        <div class="nb-combo-head">
                                            <span class="nb-combo-thumb">
                                                <c:choose>
                                                    <c:when test="${not empty cbImg}">
                                                        <img src="${cbImg}" alt="<c:out value='${cb.comboName}'/>" loading="lazy"
                                                             onerror="this.parentElement.innerHTML='<i class=\'fa-solid fa-plate-wheat\'></i>';">
                                                    </c:when>
                                                    <c:otherwise><i class="fa-solid fa-plate-wheat"></i></c:otherwise>
                                                </c:choose>
                                            </span>
                                            <div style="min-width: 0;">
                                                <strong style="font-size: 0.9rem; display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;"><c:out value="${cb.comboName}"/></strong>
                                                <div class="text-muted" style="font-size: 0.75rem;">${cb.totalItemsCount} món · <c:out value="${cb.cuisineType}"/></div>
                                            </div>
                                            <strong style="color: var(--color-primary); font-size: 0.88rem; white-space: nowrap;">
                                                <fmt:formatNumber value="${cb.effectivePrice}" type="number" groupingUsed="true"/>đ
                                            </strong>
                                        </div>
                                        <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 6px; font-size: 0.75rem; color: var(--color-text-muted); border-top: 1px solid #F3ECE7; padding-top: 6px;">
                                            <div style="min-width: 0;">
                                                <strong style="color: #2B1B21; display: block;">Món chính (cố định)</strong>
                                                <c:forEach var="cd" items="${cb.details}">
                                                    <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) == 'MAIN_COURSE'}">
                                                        <div style="white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">• ${cd.quantity}x <c:out value="${cd.itemName}"/></div>
                                                    </c:if>
                                                </c:forEach>
                                            </div>
                                            <div style="min-width: 0;">
                                                <strong style="color: #2B1B21; display: block;">Món phụ &amp; đồ uống</strong>
                                                <c:forEach var="cd" items="${cb.details}">
                                                    <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) != 'MAIN_COURSE'}">
                                                        <div style="white-space: nowrap; overflow: hidden; text-overflow: ellipsis;">• ${cd.quantity}x <c:out value="${cd.itemName}"/><c:if test="${cd.optionalSwap}"> <em>(đổi được)</em></c:if></div>
                                                    </c:if>
                                                </c:forEach>
                                            </div>
                                        </div>
                                    </button>
                                </c:forEach>
                            </div>
                            <c:forEach var="cb" items="${combos}">
                                <div class="nb-swap-box" data-swap-combo="${cb.comboId}" style="display: none;">
                                    <div class="nb-swap-title"><i class="fa-solid fa-layer-group"></i> Thành phần combo <c:out value="${cb.comboName}"/></div>
                                    <div class="cd-split-grid">
                                        <div class="cd-split-col">
                                            <div class="cd-split-head"><span><i class="fa-solid fa-utensils"></i> Món chính</span><span class="badge badge-neutral">Cố định</span></div>
                                            <c:set var="hasMainCol" value="false"/>
                                            <c:forEach var="cd" items="${cb.details}">
                                                <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) == 'MAIN_COURSE'}">
                                                    <c:set var="hasMainCol" value="true"/>
                                                    <c:set var="cdImg" value="${cd.itemImageUrl}"/>
                                                    <c:if test="${not empty cdImg and not fn:startsWith(cdImg, 'http') and not fn:startsWith(cdImg, '//')}">
                                                        <c:set var="cdImg" value="${ctx}${cdImg}"/>
                                                    </c:if>
                                                    <div class="cd-dish-row">
                                                        <span class="cd-dish-thumb">
                                                            <c:choose>
                                                                <c:when test="${not empty cdImg}"><img src="${cdImg}" alt="<c:out value='${cd.itemName}'/>" loading="lazy" onerror="this.parentElement.innerHTML='<i class=\'fa-solid fa-utensils\'></i>';"></c:when>
                                                                <c:otherwise><i class="fa-solid fa-utensils"></i></c:otherwise>
                                                            </c:choose>
                                                        </span>
                                                        <div style="min-width: 0;">
                                                            <strong style="font-size: 0.83rem; display: block;">${cd.quantity}x <c:out value="${cd.itemName}"/></strong>
                                                            <span class="text-muted" style="font-size: 0.74rem;"><fmt:formatNumber value="${cd.itemUnitPrice}" type="number" groupingUsed="true"/>đ</span>
                                                        </div>
                                                        <span class="badge badge-neutral" style="font-size: 0.68rem;">Cố định</span>
                                                    </div>
                                                </c:if>
                                            </c:forEach>
                                            <c:if test="${not hasMainCol}"><div class="text-muted" style="font-size: 0.8rem;">Không có món chính riêng.</div></c:if>
                                        </div>
                                        <div class="cd-split-col">
                                            <div class="cd-split-head"><span><i class="fa-solid fa-bowl-food"></i> Món phụ &amp; đồ uống</span><span class="badge badge-info">Có thể đổi nếu cho phép</span></div>
                                            <c:set var="hasSideCol" value="false"/>
                                            <c:forEach var="cd" items="${cb.details}">
                                                <c:if test="${fn:toUpperCase(fn:trim(cd.itemCategory)) != 'MAIN_COURSE'}">
                                                    <c:set var="hasSideCol" value="true"/>
                                                    <c:set var="cdImg" value="${cd.itemImageUrl}"/>
                                                    <c:if test="${not empty cdImg and not fn:startsWith(cdImg, 'http') and not fn:startsWith(cdImg, '//')}">
                                                        <c:set var="cdImg" value="${ctx}${cdImg}"/>
                                                    </c:if>
                                                    <div class="cd-dish-row">
                                                        <span class="cd-dish-thumb">
                                                            <c:choose>
                                                                <c:when test="${not empty cdImg}"><img src="${cdImg}" alt="<c:out value='${cd.itemName}'/>" loading="lazy" onerror="this.parentElement.innerHTML='<i class=\'fa-solid fa-bowl-food\'></i>';"></c:when>
                                                                <c:otherwise><i class="fa-solid fa-bowl-food"></i></c:otherwise>
                                                            </c:choose>
                                                        </span>
                                                        <div style="min-width: 0;">
                                                            <strong style="font-size: 0.83rem; display: block;">${cd.quantity}x <c:out value="${cd.itemName}"/></strong>
                                                            <span class="text-muted" style="font-size: 0.74rem;"><c:out value="${CodeLabels.of(cd.itemCategory)}"/> · <fmt:formatNumber value="${cd.itemUnitPrice}" type="number" groupingUsed="true"/>đ</span>
                                                        </div>
                                                        <span class="badge ${cd.optionalSwap ? 'badge-info' : 'badge-neutral'}" style="font-size: 0.68rem;">${cd.optionalSwap ? 'Đổi được' : 'Cố định'}</span>
                                                        <c:if test="${cd.optionalSwap}">
                                                            <div class="cd-dish-swap">
                                                                <select name="swap_${cb.comboId}_${cd.itemId}" class="form-select nb-swap" data-qty="${cd.quantity}" disabled>
                                                                    <option value="" data-surcharge="0">Giữ nguyên: <c:out value="${cd.itemName}"/></option>
                                                                    <c:forEach var="alt" items="${menuItems}">
                                                                        <c:if test="${alt.itemId != cd.itemId and not empty alt.category and not empty cd.itemCategory
                                                                                      and fn:toUpperCase(fn:trim(alt.category)) == fn:toUpperCase(fn:trim(cd.itemCategory))}">
                                                                            <c:set var="swapExtra" value="${alt.unitPrice - cd.itemUnitPrice}"/>
                                                                            <c:if test="${swapExtra < 0}"><c:set var="swapExtra" value="0"/></c:if>
                                                                            <option value="${alt.itemId}" data-surcharge="${swapExtra}" data-name="<c:out value='${alt.itemName}'/>" data-orig="<c:out value='${cd.itemName}'/>">
                                                                                Đổi sang: <c:out value="${alt.itemName}"/>
                                                                                <c:choose>
                                                                                    <c:when test="${swapExtra > 0}">(+<fmt:formatNumber value="${swapExtra}" type="number" groupingUsed="true"/>đ/phần)</c:when>
                                                                                    <c:otherwise>(không phụ thu)</c:otherwise>
                                                                                </c:choose>
                                                                            </option>
                                                                        </c:if>
                                                                    </c:forEach>
                                                                </select>
                                                                <c:if test="${cd.quantity > 1}">
                                                                    <select name="swapqty_${cb.comboId}_${cd.itemId}" class="form-select nb-swap-qty mt-1" data-for="swap_${cb.comboId}_${cd.itemId}" disabled style="display: none;">
                                                                        <c:forEach var="k" begin="1" end="${cd.quantity}">
                                                                            <c:set var="kk" value="${cd.quantity - k + 1}"/>
                                                                            <option value="${kk}">
                                                                                <c:choose>
                                                                                    <c:when test="${kk == cd.quantity}">Đổi cả ${kk} phần</c:when>
                                                                                    <c:otherwise>Chỉ đổi ${kk} phần, giữ ${cd.quantity - kk} phần <c:out value="${cd.itemName}"/></c:otherwise>
                                                                                </c:choose>
                                                                            </option>
                                                                        </c:forEach>
                                                                    </select>
                                                                </c:if>
                                                            </div>
                                                        </c:if>
                                                    </div>
                                                </c:if>
                                            </c:forEach>
                                            <c:if test="${not hasSideCol}"><div class="text-muted" style="font-size: 0.8rem;">Không có món phụ.</div></c:if>
                                        </div>
                                    </div>
                                </div>
                            </c:forEach>
                        </div>

                        <div>
                            <div class="menu-picker mp-pos" data-menu-picker data-ctx="${ctx}" id="nbMenuPicker">
                                <div class="mp-head">
                                    <div>
                                        <label class="form-label mb-0">Thực đơn gọi món &amp; tùy chọn</label>
                                        <div class="mp-picked" data-mp-picked>Chưa chọn món nào</div>
                                    </div>
                                    <div class="mp-search">
                                        <i class="fa-solid fa-magnifying-glass"></i>
                                        <input type="search" id="nbMenuSearch" class="form-control" placeholder="Tìm món..." autocomplete="off">
                                    </div>
                                </div>
                                <div class="mp-tabs" data-mp-tabs></div>
                                <div class="mp-list" data-mp-list>
                                    <c:forEach var="mi" items="${menuItems}">
                                        <div class="nb-menu-row mp-row" data-name="<c:out value='${mi.itemName}'/>" data-cat="<c:out value='${mi.category}'/>" data-img="<c:out value='${mi.imageUrl}'/>">
                                            <span class="mp-name"><c:out value="${mi.itemName}"/><c:if test="${mi.vegetarian}"> <i class="fa-solid fa-leaf mp-veg" title="Món chay"></i></c:if></span>
                                            <span class="mp-price"><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</span>
                                            <span class="mp-qty">
                                                <input type="hidden" name="menuItemId" value="${mi.itemId}">
                                                <button type="button" class="mp-step" data-step="-1" aria-label="Bớt"><i class="fa-solid fa-minus"></i></button>
                                                <input type="number" name="menuItemQty" min="0" max="50" value="0" class="form-control js-qty" data-price="${mi.unitPrice}" aria-label="Số lượng" data-no-hint>
                                                <button type="button" class="mp-step" data-step="1" aria-label="Thêm"><i class="fa-solid fa-plus"></i></button>
                                            </span>
                                        </div>
                                    </c:forEach>
                                    <c:if test="${empty menuItems}"><div class="mp-empty">Chưa có món ăn.</div></c:if>
                                </div>
                            </div>
                            <input type="text" name="foodAllergies" class="form-control mt-2" placeholder="Dị ứng / lưu ý cho bếp (không bắt buộc)">
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-primary" data-modal-close><i class="fa-solid fa-check"></i> Xong</button>
                    </div>
                </div>
            </div>

            <%-- POPUP 2A: Chu de & Kieu bay tri ban --%>
            <div id="nbDecorModal" class="modal-backdrop">
                <div class="modal-dialog" style="max-width: 900px; width: 95vw;">
                    <div class="modal-header">
                        <h3 class="mb-0"><i class="fa-solid fa-palette" style="color: var(--color-primary);"></i> Chủ đề &amp; trang trí bàn</h3>
                        <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
                    </div>
                    <div class="modal-body" style="padding: 16px 20px; max-height: 76vh; overflow-y: auto; display: grid; gap: 14px;">
                        <div>
                            <label class="form-label" for="nbTheme">Chủ đề trang trí</label>
                            <select id="nbTheme" name="themeId" class="form-select js-price" data-card-picker data-ctx="${ctx}" data-icon="fa-wand-magic-sparkles" data-none="Không chọn chủ đề">
                                <option value="" data-price="0">Không chọn</option>
                                <c:forEach var="th" items="${themes}">
                                    <option value="${th.themeId}" data-price="${th.basePrice}" data-img="<c:out value='${th.coverImageUrl}'/>">
                                        <c:out value="${th.themeName}"/> · <fmt:formatNumber value="${th.basePrice}" type="number" groupingUsed="true"/>đ
                                    </option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="form-label" for="nbStyle">Kiểu bày trí bàn</label>
                            <select id="nbStyle" name="decorStyleId" class="form-select js-price" data-card-picker data-ctx="${ctx}" data-icon="fa-chair" data-none="Không chọn kiểu bày">
                                <option value="" data-price="0">Không chọn</option>
                                <c:forEach var="ds" items="${decorStyles}">
                                    <option value="${ds.styleId}" data-price="${ds.surchargePrice}" data-img="<c:out value='${ds.previewImageUrl}'/>">
                                        <c:out value="${ds.styleName}"/> · <fmt:formatNumber value="${ds.surchargePrice}" type="number" groupingUsed="true"/>đ
                                    </option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="form-label" for="nbDecorTime">Giờ hoàn tất trang trí</label>
                            <input id="nbDecorTime" type="time" name="setupDeadlineTime" class="form-control" style="max-width: 240px;">
                            <div id="nbDecorHint" class="nb-live-hint"></div>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-primary" data-modal-close><i class="fa-solid fa-check"></i> Xong</button>
                    </div>
                </div>
            </div>

            <%-- POPUP 2B: Banh su kien --%>
            <div id="nbCakeModal" class="modal-backdrop">
                <div class="modal-dialog" style="max-width: 860px; width: 95vw;">
                    <div class="modal-header">
                        <h3 class="mb-0"><i class="fa-solid fa-cake-candles" style="color: var(--color-primary);"></i> Bánh sự kiện</h3>
                        <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
                    </div>
                    <div class="modal-body" style="padding: 16px 20px; max-height: 76vh; overflow-y: auto; display: grid; gap: 12px;">
                        <div>
                            <label class="form-label" for="nbCake">Mẫu bánh</label>
                            <select id="nbCake" name="cakeId" class="form-select js-price" data-card-picker data-ctx="${ctx}" data-icon="fa-cake-candles" data-none="Không chọn bánh">
                                <option value="" data-price="0">Không chọn</option>
                                <c:forEach var="ck" items="${cakes}">
                                    <option value="${ck.cakeId}" data-price="${ck.basePrice}" data-size="<c:out value='${ck.size}'/>" data-flavor="<c:out value='${ck.flavor}'/>" data-category="<c:out value='${ck.category}'/>" data-img="<c:out value='${ck.imageUrl}'/>" data-sub="<c:out value='${ck.size}'/> · <c:out value='${ck.flavor}'/>">
                                        <c:out value="${ck.cakeName}"/> · <fmt:formatNumber value="${ck.basePrice}" type="number" groupingUsed="true"/>đ
                                    </option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="form-label" for="nbCakeText">Chữ viết trên bánh</label>
                            <input id="nbCakeText" type="text" name="cakeWrittenText" class="form-control" maxlength="40" placeholder="Chữ trên bánh (tối đa 40 ký tự)">
                        </div>
                        <div id="nbCakeOpts" class="nb-opt-box" style="display: none;">
                            <div class="nb-opt-grid">
                                <div>
                                    <label class="form-label" for="nbCakeSize">Kích cỡ</label>
                                    <select id="nbCakeSize" name="cakeSize" class="form-select">
                                        <option value="" data-fee="">Giữ cỡ mẫu</option>
                                        <c:forEach var="sz" items="${cakeSizeFees}">
                                            <option value="${sz.key}" data-fee="${sz.value}"><c:out value="${cakeSizeLabels[sz.key]}"/></option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div>
                                    <label class="form-label" for="nbCakeFlavor">Vị bánh</label>
                                    <select id="nbCakeFlavor" name="cakeFlavor" class="form-select">
                                        <option value="">Giữ vị mẫu</option>
                                        <c:forEach var="fl" items="${cakeFlavors}">
                                            <option value="${fl}"><c:out value="${flavorLabels[fl]}"/></option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div>
                                    <label class="form-label" for="nbCandle">Nến</label>
                                    <select id="nbCandle" name="candleType" class="form-select">
                                        <c:forEach var="cd" items="${candleFees}">
                                            <option value="${cd.key}" data-fee="${cd.value}" ${cd.key == 'Không dùng nến' ? 'selected' : ''}>
                                                <c:out value="${cd.key}"/><c:if test="${cd.value > 0}"> (+<fmt:formatNumber value="${cd.value}" type="number" groupingUsed="true"/>đ)</c:if>
                                            </option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div>
                                    <label class="form-label" for="nbCakeTime">Giờ mang bánh ra</label>
                                    <input id="nbCakeTime" type="time" name="cakeServingTime" class="form-control">
                                </div>
                                <div>
                                    <label class="form-label" for="nbCakeColor">Màu kem</label>
                                    <input id="nbCakeColor" type="text" name="cakeColor" class="form-control" maxlength="50" placeholder="VD: hồng pastel">
                                </div>
                                <div>
                                    <label class="form-label" for="nbCakeReq">Yêu cầu thêm</label>
                                    <input id="nbCakeReq" type="text" name="cakeSpecialRequest" class="form-control" maxlength="300" placeholder="VD: ít ngọt, thêm dâu">
                                </div>
                            </div>
                            <div class="form-text" id="nbCakeNote">Đổi cỡ +/- chênh lệch; đổi vị, màu kem miễn phí.</div>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-primary" data-modal-close><i class="fa-solid fa-check"></i> Xong</button>
                    </div>
                </div>
            </div>

            <%-- POPUP 2C: Hoa tuoi & Qua tang --%>
            <div id="nbGiftModal" class="modal-backdrop">
                <div class="modal-dialog" style="max-width: 860px; width: 95vw;">
                    <div class="modal-header">
                        <h3 class="mb-0"><i class="fa-solid fa-gift" style="color: var(--color-primary);"></i> Hoa tươi &amp; quà tặng</h3>
                        <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
                    </div>
                    <div class="modal-body" style="padding: 16px 20px; max-height: 76vh; overflow-y: auto; display: grid; gap: 12px;">
                        <div>
                            <label class="form-label" for="nbGift">Mẫu hoa / quà</label>
                            <select id="nbGift" name="giftId" class="form-select js-price" data-card-picker data-ctx="${ctx}" data-icon="fa-gift" data-none="Không chọn hoa / quà">
                                <option value="" data-price="0">Không chọn</option>
                                <c:forEach var="gf" items="${gifts}">
                                    <option value="${gf.giftId}" data-price="${gf.price}" data-category="<c:out value='${gf.category}'/>" data-img="<c:out value='${gf.imageUrl}'/>">
                                        <c:out value="${gf.giftName}"/> · <fmt:formatNumber value="${gf.price}" type="number" groupingUsed="true"/>đ
                                    </option>
                                </c:forEach>
                            </select>
                        </div>
                        <div>
                            <label class="form-label" for="nbGiftCardMsg">Lời nhắn trên thiệp</label>
                            <input id="nbGiftCardMsg" type="text" name="giftCardMessage" class="form-control" maxlength="500" placeholder="Lời nhắn trên thiệp">
                        </div>
                        <div id="nbGiftOpts" class="nb-opt-box" style="display: none;">
                            <div class="nb-opt-grid">
                                <div>
                                    <label class="form-label" for="nbGiftSize">Cỡ bó hoa</label>
                                    <select id="nbGiftSize" name="giftSize" class="form-select">
                                        <c:forEach var="gs" items="${giftSizeFactors}">
                                            <option value="${gs.key}" data-factor="${gs.value}"><c:out value="${giftSizeLabels[gs.key]}"/></option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div>
                                    <label class="form-label" for="nbGiftTone">Tông màu</label>
                                    <select id="nbGiftTone" name="giftColorTone" class="form-select">
                                        <option value="">Như mẫu</option>
                                        <c:forEach var="tn" items="${giftColorTones}">
                                            <option value="${tn}"><c:out value="${tn}"/></option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div>
                                    <label class="form-label" for="nbGiftTime">Giờ trao hoa / quà</label>
                                    <input id="nbGiftTime" type="time" name="giftDeliveryTime" class="form-control">
                                </div>
                                <div>
                                    <label class="form-label" for="nbGiftReq">Yêu cầu thêm</label>
                                    <input id="nbGiftReq" type="text" name="giftSpecialRequest" class="form-control" maxlength="300" placeholder="VD: thêm baby trắng">
                                </div>
                            </div>
                            <div class="form-text" id="nbGiftNote">Đổi tông màu và ghi chú thêm miễn phí.</div>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-primary" data-modal-close><i class="fa-solid fa-check"></i> Xong</button>
                    </div>
                </div>
            </div>

            <%-- POPUP 3: Kich ban bat ngo & Chup anh --%>
            <div id="nbSurpriseModal" class="modal-backdrop">
                <div class="modal-dialog" style="max-width: 760px; width: 94vw;">
                    <div class="modal-header">
                        <h3 class="mb-0"><i class="fa-solid fa-heart" style="color: var(--color-primary);"></i> Kịch bản bất ngờ &amp; Chụp ảnh</h3>
                        <button type="button" class="toast-close" data-modal-close style="font-size: 1.4rem;">&times;</button>
                    </div>
                    <div class="modal-body" style="padding: 16px 20px;">
                        <div class="grid grid-2" style="gap: 12px;">
                            <div style="grid-column: 1 / -1;">
                                <label class="form-label" for="nbScript">Kịch bản</label>
                                <select id="nbScript" name="scriptId" class="form-select js-price">
                                    <option value="" data-price="0">Không chọn kịch bản</option>
                                    <c:forEach var="sc" items="${scripts}">
                                        <option value="${sc.scriptId}" data-price="0" data-type="${fn:escapeXml(sc.scriptTypeLabel)}"
                                                data-steps="${fn:escapeXml(sc.stepsText)}"><c:out value="${sc.scriptTitle}"/></option>
                                    </c:forEach>
                                </select>
                                <div id="nbScriptSteps" class="nb-script-steps" hidden></div>
                            </div>
                            <div>
                                <label class="form-label" for="nbSong">Bài hát yêu cầu</label>
                                <input id="nbSong" name="songTitle" type="text" class="form-control" maxlength="150" placeholder="VD: Perfect, A Thousand Years">
                            </div>
                            <div>
                                <label class="form-label" for="nbArtist">Ca sĩ / bản phối</label>
                                <input id="nbArtist" name="artistName" type="text" class="form-control" maxlength="150" placeholder="VD: Ed Sheeran (Acoustic)">
                            </div>
                            <div>
                                <label class="form-label" for="nbPlayTime">Thời điểm thực hiện</label>
                                <input id="nbPlayTime" name="playTimeSpot" type="time" class="form-control">
                                <div id="nbPlayHint" class="text-muted mt-1" style="font-size: 0.78rem;"></div>
                            </div>
                            <div>
                                <label class="form-label" for="nbVideo">Link video / ảnh kỷ niệm</label>
                                <input id="nbVideo" name="customVideoUrl" type="text" class="form-control" maxlength="500" placeholder="Link Google Drive, YouTube...">
                            </div>
                            <div>
                                <label class="form-label" for="nbPhoto">Chụp ảnh / quay phim</label>
                                <select id="nbPhoto" name="photoServiceType" class="form-select">
                                    <option value="">Không cần</option>
                                    <c:forEach var="e" items="${photoPricing}">
                                        <option value="${e.key}" data-base="${e.value.base}" data-included="${e.value.included}" data-extra="${e.value.extraPer30}">
                                            <c:choose><c:when test="${e.key == 'STAFF_TAKE_PHOTO'}">Nhân viên hỗ trợ chụp (miễn phí ${e.value.included} phút, mỗi 30 phút thêm <fmt:formatNumber value="${e.value.extraPer30}" type="number" groupingUsed="true"/>đ)</c:when><c:when test="${e.key == 'PRO_PHOTOGRAPHER'}">Nhiếp ảnh gia (<fmt:formatNumber value="${e.value.base}" type="number" groupingUsed="true"/>đ / ${e.value.included} phút, mỗi 30 phút thêm <fmt:formatNumber value="${e.value.extraPer30}" type="number" groupingUsed="true"/>đ)</c:when><c:otherwise>Quay phim (<fmt:formatNumber value="${e.value.base}" type="number" groupingUsed="true"/>đ / ${e.value.included} phút, mỗi 30 phút thêm <fmt:formatNumber value="${e.value.extraPer30}" type="number" groupingUsed="true"/>đ)</c:otherwise></c:choose>
                                        </option>
                                    </c:forEach>
                                </select>
                            </div>
                            <div>
                                <label class="form-label" for="nbPhotoDur">Thời lượng chụp / quay</label>
                                <select id="nbPhotoDur" name="photoDurationMinutes" class="form-select">
                                    <c:forEach var="m" begin="30" end="${photoMaxMinutes}" step="30"><option value="${m}">${m} phút</option></c:forEach>
                                </select>
                            </div>
                            <div>
                                <label class="form-label" for="nbPass">Mật mã với nhân viên</label>
                                <input id="nbPass" name="secretPasscode" type="text" class="form-control" maxlength="20" placeholder="VD: TRANGSAO">
                            </div>
                            <div style="display: flex; align-items: flex-end;">
                                <label class="nb-check"><input type="checkbox" name="useProjector" value="1"> Dùng máy chiếu / màn hình</label>
                            </div>
                        </div>
                    </div>
                    <div class="modal-footer">
                        <button type="button" class="btn btn-primary" data-modal-close><i class="fa-solid fa-check"></i> Xong</button>
                    </div>
                </div>
            </div>
        </form>
    </main>
</div>

<script src="${ctx}/assets/js/floor-map.js?v=20261215k"></script>
<script>
(function () {
    const IS_STAFF = ${isStaffPortal ? 'true' : 'false'};
    const CTX = '${ctx}';
    const PORTAL_BASE = '${portalBase}';
    const DEPOSIT_MIN = ${depositMinutes};
    // Quan ly dat ho: dat truoc toi thieu nhu khach online (Tham so he thong min_lead_minutes)
    const MIN_LEAD = Math.max(0, Number('${minLeadMinutes}') || 0);
    // Dich vu can chuan bi truoc (gio) - giong BookingService.leadRequirement o may chu
    const DECOR_LEAD_H = Math.max(0, Number('${decorLeadHours}') || 0);
    const CAKE_CUSTOM_LEAD_H = Math.max(0, Number('${cakeCustomLeadHours}') || 0);
    const CAKE_MOD_LEAD_H = Math.max(0, Number('${cakeModifyLeadHours}') || 0);
    const GIFT_MOD_LEAD_H = Math.max(0, Number('${giftModifyLeadHours}') || 0);
    const el = (id) => document.getElementById(id);
    const pad = (n) => String(n).padStart(2, '0');
    const fmt = (n) => Math.round(n).toLocaleString('vi-VN') + ' đ';
    let lookedUp = IS_STAFF;

    function nowTime() { const d = new Date(); return pad(d.getHours()) + ':' + pad(d.getMinutes()); }

    function servicesTotal() {
        let total = 0;
        document.querySelectorAll('select.js-price').forEach(s => {
            if (s.id === 'nbCake' || s.id === 'nbGift') return; // tinh rieng theo tuy chinh
            const o = s.selectedOptions[0]; if (o && o.value) total += Number(o.dataset.price || 0);
        });
        total += cakeFee() + giftFee();
        document.querySelectorAll('input.js-qty').forEach(i => { total += Number(i.value || 0) * Number(i.dataset.price || 0); });
        return total + photoFee() + swapLines().reduce((s, x) => s + x.fee, 0);
    }
    /** Co banh trong danh muc -> khoa bang phu thu (giong CakeGiftOptions.cakeSizeKey o may chu) */
    function cakeSizes(size) {
        const out = [];
        String(size || '').split(',').forEach(function (p) {
            const s = p.toLowerCase().replace(/ /g, '');
            const k = (s.indexOf('2tầng') >= 0 || s.indexOf('2tang') >= 0) ? '2 tầng' : (['14cm', '16cm', '18cm'].find(function (x) { return s.indexOf(x) >= 0; }) || null);
            if (k && out.indexOf(k) < 0) out.push(k);
        });
        return out;
    }
    function cakeSizeKey(size) { return cakeSizes(size)[0] || null; }
    /** Gia banh = gia mau + chenh lech co (toi thieu 50% gia mau) + phu thu nen (CakeGiftOptions.catalogCakePriceLenient) */
    function cakeFee() {
        const o = selected('nbCake');
        if (!o) return 0;
        const base = Number(o.dataset.price || 0);
        let cake = base;
        const sz = el('nbCakeSize').selectedOptions[0];
        const from = cakeSizeKey(o.dataset.size);
        if (sz && sz.value && from) {
            const fromOpt = el('nbCakeSize').querySelector('option[value="' + from + '"]');
            cake = Math.max(base + Number(sz.dataset.fee || 0) - Number(fromOpt ? fromOpt.dataset.fee || 0 : 0), base * 0.5);
        }
        const cd = el('nbCandle').selectedOptions[0];
        return Math.round(cake + (cd ? Number(cd.dataset.fee || 0) : 0));
    }
    /** Gia hoa / qua = gia mau x he so co (chi hoa), lam tron 1.000d (CakeGiftOptions.giftPrice) */
    function giftFee() {
        const o = selected('nbGift');
        if (!o) return 0;
        const base = Number(o.dataset.price || 0);
        const gs = el('nbGiftSize').selectedOptions[0];
        const factor = gs && !el('nbGiftSize').disabled ? Number(gs.dataset.factor || 1) : 1;
        return factor === 1 ? base : Math.round(base * factor / 1000) * 1000;
    }
    /** Hien o tuy chinh khi da chon banh / hoa; khoa o doi co khi mau khong doi co duoc */
    function syncCakeGiftOpts() {
        const cake = selected('nbCake');
        el('nbCakeOpts').style.display = cake ? '' : 'none';
        if (cake) {
            const allowed = cakeSizes(cake.dataset.size);
            const key = allowed.length > 1;
            el('nbCakeSize').disabled = !key;
            Array.from(el('nbCakeSize').options).forEach(function (o) { if (o.value) { o.disabled = allowed.indexOf(o.value) < 0; o.hidden = o.disabled; } });
            if (el('nbCakeSize').value && allowed.indexOf(el('nbCakeSize').value) < 0) el('nbCakeSize').value = '';
            el('nbCakeSize').options[0].textContent = 'Giữ cỡ mẫu (' + (cake.dataset.size || '?') + ')';
            el('nbCakeFlavor').options[0].textContent = 'Giữ vị mẫu (' + (cake.dataset.flavor || '?') + ')';
            el('nbCakeNote').textContent = key
                ? 'Đổi cỡ thì cộng / trừ chênh lệch (tối thiểu 50% giá mẫu); đổi vị, màu kem miễn phí.'
                : 'Mẫu bánh này chỉ có 1 cỡ. Đổi vị, màu kem miễn phí.';
        }
        const gift = selected('nbGift');
        el('nbGiftOpts').style.display = gift ? '' : 'none';
        if (gift) {
            const cat = (gift.dataset.category || '').toUpperCase();
            const resizable = cat === 'FLOWER_BOUQUET' || cat === 'ROSE_BOX';
            if (el('nbGiftSize').closest('div')) el('nbGiftSize').closest('div').style.display = resizable ? '' : 'none';
            el('nbGiftSize').disabled = !resizable;
            if (!resizable) el('nbGiftSize').selectedIndex = 0;
            el('nbGiftNote').textContent = resizable
                ? 'Cỡ Lớn +30%, Đặc biệt +60%. Đổi tông màu, yêu cầu thêm miễn phí.'
                : 'Sản phẩm này không đổi được cỡ (chỉ bó hoa / hộp hoa hồng). Đổi tông màu, yêu cầu thêm miễn phí.';
        }
    }
    /** Ghi chu tuy chinh banh / hoa cho khung Tam tinh */
    function cakeGiftNote(isCake) {
        const parts = [];
        const pick = (id) => { const s = el(id); const o = s && !s.disabled && s.selectedOptions[0]; return o && o.value ? o.textContent.trim() : ''; };
        if (isCake) {
            if (pick('nbCakeSize')) parts.push('cỡ ' + el('nbCakeSize').value);
            if (pick('nbCakeFlavor')) parts.push('vị ' + pick('nbCakeFlavor'));
            if (val('nbCakeColor')) parts.push('kem ' + val('nbCakeColor'));
            if (el('nbCandle').value && el('nbCandle').value !== 'Không dùng nến') parts.push(el('nbCandle').value);
            if (val('nbCakeTime')) parts.push('mang ra lúc ' + val('nbCakeTime'));
            if (val('nbCakeReq')) parts.push(val('nbCakeReq'));
        } else {
            if (el('nbGiftSize').value && el('nbGiftSize').value !== 'Tiêu chuẩn' && !el('nbGiftSize').disabled) parts.push('cỡ ' + el('nbGiftSize').value);
            if (val('nbGiftTone')) parts.push('tông ' + val('nbGiftTone'));
            if (val('nbGiftTime')) parts.push('trao lúc ' + val('nbGiftTime'));
            if (val('nbGiftReq')) parts.push(val('nbGiftReq'));
        }
        return parts.join(' · ');
    }
    /** Cac lan doi mon cua combo dang chon: [{text, fee}] (phu thu = chenh lech/phan x so phan, re hon thi 0) */
    function swapLines() {
        const out = [];
        document.querySelectorAll('select.nb-swap:not([disabled])').forEach(s => {
            const o = s.selectedOptions[0];
            if (!o || !o.value) return;
            const total = Number(s.dataset.qty || 1);
            const qs = document.querySelector('select.nb-swap-qty[data-for="' + s.name + '"]');
            const qty = qs && !qs.disabled ? Number(qs.value) : total;
            out.push({ text: 'Đổi ' + o.dataset.orig + ' → ' + o.dataset.name
                             + (total > 1 ? ' (' + qty + '/' + total + ' phần)' : ''),
                       fee: Number(o.dataset.surcharge || 0) * qty });
        });
        return out;
    }
    /** Chi hien (va chi gui len) o doi mon cua combo dang chon */
    function syncSwapBoxes() {
        const cid = el('nbCombo') ? el('nbCombo').value : '';
        document.querySelectorAll('#nbComboCards .nb-combo-card').forEach(card => {
            card.classList.toggle('is-picked', (card.dataset.comboPick || '') === cid);
        });
        document.querySelectorAll('.nb-swap-box').forEach(box => {
            const on = box.dataset.swapCombo === cid;
            box.style.display = on ? '' : 'none';
            box.querySelectorAll('select.nb-swap').forEach(s => { s.disabled = !on; if (!on) s.value = ''; });
        });
        // O "so phan doi": chi hien / gui len khi mon do dang duoc doi
        document.querySelectorAll('select.nb-swap-qty').forEach(q => {
            const s = document.querySelector('select[name="' + q.dataset.for + '"]');
            const on = !!(s && !s.disabled && s.value);
            q.disabled = !on;
            q.style.display = on ? '' : 'none';
            if (!on) q.selectedIndex = 0;
        });
    }
    document.querySelectorAll('#nbComboCards .nb-combo-card').forEach(card => {
        card.addEventListener('click', () => {
            if (!el('nbCombo')) return;
            el('nbCombo').value = card.dataset.comboPick || '';
            el('nbCombo').dispatchEvent(new Event('change', { bubbles: true }));
        });
    });
    /** Phi chup / quay: cung cong thuc voi SurpriseDAO.resolvePhotoServiceFee o may chu */
    function photoFee() {
        const type = el('nbPhoto') ? el('nbPhoto').value : '';
        const dur = el('nbPhotoDur') ? (Number(el('nbPhotoDur').value) || 30) : 30;
        const o = el('nbPhoto') ? el('nbPhoto').selectedOptions[0] : null;
        if (!type || !o) return 0;
        // Gia goi cho so phut dau + moi block 30 phut them (le phut tinh tron 1 block) - giong SurpriseDAO.resolvePhotoServiceFee
        const blocks = Math.ceil(Math.max(0, dur - Number(o.dataset.included || 0)) / 30);
        return Number(o.dataset.base || 0) + blocks * Number(o.dataset.extra || 0);
    }
    function hasServices() {
        let any = false;
        document.querySelectorAll('select.js-price').forEach(s => { if (s.value) any = true; });
        document.querySelectorAll('input.js-qty').forEach(i => { if (Number(i.value) > 0) any = true; });
        if (val('nbSong') || val('nbVideo') || (el('nbPhoto') && el('nbPhoto').value)) any = true;
        return any;
    }
    const DEPOSIT_PCT = Number('${depositPercent != null ? depositPercent : 30}') || 0;
    const val = (id) => { const e = el(id); return e ? String(e.value || '').trim() : ''; };
    /** Ten muc trong option: bo phan " · gia" phia sau */
    const optName = (o) => (o.textContent || '').split(' · ')[0].trim();

    function infoRow(k, v) { return v ? '<div><span class="k">' + k + '</span><span class="v">' + esc(v) + '</span></div>' : ''; }
    function line(name, price, note) {
        return '<div class="nb-line"><span class="nm">' + esc(name) + (note ? '<small>' + esc(note) + '</small>' : '') + '</span>'
            + '<span class="pr">' + (price > 0 ? fmt(price) : 'Miễn phí') + '</span></div>';
    }
    function selected(id) { const s = el(id); const o = s && s.selectedOptions[0]; return o && o.value ? o : null; }

    /** Hien day du thong tin dat ban + tung mon / dich vu da chon trong khung Tam tinh */
    function renderSummary(tableFee) {
        // Thong tin don
        const d = val('nbDate');
        const dateLabel = d ? d.split('-').reverse().join('/') : '';
        const durEl = el('nbDuration');
        const dur = !durEl ? '' : (durEl.selectedOptions ? (durEl.selectedOptions[0] ? durEl.selectedOptions[0].textContent.trim() : '')
            : (durEl.value ? Number(durEl.value) + ' giờ' : '')); // dat tai quay: input an
        if (IS_STAFF && el('nbArriveAt')) el('nbArriveAt').textContent = nowTime();
        el('nbSumInfo').innerHTML =
              infoRow('Khách', [val('nbName'), val('nbPhone')].filter(Boolean).join(' · ') || 'Chưa nhập')
            + infoRow('Email', val('nbEmail'))
            + infoRow('Thời gian', IS_STAFF ? 'Hôm nay, vào bàn lúc ' + nowTime() : ((dateLabel || 'Chưa chọn ngày') + (val('nbTime') ? ' lúc ' + val('nbTime') : '')))
            + infoRow('Số người', val('nbGuests') ? val('nbGuests') + ' người' : '')
            + infoRow('Dùng bữa', dur);

        // Tung muc
        let html = '';
        const t = selected('nbTable');
        const extras = checkedExtras();
        const extraFee = extras.reduce((s, x) => s + Number(x.dataset.surcharge || 0), 0);
        if (t) html += line(optName(t), tableFee - extraFee, 'Phụ thu bàn');
        extras.forEach(x => { html += line('Bàn ghép ' + x.dataset.label, Number(x.dataset.surcharge || 0), 'Phụ thu bàn ghép'); });
        const combo = selected('nbCombo');
        if (combo) html += line('Combo: ' + optName(combo), Number(combo.dataset.price || 0));
        swapLines().forEach(x => { html += line(x.text, x.fee, x.fee > 0 ? 'Phụ thu đổi món' : 'Không phụ thu'); });
        document.querySelectorAll('input.js-qty').forEach(i => {
            const q = Number(i.value || 0);
            if (q > 0) {
                const row = i.closest('.nb-menu-row');
                const unit = Number(i.dataset.price || 0);
                html += line((row ? row.dataset.name : 'Món') + ' × ' + q, unit * q, q > 1 ? fmt(unit) + ' / phần' : '');
            }
        });
        const theme = selected('nbTheme');
        if (theme) html += line('Chủ đề: ' + optName(theme), Number(theme.dataset.price || 0));
        const style = selected('nbStyle');
        if (style) html += line('Bày trí bàn: ' + optName(style), Number(style.dataset.price || 0));
        const cake = selected('nbCake');
        if (cake) {
            const txt = (document.querySelector('[name="cakeWrittenText"]') || {}).value;
            const cNote = [txt && txt.trim() ? 'Chữ trên bánh: “' + txt.trim() + '”' : '', cakeGiftNote(true)].filter(Boolean).join(' · ');
            html += line('Bánh: ' + optName(cake), cakeFee(), cNote);
        }
        const gift = selected('nbGift');
        if (gift) {
            const msg = (document.querySelector('[name="giftCardMessage"]') || {}).value;
            const gNote = [msg && msg.trim() ? 'Thiệp: “' + msg.trim() + '”' : '', cakeGiftNote(false)].filter(Boolean).join(' · ');
            html += line('Hoa / quà: ' + optName(gift), giftFee(), gNote);
        }
        const script = selected('nbScript');
        const surpriseNote = [
            val('nbSong') ? 'Nhạc: ' + val('nbSong') + (val('nbArtist') ? ' – ' + val('nbArtist') : '') : '',
            val('nbPlayTime') ? 'lúc ' + val('nbPlayTime') : '',
            document.querySelector('[name="useProjector"]:checked') ? 'máy chiếu' : '',
            val('nbPass') ? 'mật mã ' + val('nbPass') : ''
        ].filter(Boolean).join(' · ');
        if (script) html += line('Kịch bản bất ngờ: ' + optName(script), Number(script.dataset.price || 0), surpriseNote);
        else if (surpriseNote) html += line('Yêu cầu bất ngờ', 0, surpriseNote);
        const photo = selected('nbPhoto');
        if (photo) html += line(optName(photo).split(' (')[0] + ' · ' + val('nbPhotoDur') + ' phút', photoFee());
        // Goi y cac buoc cua kich ban da chon
        const stepsBox = el('nbScriptSteps');
        if (stepsBox) {
            const steps = script ? (script.dataset.steps || '') : '';
            stepsBox.hidden = !steps;
            stepsBox.innerHTML = steps ? '<strong>' + esc(script.dataset.type || 'Các bước') + ':</strong><br>' + esc(steps).replace(/\n/g, '<br>') : '';
        }

        const allergy = (document.querySelector('[name="foodAllergies"]') || {}).value;
        const notes = val('nbNotes');
        if (allergy && allergy.trim()) html += '<div class="nb-line"><span class="nm"><small>Lưu ý cho bếp</small>' + esc(allergy.trim()) + '</span></div>';
        if (notes) html += '<div class="nb-line"><span class="nm"><small>Ghi chú</small>' + esc(notes) + '</span></div>';

        el('nbSumLines').innerHTML = html || '<div class="nb-sum-empty">Chưa chọn bàn hay dịch vụ nào.</div>';

        // Cap nhat tom tat tren 3 the Dich vu
        var dishCount = 0;
        document.querySelectorAll('input.js-qty').forEach(function (i) { if (Number(i.value || 0) > 0) dishCount += Number(i.value || 0); });
        var menuParts = [];
        if (combo) menuParts.push(optName(combo));
        if (dishCount > 0) menuParts.push(dishCount + ' món thêm');
        var mb = el('nbMenuBadge');
        if (mb) {
            mb.textContent = menuParts.length ? menuParts.join(' · ') : 'Chưa chọn món hoặc combo';
            mb.classList.toggle('has-val', menuParts.length > 0);
        }
        var decorParts = [];
        if (theme) decorParts.push(optName(theme));
        if (style) decorParts.push(optName(style));
        var db = el('nbDecorBadge');
        if (db) {
            db.textContent = decorParts.length ? decorParts.join(' · ') : 'Chưa chọn chủ đề / kiểu bàn';
            db.classList.toggle('has-val', decorParts.length > 0);
        }
        var cb = el('nbCakeBadge');
        if (cb) {
            cb.textContent = cake ? optName(cake) : 'Chưa chọn bánh';
            cb.classList.toggle('has-val', !!cake);
        }
        var gb = el('nbGiftBadge');
        if (gb) {
            gb.textContent = gift ? optName(gift) : 'Chưa chọn hoa / quà';
            gb.classList.toggle('has-val', !!gift);
        }
        var surParts = [];
        if (script) surParts.push(optName(script));
        if (photo) surParts.push(optName(photo).split(' (')[0]);
        if (val('nbSong')) surParts.push('Nhạc: ' + val('nbSong'));
        var sb = el('nbSurpriseBadge');
        if (sb) {
            sb.textContent = surParts.length ? surParts.join(' · ') : 'Chưa chọn kịch bản bất ngờ';
            sb.classList.toggle('has-val', surParts.length > 0);
        }
        // Mo ta tren the chi hien 2 dong (cac the thang hang) -> re chuot xem du noi dung da chon
        ['nbMenuBadge', 'nbDecorBadge', 'nbCakeBadge', 'nbGiftBadge', 'nbSurpriseBadge'].forEach(function (id) {
            var b = el(id);
            if (b) b.title = b.textContent;
        });
    }

    const FREE_STAY_HOURS = Number('${freeStayHours}') || 2;
    const EXTRA_HOUR_FEE = 0;
    function nbHours() { return el('nbDuration') ? (Number(el('nbDuration').value) || 2) : 2; }
    function nbOvertime() { return false; }
    function nbOvertimeFee() { return 0; }
    function nbDurLabel(h) { const w = Math.floor(h), m = Math.round((h - w) * 60); return (w ? w + ' giờ' : '') + (m ? (w ? ' ' : '') + m + ' phút' : ''); }
    function nbRenderDuration() {
        const sel = el('nbDuration'), note = el('nbDurationNote');
        if (!sel || !sel.options) return; // dat tai quay: nbDuration la input an, khong co options
        Array.from(sel.options).forEach(o => { const h = Number(o.value); o.textContent = nbDurLabel(h); });
        if (!note) return;
        note.className = 'bk-duration-note';
        note.innerHTML = '<i class="fa-regular fa-clock"></i> Thời lượng ngồi tối đa ${maxStayHours} giờ · không phụ phí giờ.';
    }

    function recalc() {
        const t = el('nbTable').selectedOptions[0];
        nbRenderDuration();
        const tableFee = (t ? Number(t.dataset.surcharge || 0) : 0)
            + checkedExtras().reduce((s, x) => s + Number(x.dataset.surcharge || 0), 0);
        const svc = servicesTotal();
        const total = tableFee + svc;
        renderSummary(tableFee);
        el('sumTotal').textContent = fmt(total);
        const tableSurcharge = tableFee;
        const depositReasons = [];
        if (hasServices()) depositReasons.push('có chọn dịch vụ');
        if (tableSurcharge > 0) depositReasons.push('bàn có phụ thu ' + fmt(tableSurcharge));
        const needDeposit = !IS_STAFF && depositReasons.length > 0 && DEPOSIT_PCT > 0;
        el('nbSumDepositRow').style.display = needDeposit ? '' : 'none';
        el('sumDeposit').textContent = fmt(total * DEPOSIT_PCT / 100);
        const notice = el('nbDepositNotice');
        if (IS_STAFF) {
            notice.style.display = '';
            notice.className = 'alert alert-info mt-2 mb-2';
            notice.textContent = 'Đặt tại quầy: không cần cọc, khách vào bàn ngay và thanh toán sau khi dùng bữa.';
            return;
        }
        if (depositReasons.length > 0) {
            notice.style.display = '';
            notice.className = 'alert alert-warning mt-2 mb-2';
            const why = depositReasons.join(', ');
            notice.textContent = why.charAt(0).toUpperCase() + why.slice(1) + ' nên cần đặt cọc. Khách có ' + DEPOSIT_MIN
                + ' phút để chuyển khoản QR (gửi link qua email). Nếu khách đang ở quán, chọn "Không cần cọc".';
            el('nbSubmitLabel').textContent = 'Đặt bàn & chuyển khoản cọc';
            el('nbSubmitNoDeposit').style.display = '';
        } else {
            notice.style.display = 'none';
            notice.textContent = '';
            el('nbSubmitLabel').textContent = 'Đặt bàn & xác nhận';
            el('nbSubmitNoDeposit').style.display = 'none';
        }
    }

    // Mo tu So do ban: chon san ban da bam
    const PREFILL_TABLE = new URLSearchParams(location.search).get('tableId');

    function todayStr() { const t = new Date(); return t.getFullYear() + '-' + pad(t.getMonth() + 1) + '-' + pad(t.getDate()); }
    /** Gio den mac dinh khi Quan ly dat ho: moc 5 phut ke tiep sau hien tai. */
    function nextTime() {
        const d = new Date(); let m = d.getHours() * 60 + d.getMinutes() + Math.max(5, MIN_LEAD);
        m = Math.ceil(m / 5) * 5;
        if (m >= 1440) return '23:59';
        return pad(Math.floor(m / 60)) + ':' + pad(m % 60);
    }
    /** Quan ly dat ho: ngay / gio den da qua thi khong cho chon ban (quay vang lai luon vao ban ngay luc nay). */
    function arrivalIssue() {
        if (IS_STAFF) return '';
        const d = el('nbDate').value, t = el('nbTime').value;
        if (!d || !t) return 'Chọn ngày và giờ đến để xem bàn trống.';
        if (d < todayStr()) return 'Ngày đã chọn đã qua.';
        if (d === todayStr() && t <= nowTime()) return 'Giờ đến ' + t + ' đã qua. Vui lòng chọn giờ sau ' + nowTime() + '.';
        const lead = requiredLead();
        if (lead.minutes > 0) {
            const at = new Date(d + 'T' + t);
            const e = new Date(); e.setSeconds(0, 0);
            e.setMinutes(e.getMinutes() + lead.minutes);
            if (at < e) {
                const mod = e.getMinutes() % 5;
                if (mod) e.setMinutes(e.getMinutes() + 5 - mod);
                const eIso = e.getFullYear() + '-' + pad(e.getMonth() + 1) + '-' + pad(e.getDate());
                const when = pad(e.getHours()) + ':' + pad(e.getMinutes())
                    + (eIso === todayStr() ? ' hôm nay' : ' ngày ' + pad(e.getDate()) + '/' + pad(e.getMonth() + 1));
                return (lead.reason ? lead.reason + ' cần đặt trước giờ đến ít nhất ' + leadLabel(lead.minutes) + '.'
                        : 'Vui lòng đặt trước ít nhất ' + leadLabel(lead.minutes) + '.')
                    + ' Giờ đến sớm nhất có thể chọn là ' + when + ' (hoặc bỏ / giữ nguyên mẫu dịch vụ đó).';
            }
        }
        return '';
    }

    function leadLabel(m) {
        return m < 60 ? m + ' phút' : Math.floor(m / 60) + ' giờ' + (m % 60 ? ' ' + (m % 60) + ' phút' : '');
    }
    /** Thoi gian dat truoc toi thieu theo dich vu dang chon = lau nhat trong: quy dinh chung, trang tri, banh, hoa/qua. */
    /** Quan ly tich "Khach dang tren duong toi" -> bo moc dat truoc chung (chi con thoi gian chuan bi dich vu). */
    function arriveSoon() { return !!(el('nbArriveSoon') && el('nbArriveSoon').checked); }
    function requiredLead() {
        let best = arriveSoon() ? 0 : MIN_LEAD, reason = '';
        const filled = (id) => { const x = el(id); return !!(x && !x.disabled && x.value && x.value.trim()); };
        if ((filled('nbTheme') || filled('nbStyle')) && DECOR_LEAD_H * 60 > best) {
            best = DECOR_LEAD_H * 60; reason = 'Đơn có trang trí';
        }
        const ck = el('nbCake') && el('nbCake').value ? el('nbCake').selectedOptions[0] : null;
        if (ck) {
            const custom = (ck.dataset.category || '').toUpperCase() === 'CUSTOM';
            const sz = el('nbCakeSize'), fl = el('nbCakeFlavor');
            const modified = (sz && !sz.disabled && sz.value && sz.value !== cakeSizeKey(ck.dataset.size))
                || (fl && !fl.disabled && fl.value && fl.value.toLowerCase() !== (ck.dataset.flavor || '').toLowerCase())
                || filled('nbCakeColor') || filled('nbCakeReq');
            const m = custom ? CAKE_CUSTOM_LEAD_H * 60 : (modified ? CAKE_MOD_LEAD_H * 60 : 0);
            if (m > best) { best = m; reason = custom ? 'Bánh thiết kế riêng' : 'Bánh có chỉnh sửa (cỡ / vị / màu kem / yêu cầu riêng)'; }
        }
        if (el('nbGift') && el('nbGift').value) {
            const gs = el('nbGiftSize');
            const modified = (gs && !gs.disabled && gs.value && gs.value !== 'Tiêu chuẩn') || filled('nbGiftTone') || filled('nbGiftReq');
            if (modified && GIFT_MOD_LEAD_H * 60 > best) { best = GIFT_MOD_LEAD_H * 60; reason = 'Hoa / quà có chỉnh sửa (cỡ / tông màu / yêu cầu riêng)'; }
        }
        return { minutes: best, reason: reason };
    }
    /** Cap nhat dong nhac duoi o gio den theo dich vu dang chon; gio dang chon khong con hop le -> tai lai ban. */
    let lastLeadKey = '';
    function syncLeadHint() {
        const box = el('nbLeadHint');
        if (!box || IS_STAFF) return;
        const lead = requiredLead();
        const key = lead.minutes + '|' + lead.reason + '|' + arriveSoon();
        if (key === lastLeadKey) return;
        lastLeadKey = key;
        el('nbTime').dataset.lead = String(Math.max(1, lead.minutes));
        box.textContent = lead.reason
            ? lead.reason + ': đặt trước ít nhất ' + leadLabel(lead.minutes) + ' để nhà hàng kịp chuẩn bị.'
            : (arriveSoon() ? 'Khách đang trên đường tới: giữ bàn từ giờ đến đã chọn (sau thời điểm hiện tại).'
                : 'Đặt trước ít nhất ' + leadLabel(lead.minutes) + ' như khách đặt online.');
        box.style.color = lead.reason ? '#9A3412' : '';
        if (el('nbTable').value && arrivalIssue()) loadTables();
    }

    // ---- Doan dong hon ban lon nhat con trong: chon 1 ban chinh + tich them ban ghep cung tang ----
    let lastTables = [];
    let needMerge = false;
    let noFreeTable = false;
    /** Dat nhanh tai quay + het ban: hien nut sang hang cho, link mang theo ten / SDT / so khach dang nhap */
    function syncWaitBox() {
        const box = el('nbWaitBox');
        if (!box) return;
        box.style.display = IS_STAFF && noFreeTable ? '' : 'none';
        const q = [];
        if (val('nbName')) q.push('name=' + encodeURIComponent(val('nbName')));
        if (val('nbPhone')) q.push('phone=' + encodeURIComponent(val('nbPhone')));
        if (val('nbGuests')) q.push('guests=' + encodeURIComponent(val('nbGuests')));
        el('nbWaitLink').href = '${ctx}${portalBase}/waitlist' + (q.length ? '?' + q.join('&') : '') + '#wlName';
    }
    function checkedExtras() { return Array.from(document.querySelectorAll('#nbExtraList input[name="extraTableIds"]:checked')); }
    function guestsNow() { return Number(el('nbGuests').value || 1); }
    function onlyDigits(s) { return String(s || '').replace(/\D/g, ''); }
    function walkInQueueIssue() {
        const items = Array.from(document.querySelectorAll('#nbQueue .nb-queue-item'));
        if (!items.length || (el('nbWaitOverride') && el('nbWaitOverride').checked)) return '';
        const phone = onlyDigits(el('nbPhone').value);
        if (phone && items.some(x => onlyDigits(x.dataset.phone) === phone)) return ''; // chinh khach nay dang cam so
        const seats = seatsNow();
        const fit = items.filter(x => !seats || Number(x.dataset.guests) <= seats);
        if (!fit.length) return '';
        return 'Đang có ' + fit.length + ' khách trong hàng chờ vừa bàn này ('
            + fit.slice(0, 3).map(x => x.dataset.code + ' · ' + x.dataset.guests + ' khách · chờ ' + x.dataset.wait + ' phút').join(', ')
            + (fit.length > 3 ? ', ...' : '') + '). Khách vãng lai đến sau cần lấy số chờ sau họ: bấm "Cấp số chờ cho khách này". '
            + 'Nếu có lý do xếp ngay (khách đang chờ đồng ý, bàn không hợp với họ...), tích "Vẫn xếp bàn ngay" rồi đặt lại.';
    }
    if (el('nbToWaitlist')) {
        el('nbToWaitlist').addEventListener('click', function () {
            // Mang ten / SDT / so khach sang trang Hang cho (khong dua thong tin khach len URL)
            try {
                sessionStorage.setItem('wlPrefill', JSON.stringify({
                    name: el('nbName').value.trim(), phone: el('nbPhone').value.replace(/\s+/g, ''), guests: guestsNow()
                }));
            } catch (err) { /* bo qua */ }
            location.href = '${ctx}${portalBase}/waitlist';
        });
    }
    function seatsNow() {
        const t = selected('nbTable');
        return (t ? Number(t.dataset.cap || 0) : 0) + checkedExtras().reduce((s, x) => s + Number(x.dataset.cap || 0), 0);
    }
    function renderExtraSeats() {
        const box = el('nbExtraSeats');
        if (!box) return;
        const seats = seatsNow(), guests = guestsNow();
        box.className = 'nb-extra-seats ' + (seats >= guests ? 'ok' : 'short');
        box.textContent = seats >= guests ? ('Đủ chỗ: ' + seats + ' ghế / ' + guests + ' khách')
            : ('Còn thiếu ' + (guests - seats) + ' chỗ (' + seats + '/' + guests + ')');
    }
    function renderExtras() {
        const box = el('nbExtraBox'), list = el('nbExtraList');
        const main = selected('nbTable');
        if (!needMerge || !main) { box.style.display = 'none'; list.innerHTML = ''; return; }
        const keep = new Set(checkedExtras().map(x => x.value));
        const floor = main.dataset.floorNum;
        const cands = lastTables.filter(t => !t.locked && String(t.tableId) !== main.value && String(t.floorNumber) === floor);
        box.style.display = '';
        list.innerHTML = cands.length ? '' : '<div class="text-muted" style="font-size: 0.82rem;">Tầng này không còn bàn trống nào khác để ghép. Chọn bàn chính ở tầng khác.</div>';
        cands.forEach(t => {
            const lab = document.createElement('label');
            lab.className = 'nb-extra-item';
            lab.innerHTML = '<input type="checkbox" name="extraTableIds" value="' + t.tableId + '"'
                + ' data-cap="' + (Number(t.capacity) || 0) + '" data-surcharge="' + (Number(t.surcharge) || 0) + '"'
                + ' data-label="' + esc(t.tableNumber) + '"' + (keep.has(String(t.tableId)) ? ' checked' : '') + '>'
                + '<span>Bàn ' + esc(t.tableNumber) + ' · ' + (Number(t.capacity) || 0) + ' chỗ'
                + (Number(t.surcharge) > 0 ? ' · +' + fmt(Number(t.surcharge)) : '') + '</span>';
            list.appendChild(lab);
        });
        renderExtraSeats();
    }

    // ---- So do ban (luoi ban + dong thoi gian) de chon ban: du lieu tu ?floorMap=1, chon ban -> o "Ban" ben tren ----
    let nbMap = null;
    let nbMapKey = '';
    let pendingMapTable = null;
    function mapHint(msg) {
        if (typeof App !== 'undefined' && App.toast) App.toast(msg, 'warning'); else el('nbTableHint').textContent = msg;
    }
    function pickTableFromMap(t) {
        const sel = el('nbTable');
        const opt = Array.from(sel.options).find(o => o.value === String(t.tableId));
        if (!opt) { mapHint('Bàn ' + t.tableNumber + ' không có trong danh sách bàn của giờ đã chọn.'); return false; }
        if (opt.disabled) {
            mapHint('Bàn ' + t.tableNumber + ' không nhận được: ' + (opt.textContent.indexOf('không đủ chỗ') >= 0 ? 'không đủ chỗ cho số khách.' : (opt.textContent.indexOf('đang dọn') >= 0 ? opt.textContent.split(' · ').pop() + '.' : 'đã có khách / đơn trong khung giờ này.')));
            return false;
        }
        sel.value = String(t.tableId);
        sel.dispatchEvent(new Event('change'));
        return true;
    }
    async function loadFloorMap() {
        const box = el('nbFloorMap');
        if (!box || typeof LiveFloorMap === 'undefined') return;
        const date = el('nbDate').value;
        const time = IS_STAFF ? '' : el('nbTime').value;
        if (!date) return;
        const key = date + '|' + time;
        if (key !== nbMapKey || !nbMap) {
            nbMapKey = key;
            try {
                const res = await fetch(location.pathname + '?floorMap=1&date=' + encodeURIComponent(date)
                    + (time ? '&time=' + encodeURIComponent(time) : ''), { headers: { 'Accept': 'application/json' } });
                const data = await res.json();
                if (key !== nbMapKey) return; // da doi ngay / gio trong luc tai
                if (nbMap) nbMap.update(data);
                else {
                    box.innerHTML = '';
                    nbMap = LiveFloorMap.render(box, data, {
                        staffMode: true,
                        compactToolbar: true,
                        ctx: CTX,
                        mapDate: data.mapDate,
                        mapTime: data.mapTime,
                        isToday: data.isToday,
                        guestCount: Number(el('nbGuests').value || 1),
                        selectedTableId: el('nbTable').value,
                        onTableClick: function (t) { return pickTableFromMap(t); },
                        onSlotClick: function (t, d, hhmm) {
                            if (IS_STAFF) { pickTableFromMap(t); return; } // dat tai quay: giu gio hien tai
                            if (d && d < el('nbDate').min) { mapHint('Không đặt được cho ngày đã qua.'); return; }
                            pendingMapTable = t;
                            if (d) el('nbDate').value = d;
                            el('nbTime').value = hhmm;
                            el('nbTime').dispatchEvent(new Event('input'));
                            loadTables();
                        }
                    });
                }
            } catch (e) {
                box.innerHTML = '<div class="text-muted" style="padding: 12px; font-size: 0.82rem;">Không tải được sơ đồ bàn.</div>';
                nbMap = null;
                return;
            }
        }
        if (nbMap) {
            nbMap.setGuestCount(Number(el('nbGuests').value || 1));
            nbMap.select(el('nbTable').value);
        }
    }

    async function loadTables() {
        const sel = el('nbTable');
        const date = el('nbDate').value;
        const time = IS_STAFF ? nowTime() : el('nbTime').value;
        if (IS_STAFF) el('nbTime').value = time;
        const guests = Number(el('nbGuests').value || 1);
        const issue = arrivalIssue();
        if (issue) {
            sel.innerHTML = '<option value="" data-surcharge="0">-- Chọn bàn --</option>';
            el('nbTableHint').textContent = issue;
            recalc();
            loadFloorMap();
            return;
        }
        if (!date || !time) { recalc(); loadFloorMap(); return; }
        try {
            const res = await fetch(CTX + '/api/tables/availability?bookingDate=' + encodeURIComponent(date)
                + (IS_STAFF ? '&counter=1' : (arriveSoon() ? '' : '&online=1')) + '&arrivalTime=' + encodeURIComponent(time)
                + '&durationHours=' + encodeURIComponent(el('nbDuration') ? el('nbDuration').value : ''));
            const json = await res.json();
            const prev = sel.value;
            sel.innerHTML = '<option value="" data-surcharge="0">-- Chọn bàn --</option>';
            if (!json.success) { el('nbTableHint').textContent = json.message || 'Không tải được bàn.'; recalc(); return; }
            let free = 0;
            // Dat tai quay (vao an ngay): ban vua thanh toan dang don 15 phut thi chua xep duoc
            const cleanMin = t => IS_STAFF && t.cleaningUntilMs > Date.now() ? Math.ceil((t.cleaningUntilMs - Date.now()) / 60000) : 0;
            lastTables = (json.data.tables || []).map(t => Object.assign({}, t, {
                cleaning: cleanMin(t),
                locked: t.currentSlotStatus === 'BOOKED' || t.currentSlotStatus === 'BLOCKED' || t.status !== 'AVAILABLE' || cleanMin(t) > 0
            }));
            const maxCap = lastTables.filter(t => !t.locked).reduce((m, t) => Math.max(m, Number(t.capacity) || 0), 0);
            // Khong con ban nao du cho ca doan -> cho chon ban nho lam ban chinh roi ghep them ban cung tang
            needMerge = maxCap > 0 && guests > maxCap;
            // Goi y ban vua nhat: ban trong nho nhat van du cho (it lang phi cho ngoi nhat)
            const bestFit = lastTables.filter(t => !t.locked && Number(t.capacity) >= guests)
                .sort((a, b) => Number(a.capacity) - Number(b.capacity) || Number(a.surcharge || 0) - Number(b.surcharge || 0))[0];
            lastTables.forEach(t => {
                const locked = t.locked;
                const small = Number(t.capacity) < guests;
                const opt = document.createElement('option');
                opt.value = t.tableId;
                opt.dataset.surcharge = t.surcharge || 0;
                opt.dataset.cap = Number(t.capacity) || 0;
                opt.dataset.floorNum = t.floorNumber;
                opt.dataset.floor = t.floorName || ('Tầng ' + (t.floorNumber || 1));
                opt.dataset.area = t.areaName || 'Khu vực chung';
                opt.disabled = locked || (small && !needMerge);
                opt.textContent = 'Bàn ' + t.tableNumber + ' (' + (t.capacity || 0) + ' chỗ)'
                    + (locked ? (t.cleaning ? ' · đang dọn, còn ' + t.cleaning + ' phút' : ' · đã có khách') : (small ? (needMerge ? ' · cần ghép' : ' · chưa đủ chỗ') : ''))
                    + (bestFit && t.tableId === bestFit.tableId ? '  ★ Gợi ý' : '');
                if (!opt.disabled) free++;
                if (!opt.disabled && (String(t.tableId) === prev || (!prev && String(t.tableId) === PREFILL_TABLE))) opt.selected = true;
                else if (!opt.disabled && !prev && !PREFILL_TABLE && bestFit && t.tableId === bestFit.tableId) opt.selected = true;
                sel.appendChild(opt);
            });
            el('nbTableHint').textContent = needMerge
                ? ('Đoàn ' + guests + ' người đông hơn bàn lớn nhất còn trống (' + maxCap + ' chỗ). Chọn 1 bàn chính rồi tích thêm bàn ghép cùng tầng bên dưới cho đủ chỗ.')
                : (free > 0 ? ('Còn ' + free + ' bàn phù hợp.' + (bestFit ? ' Gợi ý bàn ' + bestFit.tableNumber + ' (' + bestFit.capacity + ' chỗ) vừa với ' + guests + ' khách.' : '')) : 'Không còn bàn phù hợp.');
            noFreeTable = free === 0;
            syncWaitBox();
        } catch (e) {
            lastTables = []; needMerge = false;
        }
        if (pendingMapTable) { const pt = pendingMapTable; pendingMapTable = null; pickTableFromMap(pt); }
        renderExtras();
        recalc();
        loadFloorMap();
    }

    let lastLookup = '';
    let lookupTimer = null;
    let suggestTimer = null;
    let suggestItems = [];
    let suggestIndex = -1;
    const looksComplete = (q) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(q) || /^0\d{9}$/.test(q.replace(/[\s.]/g, ''));
    const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

    // ---- Kiem tra SDT / email khach: da co tai khoan web chua, co dang giu don chua hoan tat khong ----
    let accountCheck = null;
    let accountTimer = null;
    let accountSeq = 0;
    function renderAccount(d) {
        const box = el('nbAccountMsg');
        if (!box) return;
        box.hidden = false;
        let cls = 'nb-account-msg', html;
        if (d && d.staffAccount) {
            cls += ' block';
            html = 'Số điện thoại / email này thuộc <strong>tài khoản nhân viên</strong>, vui lòng dùng thông tin khác của khách.';
        } else if (d && d.openBooking) {
            const ob = d.openBooking;
            cls += ' block';
            html = (d.registered ? 'Tài khoản web của <strong>' + esc(d.fullName) + '</strong>' : 'Khách (số điện thoại này)')
                + ' đang có đơn <a href="' + CTX + PORTAL_BASE + '/bookings/detail?id=' + ob.bookingId + '"><strong>' + esc(ob.bookingCode) + '</strong></a>'
                + ' (' + esc(ob.statusLabel) + (ob.bookingDate ? ', ngày ' + esc(ob.bookingDate) : '') + ') chưa hoàn tất.'
                + ' Mỗi số điện thoại chỉ giữ 1 đơn chưa hoàn tất: mở đơn đó để thêm món / đổi giờ, hoặc hoàn tất / hủy trước khi đặt đơn mới.';
        } else if (d && d.registered) {
            cls += ' ok';
            html = 'Số này là <strong>tài khoản web của ' + esc(d.fullName) + '</strong>'
                + (d.email ? ' (' + esc(d.email) + ')' : '') + ': đơn sẽ vào lịch sử đặt bàn của khách' + (d.email ? ' và gửi email xác nhận.' : '.')
                + (d.voucherCount > 0 ? ' Khách đang có <strong>' + d.voucherCount + ' voucher</strong>, chọn được ở bước thanh toán.' : '');
        } else {
            cls += ' guest';
            html = '<strong>Khách chưa có tài khoản web</strong>: vẫn đặt bình thường. Không nhập email thì đơn là khách vãng lai, không dùng được mã giảm giá. '
                + (el('nbEmail').value.trim() ? 'Email xác nhận gửi tới địa chỉ vừa nhập. ' : 'Nhập email nếu khách muốn nhận xác nhận qua email. ')
                + 'Sau này khách đăng ký web bằng đúng số điện thoại này, vào <em>Tra cứu đơn</em> nhập mã đơn để gắn đơn vào tài khoản.';
        }
        box.className = cls;
        box.innerHTML = '<i class="fa-solid ' + (cls.indexOf('block') >= 0 ? 'fa-triangle-exclamation' : (cls.indexOf('ok') >= 0 ? 'fa-circle-check' : 'fa-circle-info'))
            + '"></i><span>' + html + '</span>';
    }
    async function checkAccount() {
        const phone = el('nbPhone').value.replace(/[\s.]/g, '');
        const email = el('nbEmail').value.trim();
        const phoneOk = /^0\d{9}$/.test(phone), emailOk = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email);
        if (!phoneOk && !emailOk) { accountCheck = null; if (IS_STAFF) renderAccountDefault(); else if (el('nbAccountMsg')) el('nbAccountMsg').hidden = true; return; }
        const seq = ++accountSeq;
        try {
            const res = await fetch(CTX + PORTAL_BASE + '/bookings/customer-lookup?check=1&phone=' + encodeURIComponent(phoneOk ? phone : '')
                + '&email=' + encodeURIComponent(emailOk ? email : ''), { headers: { 'Accept': 'application/json' } });
            const json = await res.json();
            if (seq !== accountSeq || !json.success) return;
            accountCheck = json.data;
            renderAccount(json.data);
            // Dat tai quay: SDT trung tai khoan web -> tu dien ten / email neu nhan vien chua nhap
            if (IS_STAFF && json.data.registered) {
                if (!el('nbName').value.trim() && json.data.fullName) el('nbName').value = json.data.fullName;
                if (!el('nbEmail').value.trim() && json.data.email) el('nbEmail').value = json.data.email;
                recalc();
            }
        } catch (e) { /* bo qua: may chu se kiem tra lai khi luu */ }
    }
    let accountDefaultHtml = el('nbAccountMsg') ? el('nbAccountMsg').innerHTML : '';
    function renderAccountDefault() {
        const box = el('nbAccountMsg');
        if (!box) return;
        box.className = 'nb-account-msg';
        box.innerHTML = accountDefaultHtml;
    }
    ['nbPhone', 'nbEmail'].forEach(id => el(id).addEventListener('input', () => {
        clearTimeout(accountTimer);
        accountTimer = setTimeout(checkAccount, 400);
    }));

    // ---- Email go nham ten mien pho bien -> goi y sua (tranh Gmail tra thu "Khong tim thay dia chi") ----
    const EMAIL_TYPOS = {
        'gmial.com': 'gmail.com', 'gmai.com': 'gmail.com', 'gmal.com': 'gmail.com', 'gamil.com': 'gmail.com',
        'gnail.com': 'gmail.com', 'gmail.co': 'gmail.com', 'gmail.con': 'gmail.com', 'gmail.cm': 'gmail.com',
        'gmail.vn': 'gmail.com', 'gmaill.com': 'gmail.com', 'gmail.comm': 'gmail.com', 'gmailcom': 'gmail.com',
        'yaho.com': 'yahoo.com', 'yahoo.co': 'yahoo.com', 'yahoo.con': 'yahoo.com',
        'hotmial.com': 'hotmail.com', 'hotmail.co': 'hotmail.com', 'outlook.co': 'outlook.com', 'icloud.co': 'icloud.com'
    };
    function checkEmailTypo() {
        const hint = el('nbEmailHint');
        if (!hint) return;
        const v = el('nbEmail').value.trim().toLowerCase();
        const at = v.lastIndexOf('@');
        const domain = at > 0 ? v.substring(at + 1) : '';
        const fix = EMAIL_TYPOS[domain];
        if (!fix) { hint.hidden = true; hint.innerHTML = ''; return; }
        const suggested = v.substring(0, at + 1) + fix;
        hint.hidden = false;
        hint.innerHTML = '<i class="fa-solid fa-triangle-exclamation"></i> Có phải <strong>' + esc(suggested) + '</strong>? '
            + '<a href="#" id="nbEmailFix">Sửa lại</a>. Email sai tên miền sẽ bị trả về "Không tìm thấy địa chỉ".';
        el('nbEmailFix').addEventListener('click', (ev) => {
            ev.preventDefault();
            el('nbEmail').value = suggested;
            el('nbEmail').dispatchEvent(new Event('input', { bubbles: true }));
        });
    }
    el('nbEmail').addEventListener('input', checkEmailTypo);

    /** Dien thong tin tai khoan da chon vao form. */
    function selectCustomer(c) {
        const msg = el('nbLookupMsg');
        el('nbName').value = c.fullName || '';
        el('nbEmail').value = c.email || '';
        el('nbPhone').value = c.phone || '';
        // O tim hien dung tai khoan vua chon (thay cho chu dang go do)
        el('nbLookup').value = c.fullName || c.email || c.phone || el('nbLookup').value;
        lookedUp = true;
        lastLookup = el('nbLookup').value.trim();
        hideSuggest();
        recalc();
        checkAccount();
        if (c.phone) {
            msg.className = 'mt-1 nb-lookup-ok';
            msg.textContent = 'Đã chọn tài khoản: ' + (c.fullName || '') + ' · ' + (c.email || '') + ' · ' + c.phone;
        } else {
            msg.className = 'mt-1 nb-lookup-err';
            msg.textContent = 'Đã chọn ' + (c.fullName || '') + ' nhưng tài khoản chưa có số điện thoại, vui lòng nhập số điện thoại.';
            el('nbPhone').focus();
        }
    }

    let guestMode = false;
    /** Khach chua co tai khoan web: mo khoa o ho ten / email de nhan vien nhap tay. */
    function setGuestMode(on) {
        guestMode = on;
        const msg = el('nbLookupMsg');
        el('nbName').readOnly = !on;
        el('nbEmail').readOnly = !on;
        el('nbEmail').required = on;
        el('nbLookup').disabled = on;
        el('nbLookupBtn').disabled = on;
        if (el('nbEmailReq')) el('nbEmailReq').hidden = !on;
        el('nbName').placeholder = on ? 'Họ tên khách' : 'Tự điền sau khi tìm';
        el('nbEmail').placeholder = on ? 'email.com' : 'Tự điền sau khi tìm';
        hideSuggest();
        if (on) {
            lookedUp = false;
            const q = el('nbLookup').value.trim();
            if (/@/.test(q) && !el('nbEmail').value) el('nbEmail').value = q;
            else if (/^0\d{9}$/.test(q.replace(/[\s.]/g, '')) && !el('nbPhone').value) el('nbPhone').value = q.replace(/[\s.]/g, '');
            else if (q && !el('nbName').value) el('nbName').value = q;
            msg.className = 'mt-1 text-muted';
            msg.textContent = 'Đặt cho khách chưa có tài khoản: nhập đủ họ tên, số điện thoại và email để khách nhận xác nhận.';
            el('nbName').focus();
        } else {
            el('nbName').value = ''; el('nbEmail').value = ''; el('nbPhone').value = '';
            msg.className = 'mt-1 text-muted';
            msg.textContent = 'Tìm tài khoản theo tên, email hoặc số điện thoại.';
        }
        recalc();
        checkAccount();
    }

    async function lookup(silent) {
        const q = el('nbLookup').value.trim();
        const msg = el('nbLookupMsg');
        const btn = el('nbLookupBtn');
        lookedUp = false;
        if (!q) { msg.className = 'mt-1 nb-lookup-err'; msg.textContent = 'Nhập email hoặc số điện thoại khách.'; return; }
        lastLookup = q;
        btn.disabled = true;
        msg.className = 'mt-1 text-muted'; msg.textContent = 'Đang tìm tài khoản...';
        try {
            const res = await fetch(CTX + PORTAL_BASE + '/bookings/customer-lookup?q=' + encodeURIComponent(q), { headers: { 'Accept': 'application/json' } });
            const json = await res.json();
            if (q !== el('nbLookup').value.trim()) return; // da go gia tri khac trong luc cho
            if (!json.success) {
                if (silent) { msg.className = 'mt-1 text-muted'; msg.textContent = 'Chọn tài khoản khách trong danh sách gợi ý.'; return; }
                msg.className = 'mt-1 nb-lookup-err'; msg.textContent = (json.message || 'Không tìm thấy khách.') + ' Nếu khách chưa có tài khoản web, hãy tích ô "Khách chưa có tài khoản web".';
                el('nbName').value = ''; el('nbEmail').value = ''; el('nbPhone').value = '';
                return;
            }
            selectCustomer(json.data);
        } catch (e) {
            msg.className = 'mt-1 nb-lookup-err'; msg.textContent = 'Lỗi tra cứu khách hàng (phiên đăng nhập có thể đã hết hạn, hãy tải lại trang).';
        } finally {
            btn.disabled = false;
        }
    }

    // ---- Goi y tai khoan khi dang go ----
    function hideSuggest() {
        const box = el('nbSuggest');
        box.hidden = true; box.innerHTML = '';
        suggestItems = []; suggestIndex = -1;
    }
    function highlight(i) {
        suggestIndex = i;
        el('nbSuggest').querySelectorAll('.nb-suggest-item').forEach((n, idx) => n.classList.toggle('active', idx === i));
    }
    function renderSuggest(list, q) {
        const box = el('nbSuggest');
        suggestItems = list; suggestIndex = -1;
        if (!list.length) {
            box.innerHTML = '<div class="nb-suggest-empty">Không có tài khoản nào khớp với "' + esc(q) + '"</div>';
            box.hidden = false;
            return;
        }
        box.innerHTML = list.map((c, i) =>
            '<div class="nb-suggest-item" data-i="' + i + '">'
            + '<span class="nb-suggest-avatar">' + (c.avatarUrl
                ? '<img src="' + esc(/^(https?:)?\/\//.test(c.avatarUrl) ? c.avatarUrl : CTX + (c.avatarUrl.charAt(0) === '/' ? '' : '/') + c.avatarUrl) + '" alt="" style="width: 100%; height: 100%; object-fit: cover;">'
                : esc((c.fullName || c.email || '?').trim().charAt(0).toUpperCase())) + '</span>'
            + '<span class="nb-suggest-text"><strong>' + esc(c.fullName || '(chưa có tên)') + '</strong>'
            + '<small>' + esc(c.email || '') + (c.phone ? ' · ' + esc(c.phone) : ' · <em>chưa có SĐT</em>') + '</small></span></div>').join('');
        box.hidden = false;
        box.querySelectorAll('.nb-suggest-item').forEach(n => {
            // mousedown + preventDefault: khong lam o tim mat focus truoc khi chon
            n.addEventListener('mousedown', e => { e.preventDefault(); selectCustomer(suggestItems[Number(n.dataset.i)]); });
            n.addEventListener('mouseenter', () => highlight(Number(n.dataset.i)));
        });
    }
    async function loadSuggest() {
        const q = el('nbLookup').value.trim();
        if (q.length < 2) { hideSuggest(); return; }
        try {
            const res = await fetch(CTX + PORTAL_BASE + '/bookings/customer-lookup?suggest=1&q=' + encodeURIComponent(q), { headers: { 'Accept': 'application/json' } });
            const json = await res.json();
            if (q !== el('nbLookup').value.trim() || lookedUp) return;
            renderSuggest(json.success && Array.isArray(json.data) ? json.data : [], q);
        } catch (e) {
            hideSuggest();
        }
    }

    if (!IS_STAFF) {
        // Mo tu dong thoi gian cua so do ban (?arrivalTime=HH:mm) -> dien san gio da bam
        const PREFILL_TIME = new URLSearchParams(location.search).get('arrivalTime');
        el('nbTime').value = (PREFILL_TIME && /^[0-2][0-9]:[0-5][0-9]$/.test(PREFILL_TIME)) ? PREFILL_TIME : nextTime();
        // De trang mo lau ma gio den troi qua -> bo ban da chon, bao chon lai gio
        setInterval(() => { if (arrivalIssue() && el('nbTable').value) loadTables(); }, 30000);
        el('nbLookupBtn').addEventListener('click', lookup);
        el('nbGuestMode').addEventListener('change', e => { guestConflict = null; setGuestMode(e.target.checked); });
        el('nbLookup').addEventListener('keydown', e => {
            const open = !el('nbSuggest').hidden && suggestItems.length;
            if (e.key === 'ArrowDown' && open) { e.preventDefault(); highlight((suggestIndex + 1) % suggestItems.length); }
            else if (e.key === 'ArrowUp' && open) { e.preventDefault(); highlight((suggestIndex - 1 + suggestItems.length) % suggestItems.length); }
            else if (e.key === 'Escape') { hideSuggest(); }
            else if (e.key === 'Enter') {
                e.preventDefault();
                if (open && suggestIndex >= 0) selectCustomer(suggestItems[suggestIndex]);
                else if (open && suggestItems.length === 1) selectCustomer(suggestItems[0]);
                else { hideSuggest(); lookup(); }
            }
        });
        el('nbLookup').addEventListener('input', () => {
            const q = el('nbLookup').value.trim();
            if (lookedUp && q !== lastLookup) {
                lookedUp = false;
                el('nbName').value = ''; el('nbEmail').value = ''; el('nbPhone').value = '';
                el('nbLookupMsg').className = 'mt-1 text-muted';
                el('nbLookupMsg').textContent = 'Chọn lại tài khoản khách trong danh sách gợi ý.';
            }
            clearTimeout(lookupTimer);
            clearTimeout(suggestTimer);
            if (looksComplete(q) && q !== lastLookup) lookupTimer = setTimeout(() => lookup(true), 600);
            suggestTimer = setTimeout(loadSuggest, 250);
        });
        el('nbLookup').addEventListener('focus', () => { if (!lookedUp && el('nbLookup').value.trim().length >= 2) loadSuggest(); });
        el('nbLookup').addEventListener('blur', () => setTimeout(hideSuggest, 150));
        setTimeout(() => { const q = el('nbLookup').value.trim(); if (q && !lookedUp && looksComplete(q)) lookup(); }, 400);
        el('nbDate').addEventListener('change', loadTables);
        el('nbTime').addEventListener('change', loadTables);
    }
    el('nbGuests').addEventListener('change', loadTables);
    if (el('nbDuration')) el('nbDuration').addEventListener('change', () => { loadTables(); recalc(); });
    el('nbTable').addEventListener('change', () => { renderExtras(); recalc(); if (nbMap) nbMap.select(el('nbTable').value); });
    el('nbExtraList').addEventListener('change', () => { renderExtraSeats(); recalc(); });
    document.querySelectorAll('select.js-price, input.js-qty, select.nb-swap-qty').forEach(i => i.addEventListener('change', recalc));
    document.querySelectorAll('select.nb-swap').forEach(i => i.addEventListener('change', () => { syncSwapBoxes(); recalc(); }));
    if (el('nbCombo')) el('nbCombo').addEventListener('change', () => { syncSwapBoxes(); recalc(); });
    syncSwapBoxes();
    ['nbName', 'nbPhone', 'nbGuests'].forEach(id => el(id) && el(id).addEventListener('input', syncWaitBox));
    ['nbCake', 'nbGift'].forEach(id => el(id).addEventListener('change', () => { syncCakeGiftOpts(); recalc(); }));
    ['nbCakeSize', 'nbCakeFlavor', 'nbCandle', 'nbGiftSize', 'nbGiftTone'].forEach(id => el(id).addEventListener('change', recalc));
    ['nbCakeColor', 'nbCakeTime', 'nbCakeReq', 'nbGiftTime', 'nbGiftReq'].forEach(id => el(id).addEventListener('input', recalc));
    syncCakeGiftOpts();
    // Khach chua co tai khoan web: nhap email / SDT da thuoc 1 tai khoan -> canh bao ngay + nut dung tai khoan do
    let guestConflict = null;
    async function checkGuestConflict(value) {
        if (IS_STAFF || !guestMode) return;
        const v = (value || '').trim().replace(/[\s.]/g, '');
        if (!v || !(/@/.test(v) || /^0\d{9}$/.test(v))) return;
        try {
            const res = await fetch(CTX + PORTAL_BASE + '/bookings/customer-lookup?q=' + encodeURIComponent(v), { headers: { 'Accept': 'application/json' } });
            const json = await res.json();
            if (!guestMode) return;
            const msg = el('nbLookupMsg');
            if (json.success && json.data) {
                guestConflict = json.data;
                msg.className = 'mt-1 nb-lookup-err';
                msg.innerHTML = (/@/.test(v) ? 'Email' : 'Số điện thoại') + ' <strong>' + esc(v) + '</strong> đã có tài khoản web của khách <strong>'
                    + esc(json.data.fullName || '') + '</strong>. Đơn phải đặt theo tài khoản đó. '
                    + '<button type="button" class="btn btn-outline btn-sm" id="nbUseAccount" style="margin-left:4px;">Dùng tài khoản này</button>';
                el('nbUseAccount').addEventListener('click', () => {
                    const c = guestConflict;
                    el('nbGuestMode').checked = false;
                    setGuestMode(false);
                    guestConflict = null;
                    el('nbLookup').value = c.email || c.phone || '';
                    selectCustomer(c);
                });
            } else if (guestConflict) {
                guestConflict = null;
                msg.className = 'mt-1 text-muted';
                msg.textContent = 'Đặt cho khách chưa có tài khoản: nhập đủ họ tên, số điện thoại và email để khách nhận xác nhận.';
            }
        } catch (e) { /* loi mang: server van chan khi luu */ }
    }
    ['nbEmail', 'nbPhone'].forEach(id => el(id).addEventListener('change', e => checkGuestConflict(e.target.value)));

    document.querySelectorAll('input.js-qty').forEach(i => i.addEventListener('input', recalc));
    // Ten, SDT, ngay gio, so nguoi, chu tren banh, loi nhan, ghi chu... -> cap nhat khung Tam tinh ngay
    el('newBookingForm').addEventListener('input', recalc);
    el('newBookingForm').addEventListener('change', recalc);
    // Chon / chinh trang tri, banh, qua -> cap nhat thoi gian dat truoc toi thieu
    el('newBookingForm').addEventListener('change', syncLeadHint);
    el('newBookingForm').addEventListener('input', syncLeadHint);
    // Tich "Khach dang tren duong toi": goi y gio den = 10 phut nua; bo tich ma gio qua sat -> ve gio som nhat theo quy dinh
    if (el('nbArriveSoon')) el('nbArriveSoon').addEventListener('change', e => {
        if (e.target.checked) {
            const d = new Date(); let m = d.getHours() * 60 + d.getMinutes() + 10;
            m = Math.ceil(m / 5) * 5;
            if (m < 1440) { el('nbDate').value = todayStr(); el('nbTime').value = pad(Math.floor(m / 60)) + ':' + pad(m % 60); }
        } else if (arrivalIssue()) {
            el('nbTime').value = nextTime();
        }
        syncLeadHint();
        loadTables();
    });

    // Nut submit nao duoc bam -> che do coc tuong ung
    let submitter = null;
    document.querySelectorAll('#newBookingForm button[type="submit"]').forEach(b => b.addEventListener('click', () => { submitter = b; }));
    el('newBookingForm').addEventListener('submit', function (e) {
        const errs = [];
        if (!IS_STAFF && !lookedUp && !guestMode) errs.push('Tìm và chọn tài khoản khách trước, hoặc tích "Khách chưa có tài khoản web".');
        if (!IS_STAFF && guestMode && guestConflict) errs.push('Email / số điện thoại này đã có tài khoản của khách ' + (guestConflict.fullName || '') + '. Bấm "Dùng tài khoản này" để đặt theo tài khoản đó.');
        if (!IS_STAFF && guestMode && !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(el('nbEmail').value.trim())) errs.push('Nhập email hợp lệ của khách để gửi xác nhận.');
        if (accountCheck && accountCheck.openBooking) errs.push('Khách đang có đơn ' + accountCheck.openBooking.bookingCode + ' chưa hoàn tất, không đặt thêm đơn mới được.');
        if (accountCheck && accountCheck.staffAccount) errs.push('Số điện thoại / email này thuộc tài khoản nhân viên.');
        if (el('nbName').value.trim().length < 2) errs.push('Nhập họ tên khách.');
        if (!/^0\d{9}$/.test(el('nbPhone').value.replace(/\s+/g, ''))) errs.push('Số điện thoại không hợp lệ.');
        if (!IS_STAFF) {
            if (!el('nbDate').value || el('nbDate').value < todayStr()) errs.push('Ngày không được là ngày trong quá khứ.');
            if (!el('nbTime').value) errs.push('Chọn giờ đến.');
            else if (arrivalIssue()) errs.push(arrivalIssue());
        } else {
            el('nbTime').value = nowTime();
        }
        if (!el('nbTable').value) errs.push('Chọn bàn.');
        else if (needMerge && seatsNow() < guestsNow()) errs.push('Đoàn ' + guestsNow() + ' người: bàn chính + bàn ghép mới đủ ' + seatsNow() + ' chỗ. Tích thêm bàn ghép cho đủ chỗ.');
        // Hang cho con khach vua ban nay -> khach vang lai den sau phai lay so (tru khi chinh la khach dang cho / nhan vien xac nhan)
        const queueMsg = IS_STAFF ? walkInQueueIssue() : '';
        if (!errs.length && queueMsg) {
            e.preventDefault();
            if (typeof App !== 'undefined' && App.alert) App.alert(queueMsg, { title: 'Còn khách đang chờ bàn' }); else alert(queueMsg);
            return;
        }
        if (errs.length) {
            e.preventDefault();
            if (typeof App !== 'undefined' && App.toast) App.toast(errs[0], 'error'); else alert(errs[0]);
            return;
        }
        el('nbDepositMode').value = submitter && submitter.dataset.deposit ? submitter.dataset.deposit : 'REQUIRED';
        document.querySelectorAll('#newBookingForm button[type="submit"]').forEach(b => b.disabled = true);
    });

    loadTables();
})();

/* Gio trang tri, mang banh, trao qua, phat nhac phai nam trong luc khach ngoi tai ban (gio den -> gio den + so gio dung bua) */
(function () {
    var tm = document.getElementById('nbTime');
    var dur = document.getElementById('nbDuration');
    var fields = [
        { el: document.getElementById('nbPlayTime'), hint: document.getElementById('nbPlayHint'), label: 'Giờ phát nhạc' },
        { el: document.getElementById('nbDecorTime'), hint: document.getElementById('nbDecorHint'), label: 'Giờ hoàn tất trang trí' },
        { el: document.getElementById('nbCakeTime'), hint: null, label: 'Giờ mang bánh' },
        { el: document.getElementById('nbGiftTime'), hint: null, label: 'Giờ trao hoa / quà' }
    ].filter(function (f) { return f.el; });
    if (!fields.length || !tm) return;
    function pad(n) { return (n < 10 ? '0' : '') + n; }
    function hm(m) { m = ((m % 1440) + 1440) % 1440; return pad(Math.floor(m / 60)) + ':' + pad(m % 60); }
    function sync() {
        var t = tm.value;
        if (!t && tm.type === 'hidden') { var d = new Date(); t = pad(d.getHours()) + ':' + pad(d.getMinutes()); }
        if (!/^[0-2][0-9]:[0-5][0-9]/.test(t || '')) {
            fields.forEach(function (f) {
                f.el.removeAttribute('min');
                f.el.removeAttribute('max');
                if (f.hint) f.hint.textContent = 'Chọn giờ đến trước; giờ này phải nằm trong lúc khách ngồi tại bàn.';
            });
            return;
        }
        var start = parseInt(t.slice(0, 2), 10) * 60 + parseInt(t.slice(3, 5), 10);
        var hours = parseFloat(dur && dur.value) || 2;
        var lo = hm(start), hi = hm(start + Math.round(hours * 60));
        var a = start % 1440, b = (start + Math.round(hours * 60)) % 1440;
        fields.forEach(function (f) {
            f.el.min = lo;
            f.el.max = hi;
            if (f.hint) f.hint.textContent = 'Trong lúc khách ngồi tại bàn: ' + lo + ' – ' + hi;
            if (f.el.value) {
                var v = parseInt(f.el.value.slice(0, 2), 10) * 60 + parseInt(f.el.value.slice(3, 5), 10);
                var ok = a <= b ? (v >= a && v <= b) : (v >= a || v <= b);
                if (!ok) {
                    f.el.value = '';
                    if (typeof App !== 'undefined' && App.toast) App.toast(f.label + ' nằm ngoài khung ' + lo + ' – ' + hi + ', vui lòng chọn lại.', 'warning');
                }
            }
        });
    }
    ['change', 'input'].forEach(function (ev) {
        tm.addEventListener(ev, sync);
        if (dur) dur.addEventListener(ev, sync);
    });
    fields.forEach(function (f) { f.el.addEventListener('change', sync); });
    sync();
})();
</script>
<script src="${ctx}/assets/js/menu-picker.js?v=20261215k"></script>
<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
