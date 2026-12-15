<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<%-- Tong hop theo danh sach dang loc --%>
<c:set var="sumPaid" value="${0}"/>
<c:set var="sumCash" value="${0}"/>
<c:set var="sumQr" value="${0}"/>
<c:set var="cntPaid" value="${0}"/>
<c:set var="cntCash" value="${0}"/>
<c:set var="cntQr" value="${0}"/>
<c:set var="cntPending" value="${0}"/>
<c:set var="cntFailed" value="${0}"/>
<c:forEach var="p" items="${payments}">
    <c:choose>
        <c:when test="${p.paymentStatus == 'PAID'}">
            <c:set var="sumPaid" value="${sumPaid + p.amount}"/>
            <c:set var="cntPaid" value="${cntPaid + 1}"/>
            <c:choose>
                <c:when test="${p.paymentMethod == 'CASH'}"><c:set var="sumCash" value="${sumCash + p.amount}"/><c:set var="cntCash" value="${cntCash + 1}"/></c:when>
                <c:otherwise><c:set var="sumQr" value="${sumQr + p.amount}"/><c:set var="cntQr" value="${cntQr + 1}"/></c:otherwise>
            </c:choose>
        </c:when>
        <c:when test="${p.paymentStatus == 'FAILED'}"><c:set var="cntFailed" value="${cntFailed + 1}"/></c:when>
        <c:otherwise><c:set var="cntPending" value="${cntPending + 1}"/></c:otherwise>
    </c:choose>
