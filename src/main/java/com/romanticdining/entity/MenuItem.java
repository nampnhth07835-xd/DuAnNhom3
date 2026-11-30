package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to [menu_items] including extended [allergen_ingredients].
 */
public class MenuItem implements Serializable {

    private static final long serialVersionUID = 1L;

    private int itemId;
    private int restaurantId;
    private String itemName;
    private String category; // APPETIZER, MAIN_COURSE, DESSERT, DRINK, WINE
    private BigDecimal unitPrice = BigDecimal.ZERO;
    private String imageUrl;
    private boolean vegetarian;
    private String status = "AVAILABLE"; // AVAILABLE, OUT_OF_STOCK
    private String allergenIngredients;

    // Transient joined/computed fields
    private String restaurantName;
    private boolean favorited;
    private boolean allergenWarning;
    private String matchedAllergenNote;

    public int getItemId() { return itemId; }
    public void setItemId(int itemId) { this.itemId = itemId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getItemName() { return itemName; }
    public void setItemName(String itemName) { this.itemName = itemName; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public BigDecimal getUnitPrice() { return unitPrice; }
    public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }
    public String getImageUrl() { return imageUrl; }
    public void setImageUrl(String imageUrl) { this.imageUrl = imageUrl; }
    public boolean isVegetarian() { return vegetarian; }
    public void setVegetarian(boolean vegetarian) { this.vegetarian = vegetarian; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public String getAllergenIngredients() { return allergenIngredients; }
    public void setAllergenIngredients(String allergenIngredients) { this.allergenIngredients = allergenIngredients; }

    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }
    public boolean isFavorited() { return favorited; }
    public void setFavorited(boolean favorited) { this.favorited = favorited; }
    public boolean isAllergenWarning() { return allergenWarning; }
    public void setAllergenWarning(boolean allergenWarning) { this.allergenWarning = allergenWarning; }
    public String getMatchedAllergenNote() { return matchedAllergenNote; }
    public void setMatchedAllergenNote(String matchedAllergenNote) { this.matchedAllergenNote = matchedAllergenNote; }
}
