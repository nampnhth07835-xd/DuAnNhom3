<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section-sm">
    <div class="container">
        <div class="section-header" style="margin-bottom: 22px;">
            <div>
                <div class="section-eyebrow"><i class="fa-solid fa-wand-magic-sparkles"></i> Cá nhân hóa không gian buổi hẹn</div>
                <h1 class="section-title mb-0">Chủ đề Hẹn hò &amp; Dịch vụ Trang trí</h1>
                <p class="section-subtitle">Chọn chủ đề mẫu hoặc yêu cầu thiết kế riêng, chọn tông màu, lời chúc, hoa/nến/LED và bật chế độ giữ bí mật tuyệt đối.</p>
            </div>
            <c:if test="${draft.hasDecorSelection()}">
                <span class="badge badge-success" style="font-size: 0.88rem; padding: 8px 16px;">
                    <i class="fa-solid fa-check"></i> Đã chọn trang trí: <fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ
                </span>
            </c:if>
        </div>

        <!-- Filter Bar -->
        <div class="card mb-3">
            <div class="card-body">
                <form method="get" action="${ctx}/themes" class="flex flex-wrap gap-md" style="align-items: flex-end;">
                    <div style="flex: 1; min-width: 200px;">
                        <label class="form-label">Tìm chủ đề</label>
                        <input name="keyword" type="text" class="form-control" value="<c:out value='${keyword}'/>" placeholder="Valentine, Cầu hôn, Cổ điển...">
                    </div>
                    <div style="width: 190px;">
                        <label class="form-label">Nhóm dịch vụ trang trí</label>
                        <select name="category" class="form-select">
                            <option value="">Tất cả hạng mục</option>
                            <option value="FLOWER" ${categoryFilter == 'FLOWER' ? 'selected' : ''}>Hoa tươi (FLOWER)</option>
                            <option value="CANDLE" ${categoryFilter == 'CANDLE' ? 'selected' : ''}>Nến thơm (CANDLE)</option>
                            <option value="BALLOON" ${categoryFilter == 'BALLOON' ? 'selected' : ''}>Bóng bay (BALLOON)</option>
                            <option value="LIGHTING" ${categoryFilter == 'LIGHTING' ? 'selected' : ''}>Đèn LED / Lối đi (LIGHTING)</option>
                            <option value="PHOTO_FRAME" ${categoryFilter == 'PHOTO_FRAME' ? 'selected' : ''}>Ảnh &amp; Khung ảnh</option>
                            <option value="BANNER" ${categoryFilter == 'BANNER' ? 'selected' : ''}>Banner / Bảng tên</option>
                        </select>
                    </div>
                    <div style="width: 150px;">
                        <label class="form-label">Giá tối đa (VNĐ)</label>
                        <input name="maxPrice" type="number" step="50000" class="form-control" value="<c:out value='${maxPrice}'/>">
                    </div>
                    <div style="width: 170px;">
                        <label class="form-label">Sắp xếp giá</label>
                        <select name="sortBy" class="form-select">
                            <option value="price_asc" ${sortBy == 'price_asc' ? 'selected' : ''}>Thấp đến cao</option>
                            <option value="price_desc" ${sortBy == 'price_desc' ? 'selected' : ''}>Cao đến thấp</option>
                        </select>
                    </div>
                    <div class="flex gap-sm">
                        <button type="submit" class="btn btn-primary btn-sm">Lọc</button>
                        <a href="${ctx}/themes" class="btn btn-ghost btn-sm">Đặt lại</a>
                    </div>
                </form>
            </div>
        </div>

        <!-- Unified Customer Decor Configurator Form -->
        <form id="decorConfigForm" method="post" action="${ctx}/themes" enctype="multipart/form-data">
            <input type="hidden" name="action" value="saveDecor">

            <div class="flex flex-wrap gap-sm mb-3">
                <button type="button" id="btnTabTheme" class="btn btn-primary btn-sm" onclick="switchThemeDecorTab('theme')">
                    <i class="fa-solid fa-wand-magic-sparkles"></i> 1. Chủ đề Hẹn hò (${themes.size() + 1})
                </button>
                <button type="button" id="btnTabDecor" class="btn btn-outline btn-sm" onclick="switchThemeDecorTab('decor')">
                    <i class="fa-solid fa-palette"></i> 2. Hạng mục Trang trí (${decorServices.size()})
                </button>
            </div>

            <!-- Step 1: Choose Romantic Theme -->
            <div id="themesTabPanel">
            <h2 class="mb-2" style="font-size: 1.45rem;">1. Chọn Chủ đề Hẹn hò (hoặc Thiết kế riêng)</h2>
            <div class="grid grid-3 mb-3">
                <label class="card card-hover" style="cursor: pointer; border-width: 2px; border-color: ${empty draft.themeId ? 'var(--color-primary)' : 'var(--color-border)'};">
                    <div class="card-body">
                        <div class="flex-between mb-1">
                            <span class="badge badge-gold">CUSTOM</span>
                            <input type="radio" name="themeId" value="" data-theme-price="0" class="theme-radio" ${empty draft.themeId ? 'checked' : ''}>
                        </div>
                        <h3 style="font-size: 1.15rem;">Thiết kế chủ đề riêng theo ảnh mẫu</h3>
                        <p class="text-muted" style="font-size: 0.86rem;">Tự do kết hợp các hạng mục hoa, nến, bóng bay, đèn LED và tải ảnh ý tưởng riêng của đôi bạn.</p>
                        <strong style="color: var(--color-primary);">Tính theo hạng mục chọn kèm</strong>
                    </div>
                </label>

                <c:forEach var="t" items="${themes}">
                    <label class="card card-hover" style="cursor: pointer; border-width: 2px; border-color: ${draft.themeId == t.themeId ? 'var(--color-primary)' : 'var(--color-border)'};">
                        <div style="height: 150px; background: linear-gradient(135deg, #4B1225, #8E2546 58%, #C8A26A); position: relative;">
                            <c:if test="${not empty t.coverImageUrl}">
                                <img src="${ctx}${t.coverImageUrl}" alt="<c:out value='${t.themeName}'/>"
                                     style="width: 100%; height: 100%; object-fit: cover;" onerror="this.style.display='none';">
                            </c:if>
                            <span class="badge badge-gold" style="position: absolute; top: 10px; left: 10px;"><c:out value="${t.themeCode}"/></span>
                        </div>
                        <div class="card-body">
                            <div class="flex-between mb-1">
                                <h3 class="mb-0" style="font-size: 1.15rem;"><c:out value="${t.themeName}"/></h3>
                                <input type="radio" name="themeId" value="${t.themeId}" data-theme-price="${t.basePrice}" class="theme-radio" ${draft.themeId == t.themeId ? 'checked' : ''}>
                            </div>
                            <p class="text-muted" style="font-size: 0.85rem; margin: 8px 0;"><c:out value="${t.description}"/></p>
                            <c:if test="${not empty t.gallery}">
                                <div class="flex flex-wrap gap-sm mb-2">
                                    <c:forEach var="g" items="${t.gallery}">
                                        <c:if test="${not empty g.colorTone}">
                                            <span class="badge badge-neutral"><c:out value="${g.colorTone}"/></span>
                                        </c:if>
                                    </c:forEach>
                                </div>
                            </c:if>
                            <strong style="color: var(--color-primary); font-size: 1.05rem;">
                                <fmt:formatNumber value="${t.basePrice}" type="number" groupingUsed="true"/> đ
                            </strong>
                        </div>
                    </label>
                </c:forEach>
            </div>
            </div>

            <!-- Step 2: Add-on Decor Services + Personalization -->
            <div class="grid grid-2" style="grid-template-columns: 1.2fr 0.8fr; align-items: start;">
                <!-- Decor Services List -->
                <div id="decorTabPanel" class="card" style="display: none;">
                    <div class="card-header">
                        <h3 class="mb-0">2. Hạng mục Trang trí chọn kèm (${decorServices.size()})</h3>
                    </div>
                    <div class="table-responsive">
                        <table class="data-table">
                            <thead>
                                <tr>
                                    <th>Dịch vụ trang trí</th>
                                    <th>Nhóm</th>
                                    <th>Đơn giá</th>
                                    <th style="width: 110px;">Số lượng</th>
                                </tr>
                            </thead>
                            <tbody>
                                <c:forEach var="s" items="${decorServices}">
                                    <c:set var="curQty" value="${not empty draft.decorServiceQuantities[s.serviceId] ? draft.decorServiceQuantities[s.serviceId] : 0}"/>
                                    <tr>
                                        <td>
                                            <strong><c:out value="${s.serviceName}"/></strong>
                                            <div class="text-muted" style="font-size: 0.76rem;"><code><c:out value="${s.serviceCode}"/></code></div>
                                        </td>
                                        <td><span class="badge badge-neutral"><c:out value="${s.category}"/></span></td>
                                        <td><fmt:formatNumber value="${s.unitPrice}" type="number" groupingUsed="true"/> đ</td>
                                        <td>
                                            <input type="number" min="0" max="50"
                                                   name="svcQty_${s.serviceId}"
                                                   value="${curQty}"
                                                   data-svc-price="${s.unitPrice}"
                                                   class="form-control svc-qty-input"
                                                   style="padding: 6px 10px;">
                                        </td>
                                    </tr>
                                </c:forEach>
                            </tbody>
                        </table>
                    </div>
                </div>

                <!-- Personalization Form & Live Cost Calculator -->
                <div class="card" style="position: sticky; top: 92px;">
                    <div class="card-header"><h3 class="mb-0">3. Chi tiết Cá nhân hóa</h3></div>
                    <div class="card-body">
                        <div class="form-group">
                            <label class="form-label">Tông màu trang trí</label>
                            <input name="colorTone" type="text" list="toneList" class="form-control"
                                   value="<c:out value='${draft.colorTone}'/>" placeholder="VD: Đỏ hoa hồng, Hồng pastel, Vàng ấm...">
                            <datalist id="toneList">
                                <c:forEach var="tone" items="${colorTones}">
                                    <option value="<c:out value='${tone}'/>"></option>
                                </c:forEach>
                            </datalist>
                        </div>

                        <div class="form-group">
                            <label class="form-label">Phong cách bày trí bàn</label>
                            <input name="tableStyle" type="text" class="form-control"
                                   value="<c:out value='${draft.tableStyle}'/>" placeholder="VD: Bàn đôi ánh nến, Lối đi cầu hôn...">
                        </div>

                        <div class="form-group">
                            <label class="form-label">Lời chúc trên bảng tên / banner</label>
                            <textarea name="customTextContent" rows="2" class="form-textarea"
                                      placeholder="VD: Happy 3rd Anniversary! / Will You Marry Me?"><c:out value="${draft.customTextContent}"/></textarea>
                        </div>

                        <div class="grid grid-2" style="gap: 10px;">
                            <div class="form-group">
                                <label class="form-label">Giờ hoàn tất trang trí</label>
                                <input name="setupDeadlineTime" type="time" class="form-control" value="<c:out value='${draft.setupDeadlineTime}'/>">
                            </div>
                            <div class="form-group">
                                <label class="form-label">Ảnh mẫu tham khảo</label>
                                <input name="referencePhoto" type="file" accept="image/*" class="form-control" style="padding: 7px;">
                            </div>
                        </div>

                        <label style="display: flex; align-items: center; gap: 8px; padding: 10px 12px; border-radius: 10px; background: var(--color-primary-soft); margin-bottom: 16px; cursor: pointer; font-size: 0.88rem;">
                            <input type="checkbox" name="keepSecret" value="1" ${draft.keepSecret ? 'checked' : ''}>
                            <span><strong>Giữ bí mật tuyệt đối</strong> với người đi cùng cho đến phút bất ngờ</span>
                        </label>

                        <div class="flex-between mb-3" style="padding: 14px; background: var(--color-bg); border-radius: 10px; border: 1px solid var(--color-border);">
                            <span>Chi phí trang trí dự kiến:</span>
                            <strong id="decorTotalLabel" style="font-size: 1.2rem; color: var(--color-primary);">
                                <fmt:formatNumber value="${draft.estimatedDecorCost}" type="number" groupingUsed="true"/> đ
                            </strong>
                        </div>

                        <div style="display: grid; gap: 10px;">
                            <div id="decorAutoSaveHint" class="text-muted" style="font-size: 0.78rem; text-align: center; min-height: 1.1em;"></div>
                            <button type="submit" class="btn btn-primary w-full">
                                <i class="fa-solid fa-cart-plus"></i> Lưu trang trí vào Đơn đặt bàn
                            </button>
                            <button type="submit" name="goCheckout" value="1" class="btn btn-gold w-full">
                                Lưu &amp; Đi tới Đặt bàn ngay &rarr;
                            </button>
                        </div>
                    </div>
                </div>
            </div>
        </form>

        <c:if test="${draft.hasDecorSelection()}">
            <form method="post" action="${ctx}/themes" class="mt-2">
                <input type="hidden" name="action" value="clearDecor">
                <button type="submit" class="btn btn-ghost btn-sm" style="color: var(--color-danger);">
                    <i class="fa-solid fa-trash"></i> Gỡ lựa chọn trang trí khỏi đơn hiện tại
                </button>
            </form>
        </c:if>
    </div>
