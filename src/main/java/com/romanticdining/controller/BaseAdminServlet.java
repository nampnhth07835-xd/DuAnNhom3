package com.romanticdining.controller;

import com.romanticdining.service.BusinessException;
import com.romanticdining.util.FlashMessageUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;

import java.io.IOException;

/**
 * Lop cha cho cac Servlet khu vuc Quan tri / Van hanh (/admin/*).
 * Ke thua BaseServlet va bo sung ham render giao dien Dashboard + xu ly loi chuan.
 */
public abstract class BaseAdminServlet extends BaseServlet {

    protected void forwardAdminView(HttpServletRequest req,
                                    HttpServletResponse resp,
                                    String jspPath,
                                    String activeSidebar,
                                    String pageTitle,
                                    String pageHeading,
                                    String pageSubtitle) throws ServletException, IOException {
        req.setAttribute("isDashboardLayout", true);
        req.setAttribute("activeSidebar", activeSidebar);
        req.setAttribute("pageTitle", pageTitle);
        req.setAttribute("pageHeading", pageHeading);
        req.setAttribute("pageSubtitle", pageSubtitle);
        forwardView(req, resp, jspPath);
    }

    protected void handleWriteError(HttpServletRequest req,
                                    Logger logger,
                                    String logMessage,
                                    Exception ex,
                                    String fallbackUserMessage) {
        if (ex instanceof BusinessException) {
            FlashMessageUtil.setError(req, ex.getMessage());
        } else {
            logger.error(logMessage, ex);
            FlashMessageUtil.setError(req, fallbackUserMessage);
        }
    }
}
