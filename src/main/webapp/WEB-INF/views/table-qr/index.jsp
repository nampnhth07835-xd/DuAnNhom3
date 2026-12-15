<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="tq-body" data-no-live>
<style>
    .tq-body { background: #FBF6F1; min-height: 100vh; }
    .tq-wrap { max-width: 560px; margin: 0 auto; padding: 14px 12px 90px; }
    .tq-head { background: linear-gradient(135deg, #7B1E3B, #A23A5C); color: #fff; border-radius: 16px; padding: 16px 18px; box-shadow: 0 8px 24px rgba(123,30,59,.25); }
    .tq-head h1 { font-size: 1.35rem; margin: 0; color: #fff; }
    .tq-head .tq-sub { opacity: .9; font-size: .86rem; margin-top: 4px; }
    .tq-money { display: grid; grid-template-columns: repeat(2, 1fr); gap: 8px; margin-top: 12px; }
    .tq-money div { background: rgba(255,255,255,.14); border-radius: 10px; padding: 8px 10px; }
    .tq-money span { display: block; font-size: .74rem; opacity: .85; }
    .tq-money strong { font-size: 1.02rem; }
    .tq-card { background: #fff; border: 1px solid #EEE2D8; border-radius: 14px; padding: 14px; margin-top: 12px; }
    .tq-card h2 { font-size: 1rem; margin: 0 0 10px; color: #7B1E3B; display: flex; align-items: center; gap: 8px; }
    .tq-line { display: flex; justify-content: space-between; gap: 10px; padding: 7px 0; border-bottom: 1px dashed #F0E6E0; font-size: .9rem; }
    .tq-line:last-child { border-bottom: 0; }
    .tq-st { font-size: .74rem; font-weight: 700; border-radius: 999px; padding: 2px 9px; white-space: nowrap; align-self: center; }
    .tq-st.cooking { background: #FEF3C7; color: #92400E; }
    .tq-st.served { background: #DCFCE7; color: #166534; }
    .tq-st.wait { background: #E0E7FF; color: #3730A3; }
    .tq-st.no { background: #FEE2E2; color: #991B1B; }
    .tq-actions { display: grid; grid-template-columns: repeat(2, 1fr); gap: 8px; }
    .tq-actions button { border: 1px solid #E9D5DC; background: #FFF7FA; color: #7B1E3B; border-radius: 12px; padding: 12px 8px; font-weight: 700; font-size: .88rem; cursor: pointer; }
    .tq-actions button i { display: block; font-size: 1.2rem; margin-bottom: 4px; }
    .tq-grid { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px; margin-top: 10px; padding-bottom: 12px; }
    @media (max-width: 480px) { .tq-grid { grid-template-columns: 1fr; } }
    .tq-item { display: flex; flex-direction: column; gap: 8px; padding: 10px; border: 1.5px solid #EEE2D8; border-radius: 14px; background: #FFF; transition: border-color .15s, background .15s; }
    .tq-item.is-picked { border-color: #7B1E3B; background: #FFF7FA; }
    .tq-thumb { width: 100%; height: 120px; border-radius: 10px; overflow: hidden; border: 1px solid #EEE2D8; background: #FBF6F3; display: flex; align-items: center; justify-content: center; color: #B49A8E; }
    .tq-thumb img { width: 100%; height: 100%; object-fit: cover; display: block; }
    .tq-item-info { min-width: 0; }
    .tq-item .nm { font-weight: 700; font-size: .9rem; display: block; line-height: 1.3; color: #2D1F24; }
    .tq-item .pr { color: #7B1E3B; font-size: .86rem; font-weight: 700; margin-top: 2px; display: block; }
    .tq-qty { display: flex; align-items: center; justify-content: space-between; gap: 6px; margin-top: auto; }
    .tq-step-btn { width: 32px; height: 32px; border: 1px solid #E5D5CC; border-radius: 9px; background: #FFF; color: #7B1E3B; font-weight: 800; font-size: 1rem; cursor: pointer; display: inline-flex; align-items: center; justify-content: center; }
    .tq-step-btn.plus { background: #7B1E3B; border-color: #7B1E3B; color: #FFF; }
    .tq-qty input { width: 46px; text-align: center; padding: 5px; border: 1px solid #E5D5CC; border-radius: 8px; font-weight: 700; }
    .tq-cart-bar { position: sticky; bottom: -18px; margin: 12px -18px -18px; padding: 12px 18px; background: #FFF; border-top: 1px solid #EEE2D8; box-shadow: 0 -6px 18px rgba(0,0,0,.06); display: grid; gap: 8px; }
    .tq-cart-sum { display: flex; justify-content: space-between; align-items: center; font-size: .9rem; }
    .tq-tabs { display: flex; gap: 6px; overflow-x: auto; padding: 4px 0 6px; }
    .tq-tab { flex: none; padding: 5px 12px; border-radius: 999px; border: 1px solid #E9D5DC; background: #FFF; color: #5E4B52; font-size: .8rem; font-weight: 600; cursor: pointer; }
    .tq-tab.is-active { background: #7B1E3B; border-color: #7B1E3B; color: #FFF; }
    .tq-search { width: 100%; padding: 10px 12px; border: 1px solid #E5D5CC; border-radius: 10px; margin-bottom: 6px; }
    .tq-cat { grid-column: 1 / -1; font-size: .76rem; font-weight: 800; color: #7B1E3B; text-transform: uppercase; margin-top: 6px; padding-bottom: 4px; border-bottom: 1px solid #F3ECE7; }
    .tq-pay { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
    .tq-pay label { border: 2px solid #E9D5DC; border-radius: 12px; padding: 12px; text-align: center; font-weight: 700; cursor: pointer; }
    .tq-pay input { display: none; }
    .tq-pay input:checked + span { color: #7B1E3B; }
    .tq-pay label:has(input:checked) { border-color: #7B1E3B; background: #FFF7FA; }
    .tq-btn { width: 100%; border: 0; border-radius: 12px; padding: 12px; font-weight: 800; background: #7B1E3B; color: #fff; font-size: .95rem; cursor: pointer; }
    .tq-modal { position: fixed; inset: 0; background: rgba(0,0,0,.45); display: none; align-items: flex-end; justify-content: center; z-index: 50; }
    .tq-modal.open { display: flex; }
    .tq-sheet { background: #fff; width: 100%; max-width: 560px; border-radius: 18px 18px 0 0; padding: 18px; max-height: 85vh; overflow: auto; }
    .tq-muted { color: #8A7A72; font-size: .82rem; }
    .tq-invalid { text-align: center; padding: 40px 18px; }
</style>
<div class="tq-wrap">
<c:choose>
<c:when test="${invalidToken}">
    <c:if test="${not empty reviewCode}">
    <div class="tq-card tq-invalid">
        <div style="font-size: 2.4rem; color: #7B1E3B;"><i class="fa-solid fa-star"></i></div>
        <h2 style="justify-content: center;">Cảm ơn quý khách đã dùng bữa!</h2>
        <p class="tq-muted">Bữa ăn của đơn <strong><c:out value="${reviewCode}"/></strong> đã kết thúc. Quý khách có thể chấm sao và để lại nhận xét, không cần tạo tài khoản.</p>
        <a href="${ctx}/review?code=<c:out value='${reviewCode}'/>" class="tq-btn" style="display: inline-block; text-decoration: none; width: auto; padding: 10px 18px;"><i class="fa-solid fa-star"></i> Đánh giá bữa ăn</a>
    </div>
    </c:if>
    <c:if test="${empty reviewCode}">
    <div class="tq-card tq-invalid">
        <div style="font-size: 2.4rem; color: #7B1E3B;"><i class="fa-solid fa-qrcode"></i></div>
        <h2 style="justify-content: center;">Mã QR không còn hiệu lực</h2>
        <p class="tq-muted">Bàn này chưa có khách check-in hoặc lượt dùng bữa đã kết thúc. Quý khách vui lòng nhờ nhân viên hỗ trợ.</p>
        <a href="${ctx}/menu" class="tq-btn" style="display: inline-block; text-decoration: none; width: auto; padding: 10px 18px;">Xem thực đơn nhà hàng</a>
    </div>
    </c:if>
</c:when>
<c:otherwise>
    <c:set var="qb" value="${qrBooking}"/>
    <div class="tq-head">
        <div style="font-size: .8rem; opacity: .85;"><i class="fa-solid fa-champagne-glasses"></i> <c:choose><c:when test="${not empty brandName}"><c:out value="${brandName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose></div>
        <h1>Bàn <c:out value="${qb.tableNumber}"/></h1>
        <div class="tq-sub">Xin chào <strong><c:out value="${qb.bookerName}"/></strong> · ${qb.guestCount} khách
            <c:if test="${not empty qb.floorName or not empty qb.areaName}"> · <c:out value="${qb.floorName}"/> <c:out value="${qb.areaName}"/></c:if></div>
        <div class="tq-money">
            <div><span>Tạm tính</span><strong><fmt:formatNumber value="${qb.totalAmount}" type="number" groupingUsed="true"/> đ</strong></div>
            <div><span>Còn phải trả</span><strong><fmt:formatNumber value="${qb.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></div>
        </div>
    </div>

    <div class="tq-card">
        <h2><i class="fa-solid fa-hand-pointer"></i> Quý khách cần gì?</h2>
        <div class="tq-actions">
            <button type="button" onclick="tqOpen('tqOrder')"><i class="fa-solid fa-utensils"></i>Gọi thêm món</button>
            <button type="button" onclick="tqOpen('tqCall')"><i class="fa-solid fa-bell-concierge"></i>Gọi nhân viên</button>
            <button type="button" onclick="tqOpen('tqPay')"><i class="fa-solid fa-receipt"></i>Yêu cầu thanh toán</button>
            <button type="button" onclick="location.reload()"><i class="fa-solid fa-rotate"></i>Cập nhật tiến độ</button>
        </div>
    </div>

    <c:if test="${not empty requests}">
        <div class="tq-card">
            <h2><i class="fa-regular fa-paper-plane"></i> Yêu cầu đã gửi</h2>
            <c:forEach var="r" items="${requests}" end="7">
                <div class="tq-line">
                    <span>
                        <c:choose>
                            <c:when test="${r.type == 'ORDER_ITEM'}">${r.quantity} × <c:out value="${r.itemName}"/></c:when>
                            <c:otherwise><c:out value="${r.typeLabel}"/><c:if test="${not empty r.note}">: <c:out value="${r.note}"/></c:if></c:otherwise>
                        </c:choose>
                        <span class="tq-muted"> · ${r.createdAtText}</span>
                    </span>
                    <span class="tq-st ${r.status == 'WAIT_CONFIRM' ? 'wait' : (r.status == 'REJECTED' ? 'no' : 'served')}"><c:out value="${r.statusLabel}"/></span>
                </div>
            </c:forEach>
        </div>
    </c:if>

    <div class="tq-card">
        <h2><i class="fa-solid fa-bowl-food"></i> Món của bàn</h2>
        <c:if test="${empty menuLines}"><p class="tq-muted mb-0">Bàn chưa gọi món nào. Bấm "Gọi thêm món" để chọn.</p></c:if>
        <c:forEach var="ml" items="${menuLines}">
            <div class="tq-line">
                <span><strong>${ml.quantity} ×</strong> <c:out value="${ml.itemName}"/><c:if test="${ml.inCombo}"> <span class="tq-muted">(trong combo)</span></c:if></span>
                <c:choose>
                    <c:when test="${ml.prepStatus == 'COMPLETED'}"><span class="tq-st served"><i class="fa-solid fa-check"></i> Đã lên</span></c:when>
                    <c:otherwise><span class="tq-st cooking"><i class="fa-solid fa-fire-burner"></i> Đang làm</span></c:otherwise>
                </c:choose>
            </div>
        </c:forEach>
    </div>

    <c:if test="${not empty services}">
        <div class="tq-card">
            <h2><i class="fa-solid fa-gift"></i> Dịch vụ</h2>
            <c:forEach var="s" items="${services}">
                <div class="tq-line">
                    <span><c:out value="${s.itemName}"/></span>
                    <span class="tq-st ${s.completed ? 'served' : 'cooking'}">${s.completed ? 'Đã lên' : 'Đang chuẩn bị'}</span>
                </div>
            </c:forEach>
        </div>
    </c:if>
    <p class="tq-muted" style="text-align: center; margin-top: 14px;">Mã đơn <c:out value="${qb.bookingCode}"/> · trang tự cập nhật khi bếp lên món</p>

    <%-- Goi them mon (chon nhieu mon cung luc + hien thi day du hinh anh mon an) --%>
    <div class="tq-modal" id="tqOrder" onclick="if (event.target === this) tqClose(this.id)">
        <form method="post" action="${ctx}/table-qr" class="tq-sheet" id="tqBatchForm" style="max-width: 720px;">
            <input type="hidden" name="token" value="${fn:escapeXml(qb.token)}">
            <input type="hidden" name="action" value="orderBatch">
            <div style="display: flex; justify-content: space-between; align-items: center;">
                <h2 style="margin: 0; color: #7B1E3B; font-size: 1.05rem;">Gọi thêm món</h2>
                <button type="button" onclick="tqClose('tqOrder')" style="border: 0; background: none; font-size: 1.4rem;">&times;</button>
            </div>
            <p class="tq-muted">Chọn số lượng cho nhiều món cùng lúc rồi bấm gửi một lần. Nhân viên sẽ xác nhận và lên món nhanh.</p>
            <input type="search" class="tq-search" id="tqSearch" placeholder="Tìm món..." autocomplete="off">
            <div class="tq-tabs" id="tqCatTabs">
                <button type="button" class="tq-tab is-active" data-filter="ALL">Tất cả</button>
            </div>
            <div class="tq-grid" id="tqGrid">
                <c:forEach var="mi" items="${menuItems}">
                    <c:set var="imgSrc" value=""/>
                    <c:if test="${not empty mi.imageUrl}">
                        <c:choose>
                            <c:when test="${fn:startsWith(mi.imageUrl, 'http')}"><c:set var="imgSrc" value="${mi.imageUrl}"/></c:when>
                            <c:when test="${fn:startsWith(mi.imageUrl, '/')}"><c:set var="imgSrc" value="${ctx}${mi.imageUrl}"/></c:when>
                            <c:otherwise><c:set var="imgSrc" value="${ctx}/${mi.imageUrl}"/></c:otherwise>
                        </c:choose>
                    </c:if>
                    <div class="tq-item" data-name="${fn:escapeXml(fn:toLowerCase(mi.itemName))}"
                         data-item-cat="<c:out value='${mi.category}'/>" data-price="${mi.unitPrice}">
                        <input type="hidden" name="itemId" value="${mi.itemId}">
                        <div class="tq-thumb">
                            <c:choose>
                                <c:when test="${not empty imgSrc}">
                                    <img src="${imgSrc}" alt="<c:out value='${mi.itemName}'/>" loading="lazy"
                                         onerror="this.style.display='none'; this.nextElementSibling.style.display='flex';">
                                    <span style="display:none; align-items:center; justify-content:center; width:100%; height:100%; font-size:1.6rem;"><i class="fa-solid fa-utensils"></i></span>
                                </c:when>
                                <c:otherwise><i class="fa-solid fa-utensils" style="font-size: 1.6rem;"></i></c:otherwise>
                            </c:choose>
                        </div>
                        <div class="tq-item-info">
                            <span class="nm"><c:out value="${mi.itemName}"/></span>
                            <span class="pr"><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/> đ</span>
                        </div>
                        <div class="tq-qty">
                            <button type="button" class="tq-step-btn" onclick="tqStepQty(this, -1)" aria-label="Giảm">&minus;</button>
                            <input type="number" name="quantity" min="0" max="20" value="0" aria-label="Số lượng" oninput="tqUpdateCart()">
                            <button type="button" class="tq-step-btn plus" onclick="tqStepQty(this, 1)" aria-label="Tăng">+</button>
                        </div>
                    </div>
                </c:forEach>
            </div>
            <div class="tq-cart-bar">
                <input type="text" name="note" maxlength="200" class="tq-search" style="margin: 0;" placeholder="Ghi chú cho bếp (VD: ít cay, không hành...)">
                <div class="tq-cart-sum">
                    <span>Đã chọn: <strong id="tqCartCount">0 món</strong></span>
                    <strong id="tqCartTotal" style="color: #7B1E3B;">0 đ</strong>
                </div>
                <button type="submit" class="tq-btn" id="tqCartSubmit" disabled>
                    <i class="fa-solid fa-paper-plane"></i> Gửi gọi món
                </button>
            </div>
        </form>
    </div>

    <%-- Goi nhan vien --%>
    <div class="tq-modal" id="tqCall" onclick="if (event.target === this) tqClose(this.id)">
        <form class="tq-sheet" method="post" action="${ctx}/table-qr">
            <input type="hidden" name="token" value="${fn:escapeXml(qb.token)}">
            <input type="hidden" name="action" value="call">
            <h2 style="margin-top: 0; color: #7B1E3B; font-size: 1.05rem;">Gọi nhân viên</h2>
            <div class="tq-pay" style="grid-template-columns: 1fr 1fr;">
                <c:forEach var="rs" items="${callReasons}" varStatus="st">
                    <label><input type="radio" name="reason" value="${rs}" ${st.first ? 'checked' : ''}><span><c:out value="${rs}"/></span></label>
                </c:forEach>
            </div>
            <input type="text" name="note" maxlength="200" class="tq-search" style="margin-top: 10px;" placeholder="Ghi chú thêm (không bắt buộc)">
            <button type="submit" class="tq-btn"><i class="fa-solid fa-bell"></i> Gọi nhân viên</button>
        </form>
    </div>

    <%-- Yeu cau thanh toan --%>
    <div class="tq-modal" id="tqPay" onclick="if (event.target === this) tqClose(this.id)">
        <form class="tq-sheet" method="post" action="${ctx}/table-qr">
            <input type="hidden" name="token" value="${fn:escapeXml(qb.token)}">
            <input type="hidden" name="action" value="pay">
            <h2 style="margin-top: 0; color: #7B1E3B; font-size: 1.05rem;">Yêu cầu thanh toán</h2>
            <p>Số tiền còn phải trả: <strong style="color: #7B1E3B;"><fmt:formatNumber value="${qb.remainingAmount}" type="number" groupingUsed="true"/> đ</strong></p>
            <div class="tq-pay">
                <label><input type="radio" name="method" value="CASH" checked><span><i class="fa-solid fa-money-bill-wave"></i><br>Tiền mặt</span></label>
                <label><input type="radio" name="method" value="QR"><span><i class="fa-solid fa-qrcode"></i><br>Chuyển khoản QR</span></label>
            </div>
            <p class="tq-muted">Nhân viên sẽ mang phiếu tạm tính (kèm mã QR chuyển khoản nếu chọn QR) tới bàn.</p>
            <button type="submit" class="tq-btn"><i class="fa-solid fa-paper-plane"></i> Gửi yêu cầu</button>
        </form>
    </div>
</c:otherwise>
</c:choose>
</div>
<%@ include file="/WEB-INF/views/layout/toast.jspf" %>
<script src="${ctx}/assets/js/app.js?v=20261215l"></script>
<script src="${ctx}/assets/js/form-enhance.js?v=20261215l"></script>
<script>
function tqOpen(id) { document.getElementById(id).classList.add('open'); }
function tqClose(id) { document.getElementById(id).classList.remove('open'); }
function tqStepQty(btn, delta) {
    var inp = btn.parentElement.querySelector('input[name="quantity"]');
    if (!inp) return;
    var v = Math.max(0, Math.min(20, (parseInt(inp.value, 10) || 0) + delta));
    inp.value = v;
    tqUpdateCart();
}
function tqUpdateCart() {
    var items = document.querySelectorAll('#tqGrid .tq-item');
    var totalQty = 0, totalMoney = 0, kinds = 0;
    items.forEach(function (card) {
        var inp = card.querySelector('input[name="quantity"]');
        var q = Math.max(0, Math.min(20, parseInt(inp && inp.value, 10) || 0));
        card.classList.toggle('is-picked', q > 0);
        if (q > 0) {
            kinds++;
            totalQty += q;
            totalMoney += q * (parseFloat(card.getAttribute('data-price')) || 0);
        }
    });
    var cEl = document.getElementById('tqCartCount');
    var tEl = document.getElementById('tqCartTotal');
    var sEl = document.getElementById('tqCartSubmit');
    if (cEl) cEl.textContent = kinds + ' món (' + totalQty + ' phần)';
    if (tEl) tEl.textContent = Math.round(totalMoney).toLocaleString('vi-VN') + ' đ';
    if (sEl) {
        sEl.disabled = totalQty === 0;
        sEl.innerHTML = totalQty > 0
            ? '<i class="fa-solid fa-paper-plane"></i> Gửi gọi ' + totalQty + ' phần (' + Math.round(totalMoney).toLocaleString('vi-VN') + ' đ)'
            : '<i class="fa-solid fa-paper-plane"></i> Gửi gọi món';
    }
}
(function () {
    var s = document.getElementById('tqSearch');
    var catTabs = document.getElementById('tqCatTabs');
    var grid = document.getElementById('tqGrid');
    var activeCat = 'ALL';
    var CAT_MAP = { APPETIZER: 'Khai vị', MAIN_COURSE: 'Món chính', DESSERT: 'Tráng miệng', DRINK: 'Đồ uống', WINE: 'Rượu vang', OTHER: 'Món khác' };
    var CAT_ORDER = ['APPETIZER', 'MAIN_COURSE', 'DESSERT', 'DRINK', 'WINE', 'OTHER'];
    if (grid && catTabs) {
        var byCat = {};
        Array.prototype.slice.call(grid.querySelectorAll('.tq-item')).forEach(function (el) {
            var c = (el.getAttribute('data-item-cat') || 'OTHER').toUpperCase();
            if (!CAT_MAP[c]) c = 'OTHER';
            el.setAttribute('data-item-cat', c);
            (byCat[c] = byCat[c] || []).push(el);
        });
        grid.innerHTML = '';
        CAT_ORDER.forEach(function (c) {
            var items = byCat[c];
            if (!items || !items.length) return;
            var btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'tq-tab';
            btn.setAttribute('data-filter', c);
            btn.textContent = CAT_MAP[c] + ' (' + items.length + ')';
            catTabs.appendChild(btn);
            var head = document.createElement('div');
            head.className = 'tq-cat';
            head.setAttribute('data-cat', c);
            head.textContent = CAT_MAP[c];
            grid.appendChild(head);
            items.forEach(function (el) { grid.appendChild(el); });
        });
    }
    function filterQrMenu() {
        var q = s ? s.value.trim().toLowerCase() : '';
        document.querySelectorAll('#tqOrder .tq-item').forEach(function (f) {
            var okName = !q || f.getAttribute('data-name').indexOf(q) >= 0;
            var okCat = activeCat === 'ALL' || f.getAttribute('data-item-cat') === activeCat;
            f.style.display = (okName && (q || okCat)) ? '' : 'none';
        });
        document.querySelectorAll('#tqOrder [data-cat]').forEach(function (c) {
            var cat = c.getAttribute('data-cat');
            c.style.display = (!q && (activeCat === 'ALL' || activeCat === cat)) ? '' : 'none';
        });
    }
    if (s) s.addEventListener('input', filterQrMenu);
    if (catTabs) catTabs.addEventListener('click', function (e) {
        var btn = e.target.closest('.tq-tab');
        if (!btn) return;
        activeCat = btn.getAttribute('data-filter') || 'ALL';
        catTabs.querySelectorAll('.tq-tab').forEach(function (b) { b.classList.toggle('is-active', b === btn); });
        if (s && s.value) s.value = '';
        filterQrMenu();
    });
    var token = '${empty qrBooking ? '' : fn:escapeXml(qrBooking.token)}';
    var base = '${statusVersion}';
    if (!token) return;
    // Tu cap nhat khi bep len mon / nhan vien xu ly yeu cau (khong tai lai khi khach dang mo hop chon mon)
    setInterval(function () {
        if (document.hidden || document.querySelector('.tq-modal.open')) return;
        fetch('${ctx}/table-qr/status?token=' + encodeURIComponent(token), { cache: 'no-store', headers: { 'Accept': 'application/json' } })
            .then(function (r) { return r.ok ? r.json() : null; })
            .then(function (j) {
                if (!j || !j.data) return;
                if (!j.data.valid || (j.data.version && j.data.version !== base)) location.reload();
            }).catch(function () {});
    }, 8000);
})();
</script>
</body>
</html>