</main>

<script>
document.addEventListener('DOMContentLoaded', () => {
    function recalcDecor() {
        let total = 0;
        const checked = document.querySelector('.theme-radio:checked');
        if (checked) total += Number(checked.dataset.themePrice || 0);
        document.querySelectorAll('.svc-qty-input').forEach(inp => {
            const qty = Math.max(0, Number(inp.value || 0));
            const price = Number(inp.dataset.svcPrice || 0);
            total += qty * price;
        });
        const label = document.getElementById('decorTotalLabel');
        if (label) label.textContent = App.formatVND(total);
    }
    document.querySelectorAll('.theme-radio, .svc-qty-input').forEach(el => {
        el.addEventListener('change', recalcDecor);
        el.addEventListener('input', recalcDecor);
    });
    recalcDecor();

    const decorForm = document.getElementById('decorConfigForm');
    const autoSaveHint = document.getElementById('decorAutoSaveHint');
    if (decorForm) {
        let saveTimer = null;
        let isSubmitting = false;

        function buildDraftBody() {
            const params = new URLSearchParams();
            params.set('action', 'autoSaveDraft');
            const fd = new FormData(decorForm);
            for (const [k, v] of fd.entries()) {
                if (typeof v === 'string') params.append(k, v);
            }
            return params.toString();
        }

        function saveDraftNow(useBeacon) {
            if (isSubmitting) return;
            const body = buildDraftBody();
            if (useBeacon && navigator.sendBeacon) {
                navigator.sendBeacon('${ctx}/themes', new Blob([body], { type: 'application/x-www-form-urlencoded;charset=UTF-8' }));
                return;
            }
            fetch('${ctx}/themes', {
                method: 'POST',
                headers: { 'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8' },
                body: body,
                keepalive: true
            }).then(res => {
                if (res.ok && autoSaveHint) {
                    autoSaveHint.textContent = '✓ Đã tự động lưu tạm vào phiên';
                }
            }).catch(() => {});
        }

        decorForm.addEventListener('submit', () => {
            isSubmitting = true;
            if (saveTimer) clearTimeout(saveTimer);
        });

        decorForm.querySelectorAll('input, select, textarea').forEach(el => {
            if (el.type === 'file') return;
            const scheduleSave = () => {
                if (autoSaveHint) autoSaveHint.textContent = 'Đang lưu tạm...';
                if (saveTimer) clearTimeout(saveTimer);
                saveTimer = setTimeout(() => saveDraftNow(false), 350);
            };
            el.addEventListener('change', scheduleSave);
            if (el.type === 'text' || el.type === 'number' || el.tagName === 'TEXTAREA') {
                el.addEventListener('input', scheduleSave);
            }
        });

        window.addEventListener('pagehide', () => saveDraftNow(true));
    }
});

function switchThemeDecorTab(tab) {
    const tPanel = document.getElementById('themesTabPanel');
    const dPanel = document.getElementById('decorTabPanel');
    const tBtn = document.getElementById('btnTabTheme');
    const dBtn = document.getElementById('btnTabDecor');
    if (!tPanel || !dPanel || !tBtn || !dBtn) return;
    const isTheme = tab === 'theme';
    tPanel.style.display = isTheme ? 'block' : 'none';
    dPanel.style.display = isTheme ? 'none' : 'block';
    tBtn.className = 'btn btn-sm ' + (isTheme ? 'btn-primary' : 'btn-outline');
    dBtn.className = 'btn btn-sm ' + (!isTheme ? 'btn-primary' : 'btn-outline');
}
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
