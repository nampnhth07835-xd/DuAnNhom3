<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body style="background: linear-gradient(145deg, #241017 0%, #4A1226 55%, #1E0D14 100%); min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 24px;">
<%@ include file="/WEB-INF/views/layout/toast.jspf" %>
<%-- Trang dang nhap noi bo duy nhat cho ca Quan ly va Nhan vien (trang dang nhap nhan vien rieng da bo).
     He thong tu kiem tra email la cua Quan tri vien hay Nhan vien: tai khoan Nhan vien khong vao duoc trang Quan ly. --%>
<c:set var="tp" value="${targetPortal == 'staff' ? 'staff' : 'admin'}"/>

<main class="card" style="max-width: 480px; width: 100%; border-radius: 18px; border: none; overflow: hidden; box-shadow: 0 24px 60px rgba(0,0,0,0.45);">
    <div style="background: linear-gradient(135deg, #7B1E3B, #4A1226); color: #FFF; padding: 26px 30px;">
        <div style="font-size: 0.8rem; color: #F0CFA0; font-weight: 600;">
            <i class="fa-solid fa-shield-halved"></i> Cổng nội bộ L'Amour
        </div>
        <h2 style="color: #FFF; margin: 6px 0 4px 0; font-size: 1.55rem;">Đăng nhập nhân sự</h2>
        <p style="margin: 0; font-size: 0.86rem; color: rgba(255,245,240,0.85);">
            Dành cho quản trị viên và nhân viên nhà hàng. Chọn nơi bạn muốn vào, hệ thống sẽ kiểm tra quyền của email.
        </p>
    </div>

    <div class="card-body" style="padding: 26px 30px;">
        <c:if test="${not empty errorMessage}">
            <div class="alert alert-danger mb-3">
                <i class="fa-solid fa-circle-exclamation"></i>
                <span><c:out value="${errorMessage}"/></span>
            </div>
        </c:if>

        <form method="post" action="${ctx}/admin/login" data-validate="true" novalidate>
            <input type="hidden" name="returnUrl" value="<c:out value='${returnUrl}'/>">

            <div class="form-group">
                <label class="form-label">Bạn muốn vào <span class="required">*</span></label>
                <div class="pl-portals" role="radiogroup" aria-label="Chọn trang muốn vào">
                    <label class="pl-portal">
                        <input type="radio" name="targetPortal" value="admin" ${tp == 'admin' ? 'checked' : ''}>
                        <span class="pl-portal-icon"><i class="fa-solid fa-user-shield"></i></span>
                        <span><strong>Quản lý</strong><small>Chỉ quản trị viên</small></span>
                    </label>
                    <label class="pl-portal">
                        <input type="radio" name="targetPortal" value="staff" ${tp == 'staff' ? 'checked' : ''}>
                        <span class="pl-portal-icon"><i class="fa-solid fa-bell-concierge"></i></span>
                        <span><strong>Nhân viên</strong><small>Quầy, phục vụ, thu ngân</small></span>
                    </label>
                </div>
            </div>

            <div class="form-group">
                <label class="form-label" for="portalEmail">Email <span class="required">*</span></label>
                <input id="portalEmail" name="email" type="text" class="form-control"
                       value="<c:out value='${emailValue}'/>"
                       placeholder="ten@lamour.vn" data-rules="required" autocomplete="username">
            </div>

            <div class="form-group">
                <label class="form-label" for="portalPassword">Mật khẩu <span class="required">*</span></label>
                <input id="portalPassword" name="password" type="password" class="form-control"
                       placeholder="Nhập mật khẩu" data-rules="required" autocomplete="current-password">
            </div>

            <button type="submit" class="btn btn-primary w-full btn-lg mt-2" id="portalSubmit">
                <i class="fa-solid fa-right-to-bracket"></i>
                <span>${tp == 'staff' ? 'Vào quầy làm việc' : 'Vào trang quản lý'}</span>
            </button>
        </form>

        <div class="flex-between login-foot">
            <a href="${ctx}/auth/forgot-password"><i class="fa-solid fa-key"></i> Quên mật khẩu</a>
            <a href="${ctx}/home"><i class="fa-solid fa-house"></i> Trang khách hàng</a>
        </div>
    </div>
</main>

<style>
html { background: #241017; }
.pl-portals { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
.pl-portal { display: flex; align-items: center; gap: 10px; padding: 12px; border: 1.5px solid var(--color-border, #E8D9DE); border-radius: 12px; cursor: pointer; transition: border-color .15s, background .15s; }
.pl-portal input { position: absolute; opacity: 0; pointer-events: none; }
.pl-portal-icon { width: 36px; height: 36px; border-radius: 10px; display: inline-flex; align-items: center; justify-content: center; background: rgba(123, 30, 59, 0.08); color: #7B1E3B; flex: 0 0 auto; }
.pl-portal strong { display: block; font-size: 0.95rem; }
.pl-portal small { display: block; font-size: 0.76rem; color: var(--color-text-muted, #7A6A70); }
.pl-portal:has(input:checked) { border-color: #7B1E3B; background: rgba(123, 30, 59, 0.06); }
.pl-portal:has(input:focus-visible) { outline: 2px solid #C9A227; outline-offset: 2px; }
</style>
<script>
(function () {
    var btnText = document.querySelector('#portalSubmit span');
    document.querySelectorAll('input[name=targetPortal]').forEach(function (r) {
        r.addEventListener('change', function () {
            if (r.checked && btnText) btnText.textContent = r.value === 'staff' ? 'Vào quầy làm việc' : 'Vào trang quản lý';
        });
    });
})();
</script>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
