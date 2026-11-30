package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * Entity mapped 1:1 to [romantic_themes] + attached [theme_gallery] items.
 */
public class RomanticTheme implements Serializable {

    private static final long serialVersionUID = 1L;

    private int themeId;
    private String themeCode;
    private String themeName;
    private String description;
    private BigDecimal basePrice = BigDecimal.ZERO;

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
    public List<ThemeGallery> getGallery() { return gallery; }
    public void setGallery(List<ThemeGallery> gallery) { this.gallery = gallery; }

    public String getCoverImageUrl() {
        return (gallery != null && !gallery.isEmpty()) ? gallery.get(0).getImageUrl() : null;
    }
}
