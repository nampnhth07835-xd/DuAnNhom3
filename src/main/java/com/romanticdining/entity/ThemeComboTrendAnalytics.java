package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Entity mapped 1:1 to table [theme_combo_trend_analytics].
 */
public class ThemeComboTrendAnalytics implements Serializable {

    private static final long serialVersionUID = 1L;

    private int trendId;
    private String statMonth; // YYYY-MM
    private Integer topThemeId;
    private Integer topComboId;
    private int totalProposalsOrganized;
    private int totalAnniversariesOrganized;

    // Transient joined display fields
    private String topThemeName;
    private String topComboName;

    public int getTrendId() { return trendId; }
    public void setTrendId(int trendId) { this.trendId = trendId; }
    public String getStatMonth() { return statMonth; }
    public void setStatMonth(String statMonth) { this.statMonth = statMonth; }
    public Integer getTopThemeId() { return topThemeId; }
    public void setTopThemeId(Integer topThemeId) { this.topThemeId = topThemeId; }
    public Integer getTopComboId() { return topComboId; }
    public void setTopComboId(Integer topComboId) { this.topComboId = topComboId; }
    public int getTotalProposalsOrganized() { return totalProposalsOrganized; }
    public void setTotalProposalsOrganized(int totalProposalsOrganized) { this.totalProposalsOrganized = totalProposalsOrganized; }
    public int getTotalAnniversariesOrganized() { return totalAnniversariesOrganized; }
    public void setTotalAnniversariesOrganized(int totalAnniversariesOrganized) { this.totalAnniversariesOrganized = totalAnniversariesOrganized; }

    public String getTopThemeName() { return topThemeName; }
    public void setTopThemeName(String topThemeName) { this.topThemeName = topThemeName; }
    public String getTopComboName() { return topComboName; }
    public void setTopComboName(String topComboName) { this.topComboName = topComboName; }
}
