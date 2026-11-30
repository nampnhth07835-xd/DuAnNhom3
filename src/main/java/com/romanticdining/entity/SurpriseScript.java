package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Entity mapped 1:1 to [surprise_scripts].
 */
public class SurpriseScript implements Serializable {

    private static final long serialVersionUID = 1L;

    private int scriptId;
    private String scriptTitle;
    private String scriptType; // PROPOSAL, CONFESSION, SURPRISE_PARTY
    private String stepByStepInstructions;
    private String staffCoordinationNote;

    public int getScriptId() { return scriptId; }
    public void setScriptId(int scriptId) { this.scriptId = scriptId; }
    public String getScriptTitle() { return scriptTitle; }
    public void setScriptTitle(String scriptTitle) { this.scriptTitle = scriptTitle; }
    public String getScriptType() { return scriptType; }
    public void setScriptType(String scriptType) { this.scriptType = scriptType; }
    public String getStepByStepInstructions() { return stepByStepInstructions; }
    public void setStepByStepInstructions(String stepByStepInstructions) { this.stepByStepInstructions = stepByStepInstructions; }
    public String getStaffCoordinationNote() { return staffCoordinationNote; }
    public void setStaffCoordinationNote(String staffCoordinationNote) { this.staffCoordinationNote = staffCoordinationNote; }

    public String getScriptTypeLabel() {
        if (scriptType == null) return "Bất ngờ";
        return switch (scriptType.toUpperCase()) {
            case "PROPOSAL" -> "Cầu hôn";
            case "CONFESSION" -> "Tỏ tình";
            case "SURPRISE_PARTY" -> "Tiệc kỷ niệm bất ngờ";
            default -> scriptType;
        };
    }
}