</c:forEach>
<c:set var="hasFilter" value="${not empty keyword or not empty statusFilter or not empty methodFilter or not empty typeFilter or not empty fromDate or not empty toDate}"/>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <%-- ===== Tong quan ===== --%>
        <div class="pl-kpis mb-3">
            <div class="pl-kpi is-main">
                <span class="pl-kpi-ico"><i class="fa-solid fa-sack-dollar"></i></span>
                <div>
                    <div class="pl-kpi-label">Đã thu${hasFilter ? ' (theo bộ lọc)' : ''}</div>
                    <div class="pl-kpi-value"><fmt:formatNumber value="${sumPaid}" type="number" groupingUsed="true"/> đ</div>
                    <div class="pl-kpi-sub">${cntPaid} giao dịch thành công</div>
                </div>
            </div>
            <div class="pl-kpi">
                <span class="pl-kpi-ico is-cash"><i class="fa-solid fa-money-bill-wave"></i></span>
                <div>
                    <div class="pl-kpi-label">Tiền mặt</div>
                    <div class="pl-kpi-value"><fmt:formatNumber value="${sumCash}" type="number" groupingUsed="true"/> đ</div>
                    <div class="pl-kpi-sub">${cntCash} giao dịch</div>
                </div>
            </div>
            <div class="pl-kpi">
                <span class="pl-kpi-ico is-qr"><i class="fa-solid fa-qrcode"></i></span>
                <div>
                    <div class="pl-kpi-label">Chuyển khoản QR</div>
                    <div class="pl-kpi-value"><fmt:formatNumber value="${sumQr}" type="number" groupingUsed="true"/> đ</div>
                    <div class="pl-kpi-sub">${cntQr} giao dịch</div>
                </div>
            </div>
            <div class="pl-kpi">
                <span class="pl-kpi-ico is-warn"><i class="fa-solid fa-triangle-exclamation"></i></span>
                <div>
                    <div class="pl-kpi-label">Cần chú ý</div>
                    <div class="pl-kpi-value">${cntPending} <small>chờ</small> · ${cntFailed} <small>thất bại</small></div>
                    <div class="pl-kpi-sub">Giao dịch chưa hoàn tất</div>
                </div>
            </div>
        </div>

        <%-- ===== Bo loc ===== --%>
        <div class="card mb-3">
            <form id="payFilter" method="get" action="${ctx}${portalBase}/payments" class="card-body pl-filter">
                <c:if test="${portal == 'staff'}"><input type="hidden" name="history" value="1"></c:if>
                <div class="pl-f-search">
                    <label class="form-label" for="payKw">Tìm kiếm</label>
                    <div class="pl-search">
                        <i class="fa-solid fa-magnifying-glass"></i>
                        <input id="payKw" name="keyword" type="search" class="form-control"
                               value="<c:out value='${keyword}'/>" placeholder="Mã giao dịch, mã đơn BK..., tên khách">
                    </div>
                </div>
                <div>
                    <label class="form-label" for="payMethod">Phương thức</label>
                    <select id="payMethod" name="method" class="form-select">
                        <option value="">Tất cả</option>
                        <option value="CASH" ${methodFilter == 'CASH' ? 'selected' : ''}>Tiền mặt</option>
                        <option value="QR" ${methodFilter == 'QR' ? 'selected' : ''}>Chuyển khoản QR</option>
                    </select>
                </div>
                <div>
                    <label class="form-label" for="payType">Loại thanh toán</label>
                    <select id="payType" name="type" class="form-select">
                        <option value="">Tất cả</option>
                        <option value="DEPOSIT" ${typeFilter == 'DEPOSIT' ? 'selected' : ''}>Đặt cọc</option>
                        <option value="REMAINING_AT_STORE" ${typeFilter == 'REMAINING_AT_STORE' ? 'selected' : ''}>Thanh toán tại quán</option>
                        <option value="FULL_PREPAY" ${typeFilter == 'FULL_PREPAY' ? 'selected' : ''}>Trả trước toàn bộ</option>
                    </select>
                </div>
                <div>
                    <label class="form-label" for="payFrom">Từ ngày</label>
                    <input id="payFrom" name="fromDate" type="date" class="form-control" value="<c:out value='${fromDate}'/>">
                </div>
                <div>
                    <label class="form-label" for="payTo">Đến ngày</label>
                    <input id="payTo" name="toDate" type="date" class="form-control" value="<c:out value='${toDate}'/>">
                </div>
                <input type="hidden" id="payStatus" name="status" value="<c:out value='${statusFilter}'/>">
                <div class="pl-f-foot">
                    <div class="pl-presets">
                        <span>Nhanh:</span>
                        <button type="button" class="pl-preset" data-range="today">Hôm nay</button>
                        <button type="button" class="pl-preset" data-range="7">7 ngày qua</button>
                        <button type="button" class="pl-preset" data-range="month">Tháng này</button>
                    </div>
                    <div class="pl-actions">
                        <c:if test="${hasFilter}">
                            <a href="${ctx}${portalBase}/payments${portal == 'staff' ? '?history=1' : ''}" class="btn btn-ghost btn-sm"><i class="fa-solid fa-xmark"></i> Xóa bộ lọc</a>
                        </c:if>
                        <button type="submit" class="btn btn-primary btn-sm"><i class="fa-solid fa-filter"></i> Lọc giao dịch</button>
                    </div>
                </div>
            </form>
        </div>

        <%-- ===== Bang giao dich ===== --%>
        <div class="card">
            <div class="card-header pl-head">
                <h3 class="mb-0">Lịch sử giao dịch <span class="pl-count">${fn:length(payments)}</span></h3>
                <div class="pl-tabs" role="tablist" aria-label="Lọc theo trạng thái">
                    <button type="button" class="pl-tab ${empty statusFilter ? 'is-on' : ''}" data-status="">Tất cả</button>
                    <button type="button" class="pl-tab ${statusFilter == 'PAID' ? 'is-on' : ''}" data-status="PAID"><i class="pl-dot is-paid"></i>Đã thanh toán</button>
                    <button type="button" class="pl-tab ${statusFilter == 'PENDING' ? 'is-on' : ''}" data-status="PENDING"><i class="pl-dot is-pending"></i>Chờ xác nhận</button>
                    <button type="button" class="pl-tab ${statusFilter == 'FAILED' ? 'is-on' : ''}" data-status="FAILED"><i class="pl-dot is-failed"></i>Thất bại</button>
                </div>
            </div>
            <div class="table-responsive">
                <table class="data-table pl-table" data-pager="page">
                    <colgroup>
                        <col style="width: 25%;">
                        <col style="width: 19%;">
                        <col style="width: 14%;">
                        <col style="width: 14%;">
                        <col style="width: 14%;">
                        <col style="width: 14%;">
                    </colgroup>
                    <thead>
                        <tr>
                            <th>Giao dịch</th>
                            <th>Đơn &amp; khách hàng</th>
                            <th class="pl-c">Loại thanh toán</th>
                            <th class="pl-r">Số tiền</th>
                            <th class="pl-c">Trạng thái</th>
                            <th class="pl-c">Đối soát</th>
                        </tr>
                    </thead>
                    <tbody>
                        <c:choose>
                            <c:when test="${empty payments}">
                                <tr><td colspan="6" class="pl-empty">
                                    <i class="fa-regular fa-folder-open"></i>
                                    <div>${hasFilter ? 'Không có giao dịch nào khớp bộ lọc.' : 'Chưa có giao dịch thanh toán nào.'}</div>
                                </td></tr>
                            </c:when>
                            <c:otherwise>
                                <c:forEach var="p" items="${payments}">
                                    <c:set var="isCash" value="${p.paymentMethod == 'CASH'}"/>
                                    <tr class="pl-row is-${fn:toLowerCase(p.paymentStatus)}">
                                        <td>
                                            <div class="pl-txn">
                                                <span class="pl-method ${isCash ? 'is-cash' : 'is-qr'}" title="${isCash ? 'Tiền mặt' : 'Chuyển khoản QR'}">
                                                    <i class="fa-solid ${isCash ? 'fa-money-bill-wave' : 'fa-qrcode'}"></i>
                                                </span>
                                                <div class="pl-txn-text">
                                                    <div class="pl-method-name">
                                                        <c:choose>
                                                            <c:when test="${isCash}">Tiền mặt</c:when>
                                                            <c:when test="${p.paymentMethod == 'QR'}">Chuyển khoản QR</c:when>
                                                            <c:otherwise><span data-status-code><c:out value="${p.paymentMethod}"/></span></c:otherwise>
                                                        </c:choose>
                                                    </div>
                                                    <code class="pl-code"><c:out value="${p.transactionCode}"/></code>
                                                    <c:choose>
                                                        <c:when test="${not empty p.paidAt}"><div class="pl-time"><i class="fa-regular fa-clock"></i> <c:out value="${p.paidAtLabel}"/></div></c:when>
                                                        <c:otherwise><div class="pl-time" data-txn-time="<c:out value='${p.transactionCode}'/>"><i class="fa-regular fa-clock"></i> Chưa ghi nhận thanh toán</div></c:otherwise>
                                                    </c:choose>
                                                </div>
                                            </div>
                                        </td>
                                        <td>
                                            <a class="pl-booking" href="${ctx}${portalBase}/bookings/detail?id=${p.bookingId}"><c:out value="${p.bookingCode}"/></a>
                                            <div class="pl-customer" data-cust-bid="${p.bookingId}"><i class="fa-regular fa-user"></i> <c:out value="${empty p.customerName ? 'Khách lẻ' : p.customerName}"/></div>
                                            <a class="pl-invoice-btn" target="_blank" rel="noopener"
                                               href="${ctx}/booking/invoice?id=${p.bookingId}&portal=${portalBase == '/staff' ? 'staff' : 'admin'}"
                                               title="Mở hóa đơn chi tiết của đơn ${p.bookingCode} (tab mới)"><i class="fa-solid fa-file-invoice"></i> Xem hóa đơn</a>
                                        </td>
                                        <td class="pl-c">
                                            <span class="pl-type pl-type-${fn:toLowerCase(p.paymentType)}">
                                                <c:choose>
                                                    <c:when test="${p.paymentType == 'DEPOSIT'}">Tiền cọc</c:when>
                                                    <c:when test="${p.paymentType == 'REMAINING_AT_STORE'}">Thanh toán tại quán</c:when>
                                                    <c:when test="${p.paymentType == 'FULL_PREPAY'}">Trả trước toàn bộ</c:when>
                                                    <c:otherwise><span data-status-code><c:out value="${p.paymentType}"/></span></c:otherwise>
                                                </c:choose>
                                            </span>
                                        </td>
                                        <td class="pl-r">
                                            <span class="pl-amount"><fmt:formatNumber value="${p.amount}" type="number" groupingUsed="true"/> đ</span>
                                            <c:if test="${isCash and p.cashReceived != null and p.cashReceived > 0}">
                                                <div class="pl-cash-note"><span>Khách đưa <fmt:formatNumber value="${p.cashReceived}" type="number" groupingUsed="true"/></span><span>Thối <fmt:formatNumber value="${empty p.changeAmount ? 0 : p.changeAmount}" type="number" groupingUsed="true"/></span></div>
                                            </c:if>
                                        </td>
                                        <td class="pl-c">
                                            <c:choose>
                                                <c:when test="${p.paymentStatus == 'PAID'}"><span class="pl-status is-paid">Đã thanh toán</span></c:when>
                                                <c:when test="${p.paymentStatus == 'FAILED'}"><span class="pl-status is-failed">Thất bại</span></c:when>
                                                <c:otherwise><span class="pl-status is-pending">Chờ xác nhận</span></c:otherwise>
                                            </c:choose>
                                        </td>
                                        <td class="pl-c">
                                            <c:choose>
                                                <c:when test="${p.paymentStatus == 'PENDING'}">
                                                    <div class="pl-recon is-wait"><i class="fa-regular fa-hourglass-half"></i> Chờ khách hoàn tất</div>
                                                    <form method="post" action="${ctx}${portalBase}/payments" style="display: inline;"
                                                          data-confirm="Đánh dấu giao dịch ${p.transactionCode} là thất bại?">
                                                        <input type="hidden" name="paymentId" value="${p.paymentId}">
                                                        <input type="hidden" name="paymentStatus" value="FAILED">
                                                        <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">Đánh dấu thất bại</button>
                                                    </form>
                                                </c:when>
                                                <c:when test="${p.paymentStatus == 'PAID'}">
                                                    <span class="pl-recon is-ok"><i class="fa-solid fa-circle-check"></i> Đã đối soát</span>
                                                </c:when>
                                                <c:otherwise>
                                                    <span class="pl-recon"><i class="fa-solid fa-ban"></i> Không thành công</span>
                                                </c:otherwise>
                                            </c:choose>
                                        </td>
                                    </tr>
                                </c:forEach>
                            </c:otherwise>
                        </c:choose>
                    </tbody>
                </table>
            </div>
        </div>
    </main>
