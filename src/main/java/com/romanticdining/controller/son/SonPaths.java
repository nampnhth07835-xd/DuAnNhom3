package com.romanticdining.controller.son;

import jakarta.servlet.http.HttpServletRequest;

/** Tien ich nho cho cac servlet module son: doc thao tac tu duong dan, lay thong bao loi goc. */
final class SonPaths {

    private SonPaths() {}

    /** "/admin/cake_catalog/search" -> "search"; "/admin/cakes" (khong co pathInfo) -> "". */
    static String action(HttpServletRequest req) {
        String info = req.getPathInfo();
        if (info == null || info.isBlank() || "/".equals(info)) return "";
        String a = info.startsWith("/") ? info.substring(1) : info;
        int slash = a.indexOf('/');
        return slash >= 0 ? a.substring(0, slash) : a;
    }

    static String rootMessage(Throwable ex) {
        Throwable t = ex;
        while (t.getCause() != null && t.getCause() != t) t = t.getCause();
        String m = t.getMessage();
        return m != null ? m : t.getClass().getSimpleName();
    }
}
