<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" language="java" %>
<%@ include file="/WEB-INF/views/layout/head.jspf" %>
<%-- Danh gia khong can tai khoan (khach an tai quan): buoc xac minh ma don + SDT. Servlet: controller/son/GuestReviewServlet --%>
<style>
    .gr-card { max-width: 520px; margin: 0 auto; background: #fff; border: 1px solid var(--color-border, #eee); border-radius: 18px;
               padding: 28px; box-shadow: 0 10px 30px rgba(136, 19, 55, 0.06); }
    .gr-icon { width: 58px; height: 58px; border-radius: 50%; background: #FDF2F5; color: #881337; display: flex; align-items: center;
               justify-content: center; font-size: 1.5rem; margin: 0 auto 12px; }
    .gr-steps { display: grid; gap: 8px; margin: 18px 0 0; padding: 14px 16px; background: #FAF7F8; border-radius: 12px; font-size: 0.86rem; color: #5B4A50; }
    .gr-steps div { display: flex; gap: 10px; align-items: flex-start; }
    .gr-steps b { color: #881337; min-width: 18px; }
</style>
<body>
<%@ include file="/WEB-INF/views/layout/header.jspf" %>
<main class="section-sm">
<div class="container">
    <div class="gr-card">
        <div class="gr-icon"><i class="fa-solid fa-star"></i></div>
        <h1 style="font-size: 1.5rem; text-align: center; margin: 0 0 6px;">Đánh giá bữa ăn của bạn</h1>
        <p class="text-muted" style="text-align: center; margin: 0 0 20px;">Không cần đăng ký tài khoản. Chỉ cần mã đơn in trên hóa đơn và số điện thoại bạn đã dùng khi đặt bàn / gọi món.</p>

        <form method="post" action="${ctx}/review/verify" data-validate="true" novalidate>
            <div class="form-group">
                <label class="form-label" for="grCode">Mã đơn (in trên hóa đơn) <span class="required">*</span></label>
                <input id="grCode" name="code" class="form-control" required data-rules="required" maxlength="40"
                       placeholder="VD: BK20261213-1234" value="<c:out value='${guestCode}'/>" style="text-transform: uppercase;">
            </div>
            <div class="form-group">
                <label class="form-label" for="grPhone">Số điện thoại <span class="required">*</span></label>
                <input id="grPhone" name="phone" type="tel" class="form-control" required data-rules="required|phone" maxlength="15"
                       placeholder="Số điện thoại đã dùng khi đặt bàn" autocomplete="tel">
            </div>
            <button type="submit" class="btn btn-primary w-full"><i class="fa-solid fa-arrow-right"></i> Tiếp tục đánh giá</button>
        </form>

        <div class="gr-steps">
            <div><b>1</b><span>Nhập mã đơn và số điện thoại để xác minh đúng bữa ăn của bạn.</span></div>
            <div><b>2</b><span>Chấm 5 tiêu chí, viết vài dòng cảm nhận và gửi kèm ảnh (nếu muốn).</span></div>
            <div><b>3</b><span>Quay lại link này bất cứ lúc nào để xem phản hồi của nhà hàng.</span></div>
        </div>
        <p class="text-muted" style="font-size: 0.8rem; text-align: center; margin: 14px 0 0;">
            Bạn có tài khoản? <a href="${ctx}/auth/login">Đăng nhập</a> để đánh giá trong mục Đơn đặt bàn của tôi.
        </p>
    </div>
</div>
</main>
<%@ include file="/WEB-INF/views/layout/footer.jspf" %>
