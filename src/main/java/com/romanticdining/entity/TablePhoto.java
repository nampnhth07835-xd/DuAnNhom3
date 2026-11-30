package com.romanticdining.entity;

import java.io.Serializable;

/**
 * Entity mapped 1:1 to table [table_photos].
 */
public class TablePhoto implements Serializable {

    private static final long serialVersionUID = 1L;

    private int photoId;
    private int tableId;
    private String photoUrl;

    public int getPhotoId() { return photoId; }
    public void setPhotoId(int photoId) { this.photoId = photoId; }
    public int getTableId() { return tableId; }
    public void setTableId(int tableId) { this.tableId = tableId; }
    public String getPhotoUrl() { return photoUrl; }
    public void setPhotoUrl(String photoUrl) { this.photoUrl = photoUrl; }
}
