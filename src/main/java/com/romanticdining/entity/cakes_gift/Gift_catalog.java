package com.romanticdining.entity.cakes_gift;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;

/** Danh muc hoa tuoi &amp; qua tang (bang gift_catalog) - Hibernate entity cua module son. */
@Entity
@Table(name = "gift_catalog")
public class Gift_catalog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "gift_id")
    private Integer giftId;

    @Column(name = "gift_name", nullable = false, length = 150)
    private String giftName;

    @Column(name = "category", nullable = false, length = 50)
    private String category;

    @Column(name = "description", length = 255)
    private String description;

    @Column(name = "price", nullable = false, precision = 18, scale = 2)
    private BigDecimal price;

    @Column(name = "image_url")
    private String imageUrl;

    public Gift_catalog() {}

    public Gift_catalog(Integer giftId, String giftName, String category, String description,
                        BigDecimal price, String imageUrl) {
        this.giftId = giftId;
        this.giftName = giftName;
        this.category = category;
        this.description = description;
        this.price = price;
        this.imageUrl = imageUrl;
    }

    public Integer getGiftId() { return giftId; }
    public void setGiftId(Integer giftId) { this.giftId = giftId; }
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

    @Override
    public String toString() { return "Gift_catalog{" + giftId + ", " + giftName + "}"; }
}
