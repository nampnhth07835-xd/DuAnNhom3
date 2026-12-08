package com.romanticdining.entity.cakes_gift;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;

/** Danh muc mau banh kem (bang cake_catalog) - Hibernate entity cua module son. */
@Entity
@Table(name = "cake_catalog")
public class Cake_catalog {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "cake_id")
    private Integer cakeId;

    @Column(name = "cake_name", nullable = false, length = 100)
    private String cakeName;

    @Column(name = "category", nullable = false, length = 50)
    private String category;

    @Column(name = "flavor", nullable = false, length = 100)
    private String flavor;

    @Column(name = "size", nullable = false, length = 50)
    private String size;

    @Column(name = "base_price", nullable = false, precision = 18, scale = 2)
    private BigDecimal basePrice;

    @Column(name = "image_url")
    private String imageUrl;

    public Cake_catalog() {}

    public Cake_catalog(Integer cakeId, String cakeName, String category, String flavor, String size,
                        BigDecimal basePrice, String imageUrl) {
        this.cakeId = cakeId;
        this.cakeName = cakeName;
        this.category = category;
        this.flavor = flavor;
        this.size = size;
        this.basePrice = basePrice;
        this.imageUrl = imageUrl;
    }

    public Integer getCakeId() { return cakeId; }
    public void setCakeId(Integer cakeId) { this.cakeId = cakeId; }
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

    @Override
    public String toString() { return "Cake_catalog{" + cakeId + ", " + cakeName + "}"; }
}
