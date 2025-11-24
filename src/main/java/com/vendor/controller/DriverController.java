package com.vendor.controller;

import com.vendor.entity.Driver;
import com.vendor.entity.DriverStatus;
import com.vendor.service.DriverService;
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
@RequestMapping("/drivers")
@RequiredArgsConstructor
public class DriverController {
    
    private final DriverService driverService;
    private final SecurityUtil securityUtil;
    
    @PostMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Driver> createDriver(@Valid @RequestBody Driver driver,
                                               @RequestParam Long vendorId,
                                               HttpServletRequest request) {
        Driver created = driverService.createDriver(driver, vendorId, request);
        return ResponseEntity.ok(created);
    }
    
    @GetMapping("/{id}")
    public ResponseEntity<Driver> getDriver(@PathVariable Long id) {
        Driver driver = driverService.getDriverById(id);
        return ResponseEntity.ok(driver);
    }
    
    @GetMapping("/vendor/{vendorId}")
    public ResponseEntity<List<Driver>> getDriversByVendor(@PathVariable Long vendorId) {
        List<Driver> drivers = driverService.getDriversByVendor(vendorId);
        return ResponseEntity.ok(drivers);
    }
    
    @GetMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Driver>> getAllDrivers() {
        List<Driver> drivers = driverService.getAllDrivers();
        return ResponseEntity.ok(drivers);
    }
    
    @PostMapping("/{driverId}/assign-vehicle")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Driver> assignDriverToVehicle(@PathVariable Long driverId,
                                                         @RequestParam Long vehicleId) {
        Driver driver = driverService.assignDriverToVehicle(driverId, vehicleId);
        return ResponseEntity.ok(driver);
    }
    
    @PatchMapping("/{id}/status")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<Driver> updateDriverStatus(@PathVariable Long id, @RequestParam DriverStatus status) {
        Driver updated = driverService.updateDriverStatus(id, status);
        return ResponseEntity.ok(updated);
    }
    
    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Map<String, String>> disableDriver(@PathVariable Long id) {
        driverService.disableDriver(id);
        return ResponseEntity.ok(Map.of("message", "Driver disabled successfully"));
    }
    
    @GetMapping("/non-compliant")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Driver>> getNonCompliantDrivers(@RequestParam Long vendorId) {
        List<Driver> drivers = driverService.getNonCompliantDrivers(vendorId);
        return ResponseEntity.ok(drivers);
    }
}

