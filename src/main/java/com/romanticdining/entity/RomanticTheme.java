package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * Entity mapped to [romantic_themes] + attached [theme_gallery] items.
 */
public class RomanticTheme implements Serializable {

    private static final long serialVersionUID = 1L;

    private int themeId;
    private String themeCode;
    private String themeName;
    private String description;
    private BigDecimal basePrice = BigDecimal.ZERO;
    private String themeCategory; // CLASSIC, LUXURY_ROMANTIC, LOVE_ANNIVERSARY, WEDDING_ANNIVERSARY, CONFESSION, VALENTINE, LOVER_BIRTHDAY
    private String defaultColorTone;

    private List<ThemeGallery> gallery = new ArrayList<>();

    public int getThemeId() { return themeId; }
    public void setThemeId(int themeId) { this.themeId = themeId; }
    public String getThemeCode() { return themeCode; }
    public void setThemeCode(String themeCode) { this.themeCode = themeCode; }
    public String getThemeName() { return themeName; }
    public void setThemeName(String themeName) { this.themeName = themeName; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public BigDecimal getBasePrice() { return basePrice; }
    public void setBasePrice(BigDecimal basePrice) { this.basePrice = basePrice; }
    public String getThemeCategory() { return themeCategory; }
    public void setThemeCategory(String themeCategory) { this.themeCategory = themeCategory; }
    public String getDefaultColorTone() { return defaultColorTone; }
    public void setDefaultColorTone(String defaultColorTone) { this.defaultColorTone = defaultColorTone; }
    public List<ThemeGallery> getGallery() { return gallery; }
    public void setGallery(List<ThemeGallery> gallery) { this.gallery = gallery; }

    public String getCoverImageUrl() {
        if (gallery == null || gallery.isEmpty()) return null;
        for (ThemeGallery g : gallery) {
            if (g.isPrimaryImage() && g.getImageUrl() != null && !g.getImageUrl().isBlank()) {
                return g.getImageUrl();
            }
        }
        return gallery.get(0).getImageUrl();
    }

    public String getCategoryLabel() {
        return resolveCategoryLabel(themeCategory);
    }

    public static String resolveCategoryLabel(String category) {
        if (category == null) return "Chủ đề hẹn hò";
        return switch (category.toUpperCase()) {
            case "CLASSIC" -> "Phong cách cổ điển";
            case "LUXURY_ROMANTIC" -> "Lãng mạn sang trọng";
            case "LOVE_ANNIVERSARY" -> "Kỷ niệm ngày yêu nhau";
            case "WEDDING_ANNIVERSARY" -> "Kỷ niệm ngày cưới";
            case "CONFESSION" -> "Tỏ tình";
            case "VALENTINE" -> "Valentine";
            case "LOVER_BIRTHDAY" -> "Sinh nhật người yêu";
            default -> category;
        };
    }
}
