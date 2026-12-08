package com.romanticdining.controller;

import com.romanticdining.constant.SessionKeys;
import com.romanticdining.entity.BookingDraft;
import com.romanticdining.service.BusinessException;
import com.romanticdining.service.SurpriseService;
import com.romanticdining.util.FileUploadUtil;
import com.romanticdining.util.FlashMessageUtil;
import com.romanticdining.util.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalTime;

/**
 * Customer Surprise Scripts, Music/Video & Photography Booking Configurator (/surprises).
 */
@WebServlet(name = "SurpriseServlet", urlPatterns = {"/surprises"})
@MultipartConfig(fileSizeThreshold = 1024 * 1024, maxFileSize = 25 * 1024 * 1024, maxRequestSize = 30 * 1024 * 1024)
public class SurpriseServlet extends HttpServlet {

    private static final Logger LOGGER = LoggerFactory.getLogger(SurpriseServlet.class);
    private final SurpriseService service = new SurpriseService();

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        FlashMessageUtil.consumeToRequest(req);
        req.setAttribute("activeNav", "surprises");
        String typeFilter = ValidationUtil.trimOrNull(req.getParameter("type"));

        try {
            req.setAttribute("scripts", service.findScripts(typeFilter));
        } catch (SQLException ex) {
            LOGGER.error("Error loading surprise scripts", ex);
            FlashMessageUtil.setError(req, "Không thể tải danh sách kịch bản bất ngờ.");
        }

        req.setAttribute("typeFilter", typeFilter);
        req.setAttribute("photoPricing", com.romanticdining.dao.SurpriseDAO.photoPricing());
        req.setAttribute("photoMaxMinutes", com.romanticdining.dao.SurpriseDAO.photoMaxMinutes());
        BookingDraft stayDraft = getOrCreateDraft(req);
        req.setAttribute("draft", stayDraft);
        com.romanticdining.util.StayWindow.exposeTo(req, stayDraft);
        req.setAttribute("pageTitle", "Kịch bản bất ngờ, nhạc/video & chụp ảnh | L'Amour Dining");
        req.getRequestDispatcher("/WEB-INF/views/surprises/catalog.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        BookingDraft draft = getOrCreateDraft(req);
        String action = req.getParameter("action");

        try {
            if ("clearSurprise".equals(action)) {
                service.clearSurpriseFromDraft(draft);
                FlashMessageUtil.setInfo(req, "Đã gỡ kịch bản bất ngờ khỏi đơn đặt bàn.");
            } else {
                String videoUrl = ValidationUtil.trimOrNull(req.getParameter("customVideoUrl"));
                if (req.getContentType() != null && req.getContentType().toLowerCase().startsWith("multipart/")) {
                    Part videoPart = req.getPart("videoFile");
                    String uploaded = FileUploadUtil.saveMedia(videoPart, getServletContext(), "media");
                    if (uploaded != null) videoUrl = uploaded;
                }

                service.applySurpriseToDraft(
                        draft,
                        ValidationUtil.parseIntOrNull(req.getParameter("scriptId")),
                        req.getParameter("songTitle"),
                        req.getParameter("artistName"),
                        videoUrl,
                        ValidationUtil.parseTimeOrNull(req.getParameter("playTimeSpot")),
                        "1".equals(req.getParameter("useProjector")) || "on".equals(req.getParameter("useProjector")),
                        req.getParameter("photoServiceType"),
                        ValidationUtil.parseIntOrNull(req.getParameter("photoDurationMinutes")),
                        req.getParameter("secretPasscode")
                );
                FlashMessageUtil.setSuccess(req, "Đã lưu Kịch bản bất ngờ, Nhạc/Video & Chụp ảnh vào đơn đặt bàn!");
            }
        } catch (BusinessException | IllegalArgumentException ex) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } catch (SQLException ex) {
            LOGGER.error("Error saving surprise draft", ex);
            FlashMessageUtil.setError(req, "Không thể lưu kịch bản bất ngờ lúc này.");
        }

        if ("1".equals(req.getParameter("goCheckout"))) {
            resp.sendRedirect(req.getContextPath() + "/booking/create");
        } else {
            resp.sendRedirect(req.getContextPath() + "/surprises");
        }
    }

    private BookingDraft getOrCreateDraft(HttpServletRequest req) {
        HttpSession session = req.getSession(true);
        BookingDraft draft = (BookingDraft) session.getAttribute(SessionKeys.BOOKING_DRAFT);
        if (draft == null) {
            draft = new BookingDraft();
            session.setAttribute(SessionKeys.BOOKING_DRAFT, draft);
        }
        return draft;
    }
}
