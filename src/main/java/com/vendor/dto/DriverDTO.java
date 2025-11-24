package com.vendor.dto;

import com.vendor.entity.DriverStatus;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class DriverDTO {
    
    @NotBlank(message = "Name is required")
    private String name;
    
    @NotBlank(message = "License number is required")
    private String licenseNumber;
    
    @NotBlank(message = "Contact number is required")
    private String contactNumber;
    
    @Email(message = "Invalid email format")
    private String email;
    
    private DriverStatus status;
}

