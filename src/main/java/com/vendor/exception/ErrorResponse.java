package com.vendor.exception;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

@Data
@NoArgsConstructor
@AllArgsConstructor
public class ErrorResponse {
    
    private LocalDateTime timestamp;
    private String errorCode;
    private String message;
    private String details;
    private String traceId;
    
    public ErrorResponse(String errorCode, String message, String details) {
        this.timestamp = LocalDateTime.now();
        this.errorCode = errorCode;
        this.message = message;
        this.details = details;
        this.traceId = java.util.UUID.randomUUID().toString();
    }
}

