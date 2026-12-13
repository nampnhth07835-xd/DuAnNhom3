<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%-- Tu bat khung quan tri (CSS dashboard + sidebar) ke ca khi servlet chua dat cac thuoc tinh nay --%>
<c:set var="isDashboardLayout" value="${true}" scope="request"/>
<c:if test="${empty activeSidebar}"><c:set var="activeSidebar" value="gifts" scope="request"/></c:if>
<c:if test="${empty pageHeading}"><c:set var="pageHeading" value="Cập nhật hoa & quà tặng" scope="request"/></c:if>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: form cap nhat hoa / qua tang (giao dien quan tri chung). Servlet: controller/son/Gift_catalogServlet --%>
<c:set var="giftImg" value="${empty gift_cata.imageUrl ? '' : (fn:startsWith(gift_cata.imageUrl, 'http') ? gift_cata.imageUrl : ctx += gift_cata.imageUrl)}"/>
<c:set var="knownCategory" value="${gift_cata.category == 'FLOWER_BOUQUET' || gift_cata.category == 'ROSE_BOX' || gift_cata.category == 'GIFT_BOX' || gift_cata.category == 'CARD'}"/>
<style>
    .son-edit-grid { display: grid; grid-template-columns: minmax(0, 1fr) 320px; gap: 20px; align-items: start; }
    .son-edit-grid .grid-2 { gap: 14px; }
    .son-note { display: block; font-size: 0.78rem; color: var(--color-text-muted); margin-top: 5px; }
    .son-price { position: relative; }
    .son-price .form-control { padding-right: 34px; font-weight: 700; color: var(--color-primary); }
    .son-price span { position: absolute; right: 13px; top: 50%; transform: translateY(-50%); font-weight: 700; color: var(--color-text-muted); }
    .son-preview { position: sticky; top: 90px; overflow: hidden; }
    .son-preview-img { aspect-ratio: 1 / 1; background: var(--color-surface-alt); position: relative; overflow: hidden; }
    .son-preview-img img { width: 100%; height: 100%; object-fit: cover; display: block; }
    .son-preview-img .son-noimg { position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; font-size: 2.6rem; color: var(--color-text-light); }
    .son-preview-name { font-size: 1.05rem; font-weight: 700; margin: 0 0 6px; word-break: break-word; }
    .son-preview-desc { color: var(--color-text-muted); font-size: 0.88rem; margin: 10px 0 0; white-space: pre-line; word-break: break-word; }
    .son-preview-price { font-size: 1.2rem; font-weight: 800; color: var(--color-primary); }
    @media (max-width: 992px) {
        .son-edit-grid { grid-template-columns: 1fr; }
        .son-preview { position: static; }
    }
</style>
<body class="dashboard-body">
<%@ include file="/WEB-INF/views/layout/sidebar-admin.jspf" %>

