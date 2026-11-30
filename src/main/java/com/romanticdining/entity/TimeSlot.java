package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;
import java.time.LocalTime;

/**
 * Entity mapped 1:1 to table [time_slots].
 */
public class TimeSlot implements Serializable {

    private static final long serialVersionUID = 1L;

    private int slotId;
    private int restaurantId;
    private String slotName;
    private LocalTime startTime;
    private LocalTime endTime;
    private BigDecimal slotSurcharge;

    // Transient display field
    private String restaurantName;

    public TimeSlot() {
        this.slotSurcharge = BigDecimal.ZERO;
    }

    public int getSlotId() { return slotId; }
    public void setSlotId(int slotId) { this.slotId = slotId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getSlotName() { return slotName; }
    public void setSlotName(String slotName) { this.slotName = slotName; }
    public LocalTime getStartTime() { return startTime; }
    public void setStartTime(LocalTime startTime) { this.startTime = startTime; }
    public LocalTime getEndTime() { return endTime; }
    public void setEndTime(LocalTime endTime) { this.endTime = endTime; }
    public BigDecimal getSlotSurcharge() { return slotSurcharge; }
    public void setSlotSurcharge(BigDecimal slotSurcharge) { this.slotSurcharge = slotSurcharge; }
    public String getRestaurantName() { return restaurantName; }
    public void setRestaurantName(String restaurantName) { this.restaurantName = restaurantName; }

    public String getTimeRangeLabel() {
        String s = startTime != null ? startTime.toString() : "";
        String e = endTime != null ? endTime.toString() : "";
        return s + " - " + e;
    }
}
