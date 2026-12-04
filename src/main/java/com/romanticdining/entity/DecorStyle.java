package com.romanticdining.entity;

import java.io.Serializable;
import java.math.BigDecimal;

/**
 * Entity mapped to [decor_styles] — Managed table & space decoration styles.
 */
public class DecorStyle implements Serializable {

    private static final long serialVersionUID = 1L;

    private int styleId;
    private String styleCode;
    private String styleName;
    private String description;
    private String defaultColorTone;
    private BigDecimal surchargePrice = BigDecimal.ZERO;
    private String previewImageUrl;
    private boolean active = true;

    public int getStyleId() { return styleId; }
    public void setStyleId(int styleId) { this.styleId = styleId; }
    public String getStyleCode() { return styleCode; }
    public void setStyleCode(String styleCode) { this.styleCode = styleCode; }
    public String getStyleName() { return styleName; }
    public void setStyleName(String styleName) { this.styleName = styleName; }
    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }
    public String getDefaultColorTone() { return defaultColorTone; }
    public void setDefaultColorTone(String defaultColorTone) { this.defaultColorTone = defaultColorTone; }
    public BigDecimal getSurchargePrice() { return surchargePrice; }
    public void setSurchargePrice(BigDecimal surchargePrice) { this.surchargePrice = surchargePrice; }
    public String getPreviewImageUrl() { return previewImageUrl; }
    public void setPreviewImageUrl(String previewImageUrl) { this.previewImageUrl = previewImageUrl; }
    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }
}
