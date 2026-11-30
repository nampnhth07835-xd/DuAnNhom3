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
                        <i class="fa-solid fa-champagne-glasses"></i> L'Amour Dining
                    </div>
                    <h2 style="color: #FFF; font-size: 2rem; margin-bottom: 14px;">Chào mừng trở lại</h2>
                    <p style="color: rgba(255,245,240,0.84); font-size: 0.94rem;">
                        Đăng nhập để quản lý đặt bàn hẹn hò, lưu ngày kỷ niệm của cặp đôi, cập nhật sở thích người thương hoặc truy cập Cổng Vận hành nếu bạn là nhân sự nhà hàng.
                    </p>
                </div>

                <div style="margin-top: 28px; padding: 16px; border-radius: 12px; background: rgba(255,255,255,0.09); border: 1px solid rgba(255,255,255,0.16); font-size: 0.82rem;">
                    <div style="font-weight: 700; color: #F0CFA0; margin-bottom: 8px;">
                        <i class="fa-solid fa-key"></i> Tài khoản mẫu (từ sqlduaan1.sql)
                    </div>
                    <div style="display: grid; gap: 5px; color: rgba(255,245,240,0.9);">
                        <div><strong>ADMIN:</strong> lan.nguyen@example.com / <code>hash_demo_01</code></div>
                        <div><strong>Lễ tân:</strong> minh.tran@example.com / <code>hash_demo_02</code></div>
                        <div><strong>Trang trí:</strong> nam.pham@example.com / <code>hash_demo_04</code></div>
                        <div><strong>Đầu bếp:</strong> vy.do@example.com / <code>hash_demo_05</code></div>
                        <div><strong>Khách hàng:</strong> customer@romantic.example / <code>hash_demo_customer</code></div>
                    </div>
                </div>
            </div>

            <!-- Right Login Form -->
            <div class="card-body" style="padding: 40px 34px;">
                <h2 style="margin-bottom: 6px;">Đăng nhập hệ thống</h2>
                <p class="text-muted mb-3" style="font-size: 0.9rem;">Nhập email và mật khẩu tài khoản của bạn.</p>

                <c:if test="${not empty errorMessage}">
                    <div class="alert alert-danger">
                        <i class="fa-solid fa-circle-exclamation"></i>
                        <span><c:out value="${errorMessage}"/></span>
                    </div>
                </c:if>

                <form method="post" action="${ctx}/auth/login" data-validate="true" novalidate>
                    <input type="hidden" name="returnUrl" value="<c:out value='${returnUrl}'/>">

                    <div class="form-group">
                        <label class="form-label" for="loginEmail">Email <span class="required">*</span></label>
                        <input id="loginEmail" name="email" type="email" class="form-control"
                               value="<c:out value='${emailValue}'/>"
                               placeholder="ban@example.com"
                               data-rules="required|email" autocomplete="email">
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

                <div class="text-center mt-3" style="font-size: 0.9rem;">
                    Chưa có tài khoản cặp đôi?
                    <a href="${ctx}/auth/register" style="font-weight: 600;">Đăng ký ngay</a>
                </div>
            </div>
        </div>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
