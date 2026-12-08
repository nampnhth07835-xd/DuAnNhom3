<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%-- Khach dang cho ban quet QR tren phieu cho: xem so thu tu + goi mon truoc (tinh vao hoa don khi vao ban) --%>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body class="tq-body" data-no-live>
<style>
    .tq-body { background: #FBF6F1; min-height: 100vh; }
    .tq-wrap { max-width: 560px; margin: 0 auto; padding: 14px 12px 100px; }
    .tq-head { background: linear-gradient(135deg, #7B1E3B, #A23A5C); color: #fff; border-radius: 16px; padding: 16px 18px; box-shadow: 0 8px 24px rgba(123,30,59,.25); }
    .tq-head h1 { font-size: 1.3rem; margin: 0; color: #fff; }
    .tq-head .tq-sub { opacity: .9; font-size: .86rem; margin-top: 4px; }
    .tq-num { display: grid; grid-template-columns: repeat(2, 1fr); gap: 8px; margin-top: 12px; }
    .tq-num div { background: rgba(255,255,255,.14); border-radius: 10px; padding: 8px 10px; }
    .tq-num span { display: block; font-size: .74rem; opacity: .85; }
    .tq-num strong { font-size: 1.15rem; }
    .tq-card { background: #fff; border: 1px solid #EEE2D8; border-radius: 14px; padding: 14px; margin-top: 12px; }
    .tq-card h2 { font-size: 1rem; margin: 0 0 10px; color: #7B1E3B; display: flex; align-items: center; gap: 8px; }
    .tq-line { display: flex; justify-content: space-between; gap: 10px; padding: 6px 0; border-bottom: 1px dashed #F0E6E0; font-size: .9rem; }
    .tq-line:last-child { border-bottom: 0; }
    .tq-item { display: grid; grid-template-columns: 1fr auto; gap: 6px 10px; align-items: center; padding: 9px 0; border-bottom: 1px dashed #F0E6E0; }
    .tq-item .nm { font-weight: 600; font-size: .9rem; }
    .tq-item .pr { color: #7B1E3B; font-size: .82rem; }
    .tq-qty { display: flex; align-items: center; gap: 4px; }
    .tq-qty button { width: 32px; height: 32px; border-radius: 8px; border: 1px solid #E5D5CC; background: #FFF7FA; color: #7B1E3B; font-weight: 800; font-size: 1rem; }
    .tq-qty input { width: 46px; text-align: center; padding: 6px; border: 1px solid #E5D5CC; border-radius: 8px; }
    .tq-search { width: 100%; padding: 10px 12px; border: 1px solid #E5D5CC; border-radius: 10px; margin-bottom: 6px; }
    .tq-cat { font-size: .76rem; font-weight: 800; color: #8A6A5A; text-transform: uppercase; margin-top: 10px; }
    .tq-btn { width: 100%; border: 0; border-radius: 12px; padding: 12px; font-weight: 800; background: #7B1E3B; color: #fff; font-size: .95rem; cursor: pointer; text-decoration: none; display: inline-block; text-align: center; }
    .tq-bar { position: fixed; left: 0; right: 0; bottom: 0; background: #fff; border-top: 1px solid #EEE2D8; padding: 10px 12px; box-shadow: 0 -6px 18px rgba(0,0,0,.06); }
    .tq-bar .in { max-width: 560px; margin: 0 auto; display: flex; gap: 10px; align-items: center; }
    .tq-muted { color: #8A7A72; font-size: .82rem; }
    .tq-invalid { text-align: center; padding: 40px 18px; }
</style>
<div class="tq-wrap">
<c:choose>
<c:when test="${invalidToken}">
    <div class="tq-card tq-invalid">
        <div style="font-size: 2.4rem; color: #7B1E3B;"><i class="fa-solid fa-qrcode"></i></div>
        <h2 style="justify-content: center;">Mã QR không hợp lệ</h2>
        <p class="tq-muted">Không tìm thấy phiếu chờ của mã này. Quý khách vui lòng hỏi nhân viên lễ tân.</p>
    </div>
</c:when>
<c:otherwise>
    <div class="tq-head">
        <h1><i class="fa-solid fa-ticket"></i> Phiếu chờ <c:out value="${ticket.ticketCode}"/></h1>
        <div class="tq-sub"><c:out value="${brandName}"/> · <c:out value="${ticket.customerName}"/> · ${ticket.guestCount} khách</div>
        <div class="tq-num">
            <div><span>Trạng thái</span><strong><c:out value="${ticket.statusLabel}"/></strong></div>
            <div><span>Số bàn đang chờ trước</span><strong>${open ? aheadCount : '-'}</strong></div>
        </div>
    </div>

    <c:if test="${not empty flashSuccess}"><div class="tq-card" style="border-color: #BBF7D0; background: #F0FDF4; color: #166534;"><c:out value="${flashSuccess}"/></div></c:if>
    <c:if test="${not empty flashError}"><div class="tq-card" style="border-color: #FECACA; background: #FEF2F2; color: #991B1B;"><c:out value="${flashError}"/></div></c:if>

    <c:if test="${not open}">
        <div class="tq-card">
            <h2><i class="fa-solid fa-circle-info"></i> Phiếu đã được xử lý</h2>
            <c:choose>
                <c:when test="${ticket.status == 'SEATED'}">
                    <p class="tq-muted">Quý khách đã vào bàn<c:if test="${not empty ticket.assignedTableNumber}"> <strong><c:out value="${ticket.assignedTableNumber}"/></strong></c:if>.
                        Các món gọi trước đã được chuyển vào đơn của bàn.</p>
                    <c:if test="${not empty tableQrUrl}"><a class="tq-btn" href="${tableQrUrl}">Mở trang gọi món tại bàn</a></c:if>
                </c:when>
                <c:otherwise><p class="tq-muted">Phiếu này không còn trong hàng chờ. Quý khách vui lòng hỏi nhân viên lễ tân.</p></c:otherwise>
            </c:choose>
        </div>
    </c:if>

    <c:if test="${not empty preorder}">
        <div class="tq-card">
            <h2><i class="fa-solid fa-utensils"></i> Món đã gọi trước</h2>
            <c:forEach var="p" items="${preorder}">
                <div class="tq-line"><span>${p.quantity} × <c:out value="${p.itemName}"/><c:if test="${not p.available}"> <em class="tq-muted">(tạm hết)</em></c:if></span>
                    <span><fmt:formatNumber value="${p.unitPrice * p.quantity}" type="number" groupingUsed="true"/> đ</span></div>
            </c:forEach>
            <div class="tq-line"><strong>Tạm tính</strong><strong><fmt:formatNumber value="${preorderTotal}" type="number" groupingUsed="true"/> đ</strong></div>
            <p class="tq-muted" style="margin: 6px 0 0;">Bếp chuẩn bị khi quý khách vào bàn; tiền món cộng vào hóa đơn của bàn, thanh toán khi dùng bữa xong.</p>
        </div>
    </c:if>

    <c:if test="${open}">
        <form method="post" action="${ctx}/wait-order" id="woForm">
            <input type="hidden" name="t" value="${fn:escapeXml(token)}">
            <div class="tq-card">
                <h2><i class="fa-solid fa-book-open"></i> Thực đơn · gọi món trước</h2>
                <p class="tq-muted" style="margin-top: 0;">Chọn số lượng rồi bấm <strong>Gửi món gọi trước</strong>. Có thể sửa lại bất cứ lúc nào trước khi vào bàn (đặt về 0 để bỏ món).</p>
                <input type="search" class="tq-search" id="woSearch" placeholder="Tìm món..." autocomplete="off">
                <c:set var="lastCat" value=""/>
                <c:forEach var="mi" items="${menuItems}">
                    <c:if test="${mi.category != lastCat}"><div class="tq-cat" data-cat><c:out value="${mi.category}"/></div><c:set var="lastCat" value="${mi.category}"/></c:if>
                    <div class="tq-item" data-name="${fn:escapeXml(fn:toLowerCase(mi.itemName))}" data-price="${mi.unitPrice}">
                        <span><span class="nm"><c:out value="${mi.itemName}"/></span><br><span class="pr"><fmt:formatNumber value="${mi.unitPrice}" type="number" groupingUsed="true"/> đ</span></span>
                        <span class="tq-qty">
                            <button type="button" data-step="-1" aria-label="Bớt">−</button>
                            <input type="number" name="qty_${mi.itemId}" min="0" max="20" value="${empty preorderQty[mi.itemId] ? 0 : preorderQty[mi.itemId]}" aria-label="Số lượng">
                            <button type="button" data-step="1" aria-label="Thêm">+</button>
                        </span>
                    </div>
                </c:forEach>
            </div>
            <div class="tq-bar"><div class="in">
                <div style="flex: 1;"><div class="tq-muted">Tạm tính món gọi trước</div><strong id="woTotal" style="color: #7B1E3B;">0 đ</strong></div>
                <button type="submit" class="tq-btn" style="width: auto; padding: 12px 18px;">Gửi món gọi trước</button>
            </div></div>
        </form>
    </c:if>
</c:otherwise>
</c:choose>
</div>
<script>
(function () {
    var form = document.getElementById('woForm');
    if (!form) return;
    function fmt(n) { return Math.round(n).toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.') + ' đ'; }
    function recalc() {
        var total = 0;
        form.querySelectorAll('.tq-item').forEach(function (row) {
            var q = parseInt(row.querySelector('input').value || '0', 10);
            if (q > 0) total += q * Number(row.getAttribute('data-price') || 0);
        });
        document.getElementById('woTotal').textContent = fmt(total);
    }
    form.querySelectorAll('.tq-qty button').forEach(function (b) {
        b.addEventListener('click', function () {
            var inp = b.parentNode.querySelector('input');
            var v = Math.max(0, Math.min(20, (parseInt(inp.value || '0', 10) || 0) + Number(b.getAttribute('data-step'))));
            inp.value = v;
            recalc();
        });
    });
    form.querySelectorAll('.tq-qty input').forEach(function (i) { i.addEventListener('input', recalc); });
    var s = document.getElementById('woSearch');
    if (s) s.addEventListener('input', function () {
        var q = s.value.trim().toLowerCase();
        form.querySelectorAll('.tq-item').forEach(function (row) {
            row.style.display = !q || row.getAttribute('data-name').indexOf(q) !== -1 ? '' : 'none';
        });
        form.querySelectorAll('[data-cat]').forEach(function (c) { c.style.display = q ? 'none' : ''; });
    });
    recalc();
})();
</script>
</body>
</html>
