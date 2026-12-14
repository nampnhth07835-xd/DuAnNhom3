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
        String[] subNames = {
                "avatars", "tables", "themes", "decor", "decor-styles",
                "combos", "menu", "cakes", "proof", "proofs", "reviews", "media"
        };
        java.nio.file.Path persistentBase = AppConfig.getPersistentUploadBasePath();
        for (String sub : subNames) {
            try {
                java.nio.file.Files.createDirectories(persistentBase.resolve(sub));
            } catch (Exception ex) {
                LOGGER.warn("Cannot create persistent upload folder {}: {}", sub, ex.getMessage());
            }
        }
        String realPath = ctx.getRealPath("/");
        if (realPath != null) {
            for (String sub : subNames) {
                File folder = new File(realPath, AppConfig.getUploadDir() + File.separator + sub);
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
