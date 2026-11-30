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
                        <i class="fa-solid fa-key"></i>
                    </div>
                    <h2>Khôi phục mật khẩu</h2>
                    <p class="text-muted mb-0" style="font-size: 0.9rem;">
                        <c:choose>
                            <c:when test="${recoveryStep == 'reset'}">
                                Nhập mã OTP khôi phục và đặt mật khẩu mới cho tài khoản của bạn.
                            </c:when>
                            <c:otherwise>
                                Nhập email tài khoản đã đăng ký để nhận mã OTP đặt lại mật khẩu.
                            </c:otherwise>
                        </c:choose>
                    </p>
                </div>

                <c:if test="${not empty errorMessage}">
                    <div class="alert alert-danger">
                        <i class="fa-solid fa-circle-exclamation"></i>
                        <span><c:out value="${errorMessage}"/></span>
                    </div>
                </c:if>

                <c:if test="${not empty infoMessage}">
                    <div class="alert alert-info">
                        <i class="fa-solid fa-circle-info"></i>
                        <span><c:out value="${infoMessage}"/></span>
                    </div>
                </c:if>

                <c:if test="${not empty demoRecoveryOtp}">
                    <div class="alert alert-warning">
                        <i class="fa-solid fa-envelope-open-text"></i>
                        <div>
                            <strong>Mã OTP khôi phục (Môi trường thử nghiệm):</strong>
                            <code style="font-size: 1.05rem; font-weight: 700; margin-left: 6px;"><c:out value="${demoRecoveryOtp}"/></code>
                        </div>
                    </div>
                </c:if>

                <c:choose>
                    <c:when test="${recoveryStep == 'reset'}">
                        <form method="post" action="${ctx}/auth/forgot-password" data-validate="true" novalidate>
                            <input type="hidden" name="step" value="reset">
                            <input type="hidden" name="email" value="<c:out value='${recoveryEmail}'/>">

                            <div class="form-group">
                                <label class="form-label">Email tài khoản</label>
                                <input type="email" class="form-control" value="<c:out value='${recoveryEmail}'/>" disabled>
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="recOtp">Mã OTP khôi phục <span class="required">*</span></label>
                                <input id="recOtp" name="otpCode" type="text" class="form-control"
                                       placeholder="Nhập mã OTP 6 số" data-rules="required|min:6">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="recNewPass">Mật khẩu mới <span class="required">*</span></label>
                                <input id="recNewPass" name="newPassword" type="password" class="form-control"
                                       placeholder="Tối thiểu 6 ký tự" data-rules="required|min:6">
                            </div>

                            <div class="form-group">
                                <label class="form-label" for="recConfirmPass">Xác nhận mật khẩu mới <span class="required">*</span></label>
                                <input id="recConfirmPass" name="confirmPassword" type="password" class="form-control"
                                       placeholder="Nhập lại mật khẩu mới" data-rules="required|match:#recNewPass">
                            </div>

                            <button type="submit" class="btn btn-primary w-full btn-lg">
                                <i class="fa-solid fa-lock"></i> Cập nhật mật khẩu mới
                            </button>
                        </form>
                    </c:when>
                    <c:otherwise>
                        <form method="post" action="${ctx}/auth/forgot-password" data-validate="true" novalidate>
                            <input type="hidden" name="step" value="request">
                            <div class="form-group">
                                <label class="form-label" for="reqEmail">Email đã đăng ký <span class="required">*</span></label>
                                <input id="reqEmail" name="email" type="email" class="form-control"
                                       value="<c:out value='${recoveryEmail}'/>"
                                       placeholder="ban@example.com" data-rules="required|email">
                            </div>

                            <button type="submit" class="btn btn-primary w-full btn-lg">
                                <i class="fa-solid fa-paper-plane"></i> Gửi mã OTP khôi phục
                            </button>
                        </form>
                    </c:otherwise>
                </c:choose>

                <div class="text-center mt-3">
                    <a href="${ctx}/auth/login" style="font-size: 0.9rem;">&larr; Quay lại trang Đăng nhập</a>
                </div>
            </div>
        </div>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
