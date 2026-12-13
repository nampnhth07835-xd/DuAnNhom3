<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>

<main class="section">
    <div class="container" style="max-width: 680px;">
        <div class="card">
            <div class="card-body" style="padding: 38px 34px;">
                <div class="text-center mb-3">
                    <div class="section-eyebrow" style="justify-content: center;">
                        <i class="fa-solid fa-heart"></i> Thành viên <c:choose><c:when test="${not empty brandName}"><c:out value="${brandName}"/></c:when><c:otherwise>L'Amour Dining</c:otherwise></c:choose>
                    </div>
                    <h2 style="margin-bottom: 6px;">Tạo tài khoản khách hàng</h2>
                    <p class="text-muted mb-0" style="font-size: 0.9rem;">
                        Tài khoản mới được tự động cấp vai trò <strong>Khách hàng</strong> kèm mã OTP xác thực email.
                    </p>
                </div>

                <c:if test="${not empty errorMessage}">
                    <div class="alert alert-danger">
                        <i class="fa-solid fa-circle-exclamation"></i>
                        <span><c:out value="${errorMessage}"/></span>
                    </div>
                </c:if>

                <form method="post" action="${ctx}/auth/register" data-validate="true" novalidate>
                    <div class="grid grid-2" style="gap: 16px;">
                        <div class="form-group mb-0">
                            <label class="form-label" for="regFullName">Họ và tên <span class="required">*</span></label>
                            <input id="regFullName" name="fullName" type="text" class="form-control"
                                   value="<c:out value='${fullName}'/>"
                                   placeholder="VD: Nguyễn Minh Anh"
                                   data-rules="required|min:2">
                        </div>

                        <div class="form-group mb-0">
                            <label class="form-label" for="regPhone">Số điện thoại</label>
                            <input id="regPhone" name="phoneNumber" type="tel" class="form-control"
                                   value="<c:out value='${phoneNumber}'/>"
                                   placeholder="VD: 0901234567"
                                   data-rules="phone">
                        </div>
                    </div>

                    <div class="grid grid-2 mt-2" style="gap: 16px;">
                        <div class="form-group mb-0">
                            <label class="form-label" for="regEmail">Email <span class="required">*</span></label>
                            <input id="regEmail" name="email" type="email" class="form-control"
                                   value="<c:out value='${email}'/>"
                                   placeholder="email@example.com"
                                   data-rules="required|email">
                        </div>

                        <div class="form-group mb-0">
                            <label class="form-label" for="regDob">Ngày sinh</label>
                            <input id="regDob" name="dob" type="date" data-no-future class="form-control"
                                   min="<%= java.time.LocalDate.now().minusYears(120) %>"
                                   max="<%= java.time.LocalDate.now().minusYears(18) %>"
                                   value="<c:out value='${dob}'/>">
                        </div>
                    </div>

                    <div class="grid grid-2 mt-2" style="gap: 16px;">
                        <div class="form-group mb-0">
                            <label class="form-label" for="regPassword">Mật khẩu <span class="required">*</span></label>
                            <input id="regPassword" name="password" type="password" class="form-control"
                                   placeholder="Tối thiểu 6 ký tự"
                                   data-rules="required|min:6">
                        </div>

                        <div class="form-group mb-0">
                            <label class="form-label" for="regConfirm">Xác nhận mật khẩu <span class="required">*</span></label>
                            <input id="regConfirm" name="confirmPassword" type="password" class="form-control"
                                   placeholder="Nhập lại mật khẩu"
                                   data-rules="required|match:#regPassword">
                        </div>
                    </div>

                    <button type="submit" class="btn btn-primary w-full btn-lg mt-3">
                        <i class="fa-solid fa-user-plus"></i> Đăng ký &amp; nhận mã OTP
                    </button>
                </form>

                <div style="display: flex; align-items: center; gap: 10px; margin: 16px 0;">
                    <span style="flex: 1; height: 1px; background: var(--color-border);"></span>
                    <span class="text-muted" style="font-size: 0.78rem;">hoặc</span>
                    <span style="flex: 1; height: 1px; background: var(--color-border);"></span>
                </div>
                <a href="${ctx}/auth/google" class="btn btn-outline w-full" style="justify-content: center;">
                    <i class="fa-brands fa-google" style="color: #DB4437;"></i> Đăng ký nhanh bằng Google
                </a>

                <div class="text-center mt-3" style="font-size: 0.9rem;">
                    Đã có tài khoản?
                    <a href="${ctx}/auth/login" style="font-weight: 600;">Đăng nhập</a>
                </div>
            </div>
        </div>
    </div>
</main>

<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
