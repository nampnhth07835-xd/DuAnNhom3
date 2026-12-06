<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section">
    <div class="container" style="max-width: 960px;">
        <div class="card" style="display: grid; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));">
            <!-- Left Visual Story Panel -->
            <div style="background: linear-gradient(155deg, #3A0D1D 0%, #7B1E3B 60%, #241017 100%); color: #FFF; padding: 42px 34px; display: flex; flex-direction: column; justify-content: space-between;">
                <div>
                    <div class="section-eyebrow" style="color: #F0CFA0;">
                        <i class="fa-solid fa-champagne-glasses"></i> <c:choose><c:when test="${not empty brandName}"><c:out value="${brandName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose>
                    </div>
                    <h2 style="color: #FFF; font-size: 2rem; margin-bottom: 14px;">Chào mừng trở lại</h2>
                    <p style="color: rgba(255,245,240,0.84); font-size: 0.94rem;">
                        Đăng nhập để quản lý đặt bàn hẹn hò, lưu ngày kỷ niệm của cặp đôi, cập nhật sở thích người thương hoặc truy cập cổng vận hành nếu bạn là nhân sự nhà hàng.
                    </p>
                </div>

                <c:if test="${not empty brandImageUrl}">
                    <div style="margin: 18px 0; border-radius: 14px; overflow: hidden; border: 1px solid rgba(255,255,255,0.22); box-shadow: 0 10px 26px rgba(0,0,0,0.28);">
                        <img src="${ctx}${brandImageUrl}" alt="Không gian nhà hàng"
                             style="width: 100%; height: 210px; object-fit: cover; display: block;">
                    </div>
                </c:if>

                <div style="margin-top: 28px; padding: 16px; border-radius: 12px; background: rgba(255,255,255,0.09); border: 1px solid rgba(255,255,255,0.16); font-size: 0.84rem; color: rgba(255,245,240,0.9);">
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

                <form method="post" action="${ctx}/auth/login" data-validate="true" novalidate>
                    <input type="hidden" name="returnUrl" value="<c:out value='${returnUrl}'/>">

                    <div class="form-group">
                        <label class="form-label" for="loginEmail">Email / tài khoản <span class="required">*</span></label>
                        <input id="loginEmail" name="email" type="text" class="form-control"
                               value="<c:out value='${emailValue}'/>"
                               placeholder="ban@example.com"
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
                        <i class="fa-solid fa-right-to-bracket"></i> Đăng nhập
                    </button>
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
