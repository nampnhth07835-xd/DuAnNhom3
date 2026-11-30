package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Entity mapped 1:1 to table [daily_restaurant_analytics].
 */
public class DailyRestaurantAnalytics implements Serializable {

    private static final long serialVersionUID = 1L;

    private int statId;
    private int restaurantId;
    private LocalDate statDate;
    private int totalBookings;
    private int completedBookings;
    private int cancelledBookings;
    private int noShowBookings;
    private int privateRoomBookings;
    private BigDecimal totalDecorRevenue = BigDecimal.ZERO;
    private BigDecimal totalCakeGiftRevenue = BigDecimal.ZERO;
    private BigDecimal totalComboRevenue = BigDecimal.ZERO;
    private BigDecimal totalGrossRevenue = BigDecimal.ZERO;
    private BigDecimal avgSpendingPerCouple = BigDecimal.ZERO;

    // Transient joined display field
    private String restaurantName;

    public int getStatId() { return statId; }
    public void setStatId(int statId) { this.statId = statId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public LocalDate getStatDate() { return statDate; }
    public void setStatDate(LocalDate statDate) { this.statDate = statDate; }
    public int getTotalBookings() { return totalBookings; }
    public void setTotalBookings(int totalBookings) { this.totalBookings = totalBookings; }
    public int getCompletedBookings() { return completedBookings; }
    public void setCompletedBookings(int completedBookings) { this.completedBookings = completedBookings; }
    public int getCancelledBookings() { return cancelledBookings; }
    public void setCancelledBookings(int cancelledBookings) { this.cancelledBookings = cancelledBookings; }
    public int getNoShowBookings() { return noShowBookings; }
    public void setNoShowBookings(int noShowBookings) { this.noShowBookings = noShowBookings; }
    public int getPrivateRoomBookings() { return privateRoomBookings; }
    public void setPrivateRoomBookings(int privateRoomBookings) { this.privateRoomBookings = privateRoomBookings; }
    public BigDecimal getTotalDecorRevenue() { return totalDecorRevenue; }
    public void setTotalDecorRevenue(BigDecimal totalDecorRevenue) { this.totalDecorRevenue = totalDecorRevenue; }
    public BigDecimal getTotalCakeGiftRevenue() { return totalCakeGiftRevenue; }
    public void setTotalCakeGiftRevenue(BigDecimal totalCakeGiftRevenue) { this.totalCakeGiftRevenue = totalCakeGiftRevenue; }
    public BigDecimal getTotalComboRevenue() { return totalComboRevenue; }
    public void setTotalComboRevenue(BigDecimal totalComboRevenue) { this.totalComboRevenue = totalComboRevenue; }
    public BigDecimal getTotalGrossRevenue() { return totalGrossRevenue; }
    public void setTotalGrossRevenue(BigDecimal totalGrossRevenue) { this.totalGrossRevenue = totalGrossRevenue; }
    public BigDecimal getAvgSpendingPerCouple() { return avgSpendingPerCouple; }
    public void setAvgSpendingPerCouple(BigDecimal avgSpendingPerCouple) { this.avgSpendingPerCouple = avgSpendingPerCouple; }

    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }

    public double getCancellationRatePercent() {
        if (totalBookings <= 0) return 0.0;
        return Math.round((cancelledBookings * 1000.0) / totalBookings) / 10.0;
    }
}
