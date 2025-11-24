package com.vendor.controller;

import com.vendor.entity.Vendor;
import com.vendor.service.VendorService;
import com.vendor.util.SecurityUtil;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/vendors")
@RequiredArgsConstructor
public class VendorController {
    
    private final VendorService vendorService;
    private final SecurityUtil securityUtil;
    
    @PostMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<Vendor> createVendor(@Valid @RequestBody Vendor vendor, 
                                               @RequestParam(required = false) Long parentVendorId) {
        Vendor created = vendorService.createVendor(vendor, parentVendorId);
        return ResponseEntity.ok(created);
    }
    
    @GetMapping("/{id}")
    public ResponseEntity<Vendor> getVendor(@PathVariable Long id) {
        Vendor vendor = vendorService.getVendorById(id);
        return ResponseEntity.ok(vendor);
    }
    
    @GetMapping("/{id}/children")
    public ResponseEntity<List<Vendor>> getChildVendors(@PathVariable Long id) {
        List<Vendor> children = vendorService.getChildVendors(id);
        return ResponseEntity.ok(children);
    }
    
    @GetMapping("/{id}/hierarchy")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<List<Vendor>> getFullHierarchy(@PathVariable Long id) {
        List<Vendor> hierarchy = vendorService.getFullHierarchyForSuperVendor(id);
        return ResponseEntity.ok(hierarchy);
    }
    
    @GetMapping
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_OPERATOR')")
    public ResponseEntity<List<Vendor>> getAllVendors() {
        List<Vendor> vendors = vendorService.getAllVendors();
        return ResponseEntity.ok(vendors);
    }
    
    @PutMapping("/{id}")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN') or hasRole('ROLE_VENDOR_ADMIN')")
    public ResponseEntity<Vendor> updateVendor(@PathVariable Long id, @Valid @RequestBody Vendor vendorDetails) {
        Vendor updated = vendorService.updateVendor(id, vendorDetails);
        return ResponseEntity.ok(updated);
    }
    
    @DeleteMapping("/{id}")
    @PreAuthorize("hasRole('ROLE_SUPER_VENDOR_ADMIN')")
    public ResponseEntity<Map<String, String>> disableVendor(@PathVariable Long id) {
        vendorService.disableVendor(id);
        return ResponseEntity.ok(Map.of("message", "Vendor disabled successfully"));
    }
}

