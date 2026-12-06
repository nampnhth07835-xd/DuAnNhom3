package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Architectural wall, door, window, or stage element on the 2D SVG Floor Plan
 * mapped to table [floor_plan_walls].
 */
public class FloorPlanWall implements Serializable {

    private static final long serialVersionUID = 1L;

    private int wallId;
    private int restaurantId;
    private String wallType = "SOLID_WALL"; // SOLID_WALL, DOOR, WINDOW, STAGE
    private String label;
    private int posX = 100;
    private int posY = 100;
    private int width = 160;
    private int height = 12;
    private int rotation = 0;
    private String color = "#7B1E3B";
    private int floorNumber = 1;

    public int getWallId() { return wallId; }
    public void setWallId(int wallId) { this.wallId = wallId; }
    public int getRestaurantId() { return restaurantId; }
    public void setRestaurantId(int restaurantId) { this.restaurantId = restaurantId; }
    public String getWallType() { return wallType; }
    public void setWallType(String wallType) { this.wallType = wallType; }
    public String getLabel() { return label; }
    public void setLabel(String label) { this.label = label; }
    public int getPosX() { return posX; }
    public void setPosX(int posX) { this.posX = posX; }
    public int getPosY() { return posY; }
    public void setPosY(int posY) { this.posY = posY; }
    public int getWidth() { return width; }
    public void setWidth(int width) { this.width = width; }
    public int getHeight() { return height; }
    public void setHeight(int height) { this.height = height; }
    public int getRotation() { return rotation; }
    public void setRotation(int rotation) { this.rotation = rotation; }
    public String getColor() { return color; }
    public void setColor(String color) { this.color = color; }
    public int getFloorNumber() { return floorNumber; }
    public void setFloorNumber(int floorNumber) { this.floorNumber = floorNumber < 1 ? 1 : floorNumber; }
}
