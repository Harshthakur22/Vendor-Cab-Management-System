package com.vendor.dto;

import com.vendor.entity.VendorType;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class VendorDTO {
    
    @NotBlank(message = "Name is required")
    private String name;
    
    private VendorType type;
    
    private String address;
    
    private String contactNumber;
    
    @Email(message = "Invalid email format")
    private String email;
}

