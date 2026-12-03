package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Entity mapped to [theme_gallery].
 */
public class ThemeGallery implements Serializable {

    private static final long serialVersionUID = 1L;

    private int galleryId;
    private int themeId;
    private String themeName;
    private String imageUrl;
    private String colorTone;
    private String caption;
    private boolean primaryImage;

    public int getGalleryId() { return galleryId; }
    public void setGalleryId(int galleryId) { this.galleryId = galleryId; }
    public int getThemeId() { return themeId; }
    public void setThemeId(int themeId) { this.themeId = themeId; }
    public String getThemeName() { return themeName; }
    public void setThemeName(String themeName) { this.themeName = themeName; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
    public String getColorTone() { return colorTone; }
    public void setColorTone(String colorTone) { this.colorTone = colorTone; }
    public String getCaption() { return caption; }
    public void setCaption(String caption) { this.caption = caption; }
    public boolean isPrimaryImage() { return primaryImage; }
    public void setPrimaryImage(boolean primaryImage) { this.primaryImage = primaryImage; }
}
