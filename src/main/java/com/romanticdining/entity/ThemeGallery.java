package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Entity mapped 1:1 to [theme_gallery].
 */
public class ThemeGallery implements Serializable {

    private static final long serialVersionUID = 1L;

    private int galleryId;
    private int themeId;
    private String imageUrl;
    private String colorTone;

    public int getGalleryId() { return galleryId; }
    public void setGalleryId(int galleryId) { this.galleryId = galleryId; }
    public int getThemeId() { return themeId; }
    public void setThemeId(int themeId) { this.themeId = themeId; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
    public String getColorTone() { return colorTone; }
    public void setColorTone(String colorTone) { this.colorTone = colorTone; }
}