<div class="admin-main">
    <%@ include file="/WEB-INF/views/layout/topbar-admin.jspf" %>

    <main class="admin-content">
        <div class="flex-between mb-3 flex-wrap gap-sm">
            <a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-ghost btn-sm"><i class="fa-solid fa-arrow-left"></i> Danh sách hoa &amp; quà</a>
            <span class="badge badge-neutral">Mã quà tặng: #${gift_cata.giftId}</span>
        </div>

        <form action="${ctx}/admin/gift_catalog/update" method="post" enctype="multipart/form-data" class="son-edit-grid">
            <input name="giftId" type="hidden" value="${gift_cata.giftId}">

            <div class="card">
                <div class="card-header"><h3 class="mb-0">Thông tin hoa &amp; quà tặng</h3></div>
                <div class="card-body">
                    <div class="form-group">
                        <label class="form-label">Tên hoa / quà tặng <span class="required">*</span></label>
                        <input id="fName" name="giftName" type="text" class="form-control" value="<c:out value='${gift_cata.giftName}'/>"
                               maxlength="150" placeholder="Ví dụ: Bó tulip pastel" required>
                    </div>

                    <div class="grid grid-2">
                        <div class="form-group">
                            <label class="form-label">Danh mục <span class="required">*</span></label>
                            <select id="fCategory" name="category" class="form-select">
                                <option value="FLOWER_BOUQUET" ${gift_cata.category == 'FLOWER_BOUQUET' ? 'selected' : ''}>Bó hoa tươi</option>
                                <option value="ROSE_BOX" ${gift_cata.category == 'ROSE_BOX' ? 'selected' : ''}>Hộp hoa hồng</option>
                                <option value="GIFT_BOX" ${gift_cata.category == 'GIFT_BOX' ? 'selected' : ''}>Hộp quà</option>
                                <option value="CARD" ${gift_cata.category == 'CARD' ? 'selected' : ''}>Thiệp</option>
                                <c:if test="${not knownCategory and not empty gift_cata.category}">
                                    <option value="<c:out value='${gift_cata.category}'/>" selected><c:out value="${gift_cata.category}"/></option>
                                </c:if>
                            </select>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Giá bán (VNĐ) <span class="required">*</span></label>
                            <div class="son-price">
                                <input id="fPrice" name="price" type="number" class="form-control" value="${gift_cata.price.longValue()}"
                                       min="1000" max="50000000" step="1000" placeholder="500000" required>
                                <span>đ</span>
                            </div>
                        </div>
                    </div>

                    <div class="form-group">
                        <label class="form-label">Mô tả</label>
                        <textarea id="fDesc" name="description" class="form-textarea" rows="3" maxlength="255"
                                  placeholder="Mô tả ngắn về hoa / quà tặng"><c:out value="${gift_cata.description}"/></textarea>
                    </div>

                    <div class="form-group">
                        <label class="form-label">Đường dẫn ảnh</label>
                        <input id="fImgUrl" name="imageUrl" type="text" class="form-control" value="<c:out value='${gift_cata.imageUrl}'/>"
                               placeholder="/media/... hoặc https://...">
                    </div>
                    <div class="form-group mb-0">
                        <label class="form-label">Hoặc tải ảnh mới lên</label>
                        <input id="fImgFile" type="file" name="imageFile" class="form-control" accept="image/*">
                        <span class="son-note">Nếu chọn file, ảnh tải lên sẽ thay cho đường dẫn ở trên.</span>
                    </div>
                </div>
                <div class="flex-between flex-wrap gap-sm" style="padding: 14px 20px; border-top: 1px solid var(--color-border);">
                    <a href="${ctx}/admin/gift_catalog/hien-thi" class="btn btn-ghost">Hủy</a>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu thay đổi</button>
                </div>
            </div>

            <div class="card son-preview">
                <div class="son-preview-img">
                    <img id="pImg" src="${giftImg}" alt="Ảnh hoa / quà tặng" style="${empty giftImg ? 'display:none' : ''}"
                         onerror="this.style.display='none'; document.getElementById('pNoImg').style.display='flex';">
                    <div id="pNoImg" class="son-noimg" style="${empty giftImg ? '' : 'display:none'}"><i class="fa-solid fa-gift"></i></div>
                </div>
                <div class="card-body">
                    <div class="text-muted" style="font-size: 0.75rem; text-transform: uppercase; letter-spacing: .5px; margin-bottom: 6px;">Xem trước</div>
                    <p id="pName" class="son-preview-name"><c:out value="${gift_cata.giftName}"/></p>
                    <div class="mb-2"><span id="pCategory" class="badge badge-gold"></span></div>
                    <div id="pPrice" class="son-preview-price"></div>
                    <p id="pDesc" class="son-preview-desc"><c:out value="${gift_cata.description}"/></p>
                </div>
            </div>
        </form>
    </main>
</div>

<script>
    (function () {
        const ctx = '${ctx}';
        const $ = (id) => document.getElementById(id);
        const img = $('pImg'), noImg = $('pNoImg');
        const showImg = (src) => {
            if (!src) { img.style.display = 'none'; noImg.style.display = 'flex'; return; }
            img.style.display = 'block'; noImg.style.display = 'none'; img.src = src;
        };
        const bindText = (input, target) => $(input).addEventListener('input', function () { $(target).textContent = this.value; });
        bindText('fName', 'pName'); bindText('fDesc', 'pDesc');
        const showCategory = () => { const s = $('fCategory'); $('pCategory').textContent = s.options[s.selectedIndex] ? s.options[s.selectedIndex].text : ''; };
        $('fCategory').addEventListener('change', showCategory); showCategory();
        const fmtPrice = () => {
            const v = Number($('fPrice').value);
            $('pPrice').textContent = v > 0 ? v.toLocaleString('vi-VN') + ' đ' : '';
        };
        $('fPrice').addEventListener('input', fmtPrice); fmtPrice();
        $('fImgUrl').addEventListener('input', function () {
            const v = this.value.trim();
            showImg(!v ? '' : (v.startsWith('http') ? v : ctx + v));
        });
        $('fImgFile').addEventListener('change', function () {
            if (this.files && this.files[0]) showImg(URL.createObjectURL(this.files[0]));
        });
    })();
</script>
<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
