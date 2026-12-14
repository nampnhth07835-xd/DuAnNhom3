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
            java.util.List<Coupon> coupons = service.getAllCoupons();
            String state = getStr(req, "state");
            String q = getStr(req, "q");
            int active = 0, disabled = 0, expired = 0, upcoming = 0;
            java.util.List<Coupon> shown = new java.util.ArrayList<>();
            for (Coupon c : coupons) {
                // active | upcoming | expired (qua ngay) | soldout (het luot) | disabled (admin tat)
                String st = c.getStatusKey();
                if ("active".equals(st)) active++;
                else if ("disabled".equals(st)) disabled++;
                else if ("upcoming".equals(st)) upcoming++;
                else expired++;
                boolean stateOk = state == null || state.isBlank() || state.equals(st)
                        || ("ended".equals(state) && ("expired".equals(st) || "soldout".equals(st)))
                        || ("inactive".equals(state) && !"active".equals(st));
                boolean qOk = q == null || q.isBlank()
                        || (c.getCode() != null && c.getCode().toUpperCase().contains(q.trim().toUpperCase()));
                if (stateOk && qOk) shown.add(c);
            }
            int pageSize = 10;
            int totalShown = shown.size();
            int totalPages = Math.max(1, (int) Math.ceil(totalShown / (double) pageSize));
            int page = Math.max(1, Math.min(totalPages, getInt(req, "page", 1)));
            int fromIdx = (page - 1) * pageSize;
            int toIdx = Math.min(totalShown, fromIdx + pageSize);
            req.setAttribute("coupons", shown.subList(fromIdx, toIdx));
            req.setAttribute("filteredTotal", totalShown);
            req.setAttribute("currentPage", page);
            req.setAttribute("totalPages", totalPages);
            req.setAttribute("couponTotal", coupons.size());
            req.setAttribute("couponActive", active);
            req.setAttribute("couponDisabled", disabled);
            req.setAttribute("couponExpired", expired);
            req.setAttribute("couponUpcoming", upcoming);
            req.setAttribute("couponInactive", coupons.size() - active);
            req.setAttribute("stateFilter", state == null ? "" : state);
            req.setAttribute("q", q == null ? "" : q);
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
            if ("toggle".equals(action)) {
                boolean active = "1".equals(req.getParameter("active"));
                service.setCouponActive(getInt(req, "couponId", 0), active, actorId);
                FlashMessageUtil.setSuccess(req, active ? "Đã bật hiệu lực mã giảm giá." : "Đã tắt mã giảm giá, khách không dùng được nữa.");
            } else {
                Coupon c = new Coupon();
                c.setCouponId(getInt(req, "couponId", 0));
                c.setCode(req.getParameter("code"));
                c.setDiscountType(req.getParameter("discountType"));
                c.setDiscountValue(getDecimal(req, "discountValue"));
                c.setMinOrderValue(getDecimal(req, "minOrderValue"));
                c.setMaxDiscountAmount(getDecimal(req, "maxDiscountAmount"));
                LocalDate sd = getDate(req, "startDate");
                LocalDate ed = getDate(req, "endDate");
                c.setStartDate(sd != null ? sd.atStartOfDay() : null);
                c.setEndDate(ed != null ? ed.atTime(23, 59, 59) : null);
                c.setUsageLimit(getInt(req, "usageLimit", 100));
                c.setPerUserLimit(getInt(req, "perUserLimit", 1));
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
