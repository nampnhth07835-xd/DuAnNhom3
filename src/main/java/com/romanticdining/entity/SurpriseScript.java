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

    /** Tach huong dan thanh tung buoc: moi dong 1 buoc; viet lien 1 dong thi tach theo ; . , hoac "rồi" / "sau đó". */
    public java.util.List<String> getSteps() {
        java.util.List<String> out = new java.util.ArrayList<>();
        if (stepByStepInstructions == null || stepByStepInstructions.isBlank()) return out;
        String raw = stepByStepInstructions.trim();
        String[] parts = raw.contains("\n") ? raw.split("\\r?\\n")
                : raw.split("\\s*[;.,→]\\s*|\\s+(?:rồi|sau đó)\\s+");
        for (String p : parts) {
            String s = p.replaceAll("^\\s*(?:[Bb]ước\\s*\\d+\\s*[:.)-]?|\\d+\\s*[.):-])\\s*", "").replaceAll("[.;,\\s]+$", "").trim();
            if (!s.isEmpty()) out.add(Character.toUpperCase(s.charAt(0)) + s.substring(1));
        }
        return out;
    }

    /** "Bước 1: ...\nBước 2: ..." cho cac o xem truoc bang JS. */
    public String getStepsText() {
        StringBuilder sb = new StringBuilder();
        java.util.List<String> steps = getSteps();
        for (int i = 0; i < steps.size(); i++) sb.append(i == 0 ? "" : "\n").append("Bước ").append(i + 1).append(": ").append(steps.get(i));
        return sb.toString();
    }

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
