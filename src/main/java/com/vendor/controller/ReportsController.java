package com.vendor.controller;

import com.vendor.service.ReportsService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/reports")
@RequiredArgsConstructor
public class ReportsController {
    
    private final ReportsService reportsService;
    
    @GetMapping("/fleet-performance")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Map<String, Object>> getFleetPerformanceReport(@RequestParam Long vendorId) {
        Map<String, Object> report = reportsService.getFleetPerformanceReport(vendorId);
        return ResponseEntity.ok(report);
    }
    
    @GetMapping("/compliance-tracking")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Map<String, Object>> getComplianceTrackingReport(@RequestParam Long vendorId) {
        Map<String, Object> report = reportsService.getComplianceTrackingReport(vendorId);
        return ResponseEntity.ok(report);
    }
    
    @GetMapping("/operational-insights")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<Map<String, Object>> getOperationalInsightsReport(@RequestParam Long vendorId) {
        Map<String, Object> report = reportsService.getOperationalInsightsReport(vendorId);
        return ResponseEntity.ok(report);
    }
    
    @GetMapping(value = "/fleet-performance/export", produces = "text/csv")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<String> exportFleetPerformanceReport(@RequestParam Long vendorId) {
        String csv = reportsService.exportFleetPerformanceAsCsv(vendorId);
        
        HttpHeaders headers = new HttpHeaders();
        headers.setContentType(MediaType.parseMediaType("text/csv"));
        headers.setContentDispositionFormData("attachment", "fleet-performance-report.csv");
        
        return ResponseEntity.ok()
            .headers(headers)
            .body(csv);
    }
}

