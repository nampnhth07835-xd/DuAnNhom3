package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to [gift_catalog].
 */
public class GiftItem implements Serializable {

    private static final long serialVersionUID = 1L;

    private int giftId;
    private String giftName;
    private String category; // FLOWER_BOUQUET, ROSE_BOX, GIFT_BOX, CARD
    private String description;
    private BigDecimal price = BigDecimal.ZERO;
    private String imageUrl;

    public int getGiftId() { return giftId; }
    public void setGiftId(int giftId) { this.giftId = giftId; }
    public String getGiftName() { return giftName; }
    public void setGiftName(String giftName) { this.giftName = giftName; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal price) { this.price = price; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
}
