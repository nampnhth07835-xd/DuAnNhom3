<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%--
  Dat ban do nhan su thuc hien:
   - Cong Quan ly  : "Dat ban cho khach" - khach da co tai khoan; co dich vu -> can coc (hoac bam "Khong can coc" khi khach dang o quan).
   - Cong Nhan vien: "Dat ban nhanh tai quay" - khach vao an ngay, chon ban + dich vu, thanh toan luon, khong coc.
--%>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>
<c:set var="isStaffPortal" value="${portal == 'staff'}"/>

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
    .nb-line .nm { min-width: 0; }
    .nb-line .nm small { display: block; color: var(--color-text-muted, #8a7f78); font-size: 0.76rem; }
    .nb-line .pr { white-space: nowrap; font-weight: 700; }
    .nb-sum-empty { color: var(--color-text-muted, #8a7f78); font-size: 0.84rem; padding: 4px 0 8px; }
    .nb-lookup-ok { color: var(--color-success); }
    .nb-lookup-err { color: var(--color-danger); }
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
    .nb-suggest-avatar { width: 32px; height: 32px; flex: none; border-radius: 50%; display: inline-flex; align-items: center; justify-content: center; background: var(--color-primary); color: #FFF; font-weight: 700; font-size: 0.85rem; }
    .nb-suggest-text { display: flex; flex-direction: column; min-width: 0; line-height: 1.3; }
    .nb-suggest-text strong { font-size: 0.88rem; color: var(--color-text); }
    .nb-suggest-text small { font-size: 0.78rem; color: var(--color-text-muted); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
    .nb-suggest-empty { padding: 10px 12px; font-size: 0.84rem; color: var(--color-text-muted); }
</style>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="mb-3">
            <a href="${ctx}${bookingListPath}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-arrow-left"></i> Quay lại</a>
        </div>

        <form method="post" action="${ctx}${portalBase}/bookings" id="newBookingForm" novalidate>
            <input type="hidden" name="action" value="counterBooking">
            <input type="hidden" name="depositMode" id="nbDepositMode" value="REQUIRED">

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
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- BAN -->
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-chair"></i> Bàn</h3></div>
                        <div class="card-body">
                            <div class="grid grid-4" style="gap: 12px;">
                                <c:choose>
                                    <c:when test="${isStaffPortal}">
                                        <input type="hidden" id="nbDate" name="bookingDate" value="${todayDate}">
                                        <input type="hidden" id="nbTime" name="arrivalTime">
                                    </c:when>
                                    <c:otherwise>
                                        <div class="form-group mb-0">
                                            <label class="form-label" for="nbDate">Ngày <span class="required">*</span></label>
                                            <input id="nbDate" name="bookingDate" type="date" class="form-control" value="${not empty param.date and param.date >= todayDate.toString() ? fn:escapeXml(fn:substring(param.date, 0, 10)) : todayDate}" min="${todayDate}" max="${maxDate}">
                                        </div>
                                        <div class="form-group mb-0">
                                            <label class="form-label" for="nbTime">Giờ đến <span class="required">*</span></label>
                                            <input id="nbTime" name="arrivalTime" type="time" step="300" class="form-control" data-no-past data-date-input="nbDate">
                                        </div>
                                    </c:otherwise>
                                </c:choose>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="nbGuests">Số người</label>
                                    <input id="nbGuests" name="guestCount" type="number" min="1" max="20" value="2" class="form-control">
                                </div>
                                <div class="form-group mb-0">
                                    <label class="form-label" for="nbDuration">Thời gian dùng bữa</label>
                                    <select id="nbDuration" name="durationHours" class="form-select">
                                        <c:forEach var="h" items="1.0,1.5,2.0,2.5,3.0,3.5,4.0,4.5,5.0,6.0,7.0,8.0,10.0,12.0">
                                            <c:if test="${h <= maxStayHours}"><option value="${h}" ${h == freeStayHours ? 'selected' : ''}>${h} giờ</option></c:if>
                                        </c:forEach>
                                    </select>
                                    <div id="nbDurationNote" class="bk-duration-note"></div>
                                </div>
                            </div>
                            <div class="form-group mb-0 mt-2">
                                <label class="form-label" for="nbTable">Bàn <span class="required">*</span></label>
                                <select id="nbTable" name="tableId" class="form-select">
                                    <option value="" data-surcharge="0">-- Chọn ngày giờ để xem bàn trống --</option>
                                </select>
                                <div id="nbTableHint" class="text-muted mt-1" style="font-size: 0.8rem;"></div>
                            </div>
                        </div>
                    </div>

                    <!-- DICH VU -->
                    <div class="card">
                        <div class="card-header"><h3 class="mb-0"><i class="fa-solid fa-bell-concierge"></i> Dịch vụ</h3></div>
                        <div class="card-body" style="display: grid; gap: 16px;">
                            <div>
                                <label class="form-label" for="nbCombo">Combo</label>
                                <select id="nbCombo" name="comboId" class="form-select js-price">
                                    <option value="" data-price="0">Không chọn</option>
                                    <c:forEach var="cb" items="${combos}">
                                        <option value="${cb.comboId}" data-price="${cb.effectivePrice}">
                                            <c:out value="${cb.comboName}"/> · <fmt:formatNumber value="${cb.effectivePrice}" type="number" groupingUsed="true"/>đ
                                        </option>
                                    </c:forEach>
                                </select>
                            </div>

                            <div>
                                <%-- Thuc don goi them: chia nhom (Khai vi, Mon chinh...), gom mon cung loai (VD: Banh mi -> banh mi chao) --%>
                                <div class="menu-picker" data-menu-picker>
                                    <div class="mp-head">
                                        <div>
                                            <label class="form-label mb-0">Món gọi thêm</label>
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
                                            <div class="nb-menu-row mp-row" data-name="<c:out value='${mi.itemName}'/>" data-cat="<c:out value='${mi.category}'/>">
                                                <span class="mp-name"><c:out value="${mi.itemName}"/><c:if test="${mi.vegetarian}"> <i class="fa-solid fa-leaf mp-veg" title="Món chay"></i></c:if></span>
                                                <span class="mp-price"><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/>đ</span>
                                                <span class="mp-qty">
                                                    <input type="hidden" name="menuItemId" value="${mi.itemId}">
                                                    <button type="button" class="mp-step" data-step="-1" aria-label="Bớt"><i class="fa-solid fa-minus"></i></button>
                                                    <input type="number" name="menuItemQty" min="0" max="50" value="0" class="form-control js-qty" data-price="${mi.unitPrice}" aria-label="Số lượng">
                                                    <button type="button" class="mp-step" data-step="1" aria-label="Thêm"><i class="fa-solid fa-plus"></i></button>
                                                </span>
                                            </div>
                                        </c:forEach>
                                        <c:if test="${empty menuItems}"><div class="mp-empty">Chưa có món ăn.</div></c:if>
                                    </div>
                                </div>
                                <input type="text" name="foodAllergies" class="form-control mt-2" placeholder="Dị ứng / lưu ý cho bếp (không bắt buộc)">
                            </div>

                            <div class="grid grid-2" style="gap: 12px;">
                                <div>
                                    <label class="form-label" for="nbTheme">Chủ đề trang trí</label>
                                    <select id="nbTheme" name="themeId" class="form-select js-price">
                                        <option value="" data-price="0">Không chọn</option>
                                        <c:forEach var="th" items="${themes}">
                                            <option value="${th.themeId}" data-price="${th.basePrice}">
                                                <c:out value="${th.themeName}"/> · <fmt:formatNumber value="${th.basePrice}" type="number" groupingUsed="true"/>đ
                                            </option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div>
                                    <label class="form-label" for="nbStyle">Kiểu bày trí bàn</label>
                                    <select id="nbStyle" name="decorStyleId" class="form-select js-price">
                                        <option value="" data-price="0">Không chọn</option>
                                        <c:forEach var="ds" items="${decorStyles}">
                                            <option value="${ds.styleId}" data-price="${ds.surchargePrice}">
                                                <c:out value="${ds.styleName}"/> · <fmt:formatNumber value="${ds.surchargePrice}" type="number" groupingUsed="true"/>đ
                                            </option>
                                        </c:forEach>
                                    </select>
                                </div>
                                <div>
                                    <label class="form-label" for="nbCake">Bánh</label>
                                    <select id="nbCake" name="cakeId" class="form-select js-price">
                                        <option value="" data-price="0">Không chọn</option>
                                        <c:forEach var="ck" items="${cakes}">
                                            <option value="${ck.cakeId}" data-price="${ck.basePrice}">
                                                <c:out value="${ck.cakeName}"/> · <fmt:formatNumber value="${ck.basePrice}" type="number" groupingUsed="true"/>đ
                                            </option>
                                        </c:forEach>
                                    </select>
                                    <input type="text" name="cakeWrittenText" class="form-control mt-1" placeholder="Chữ trên bánh">
                                </div>
                                <div>
                                    <label class="form-label" for="nbGift">Hoa / quà</label>
                                    <select id="nbGift" name="giftId" class="form-select js-price">
                                        <option value="" data-price="0">Không chọn</option>
                                        <c:forEach var="gf" items="${gifts}">
                                            <option value="${gf.giftId}" data-price="${gf.price}">
                                                <c:out value="${gf.giftName}"/> · <fmt:formatNumber value="${gf.price}" type="number" groupingUsed="true"/>đ
                                            </option>
                                        </c:forEach>
                                    </select>
                                    <input type="text" name="giftCardMessage" class="form-control mt-1" placeholder="Lời nhắn trên thiệp">
                                </div>
                                <div style="grid-column: 1 / -1;">
                                    <label class="form-label" for="nbNotes">Ghi chú</label>
                                    <input id="nbNotes" name="specialNotes" type="text" class="form-control">
                                </div>
                            </div>

                            <%-- Kich ban bat ngo day du: kich ban + nhac/video + may chieu + chup/quay + mat ma (giong trang khach) --%>
                            <div class="nb-surprise mt-3">
                                <div class="nb-surprise-head">
                                    <strong><i class="fa-solid fa-heart"></i> Kịch bản bất ngờ, nhạc/video &amp; chụp ảnh</strong>
                                    <span class="text-muted">Không bắt buộc · chọn kịch bản rồi điền chi tiết để nhân viên chuẩn bị</span>
                                </div>
                                <div class="grid grid-2" style="gap: 12px;">
                                    <div style="grid-column: 1 / -1;">
                                        <label class="form-label" for="nbScript">Kịch bản</label>
                                        <select id="nbScript" name="scriptId" class="form-select js-price">
                                            <option value="" data-price="0">Không chọn kịch bản</option>
                                            <c:forEach var="sc" items="${scripts}">
                                                <option value="${sc.scriptId}" data-price="0" data-type="${fn:escapeXml(sc.scriptTypeLabel)}"
                                                        data-steps="${fn:escapeXml(sc.stepByStepInstructions)}"><c:out value="${sc.scriptTitle}"/></option>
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
                                        <label class="form-label" for="nbPlayTime">Thời điểm phát nhạc / thực hiện bất ngờ</label>
                                        <input id="nbPlayTime" name="playTimeSpot" type="time" class="form-control">
                                    </div>
                                    <div>
                                        <label class="form-label" for="nbVideo">Link video / ảnh kỷ niệm</label>
                                        <input id="nbVideo" name="customVideoUrl" type="text" class="form-control" maxlength="500" placeholder="Link Google Drive, YouTube... (không bắt buộc)">
                                    </div>
                                    <div>
                                        <label class="form-label" for="nbPhoto">Chụp ảnh / quay phim</label>
                                        <select id="nbPhoto" name="photoServiceType" class="form-select">
                                            <option value="">Không cần</option>
                                            <option value="STAFF_TAKE_PHOTO">Nhân viên hỗ trợ chụp (miễn phí 30 phút, dài hơn 100.000đ)</option>
                                            <option value="PRO_PHOTOGRAPHER">Nhiếp ảnh gia chuyên nghiệp (500.000đ, từ 60 phút 800.000đ)</option>
                                            <option value="PRO_VIDEOGRAPHER">Quay phim chuyên nghiệp (1.000.000đ, từ 90 phút 1.500.000đ)</option>
                                        </select>
                                    </div>
                                    <div>
                                        <label class="form-label" for="nbPhotoDur">Thời lượng chụp / quay</label>
                                        <select id="nbPhotoDur" name="photoDurationMinutes" class="form-select">
                                            <option value="30">30 phút</option>
                                            <option value="45">45 phút</option>
                                            <option value="60">60 phút</option>
                                            <option value="90">90 phút</option>
                                        </select>
                                    </div>
                                    <div>
                                        <label class="form-label" for="nbPass">Mật mã bí mật với nhân viên</label>
                                        <input id="nbPass" name="secretPasscode" type="text" class="form-control" maxlength="20" placeholder="VD: TRANGSAO (khách nói mật mã để bắt đầu)">
                                    </div>
                                    <div style="display: flex; align-items: flex-end;">
                                        <label class="nb-check"><input type="checkbox" name="useProjector" value="1"> Dùng máy chiếu / màn hình để chiếu video</label>
                                    </div>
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
        </form>
    </main>
</div>

<script>
(function () {
    const IS_STAFF = ${isStaffPortal ? 'true' : 'false'};
    const CTX = '${ctx}';
    const PORTAL_BASE = '${portalBase}';
    const DEPOSIT_MIN = ${depositMinutes};
    const el = (id) => document.getElementById(id);
    const pad = (n) => String(n).padStart(2, '0');
    const fmt = (n) => Math.round(n).toLocaleString('vi-VN') + ' đ';
    let lookedUp = IS_STAFF;

    function nowTime() { const d = new Date(); return pad(d.getHours()) + ':' + pad(d.getMinutes()); }

    function servicesTotal() {
        let total = 0;
        document.querySelectorAll('select.js-price').forEach(s => {
            const o = s.selectedOptions[0]; if (o && o.value) total += Number(o.dataset.price || 0);
        });
        document.querySelectorAll('input.js-qty').forEach(i => { total += Number(i.value || 0) * Number(i.dataset.price || 0); });
        return total + photoFee();
    }
    /** Phi chup / quay: cung cong thuc voi SurpriseDAO.resolvePhotoServiceFee o may chu */
    function photoFee() {
        const type = el('nbPhoto') ? el('nbPhoto').value : '';
        const dur = el('nbPhotoDur') ? (Number(el('nbPhotoDur').value) || 30) : 30;
        if (type === 'STAFF_TAKE_PHOTO') return dur > 30 ? 100000 : 0;
        if (type === 'PRO_PHOTOGRAPHER') return dur >= 60 ? 800000 : 500000;
        if (type === 'PRO_VIDEOGRAPHER') return dur >= 90 ? 1500000 : 1000000;
        return 0;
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
        const dur = el('nbDuration') && el('nbDuration').selectedOptions[0] ? el('nbDuration').selectedOptions[0].textContent.trim() : '';
        el('nbSumInfo').innerHTML =
              infoRow('Khách', [val('nbName'), val('nbPhone')].filter(Boolean).join(' · ') || 'Chưa nhập')
            + infoRow('Email', val('nbEmail'))
            + infoRow('Thời gian', IS_STAFF ? 'Hôm nay, vào bàn ngay' : ((dateLabel || 'Chưa chọn ngày') + (val('nbTime') ? ' lúc ' + val('nbTime') : '')))
            + infoRow('Số người', val('nbGuests') ? val('nbGuests') + ' người' : '')
            + infoRow('Dùng bữa', dur);

        // Tung muc
        let html = '';
        const t = selected('nbTable');
        if (t) html += line(optName(t), tableFee, 'Phụ thu bàn');
        const combo = selected('nbCombo');
        if (combo) html += line('Combo: ' + optName(combo), Number(combo.dataset.price || 0));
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
            html += line('Bánh: ' + optName(cake), Number(cake.dataset.price || 0), txt ? 'Chữ trên bánh: “' + txt.trim() + '”' : '');
        }
        const gift = selected('nbGift');
        if (gift) {
            const msg = (document.querySelector('[name="giftCardMessage"]') || {}).value;
            html += line('Hoa / quà: ' + optName(gift), Number(gift.dataset.price || 0), msg ? 'Thiệp: “' + msg.trim() + '”' : '');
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
            stepsBox.innerHTML = steps ? '<strong>' + esc(script.dataset.type || 'Các bước') + ':</strong> ' + esc(steps) : '';
        }

        const allergy = (document.querySelector('[name="foodAllergies"]') || {}).value;
        const notes = val('nbNotes');
        if (allergy && allergy.trim()) html += '<div class="nb-line"><span class="nm"><small>Lưu ý cho bếp</small>' + esc(allergy.trim()) + '</span></div>';
        if (notes) html += '<div class="nb-line"><span class="nm"><small>Ghi chú</small>' + esc(notes) + '</span></div>';

        el('nbSumLines').innerHTML = html || '<div class="nb-sum-empty">Chưa chọn bàn hay dịch vụ nào.</div>';
    }

    const FREE_STAY_HOURS = Number('${freeStayHours}') || 2;
    const EXTRA_HOUR_FEE = Number('${extraHourFee}') || 0;
    function nbHours() { return el('nbDuration') ? (Number(el('nbDuration').value) || FREE_STAY_HOURS) : FREE_STAY_HOURS; }
    function nbOvertime() { return nbHours() > FREE_STAY_HOURS; }
    function nbOvertimeFee() { return nbOvertime() ? Math.round(EXTRA_HOUR_FEE * Math.ceil((nbHours() - FREE_STAY_HOURS) * 2) / 2) : 0; }
    function nbDurLabel(h) { const w = Math.floor(h), m = Math.round((h - w) * 60); return (w ? w + ' giờ' : '') + (m ? (w ? ' ' : '') + m + ' phút' : ''); }
    function nbRenderDuration() {
        const sel = el('nbDuration'), note = el('nbDurationNote');
        if (!sel) return;
        Array.from(sel.options).forEach(o => { const h = Number(o.value); o.textContent = nbDurLabel(h) + (h <= FREE_STAY_HOURS ? ' · miễn phí bàn' : ' · có phụ phí'); });
        if (!note) return;
        if (nbOvertime()) {
            note.className = 'bk-duration-note is-warn';
            note.innerHTML = '<i class="fa-solid fa-triangle-exclamation"></i> Vượt ' + nbDurLabel(nbHours() - FREE_STAY_HOURS)
                + ' so với ' + nbDurLabel(FREE_STAY_HOURS) + ' miễn phí: phụ phí <strong>' + fmt(nbOvertimeFee()) + '</strong>'
                + (IS_STAFF ? '.' : ' và bắt buộc đặt cọc.');
        } else {
            note.className = 'bk-duration-note';
            note.innerHTML = '<i class="fa-regular fa-clock"></i> Chỉ từ ' + nbDurLabel(FREE_STAY_HOURS) + ' trở xuống mới miễn phí bàn. Ngồi lâu hơn thu '
                + fmt(EXTRA_HOUR_FEE) + ' mỗi giờ' + (IS_STAFF ? '.' : ' và phải đặt cọc.');
        }
    }

    function recalc() {
        const t = el('nbTable').selectedOptions[0];
        nbRenderDuration();
        const tableFee = (t ? Number(t.dataset.surcharge || 0) : 0) + nbOvertimeFee();
        const svc = servicesTotal();
        const total = tableFee + svc;
        renderSummary(tableFee);
        el('sumTotal').textContent = fmt(total);
        const needDeposit = !IS_STAFF && (hasServices() || nbOvertime()) && DEPOSIT_PCT > 0;
        el('nbSumDepositRow').style.display = needDeposit ? '' : 'none';
        el('sumDeposit').textContent = fmt(total * DEPOSIT_PCT / 100);
        const notice = el('nbDepositNotice');
        if (IS_STAFF) {
            notice.className = 'alert alert-info mt-2 mb-2';
            notice.textContent = 'Đặt tại quầy: không cần cọc, khách vào bàn ngay và thanh toán sau khi dùng bữa.';
            return;
        }
        if (hasServices() || nbOvertime()) {
            notice.className = 'alert alert-warning mt-2 mb-2';
            notice.textContent = (hasServices() ? 'Có chọn dịch vụ' : 'Ngồi quá ' + nbDurLabel(FREE_STAY_HOURS)) + ' nên cần đặt cọc. Khách có ' + DEPOSIT_MIN
                + ' phút để chuyển khoản QR (gửi link qua email). Nếu khách đang ở quán, chọn "Không cần cọc".';
            el('nbSubmitLabel').textContent = 'Đặt bàn & chuyển khoản cọc';
            el('nbSubmitNoDeposit').style.display = '';
        } else {
            notice.className = 'alert alert-success mt-2 mb-2';
            notice.textContent = 'Chỉ đặt bàn (không chọn dịch vụ): không cần cọc, đơn được xác nhận ngay.';
            el('nbSubmitLabel').textContent = 'Đặt bàn & xác nhận';
            el('nbSubmitNoDeposit').style.display = 'none';
        }
    }

    // Mo tu So do ban: chon san ban da bam
    const PREFILL_TABLE = new URLSearchParams(location.search).get('tableId');

    function todayStr() { const t = new Date(); return t.getFullYear() + '-' + pad(t.getMonth() + 1) + '-' + pad(t.getDate()); }
    /** Gio den mac dinh khi Quan ly dat ho: moc 5 phut ke tiep sau hien tai. */
    function nextTime() {
        const d = new Date(); let m = d.getHours() * 60 + d.getMinutes() + 5;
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
        return '';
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
            return;
        }
        if (!date || !time) { recalc(); return; }
        try {
            const res = await fetch(CTX + '/api/tables/availability?bookingDate=' + encodeURIComponent(date)
                + (IS_STAFF ? '&counter=1' : '') + '&arrivalTime=' + encodeURIComponent(time)
                + '&durationHours=' + encodeURIComponent(el('nbDuration') ? el('nbDuration').value : ''));
            const json = await res.json();
            const prev = sel.value;
            sel.innerHTML = '<option value="" data-surcharge="0">-- Chọn bàn --</option>';
            if (!json.success) { el('nbTableHint').textContent = json.message || 'Không tải được bàn.'; recalc(); return; }
            let free = 0;
            (json.data.tables || []).forEach(t => {
                const locked = t.currentSlotStatus === 'BOOKED' || t.currentSlotStatus === 'BLOCKED' || t.status !== 'AVAILABLE';
                const small = Number(t.capacity) < guests;
                const opt = document.createElement('option');
                opt.value = t.tableId;
                opt.dataset.surcharge = t.surcharge || 0;
                opt.disabled = locked || small;
                opt.textContent = 'Bàn ' + t.tableNumber + ' · ' + (t.floorName || '') + ' · ' + (t.areaName || '') + ' · ' + (t.tableTypeLabel || (t.capacity + ' người'))
                    + (locked ? ' (đã có khách)' : (small ? ' (không đủ chỗ)' : ''));
                if (!opt.disabled) free++;
                if (!opt.disabled && (String(t.tableId) === prev || (!prev && String(t.tableId) === PREFILL_TABLE))) opt.selected = true;
                sel.appendChild(opt);
            });
            el('nbTableHint').textContent = free > 0 ? ('Còn ' + free + ' bàn phù hợp.') : 'Không còn bàn phù hợp.';
        } catch (e) {
            el('nbTableHint').textContent = 'Không tải được danh sách bàn.';
        }
        recalc();
    }

    let lastLookup = '';
    let lookupTimer = null;
    let suggestTimer = null;
    let suggestItems = [];
    let suggestIndex = -1;
    const looksComplete = (q) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(q) || /^0\d{9}$/.test(q.replace(/[\s.]/g, ''));
    const esc = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

    /** Dien thong tin tai khoan da chon vao form. */
    function selectCustomer(c) {
        const msg = el('nbLookupMsg');
        el('nbName').value = c.fullName || '';
        el('nbEmail').value = c.email || '';
        el('nbPhone').value = c.phone || '';
        lookedUp = true;
        lastLookup = el('nbLookup').value.trim();
        hideSuggest();
        recalc();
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
            + '<span class="nb-suggest-avatar">' + esc((c.fullName || c.email || '?').trim().charAt(0).toUpperCase()) + '</span>'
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
        el('nbTime').value = nextTime();
        // De trang mo lau ma gio den troi qua -> bo ban da chon, bao chon lai gio
        setInterval(() => { if (arrivalIssue() && el('nbTable').value) loadTables(); }, 30000);
        el('nbLookupBtn').addEventListener('click', lookup);
        el('nbGuestMode').addEventListener('change', e => setGuestMode(e.target.checked));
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
    el('nbTable').addEventListener('change', recalc);
    document.querySelectorAll('select.js-price, input.js-qty').forEach(i => i.addEventListener('change', recalc));
    document.querySelectorAll('input.js-qty').forEach(i => i.addEventListener('input', recalc));
    // Ten, SDT, ngay gio, so nguoi, chu tren banh, loi nhan, ghi chu... -> cap nhat khung Tam tinh ngay
    el('newBookingForm').addEventListener('input', recalc);
    el('newBookingForm').addEventListener('change', recalc);

    // Nut submit nao duoc bam -> che do coc tuong ung
    let submitter = null;
    document.querySelectorAll('#newBookingForm button[type="submit"]').forEach(b => b.addEventListener('click', () => { submitter = b; }));
    el('newBookingForm').addEventListener('submit', function (e) {
        const errs = [];
        if (!IS_STAFF && !lookedUp && !guestMode) errs.push('Tìm và chọn tài khoản khách trước, hoặc tích "Khách chưa có tài khoản web".');
        if (!IS_STAFF && guestMode && !/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(el('nbEmail').value.trim())) errs.push('Nhập email hợp lệ của khách để gửi xác nhận.');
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
        if (errs.length) {
            e.preventDefault();
            if (window.App && App.toast) App.toast(errs[0], 'error'); else alert(errs[0]);
            return;
        }
        el('nbDepositMode').value = submitter && submitter.dataset.deposit ? submitter.dataset.deposit : 'REQUIRED';
        document.querySelectorAll('#newBookingForm button[type="submit"]').forEach(b => b.disabled = true);
    });

    loadTables();
})();
</script>
<script src="${ctx}/assets/js/menu-picker.js?v=20261207b"></script>
<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
