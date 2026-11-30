package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Entity mapped 1:1 to table [restaurant_media].
 */
public class RestaurantMedia implements Serializable {

    private static final long serialVersionUID = 1L;

    private int mediaId;
    private int restaurantId;
    private String mediaType; // IMAGE, VIDEO
    private String mediaUrl;
    private String caption;
    private boolean featured;

    public int getMediaId() { return mediaId; }
    public void setMediaId(int mediaId) { this.mediaId = mediaId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getMediaType() { return mediaType; }
    public void setMediaType(String mediaType) { this.mediaType = mediaType; }
    public String getMediaUrl() { return mediaUrl; }
    public void setMediaUrl(String mediaUrl) { this.mediaUrl = mediaUrl; }
    public String getCaption() { return caption; }
    public void setCaption(String caption) { this.caption = caption; }
    public boolean isFeatured() { return featured; }
    public void setFeatured(boolean featured) { this.featured = featured; }
}
