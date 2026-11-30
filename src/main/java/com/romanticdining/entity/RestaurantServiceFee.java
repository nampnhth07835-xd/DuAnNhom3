package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to table [restaurant_service_fees].
 */
public class RestaurantServiceFee implements Serializable {

    private static final long serialVersionUID = 1L;

    private int feeId;
    private int restaurantId;
    private String feeName;
    private BigDecimal amount;
    private boolean percentage;

    public int getFeeId() { return feeId; }
    public void setFeeId(int feeId) { this.feeId = feeId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getFeeName() { return feeName; }
    public void setFeeName(String feeName) { this.feeName = feeName; }
    public BigDecimal getAmount() { return amount; }
    public void setAmount(BigDecimal amount) { this.amount = amount; }
    public boolean isPercentage() { return percentage; }
    public void setPercentage(boolean percentage) { this.percentage = percentage; }
}
