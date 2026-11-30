package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped 1:1 to [decor_services].
 */
public class DecorServiceItem implements Serializable {

    private static final long serialVersionUID = 1L;

    private int serviceId;
    private String serviceCode;
    private String serviceName;
    private String category; // FLOWER, CANDLE, BALLOON, LIGHTING, PHOTO_FRAME, BANNER
    private BigDecimal unitPrice = BigDecimal.ZERO;

    public int getServiceId() { return serviceId; }
    public void setServiceId(int serviceId) { this.serviceId = serviceId; }
    public String getServiceCode() { return serviceCode; }
    public void setServiceCode(String serviceCode) { this.serviceCode = serviceCode; }
    public String getServiceName() { return serviceName; }
    public void setServiceName(String serviceName) { this.serviceName = serviceName; }
    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }
    public BigDecimal getUnitPrice() { return unitPrice; }
    public void setUnitPrice(BigDecimal unitPrice) { this.unitPrice = unitPrice; }
}
