package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.Coupon;
import com.romanticdining.entity.User;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.PaymentCouponService;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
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
public class AdminCouponServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(AdminCouponServlet.class);
    private final PaymentCouponService service = new PaymentCouponService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        try {
            req.setAttribute("coupons", service.getAllCoupons());
        } catch (SQLException ex) {
            LOGGER.error("Error listing coupons", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách mã giảm giá.");
        }
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", "coupons");
        req.setAttribute("pageTitle", "Quản lý Mã giảm giá | L'Amour Ops");
        req.setAttribute("pageHeading", "Quản lý Mã giảm giá & Ưu đãi Cặp đôi");
        req.setAttribute("pageSubtitle", "Tạo, điều chỉnh điều kiện tối thiểu, hạn sử dụng và số lượt áp dụng coupon");
        req.getRequestDispatcher("/WEB-INF/views/admin/coupons.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        User actor = (User) req.getSession().getAttribute(SessionKeys.CURRENT_USER);
        String action = req.getParameter("action");

        try {
            if ("delete".equals(action)) {
                service.deleteCoupon(ValidationUtil.parseIntOrDefault(req.getParameter("couponId"), 0), actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã xóa mã giảm giá.");
            } else {
                Coupon c = new Coupon();
                c.setCouponId(ValidationUtil.parseIntOrDefault(req.getParameter("couponId"), 0));
                c.setCode(req.getParameter("code"));
                c.setDiscountType(req.getParameter("discountType"));
                c.setDiscountValue(ValidationUtil.parseBigDecimalOrNull(req.getParameter("discountValue")));
                c.setMinOrderValue(ValidationUtil.parseBigDecimalOrNull(req.getParameter("minOrderValue")));
                LocalDate sd = ValidationUtil.parseDateOrNull(req.getParameter("startDate"));
                LocalDate ed = ValidationUtil.parseDateOrNull(req.getParameter("endDate"));
                c.setStartDate(sd != null ? sd.atStartOfDay() : null);
                c.setEndDate(ed != null ? ed.atTime(23, 59, 59) : null);
                c.setUsageLimit(ValidationUtil.parseIntOrDefault(req.getParameter("usageLimit"), 100));
                service.saveCoupon(c, actor.getUserId());
                FlashMessageUtil.setSuccess(req, "Đã lưu mã giảm giá " + c.getCode() + ".");
            }
        } catch (BusinessException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Admin coupon write error", ex);
            FlashMessageUtil.setError(req, "Lỗi lưu mã giảm giá (có thể mã code đã tồn tại).");
        }
        resp.sendRedirect(req.getContextPath() + "/admin/coupons");
    }
}
