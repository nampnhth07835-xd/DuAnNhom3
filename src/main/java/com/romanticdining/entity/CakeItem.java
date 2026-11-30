package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to [cake_catalog].
 */
public class CakeItem implements Serializable {

    private static final long serialVersionUID = 1L;

    private int cakeId;
    private String cakeName;
    private String category; // BIRTHDAY, ANNIVERSARY, VALENTINE, CUSTOM
    private String flavor;
    private String size;
    private BigDecimal basePrice = BigDecimal.ZERO;
    private String imageUrl;

    public int getCakeId() { return cakeId; }
    public void setCakeId(int cakeId) { this.cakeId = cakeId; }
    public String getCakeName() { return cakeName; }
    public void setCakeName(String cakeName) { this.cakeName = cakeName; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public String getFlavor() { return flavor; }
    public void setFlavor(String flavor) { this.flavor = flavor; }
    public String getSize() { return size; }
    public void setSize(String size) { this.size = size; }
    public BigDecimal getBasePrice() { return basePrice; }
    public void setBasePrice(BigDecimal basePrice) { this.basePrice = basePrice; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
}
