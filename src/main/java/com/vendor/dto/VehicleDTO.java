package com.vendor.dto;

import com.vendor.entity.FuelType;
import com.vendor.entity.VehicleStatus;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import lombok.Data;

@Data
public class VehicleDTO {
    
    @NotBlank(message = "Registration number is required")
    private String registrationNumber;
    
    @NotBlank(message = "Model is required")
    private String model;
    
    @NotNull(message = "Seating capacity is required")
    @Positive(message = "Seating capacity must be positive")
    private Integer seatingCapacity;
    
    @NotNull(message = "Fuel type is required")
    private FuelType fuelType;
    
    private VehicleStatus status;
}

