package com.vendor.service;

import com.vendor.entity.User;
import com.vendor.entity.Vendor;
import com.vendor.entity.VendorType;
import com.vendor.repository.VendorRepository;
import com.vendor.util.SecurityUtil;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Set;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class VendorService {
    
    private final VendorRepository vendorRepository;
    private final VendorHierarchyService hierarchyService;
    private final SecurityUtil securityUtil;
    
    @Transactional
    @CacheEvict(value = "vendorHierarchy", allEntries = true)
    public Vendor createVendor(Vendor vendor, Long parentVendorId) {
        VendorType vendorType = vendor.getType();
        
        // Validate parent requirement based on vendor type
        if (vendorType == VendorType.SUPER) {
            // SUPER vendors cannot have a parent
            if (parentVendorId != null) {
                throw new RuntimeException("Super Vendor cannot have a parent vendor");
            }
        } else {
            // All other vendor types MUST have a parent
            if (parentVendorId == null) {
                throw new RuntimeException("Parent vendor is required for " + vendorType + " vendors");
            }
            
            Vendor parent = vendorRepository.findById(parentVendorId)
                .orElseThrow(() -> new RuntimeException("Parent vendor not found"));
            
            // Validate parent type matches hierarchy
            validateParentType(vendorType, parent.getType());
            
            vendor.setParentVendor(parent);
            
            // Validate no circular reference
            hierarchyService.validateNoCircularReference(vendor.getId(), parentVendorId);
        }
        
        return vendorRepository.save(vendor);
    }
    
    /**
     * Validates that the parent vendor type is correct for the child vendor type
     * Hierarchy: SUPER -> REGIONAL -> CITY -> LOCAL
     */
    private void validateParentType(VendorType childType, VendorType parentType) {
        switch (childType) {
            case REGIONAL:
                if (parentType != VendorType.SUPER) {
                    throw new RuntimeException("Regional Vendor must have a Super Vendor as parent");
                }
                break;
            case CITY:
                if (parentType != VendorType.REGIONAL) {
                    throw new RuntimeException("City Vendor must have a Regional Vendor as parent");
                }
                break;
            case LOCAL:
                if (parentType != VendorType.CITY) {
                    throw new RuntimeException("Local Vendor must have a City Vendor as parent");
                }
                break;
            case SUPER:
                // Already handled in createVendor - SUPER cannot have parent
                break;
        }
    }
    
    public Vendor getVendorById(Long id) {
        return vendorRepository.findById(id)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
    }
    
    public List<Vendor> getChildVendors(Long vendorId) {
        return vendorRepository.findChildrenByParentId(vendorId);
    }
    
    public List<Vendor> getAllVendors() {
        return vendorRepository.findAll();
    }
    
    @Cacheable(value = "vendorHierarchy", key = "#vendorId")
    public List<Vendor> getFullHierarchy(Long vendorId) {
        Vendor vendor = getVendorById(vendorId);
        return hierarchyService.getAllDescendants(vendor);
    }
    
    @Cacheable(value = "vendorHierarchy", key = "'super-' + #vendorId")
    public List<Vendor> getFullHierarchyForSuperVendor(Long vendorId) {
        Vendor vendor = getVendorById(vendorId);
        if (vendor.getType() != VendorType.SUPER) {
            throw new RuntimeException("Only Super Vendor can access full hierarchy");
        }
        return hierarchyService.getAllDescendants(vendor);
    }
    
    public Set<Long> getVendorSubtreeIds(Long vendorId) {
        return hierarchyService.getSubtreeVendorIds(vendorId);
    }
    
    @Transactional
    @CacheEvict(value = "vendorHierarchy", allEntries = true)
    public Vendor updateVendor(Long id, Vendor vendorDetails) {
        Vendor vendor = getVendorById(id);
        User currentUser = securityUtil.getCurrentUser();
        
        // Security check: Only Super Vendor Admin can edit Super Vendors
        if (vendor.getType() == VendorType.SUPER) {
            if (!securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
                throw new RuntimeException("Only Super Vendor Admin can edit Super Vendors");
            }
        } else {
            // For non-Super vendors, check if user can edit this vendor
            if (!securityUtil.hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
                // ROLE_VENDOR_ADMIN can only edit their own vendor or child vendors
                boolean isOwnVendor = currentUser != null && currentUser.getVendor() != null && 
                    currentUser.getVendor().getId().equals(vendor.getId());
                boolean isChildVendor = currentUser != null && currentUser.getVendor() != null && 
                    vendor.getParentVendor() != null && 
                    vendor.getParentVendor().getId().equals(currentUser.getVendor().getId());
                
                if (!isOwnVendor && !isChildVendor) {
                    throw new RuntimeException("You can only edit your own vendor or child vendors");
                }
            }
        }
        
        // If vendor type is being changed, validate parent requirement
        if (vendorDetails.getType() != null && !vendorDetails.getType().equals(vendor.getType())) {
            VendorType newType = vendorDetails.getType();
            
            if (newType == VendorType.SUPER) {
                // Cannot change to SUPER if vendor has a parent
                if (vendor.getParentVendor() != null) {
                    throw new RuntimeException("Cannot change vendor type to SUPER. Vendor has a parent vendor");
                }
            } else {
                // For non-SUPER types, parent must exist and be of correct type
                if (vendor.getParentVendor() == null) {
                    throw new RuntimeException("Parent vendor is required for " + newType + " vendors");
                }
                validateParentType(newType, vendor.getParentVendor().getType());
            }
        }
        
        // Ensure parent exists for non-SUPER vendors
        if (vendor.getType() != VendorType.SUPER && vendor.getParentVendor() == null) {
            throw new RuntimeException("Parent vendor is required for " + vendor.getType() + " vendors");
        }
        
        vendor.setName(vendorDetails.getName());
        vendor.setAddress(vendorDetails.getAddress());
        vendor.setContactNumber(vendorDetails.getContactNumber());
        vendor.setEmail(vendorDetails.getEmail());
        return vendorRepository.save(vendor);
    }
    
    @Transactional
    @CacheEvict(value = "vendorHierarchy", allEntries = true)
    public void disableVendor(Long id) {
        Vendor vendor = getVendorById(id);
        vendor.setActive(false);
        vendorRepository.save(vendor);
    }
}

