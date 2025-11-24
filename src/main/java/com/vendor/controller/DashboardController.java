package com.vendor.controller;

import com.vendor.entity.Driver;
import com.vendor.entity.Vehicle;
import com.vendor.service.DashboardService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/dashboard")
@RequiredArgsConstructor
public class DashboardController {
    
    private final DashboardService dashboardService;
    
    @GetMapping("/summary")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<Map<String, Object>> getDashboardSummary(@RequestParam Long vendorId) {
        Map<String, Object> summary = dashboardService.getDashboardSummary(vendorId);
        return ResponseEntity.ok(summary);
    }
    
    @GetMapping("/non-compliant/vehicles")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Vehicle>> getNonCompliantVehicles(@RequestParam Long vendorId) {
        List<Vehicle> vehicles = dashboardService.getNonCompliantVehicles(vendorId);
        return ResponseEntity.ok(vehicles);
    }
    
    @GetMapping("/non-compliant/drivers")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<List<Driver>> getNonCompliantDrivers(@RequestParam Long vendorId) {
        List<Driver> drivers = dashboardService.getNonCompliantDrivers(vendorId);
        return ResponseEntity.ok(drivers);
    }
}

