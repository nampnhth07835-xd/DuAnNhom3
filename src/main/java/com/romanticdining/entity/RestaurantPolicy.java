package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to table [restaurant_policies].
 */
public class RestaurantPolicy implements Serializable {

    private static final long serialVersionUID = 1L;

    private int policyId;
    private int restaurantId;
    private int cancellationLeadHours;
    private BigDecimal refundPercentage;
    private BigDecimal depositRequirementPercent;
    private int maxHoldTimeMinutes;
    private String policyTerms;

    public RestaurantPolicy() {
        this.cancellationLeadHours = 24;
        this.refundPercentage = new BigDecimal("100.00");
        this.depositRequirementPercent = new BigDecimal("30.00");
        this.maxHoldTimeMinutes = 15;
    }

    public int getPolicyId() { return policyId; }
    public void setPolicyId(int policyId) { this.policyId = policyId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public int getCancellationLeadHours() { return cancellationLeadHours; }
    public void setCancellationLeadHours(int cancellationLeadHours) { this.cancellationLeadHours = cancellationLeadHours; }
    public BigDecimal getRefundPercentage() { return refundPercentage; }
    public void setRefundPercentage(BigDecimal refundPercentage) { this.refundPercentage = refundPercentage; }
    public BigDecimal getDepositRequirementPercent() { return depositRequirementPercent; }
    public void setDepositRequirementPercent(BigDecimal depositRequirementPercent) { this.depositRequirementPercent = depositRequirementPercent; }
    public int getMaxHoldTimeMinutes() { return maxHoldTimeMinutes; }
    public void setMaxHoldTimeMinutes(int maxHoldTimeMinutes) { this.maxHoldTimeMinutes = maxHoldTimeMinutes; }
    public String getPolicyTerms() { return policyTerms; }
    public void setPolicyTerms(String policyTerms) { this.policyTerms = policyTerms; }
}
