package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to [combo_details] with joined [menu_items] metadata.
 */
public class ComboDetail implements Serializable {

    private static final long serialVersionUID = 1L;

    private int comboDetailId;
    private int comboId;
    private int itemId;
    private int quantity = 1;
    private boolean optionalSwap;

    // Joined fields
    private String itemName;
    private String itemCategory;
    private BigDecimal itemUnitPrice = BigDecimal.ZERO;
    private String itemStatus;
    private String allergenIngredients;
    private String itemImageUrl;

    public int getComboDetailId() { return comboDetailId; }
    public void setComboDetailId(int comboDetailId) { this.comboDetailId = comboDetailId; }
    public int getComboId() { return comboId; }
    public void setComboId(int comboId) { this.comboId = comboId; }
    public int getItemId() { return itemId; }
    public void setItemId(int itemId) { this.itemId = itemId; }
    public int getQuantity() { return quantity; }
    public void setQuantity(int quantity) { this.quantity = quantity; }
    public boolean isOptionalSwap() { return optionalSwap; }
    public void setOptionalSwap(boolean optionalSwap) { this.optionalSwap = optionalSwap; }

    public String getItemName() { return itemName; }
    public void setItemName(String itemName) { this.itemName = itemName; }
    public String getItemCategory() { return itemCategory; }
    public void setItemCategory(String itemCategory) { this.itemCategory = itemCategory; }
    public BigDecimal getItemUnitPrice() { return itemUnitPrice; }
    public void setItemUnitPrice(BigDecimal itemUnitPrice) { this.itemUnitPrice = itemUnitPrice; }
    public String getItemStatus() { return itemStatus; }
    public void setItemStatus(String itemStatus) { this.itemStatus = itemStatus; }
    public String getAllergenIngredients() { return allergenIngredients; }
    public void setAllergenIngredients(String allergenIngredients) { this.allergenIngredients = allergenIngredients; }
    public String getItemImageUrl() { return itemImageUrl; }
    public void setItemImageUrl(String itemImageUrl) { this.itemImageUrl = itemImageUrl; }
}