</div>

<style>
    .pl-kpis { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 14px; }
    .pl-kpi { display: flex; gap: 12px; align-items: center; padding: 16px 18px; border-radius: 16px; background: #FFF; border: 1px solid var(--color-border); }
    .pl-kpi.is-main { background: linear-gradient(135deg, #7B1E3B 0%, #4E1226 100%); border-color: transparent; color: #FFF; }
    .pl-kpi-ico { flex: 0 0 42px; height: 42px; border-radius: 12px; display: grid; place-items: center; font-size: 1.05rem; background: #FBEFF3; color: var(--color-primary); }
    .pl-kpi.is-main .pl-kpi-ico { background: rgba(255, 255, 255, .15); color: #FFF; }
    .pl-kpi-ico.is-cash { background: #E7F5EE; color: #1E7E57; }
    .pl-kpi-ico.is-qr { background: #E8F0FE; color: #1D4ED8; }
    .pl-kpi-ico.is-warn { background: #FEF3C7; color: #B45309; }
    .pl-kpi-label { font-size: 0.76rem; font-weight: 700; color: var(--color-text-muted); }
    .pl-kpi.is-main .pl-kpi-label, .pl-kpi.is-main .pl-kpi-sub { color: rgba(255, 255, 255, .78); }
    .pl-kpi > div { min-width: 0; }
    .pl-kpi-value { font-size: 1.15rem; font-weight: 800; line-height: 1.3; font-variant-numeric: tabular-nums; overflow-wrap: anywhere; }
    .pl-kpi-value small { font-size: 0.72rem; font-weight: 700; color: var(--color-text-muted); }
    .pl-kpi-sub { font-size: 0.74rem; color: var(--color-text-muted); }

    .pl-filter { display: grid; grid-template-columns: minmax(240px, 2fr) repeat(4, minmax(140px, 1fr)); gap: 12px; align-items: end; }
    .pl-filter .form-label { font-size: 0.76rem; }
    .pl-search { position: relative; }
    .pl-search i { position: absolute; left: 12px; top: 50%; transform: translateY(-50%); color: var(--color-text-muted); font-size: 0.82rem; pointer-events: none; }
    .pl-search .form-control { padding-left: 34px; }
    .pl-f-foot { grid-column: 1 / -1; display: flex; flex-wrap: wrap; gap: 10px; align-items: center; justify-content: space-between; padding-top: 12px; border-top: 1px dashed var(--color-border); }
    .pl-presets { display: flex; flex-wrap: wrap; gap: 6px; align-items: center; font-size: 0.78rem; color: var(--color-text-muted); }
    .pl-preset { border: 1px solid var(--color-border); background: #FFF; border-radius: 999px; padding: 4px 12px; font-size: 0.78rem; font-weight: 600; cursor: pointer; color: var(--color-text); }
    .pl-preset:hover { border-color: var(--color-primary); color: var(--color-primary); }
    .pl-actions { display: flex; gap: 8px; }

    .pl-head { display: flex; flex-wrap: wrap; gap: 10px; align-items: center; justify-content: space-between; }
    .pl-count { display: inline-block; margin-left: 6px; padding: 1px 9px; border-radius: 999px; font-size: 0.74rem; background: #F3EEF0; color: var(--color-text-muted); vertical-align: 2px; }
    .pl-tabs { display: inline-flex; flex-wrap: wrap; gap: 2px; padding: 3px; border-radius: 12px; background: var(--color-bg, #FAF5F6); border: 1px solid var(--color-border); }
    .pl-tab { border: 0; background: transparent; padding: 6px 12px; border-radius: 9px; font-size: 0.8rem; font-weight: 700; color: var(--color-text-muted); cursor: pointer; display: inline-flex; align-items: center; gap: 6px; }
    .pl-tab:hover { color: var(--color-text); }
    .pl-tab.is-on { background: #FFF; color: var(--color-primary); box-shadow: 0 1px 3px rgba(50, 18, 28, .12); }
    .pl-dot { display: inline-block; width: 7px; height: 7px; border-radius: 50%; }
    .pl-dot.is-paid { background: #1E7E57; }
    .pl-dot.is-pending { background: #D97706; }
    .pl-dot.is-failed { background: #DC2626; }

    .pl-table { table-layout: fixed; width: 100%; min-width: 960px; }
    .pl-table td { vertical-align: middle; padding-top: 12px; padding-bottom: 12px; }
    .pl-table .pl-c { text-align: center; }
    .pl-table .pl-r { text-align: right; padding-right: 28px; }
    .pl-table td > * { max-width: 100%; }
    .pl-txn { display: flex; gap: 12px; align-items: center; min-width: 0; }
    .pl-method { flex: 0 0 36px; height: 36px; border-radius: 10px; display: grid; place-items: center; font-size: 0.92rem; }
    .pl-method.is-cash { background: #E7F5EE; color: #1E7E57; }
    .pl-method.is-qr { background: #E8F0FE; color: #1D4ED8; }
    .pl-txn-text { min-width: 0; display: grid; gap: 1px; }
    .pl-method-name { font-size: 0.84rem; font-weight: 700; }
    .pl-code { font-size: 0.72rem; color: var(--color-text-muted); background: none; padding: 0; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; display: block; }
    .pl-time { font-size: 0.74rem; color: var(--color-text-muted); }
    .pl-booking { font-weight: 800; color: var(--color-primary); font-size: 0.88rem; white-space: nowrap; }
    .pl-customer { font-size: 0.8rem; color: var(--color-text); margin-top: 2px; }
    .pl-customer i { color: var(--color-text-muted); font-size: 0.72rem; margin-right: 2px; }
    .pl-type { display: inline-block; font-size: 0.76rem; font-weight: 700; padding: 3px 10px; border-radius: 8px; background: #F3EEF0; color: #6B5960; white-space: nowrap; }
    .pl-type-deposit { background: #FDF3E1; color: #8A5A12; }
    .pl-type-remaining_at_store { background: #F1ECF8; color: #5B3F8C; }
    .pl-type-full_prepay { background: #E6F4F1; color: #17665A; }
    .pl-amount { font-weight: 800; font-size: 0.94rem; color: var(--color-text); font-variant-numeric: tabular-nums; white-space: nowrap; }
    .pl-cash-note { font-size: 0.7rem; color: var(--color-text-muted); display: grid; justify-items: end; line-height: 1.35; margin-top: 2px; }
    .pl-cash-note span { white-space: nowrap; }
    .pl-status { display: inline-flex; align-items: center; gap: 6px; font-size: 0.76rem; font-weight: 700; padding: 3px 10px; border-radius: 999px; white-space: nowrap; }
    .pl-status::before { content: ''; width: 6px; height: 6px; border-radius: 50%; background: currentColor; }
    .pl-status.is-paid { background: #E7F5EE; color: #1E7E57; }
    .pl-status.is-pending { background: #FEF3C7; color: #B45309; }
    .pl-status.is-failed { background: #FDECEC; color: #C02626; }
    .pl-invoice-btn { display: inline-flex; align-items: center; gap: 5px; margin-top: 6px; padding: 3px 10px; border: 1px solid var(--color-border, #E7D9DC); border-radius: 999px; font-size: 0.74rem; font-weight: 700; color: var(--color-primary); background: #fff; text-decoration: none; white-space: nowrap; }
    .pl-invoice-btn:hover { background: var(--color-primary); border-color: var(--color-primary); color: #fff; }
    .pl-recon { font-size: 0.78rem; color: var(--color-text-muted); white-space: nowrap; }
    .pl-recon.is-ok { color: #1E7E57; font-weight: 700; }
    .pl-recon.is-wait { display: block; color: #B45309; font-weight: 700; margin-bottom: 4px; }
    .pl-row.is-failed .pl-amount { color: var(--color-text-muted); text-decoration: line-through; font-weight: 600; }
    .pl-row.is-failed .pl-method { filter: grayscale(1); opacity: .6; }
    .pl-row.is-pending { background: #FFFDF5; }
    .pl-empty { text-align: center; padding: 40px 16px !important; color: var(--color-text-muted); }
    .pl-empty i { font-size: 1.8rem; margin-bottom: 8px; opacity: .6; }

    @media (max-width: 1100px) {
        .pl-kpis { grid-template-columns: repeat(2, minmax(0, 1fr)); }
        .pl-filter { grid-template-columns: repeat(2, minmax(0, 1fr)); }
        .pl-f-search { grid-column: 1 / -1; }
    }
    @media (max-width: 560px) {
        .pl-kpis, .pl-filter { grid-template-columns: 1fr; }
    }
</style>

<script>
(function () {
    var form = document.getElementById('payFilter');
    if (!form) return;
    function pad(n) { return (n < 10 ? '0' : '') + n; }
    function iso(d) { return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate()); }

    // Tab trang thai: dat gia tri roi gui bo loc (giu nguyen cac dieu kien khac)
    document.querySelectorAll('.pl-tab').forEach(function (b) {
        b.addEventListener('click', function () {
            document.getElementById('payStatus').value = b.getAttribute('data-status') || '';
            form.submit();
        });
    });

    // Khoang ngay nhanh
    document.querySelectorAll('.pl-preset').forEach(function (b) {
        b.addEventListener('click', function () {
            var now = new Date(), from = new Date(now.getFullYear(), now.getMonth(), now.getDate());
            var r = b.getAttribute('data-range');
            if (r === '7') from.setDate(from.getDate() - 6);
            if (r === 'month') from = new Date(now.getFullYear(), now.getMonth(), 1);
            document.getElementById('payFrom').value = iso(from);
            document.getElementById('payTo').value = iso(now);
            form.submit();
        });
    });

    // Giao dich chua thanh toan: lay gio tao tu ma giao dich (VD QR-20261207202929-505)
    document.querySelectorAll('[data-txn-time]').forEach(function (el) {
        var m = /(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})\d{2}/.exec(el.getAttribute('data-txn-time') || '');
        if (m) el.lastChild.textContent = ' Tạo lúc ' + m[3] + '/' + m[2] + '/' + m[1] + ' ' + m[4] + ':' + m[5];
    });
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
