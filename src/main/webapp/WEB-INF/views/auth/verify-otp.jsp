<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section">
    <div class="container" style="max-width: 520px;">
        <div class="card">
            <div class="card-body" style="padding: 36px 32px;">
                <div class="text-center mb-3">
                    <div class="feature-icon" style="margin: 0 auto 14px;">
                        <i class="fa-solid fa-shield-check"></i>
                    </div>
                    <h2>Xác thực tài khoản (OTP)</h2>
                    <p class="text-muted mb-0" style="font-size: 0.9rem;">
                        Nhập mã xác thực 6 chữ số đã được gửi tới <strong>Email</strong> của bạn.
                    </p>
                </div>

                <div class="alert alert-info">
                    <i class="fa-solid fa-envelope-open-text"></i>
                    <div>
                        Mã xác thực 6 chữ số đã được gửi tới email đăng ký của bạn. Vui lòng kiểm tra hộp thư đến hoặc thư mục Spam.
                    </div>
                </div>

                <c:if test="${not empty errorMessage}">
                    <div class="alert alert-danger">
                        <i class="fa-solid fa-circle-exclamation"></i>
                        <span><c:out value="${errorMessage}"/></span>
                    </div>
                </c:if>

                <form method="post" action="${ctx}/auth/verify-otp" data-validate="true" novalidate>
                    <input type="hidden" name="op" value="verify">
                    <input type="hidden" name="type" value="<c:out value='${otpType}'/>">

                    <div class="form-group">
                        <label class="form-label" for="otpCode">Mã xác thực OTP <span class="required">*</span></label>
                        <input id="otpCode" name="otpCode" type="text" maxlength="10"
                               autocomplete="one-time-code" inputmode="numeric"
                               class="form-control text-center"
                               style="font-size: 1.35rem; letter-spacing: 0.35em; font-weight: 700;"
                               placeholder="000000"
                               data-rules="required|min:6">
                    </div>

                    <button type="submit" class="btn btn-primary w-full btn-lg">
                        <i class="fa-solid fa-check"></i> Xác nhận OTP
                    </button>
                </form>

                <form method="post" action="${ctx}/auth/verify-otp" class="mt-2">
                    <input type="hidden" name="op" value="resend">
                    <input type="hidden" name="type" value="<c:out value='${otpType}'/>">
                    <button type="submit" id="resendOtpBtn" class="btn btn-ghost w-full"
                            ${otpCooldownSec > 0 ? 'disabled' : ''}>
                        <i class="fa-solid fa-rotate-right"></i>
                        <span id="resendOtpText">
                            <c:choose>
                                <c:when test="${otpCooldownSec > 0}">Gửi lại mã OTP mới (${otpCooldownSec}s)</c:when>
                                <c:otherwise>Gửi lại mã OTP mới</c:otherwise>
                            </c:choose>
                        </span>
                    </button>
                </form>

                <div class="text-center mt-3">
                    <a href="${ctx}/account/profile" style="font-size: 0.86rem;">Để sau, về trang Hồ sơ cá nhân &rarr;</a>
                </div>
            </div>
        </div>
    </div>
</main>

<script>
document.addEventListener('DOMContentLoaded', () => {
    let remain = Number('${not empty otpCooldownSec ? otpCooldownSec : 0}');
    const btn = document.getElementById('resendOtpBtn');
    const txt = document.getElementById('resendOtpText');
    if (btn && txt && remain > 0) {
        const timer = setInterval(() => {
            remain -= 1;
            if (remain <= 0) {
                clearInterval(timer);
                btn.disabled = false;
                txt.textContent = 'Gửi lại mã OTP mới';
            } else {
                txt.textContent = 'Gửi lại mã OTP mới (' + remain + 's)';
            }
        }, 1000);
    }
});
</script>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
