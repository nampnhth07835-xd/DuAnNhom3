<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ page import="com.romanticdining.util.CodeLabels" %>
<%-- Tu bat khung quan tri (CSS dashboard + sidebar) ke ca khi servlet chua dat cac thuoc tinh nay --%>
<c:set var="isDashboardLayout" value="${true}" scope="request"/>
<c:if test="${empty activeSidebar}"><c:set var="activeSidebar" value="cakes" scope="request"/></c:if>
<c:if test="${empty pageHeading}"><c:set var="pageHeading" value="Cập nhật mẫu bánh kem" scope="request"/></c:if>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Module son: form cap nhat mau banh (giao dien quan tri chung). Servlet: controller/son/Cake_catalogServlet --%>
<c:set var="cakeImg" value="${empty cake_cata.imageUrl ? '' : (fn:startsWith(cake_cata.imageUrl, 'http') ? cake_cata.imageUrl : ctx += cake_cata.imageUrl)}"/>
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
    .son-preview-meta { color: var(--color-text-muted); font-size: 0.88rem; margin-bottom: 10px; }
    .son-preview-price { font-size: 1.2rem; font-weight: 800; color: var(--color-primary); }
    .son-file { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
    .son-file input[type=file] { flex: 1; min-width: 0; }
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
            <a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-ghost btn-sm"><i class="fa-solid fa-arrow-left"></i> Danh sách mẫu bánh</a>
            <span class="badge badge-neutral">Mã bánh: #${cake_cata.cakeId}</span>
        </div>

        <form action="${ctx}/admin/cake_catalog/update" method="post" enctype="multipart/form-data" class="son-edit-grid">
            <input name="cakeId" type="hidden" value="${cake_cata.cakeId}">

            <div class="card">
                <div class="card-header"><h3 class="mb-0">Thông tin mẫu bánh</h3></div>
                <div class="card-body">
                    <div class="form-group">
                        <label class="form-label">Tên mẫu bánh <span class="required">*</span></label>
                        <input id="fName" name="cakeName" type="text" class="form-control" value="<c:out value='${cake_cata.cakeName}'/>"
                               maxlength="150" placeholder="Ví dụ: Bánh Red Velvet tình yêu" required>
                    </div>

                    <div class="grid grid-2">
                        <div class="form-group">
                            <label class="form-label">Danh mục <span class="required">*</span></label>
                            <select id="fCategory" name="category" class="form-select" required>
                            <c:forEach var="v" items="${cakeCategories}"><option value="<c:out value='${v}'/>" ${cake_cata.category == v ? 'selected' : ''}><c:out value="${CodeLabels.of(v)}"/></option></c:forEach>
                        </select>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Hương vị <span class="required">*</span></label>
                            <input id="fFlavor" name="flavor" type="text" class="form-control" value="<c:out value='${cake_cata.flavor}'/>"
                                   maxlength="50" placeholder="Ví dụ: Red Velvet phô mai" required>
                        </div>
                    </div>

                    <div class="grid grid-2">
                        <div class="form-group">
                            <label class="form-label">Kích cỡ <span class="required">*</span></label>
                            <div id="fSizes" style="display: flex; flex-wrap: wrap; gap: 6px 16px; padding-top: 6px;">
                            <c:forEach var="k" items="${cakeSizeKeys}">
                                <label style="display: inline-flex; align-items: center; gap: 6px; font-weight: 500; cursor: pointer;"><input type="checkbox" name="size" value="${k}" ${not empty pickedSizes and pickedSizes.contains(k) ? 'checked' : ''}> <c:out value="${cakeSizeLabels[k]}"/></label>
                            </c:forEach>
                        </div>
                        <span class="son-note">Tick mọi cỡ bán được. Giá cơ bản tính cho cỡ nhỏ nhất đã tick, cỡ lớn hơn cộng phụ thu.</span>
                        </div>
                        <div class="form-group">
                            <label class="form-label">Giá cơ bản (VNĐ) <span class="required">*</span></label>
                            <div class="son-price">
                                <input id="fPrice" name="basePrice" type="number" class="form-control" value="${cake_cata.basePrice.longValue()}"
                                       min="1000" max="50000000" step="1000" placeholder="450000" required>
                                <span>đ</span>
                            </div>
                        </div>
                    </div>

                    <div class="form-group">
                        <label class="form-label">Đường dẫn ảnh</label>
                        <input id="fImgUrl" name="imageUrl" type="text" class="form-control" value="<c:out value='${cake_cata.imageUrl}'/>"
                               placeholder="/media/... hoặc https://...">
                    </div>
                    <div class="form-group mb-0">
                        <label class="form-label">Hoặc tải ảnh mới lên</label>
                        <div class="son-file">
                            <input id="fImgFile" type="file" name="imageFile" class="form-control" accept="image/*">
                        </div>
                        <span class="son-note">Nếu chọn file, ảnh tải lên sẽ thay cho đường dẫn ở trên.</span>
                    </div>
                </div>
                <div class="card-footer flex-between flex-wrap gap-sm" style="padding: 14px 20px; border-top: 1px solid var(--color-border);">
                    <a href="${ctx}/admin/cake_catalog/hien-thi" class="btn btn-ghost">Hủy</a>
                    <button type="submit" class="btn btn-primary"><i class="fa-solid fa-floppy-disk"></i> Lưu thay đổi</button>
                </div>
            </div>

            <div class="card son-preview">
                <div class="son-preview-img">
                    <img id="pImg" src="${cakeImg}" alt="Ảnh mẫu bánh" style="${empty cakeImg ? 'display:none' : ''}"
                         onerror="this.style.display='none'; document.getElementById('pNoImg').style.display='flex';">
                    <div id="pNoImg" class="son-noimg" style="${empty cakeImg ? '' : 'display:none'}"><i class="fa-solid fa-cake-candles"></i></div>
                </div>
                <div class="card-body">
                    <div class="text-muted" style="font-size: 0.75rem; text-transform: uppercase; letter-spacing: .5px; margin-bottom: 6px;">Xem trước</div>
                    <p id="pName" class="son-preview-name"><c:out value="${cake_cata.cakeName}"/></p>
                    <div class="mb-2"><span id="pCategory" class="badge badge-gold"><c:out value="${CodeLabels.of(cake_cata.category)}"/></span></div>
                    <div class="son-preview-meta"><span id="pFlavor"><c:out value="${cake_cata.flavor}"/></span> · <span id="pSize"><c:out value="${cake_cata.size}"/></span></div>
                    <div id="pPrice" class="son-preview-price"></div>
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
        bindText('fName', 'pName'); bindText('fFlavor', 'pFlavor');
        $('fCategory').addEventListener('change', function () { $('pCategory').textContent = this.selectedOptions[0] ? this.selectedOptions[0].textContent : ''; });
        $('fSizes').addEventListener('change', function () { $('pSize').textContent = Array.from(this.querySelectorAll('input:checked')).map(function (i) { return i.value; }).join(', '); });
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
