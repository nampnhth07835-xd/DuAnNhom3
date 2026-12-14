<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<%-- Anh banner / anh nen doi o Admin > Cau hinh nha hang > "Anh trang dang nhap" (AuthFilter dat loginBannerUrl / loginBackgroundUrl) --%>
<c:set var="lgBanner" value="${empty loginBannerUrl ? '' : (loginBannerUrl.startsWith('http') ? loginBannerUrl : ctx.concat(loginBannerUrl))}"/>
<c:set var="lgBg" value="${empty loginBackgroundUrl ? '' : (loginBackgroundUrl.startsWith('http') ? loginBackgroundUrl : ctx.concat(loginBackgroundUrl))}"/>
<style>
    .auth-login-main {
        min-height: calc(100vh - 76px);
        display: flex;
        align-items: center;
        background: linear-gradient(135deg, rgba(32, 8, 17, 0.72), rgba(54, 14, 29, 0.8))<c:if test="${not empty lgBg}">,
                    url('${fn:replace(fn:replace(lgBg, "'", ""), ")", "")}') center / cover no-repeat fixed</c:if>, #360E1D;
    }
    .auth-login-card {
        display: grid;
        grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
        box-shadow: 0 24px 60px rgba(0, 0, 0, 0.45);
        border: 1px solid rgba(240, 207, 160, 0.28);
    }
</style>

<main class="section auth-login-main">
    <div class="container" style="max-width: 960px;">
        <div class="card auth-login-card">
            <!-- Left Visual Story Panel -->
            <div style="background: rgba(54, 14, 29, 0.96); color: #FFF; padding: 40px 32px; display: flex; flex-direction: column; justify-content: space-between;">
                <div>
                    <div class="section-eyebrow" style="color: #F0CFA0;">
                        <i class="fa-solid fa-champagne-glasses"></i> <c:choose><c:when test="${not empty brandName}"><c:out value="${brandName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose>
                    </div>
                    <h2 style="color: #FFF; font-size: 2rem; margin-bottom: 14px;">Chào mừng trở lại</h2>
                    <p style="color: rgba(255,245,240,0.84); font-size: 0.94rem;">
                        Đăng nhập để quản lý đặt bàn hẹn hò, lưu ngày kỷ niệm của cặp đôi và cập nhật sở thích người thương.
                    </p>
                </div>

                <c:if test="${not empty lgBanner}">
                <div style="margin: 18px 0; border-radius: 14px; overflow: hidden; border: 1px solid rgba(240, 207, 160, 0.28); box-shadow: 0 10px 26px rgba(0,0,0,0.28);">
                    <img src="<c:out value='${lgBanner}'/>" alt="Không gian nhà hàng"
                         style="width: 100%; aspect-ratio: 16 / 9; object-fit: cover; display: block;">
                </div>
                </c:if>

                <div style="margin-top: 12px; padding: 16px; border-radius: 12px; background: rgba(255,255,255,0.09); border: 1px solid rgba(255,255,255,0.16); font-size: 0.84rem; color: rgba(255,245,240,0.9);">
                    <div style="font-weight: 700; color: #F0CFA0; margin-bottom: 6px;">
                        <i class="fa-solid fa-champagne-glasses"></i> Đặc quyền thành viên <c:choose><c:when test="${not empty brandName}"><c:out value="${brandName}"/></c:when><c:otherwise>L'Amour</c:otherwise></c:choose>
                    </div>
                    <div>Lưu giữ ngày kỷ niệm, ghi nhớ sở thích &amp; dị ứng món ăn và theo dõi tiến độ chuẩn bị bàn tiệc trực tiếp.</div>
                </div>
            </div>

            <!-- Right Login Form -->
            <div class="card-body" style="padding: 40px 34px;">
                <h2 style="margin-bottom: 6px;">Đăng nhập khách hàng</h2>
                <p class="text-muted mb-3" style="font-size: 0.9rem;">Nhập email và mật khẩu tài khoản khách hàng của bạn.</p>

                <c:if test="${not empty errorMessage}">
                    <div class="alert alert-danger">
                        <i class="fa-solid fa-circle-exclamation"></i>
                        <span><c:out value="${errorMessage}"/></span>
                    </div>
                </c:if>

                <c:if test="${offerCustomerProfile}">
                    <div class="alert alert-info">
                        <i class="fa-solid fa-user-plus"></i>
                        <span>Email này chưa có tài khoản khách hàng. Bạn có thể tạo ngay bằng chính email và mật khẩu này:
                            nhập lại mật khẩu rồi bấm <strong>"Tạo tài khoản khách hàng"</strong>.</span>
                    </div>
                </c:if>

                <form method="post" action="${ctx}/auth/login" data-validate="true" novalidate>
                    <input type="hidden" name="returnUrl" value="<c:out value='${returnUrl}'/>">
                    <c:if test="${offerCustomerProfile}"><input type="hidden" name="enableCustomer" value="1"></c:if>

                    <div class="form-group">
                        <label class="form-label" for="loginEmail">Email / tài khoản <span class="required">*</span></label>
                        <input id="loginEmail" name="email" type="text" class="form-control"
                               value="<c:out value='${emailValue}'/>"
                               placeholder="bạn@example.com"
                               data-rules="required" autocomplete="username">
                    </div>

                    <div class="form-group">
                        <div class="flex-between" style="margin-bottom: 6px;">
                            <label class="form-label mb-0" for="loginPassword">Mật khẩu <span class="required">*</span></label>
                            <a href="${ctx}/auth/forgot-password" style="font-size: 0.82rem;">Quên mật khẩu?</a>
                        </div>
                        <input id="loginPassword" name="password" type="password" class="form-control"
                               placeholder="Nhập mật khẩu"
                               data-rules="required" autocomplete="current-password">
                    </div>

                    <button type="submit" class="btn btn-primary w-full btn-lg mt-1">
                        <c:choose>
                            <c:when test="${offerCustomerProfile}"><i class="fa-solid fa-user-plus"></i> Tạo tài khoản khách hàng</c:when>
                            <c:otherwise><i class="fa-solid fa-right-to-bracket"></i> Đăng nhập</c:otherwise>
                        </c:choose>
                    </button>
                    <c:if test="${offerCustomerProfile}">
                        <a href="${ctx}/auth/login" class="btn btn-ghost w-full mt-2">Dùng email khác</a>
                    </c:if>
                </form>

                <div style="display: flex; align-items: center; gap: 10px; margin: 16px 0;">
                    <span style="flex: 1; height: 1px; background: var(--color-border);"></span>
                    <span class="text-muted" style="font-size: 0.78rem;">hoặc</span>
                    <span style="flex: 1; height: 1px; background: var(--color-border);"></span>
                </div>
                <a href="${ctx}/auth/google" class="btn btn-outline w-full" style="justify-content: center;">
                    <i class="fa-brands fa-google" style="color: #DB4437;"></i> Tiếp tục với Google
                </a>

                <div class="text-center mt-3" style="font-size: 0.9rem;">
                    Chưa có tài khoản cặp đôi?
                    <a href="${ctx}/auth/register" style="font-weight: 600;">Đăng ký ngay</a>
                </div>
            </div>
        </div>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
