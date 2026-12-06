<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body style="background: linear-gradient(145deg, #241017 0%, #4A1226 55%, #1E0D14 100%); min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 24px;">
<%@ include file="/WEB-INF/views/layout/toast.jspf" %>

<div class="card" style="max-width: 440px; width: 100%; border-radius: 18px; overflow: hidden; box-shadow: 0 24px 60px rgba(0,0,0,0.45);">
    <div style="background: linear-gradient(135deg, #7B1E3B, #4A1226); color: #FFF; padding: 28px 30px;">
        <div style="font-size: 0.8rem; color: #F0CFA0; font-weight: 600;">
            <i class="fa-solid fa-bell-concierge"></i> Cổng nhân viên L'Amour
        </div>
        <h2 style="color: #FFF; margin: 6px 0 4px 0; font-size: 1.55rem;">Đăng nhập nhân viên</h2>
        <p style="margin: 0; font-size: 0.86rem; color: rgba(240,253,250,0.85);">
            Dành cho nhân viên quầy đón tiếp, check-in, phục vụ bàn &amp; thu ngân.
        </p>
    </div>

    <div class="card-body" style="padding: 28px 30px;">
        <c:if test="${not empty errorMessage}">
            <div class="alert alert-danger mb-3">
                <i class="fa-solid fa-circle-exclamation"></i>
                <span><c:out value="${errorMessage}"/></span>
            </div>
        </c:if>

        <form method="post" action="${ctx}/staff/login" data-validate="true" novalidate>
            <input type="hidden" name="returnUrl" value="<c:out value='${returnUrl}'/>">

            <div class="form-group">
                <label class="form-label" for="staffEmail">Email nhân viên <span class="required">*</span></label>
                <input id="staffEmail" name="email" type="text" class="form-control"
                       value="<c:out value='${emailValue}'/>"
                       placeholder="nhanvien@lamour.vn" data-rules="required" autocomplete="username">
            </div>

            <div class="form-group">
                <label class="form-label" for="staffPassword">Mật khẩu <span class="required">*</span></label>
                <input id="staffPassword" name="password" type="password" class="form-control"
                       placeholder="Nhập mật khẩu" data-rules="required" autocomplete="current-password">
            </div>

            <button type="submit" class="btn btn-primary w-full btn-lg mt-2">
                <i class="fa-solid fa-right-to-bracket"></i> Vào quầy làm việc
            </button>
        </form>

        <div class="flex-between login-foot">
            <a href="${ctx}/admin/login"><i class="fa-solid fa-shield-halved"></i> Cổng quản lý</a>
            <a href="${ctx}/home"><i class="fa-solid fa-house"></i> Trang khách hàng</a>
        </div>
    </div>
</div>

<%@ include file="/WEB-INF/views/layout/admin-footer.jspf" %>
