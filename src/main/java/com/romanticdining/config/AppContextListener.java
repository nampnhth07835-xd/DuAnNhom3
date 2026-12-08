package com.romanticdining.config;

import jakarta.servlet.ServletContext;
import jakarta.servlet.ServletContextEvent;
import jakarta.servlet.ServletContextListener;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.File;

public class AppContextListener implements ServletContextListener {
    private static final Logger LOGGER = LoggerFactory.getLogger(AppContextListener.class);

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        ServletContext ctx = sce.getServletContext();
        String realPath = ctx.getRealPath("/");
        if (realPath != null) {
            String[] subDirs = {
                    AppConfig.getUploadDir() + File.separator + "avatars",
                    AppConfig.getUploadDir() + File.separator + "tables",
                    AppConfig.getUploadDir() + File.separator + "themes",
                    AppConfig.getUploadDir() + File.separator + "decor",
                    AppConfig.getUploadDir() + File.separator + "cakes",
                    AppConfig.getUploadDir() + File.separator + "proofs",
                    AppConfig.getUploadDir() + File.separator + "reviews",
                    AppConfig.getUploadDir() + File.separator + "media"
            };
            for (String dir : subDirs) {
                File folder = new File(realPath, dir);
                if (!folder.exists()) folder.mkdirs();
            }
        }
        SchemaUpgrader.run();
        try {
            int removed = new com.romanticdining.dao.RoleDAO().normalizeLegacyRoles();
            if (removed > 0) {
                LOGGER.info("Da gop {} vai tro cu vao STAFF (chi con ADMIN / STAFF / CUSTOMER).", removed);
            }
        } catch (Exception ex) {
            LOGGER.warn("Khong the chuan hoa vai tro cu: {}", ex.getMessage());
        }
        ScheduledJobsManager.start();
        LOGGER.info("RomanticDiningStore started with background job scheduler.");
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
        ScheduledJobsManager.stop();
        com.romanticdining.service.ScheduledReportEmailService.shutdownMailPool();
        com.romanticdining.hibernate.HibernateUtils.shutdown();
        DBContext.shutdown();
    }
}
