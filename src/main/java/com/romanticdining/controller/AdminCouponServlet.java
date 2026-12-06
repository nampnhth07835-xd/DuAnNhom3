package com.romanticdining.controller;

import com.romanticdining.entity.Coupon;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;

/**
 * Admin Coupon / Couple Voucher Management Controller (/admin/coupons).
 */
@WebServlet(name = "AdminCouponServlet", urlPatterns = {"/admin/coupons"})
public class AdminCouponServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminCouponServlet.class);
    private final PaymentCouponService service = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        prepareFlash(req);
        try {
            req.setAttribute("coupons", service.getAllCoupons());
        } catch (SQLException ex) {
            LOGGER.error("Error listing coupons", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách mã giảm giá.");
        }
        forwardAdminView(req, resp, "/WEB-INF/views/admin/coupons.jsp", "coupons",
                "Quản lý mã giảm giá | L'Amour Ops",
                "Quản lý mã giảm giá & ưu đãi cặp đôi",
                "Tạo, điều chỉnh điều kiện tối thiểu, hạn sử dụng và số lượt áp dụng coupon");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        int actorId = getCurrentUserId(req);
        String action = getStr(req, "action");

        try {
            if ("delete".equals(action)) {
                service.deleteCoupon(getInt(req, "couponId", 0), actorId);
                FlashMessageUtil.setSuccess(req, "Đã xóa mã giảm giá.");
            } else {
                Coupon c = new Coupon();
                c.setCouponId(getInt(req, "couponId", 0));
                c.setCode(req.getParameter("code"));
                c.setDiscountType(req.getParameter("discountType"));
                c.setDiscountValue(getDecimal(req, "discountValue"));
                c.setMinOrderValue(getDecimal(req, "minOrderValue"));
                LocalDate sd = getDate(req, "startDate");
                LocalDate ed = getDate(req, "endDate");
                c.setStartDate(sd != null ? sd.atStartOfDay() : null);
                c.setEndDate(ed != null ? ed.atTime(23, 59, 59) : null);
                c.setUsageLimit(getInt(req, "usageLimit", 100));
                service.saveCoupon(c, actorId);
                FlashMessageUtil.setSuccess(req, "Đã lưu mã giảm giá " + c.getCode() + ".");
            }
        } catch (Exception ex) {
            handleWriteError(req, LOGGER, "Admin coupon write error", ex,
                    "Lỗi lưu mã giảm giá (có thể mã code đã tồn tại).");
        }
        redirectTo(req, resp, "/admin/coupons");
    }
}
