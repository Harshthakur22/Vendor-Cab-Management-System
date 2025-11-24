package com.vendor.controller;

import com.vendor.entity.Vehicle;
import com.vendor.entity.VehicleStatus;
import com.vendor.service.VehicleService;
import com.vendor.util.SecurityUtil;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/vehicles")
@RequiredArgsConstructor
public class VehicleController {
    
    private final VehicleService vehicleService;
    private final SecurityUtil securityUtil;
    
    @PostMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Vehicle> createVehicle(@Valid @RequestBody Vehicle vehicle,
                                                   @RequestParam Long vendorId,
                                                   HttpServletRequest request) {
        Vehicle created = vehicleService.createVehicle(vehicle, vendorId, request);
        return ResponseEntity.ok(created);
    }
    
    @GetMapping("/{id}")
    public ResponseEntity<Vehicle> getVehicle(@PathVariable Long id) {
        Vehicle vehicle = vehicleService.getVehicleById(id);
        return ResponseEntity.ok(vehicle);
    }
    
    @GetMapping("/vendor/{vendorId}")
    public ResponseEntity<List<Vehicle>> getVehiclesByVendor(@PathVariable Long vendorId) {
        List<Vehicle> vehicles = vehicleService.getVehiclesByVendor(vendorId);
        return ResponseEntity.ok(vehicles);
    }
    
    @GetMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Vehicle>> getAllVehicles() {
        List<Vehicle> vehicles = vehicleService.getAllVehicles();
        return ResponseEntity.ok(vehicles);
    }
    
    @PutMapping("/{id}")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Vehicle> updateVehicle(@PathVariable Long id, 
                                                   @Valid @RequestBody Vehicle vehicleDetails,
                                                   HttpServletRequest request) {
        Vehicle updated = vehicleService.updateVehicle(id, vehicleDetails, request);
        return ResponseEntity.ok(updated);
    }
    
    @PatchMapping("/{id}/status")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<Vehicle> updateVehicleStatus(@PathVariable Long id, @RequestParam VehicleStatus status) {
        Vehicle updated = vehicleService.updateVehicleStatus(id, status);
        return ResponseEntity.ok(updated);
    }
    
    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Map<String, String>> disableVehicle(@PathVariable Long id) {
        vehicleService.disableVehicle(id);
        return ResponseEntity.ok(Map.of("message", "Vehicle disabled successfully"));
    }
    
    @GetMapping("/non-compliant")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Vehicle>> getNonCompliantVehicles(@RequestParam Long vendorId) {
        List<Vehicle> vehicles = vehicleService.getNonCompliantVehicles(vendorId);
        return ResponseEntity.ok(vehicles);
    }
}

