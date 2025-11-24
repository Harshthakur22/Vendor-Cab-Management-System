package com.vendor.dto;

import com.vendor.entity.DocumentType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

import java.time.LocalDate;

@Data
public class DocumentDTO {
    
    @NotNull(message = "Document type is required")
    private DocumentType type;
    
    @NotBlank(message = "File name is required")
    private String fileName;
    
    @NotBlank(message = "File path is required")
    private String filePath;
    
    @NotNull(message = "Expiry date is required")
    private LocalDate expiryDate;
    
    private String remarks;
}

