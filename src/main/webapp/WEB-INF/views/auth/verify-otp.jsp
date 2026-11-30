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
                        Nhập mã xác thực 6 chữ số đã được tạo cho kênh
                        <strong><c:out value="${otpType == 'PHONE' ? 'Số điện thoại' : 'Email'}"/></strong>.
                    </p>
                </div>

                <c:if test="${not empty sessionScope.demoOtpHint}">
                    <div class="alert alert-info">
                        <i class="fa-solid fa-envelope-open-text"></i>
                        <div>
                            <strong>Mã OTP lưu trong DB (Môi trường thử nghiệm):</strong>
                            <code style="font-size: 1.05rem; font-weight: 700; margin-left: 6px;"><c:out value="${sessionScope.demoOtpHint}"/></code>
                        </div>
                    </div>
                </c:if>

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
                    <button type="submit" class="btn btn-ghost w-full">
                        <i class="fa-solid fa-rotate-right"></i> Gửi lại mã OTP mới
                    </button>
                </form>

                <div class="text-center mt-3">
                    <a href="${ctx}/account/profile" style="font-size: 0.86rem;">Để sau, về trang Hồ sơ cá nhân &rarr;</a>
                </div>
            </div>
        </div>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
