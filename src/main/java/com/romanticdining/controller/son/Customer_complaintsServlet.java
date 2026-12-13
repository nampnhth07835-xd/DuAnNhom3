package com.romanticdining.controller.son;

import com.romanticdining.controller.BaseAdminServlet;
import com.romanticdining.repository.Customer_complaintsRepository;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.CustomerEmailService;
import com.romanticdining.service.ReviewComplaintService;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.util.List;

/**
 * Quan ly khieu nai &amp; boi hoan (module son).
 * Doc danh sach / doi trang thai bang Hibernate; ghi nhan boi hoan dung lai ReviewComplaintService (JDBC)
 * vi buoc nay con tao phieu giam gia rieng cho khach.
 * <ul>
 *   <li>GET  /admin/complaints, /admin/customer_complaints/hien-thi | search</li>
 *   <li>POST /admin/customer_complaints/update-status : OPEN / INVESTIGATING / REJECTED ...</li>
 *   <li>POST /admin/customer_complaints/resolve : ghi nhan boi hoan &amp; dong khieu nai</li>
 * </ul>
 */
@WebServlet(name = "Customer_complaintsServlet", urlPatterns = {"/admin/complaints", "/admin/customer_complaints/*"})
public class Customer_complaintsServlet extends BaseAdminServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(Customer_complaintsServlet.class);
    private static final String LIST_URL = "/admin/customer_complaints/hien-thi";

    private final Customer_complaintsRepository complaintRepo = new Customer_complaintsRepository();
    /** Ket noi JDBC (du an nhom): boi hoan + tao voucher. */
    private final ReviewComplaintService compensationService = new ReviewComplaintService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        prepareFlash(request);
        String action = SonPaths.action(request);
        if (!action.isEmpty() && !"hien-thi".equals(action) && !"search".equals(action)) {
            redirectTo(request, response, LIST_URL);
            return;
        }
        try {
            boolean filtering = "search".equals(action);
            request.setAttribute("listComplaints", filtering
                    ? complaintRepo.search(getStr(request, "status"), getStr(request, "type"), getStr(request, "keyword"))
                    : complaintRepo.search(null, null, null));
            request.setAttribute("isFiltering", filtering);
            request.setAttribute("openCount", complaintRepo.countOpen());
        } catch (RuntimeException ex) {
            LOGGER.error("Loi tai khieu nai", ex);
            FlashMessageUtil.setError(request, "Không thể tải khiếu nại: " + SonPaths.rootMessage(ex));
            request.setAttribute("listComplaints", List.of());
        }
        forwardAdminView(request, response, "/WEB-INF/views/son/Customer_complaints.jsp", "complaints",
                "Khiếu nại & bồi hoàn | L'Amour Ops",
                "Khiếu nại & bồi hoàn",
                "Theo dõi sự cố khách báo, xác minh và cấp bồi hoàn / voucher xin lỗi");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) throws ServletException, IOException {
        String action = SonPaths.action(request);
        int complaintId = getInt(request, "complaintId", 0);
        try {
            if ("update-status".equals(action)) {
                String status = getStr(request, "status");
                complaintRepo.updateStatus(complaintId, status, getCurrentUserId(request));
                String label = "INVESTIGATING".equalsIgnoreCase(status) ? "đã xác minh, chờ bồi hoàn"
                        : ("REJECTED".equalsIgnoreCase(status) ? "đã từ chối (đã gửi email báo khách)" : status);
                if ("REJECTED".equalsIgnoreCase(status)) {
                    var c = complaintRepo.getOne(complaintId);
                    if (c != null && c.getUser_id() != null) {
                        CustomerEmailService.complaintResolved(c.getUser_id(), "Không chấp nhận khiếu nại", null,
                                "Sau khi xác minh, nhà hàng chưa thể chấp nhận khiếu nại #" + complaintId
                                        + (c.getBookingCode() != null ? " (đơn " + c.getBookingCode() + ")" : "")
                                        + ". Nếu bạn cần trao đổi thêm, vui lòng liên hệ nhà hàng hoặc nhắn tin qua khung chat trên website.");
                    }
                }
                FlashMessageUtil.setSuccess(request, "Khiếu nại #" + complaintId + " " + label + ".");
            } else if ("resolve".equals(action)) {
                compensationService.resolveComplaintWithCompensation(complaintId, getStr(request, "compensationType"),
                        getDecimal(request, "amount"), getStr(request, "voucherCode"), getStr(request, "resolutionNote"),
                        getCurrentUserId(request));
                FlashMessageUtil.setSuccess(request, "Đã ghi nhận bồi hoàn và đóng khiếu nại #" + complaintId + ".");
            }
        } catch (IllegalArgumentException | BusinessException ex) {
            FlashMessageUtil.setError(request, ex.getMessage());
        } catch (Exception ex) {
            LOGGER.error("Loi xu ly khieu nai", ex);
            FlashMessageUtil.setError(request, "Lỗi xử lý khiếu nại: " + SonPaths.rootMessage(ex));
        }
        String back = getStr(request, "back");
        redirectTo(request, response, back != null && back.startsWith("/admin/customer_complaints/") ? back : LIST_URL);
    }
}
