<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body style="background: linear-gradient(145deg, #241017 0%, #4A1226 55%, #1E0D14 100%); min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 24px;">
<%@ include file="/WEB-INF/views/layout/toast.jspf" %>

<div class="card" style="max-width: 460px; width: 100%; border-radius: 18px; overflow: hidden; box-shadow: 0 24px 60px rgba(0,0,0,0.45);">
    <div style="background: linear-gradient(135deg, #7B1E3B, #4A1226); color: #FFF; padding: 28px 30px;">
        <div style="font-size: 0.78rem; color: #F0CFA0; letter-spacing: 0.8px; font-weight: 600;">
            <i class="fa-solid fa-shield-halved"></i> L'Amour management portal
        </div>
        <h2 style="color: #FFF; margin: 6px 0 4px 0; font-size: 1.55rem;">Đăng nhập quản lý</h2>
        <p style="margin: 0; font-size: 0.86rem; color: rgba(255,245,240,0.82);">
            Dành cho quản trị viên — có thể truy cập trang quản trị và trang nhân viên.
        </p>
    </div>

    <div class="card-body" style="padding: 28px 30px;">
        <c:if test="${not empty errorMessage}">
            <div class="alert alert-danger mb-3">
                <i class="fa-solid fa-circle-exclamation"></i>
                <span><c:out value="${errorMessage}"/></span>
            </div>
        </c:if>

        <form method="post" action="${ctx}/admin/login" data-validate="true" novalidate>
            <input type="hidden" name="returnUrl" value="<c:out value='${returnUrl}'/>">

            <div class="form-group">
                <label class="form-label" for="adminEmail">Email quản lý <span class="required">*</span></label>
                <input id="adminEmail" name="email" type="text" class="form-control"
                       value="<c:out value='${emailValue}'/>"
                       placeholder="admin@lamour.vn" data-rules="required" autocomplete="username">
            </div>

            <div class="form-group">
                <label class="form-label" for="adminPassword">Mật khẩu <span class="required">*</span></label>
                <input id="adminPassword" name="password" type="password" class="form-control"
                       placeholder="Nhập mật khẩu" data-rules="required" autocomplete="current-password">
            </div>

            <div class="form-group">
                <label class="form-label">Điểm đến sau khi đăng nhập</label>
                <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 10px;">
                    <label style="display: flex; align-items: center; gap: 8px; padding: 10px 12px; border: 1.5px solid var(--color-border); border-radius: 10px; cursor: pointer; font-size: 0.86rem; background: #FAF7F8;">
                        <input type="radio" name="targetPortal" value="admin" ${targetPortal != 'staff' ? 'checked' : ''}>
                        <span><strong>Trang quản lý</strong><br><small class="text-muted">Thống kê &amp; cấu hình</small></span>
                    </label>
                    <label style="display: flex; align-items: center; gap: 8px; padding: 10px 12px; border: 1.5px solid var(--color-border); border-radius: 10px; cursor: pointer; font-size: 0.86rem; background: #FAF7F8;">
                        <input type="radio" name="targetPortal" value="staff" ${targetPortal == 'staff' ? 'checked' : ''}>
                        <span><strong>Trang nhân viên</strong><br><small class="text-muted">Check-in &amp; quầy thu ngân</small></span>
                    </label>
                </div>
            </div>

            <button type="submit" class="btn btn-primary w-full btn-lg mt-2">
                <i class="fa-solid fa-right-to-bracket"></i> Đăng nhập quản lý
            </button>
        </form>

        <div class="flex-between mt-3 pt-2" style="border-top: 1px solid var(--color-border); font-size: 0.84rem;">
            <a href="${ctx}/staff/login"><i class="fa-solid fa-user-tie"></i> Đăng nhập nhân viên</a>
            <a href="${ctx}/home"><i class="fa-solid fa-house"></i> Trang khách hàng</a>
        </div>
    </div>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
