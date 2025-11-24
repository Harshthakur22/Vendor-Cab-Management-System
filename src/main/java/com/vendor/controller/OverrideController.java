package com.vendor.controller;

import com.vendor.entity.Driver;
import com.vendor.entity.Vehicle;
import com.vendor.entity.Vendor;
import com.vendor.service.OverrideService;
import jakarta.servlet.http.HttpServletRequest;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/override")
@RequiredArgsConstructor
public class OverrideController {
    
    private final OverrideService overrideService;
    
    @PostMapping("/vendor/{vendorId}/disable")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Vendor> overrideDisableVendor(@PathVariable Long vendorId,
                                                         @RequestParam String reason,
                                                         HttpServletRequest request) {
        Vendor vendor = overrideService.overrideDisableVendor(vendorId, reason, request);
        return ResponseEntity.ok(vendor);
    }
    
    @PostMapping("/vendor/{vendorId}/enable")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Vendor> overrideEnableVendor(@PathVariable Long vendorId,
                                                        @RequestParam String reason,
                                                        HttpServletRequest request) {
        Vendor vendor = overrideService.overrideEnableVendor(vendorId, reason, request);
        return ResponseEntity.ok(vendor);
    }
    
    @PostMapping("/vehicle/{vehicleId}/disable")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Vehicle> overrideDisableVehicle(@PathVariable Long vehicleId,
                                                            @RequestParam String reason,
                                                            HttpServletRequest request) {
        Vehicle vehicle = overrideService.overrideDisableVehicle(vehicleId, reason, request);
        return ResponseEntity.ok(vehicle);
    }
    
    @PostMapping("/vehicle/{vehicleId}/activate")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Vehicle> overrideActivateVehicle(@PathVariable Long vehicleId,
                                                            @RequestParam String reason,
                                                            HttpServletRequest request) {
        Vehicle vehicle = overrideService.overrideActivateVehicle(vehicleId, reason, request);
        return ResponseEntity.ok(vehicle);
    }
    
    @PostMapping("/driver/{driverId}/disable")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Driver> overrideDisableDriver(@PathVariable Long driverId,
                                                         @RequestParam String reason,
                                                         HttpServletRequest request) {
        Driver driver = overrideService.overrideDisableDriver(driverId, reason, request);
        return ResponseEntity.ok(driver);
    }
    
    @PostMapping("/driver/{driverId}/activate")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Driver> overrideActivateDriver(@PathVariable Long driverId,
                                                         @RequestParam String reason,
                                                         HttpServletRequest request) {
        Driver driver = overrideService.overrideActivateDriver(driverId, reason, request);
        return ResponseEntity.ok(driver);
    }
}

