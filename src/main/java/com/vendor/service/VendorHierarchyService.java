package com.vendor.service;

import com.vendor.entity.Vendor;
import com.vendor.repository.VendorRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.*;
import java.util.stream.Collectors;

@Service
@RequiredArgsConstructor
public class VendorHierarchyService {
    
    private final VendorRepository vendorRepository;
    
    /**
     * Time Complexity: O(n) where n is the number of descendants
     * Space Complexity: O(n) for the result list and recursion stack
     */
    public List<Vendor> getAllDescendants(Vendor vendor) {
        List<Vendor> result = new ArrayList<>();
        collectDescendants(vendor, result);
        return result;
    }
    
    private void collectDescendants(Vendor vendor, List<Vendor> result) {
        result.add(vendor);
        List<Vendor> children = vendorRepository.findChildrenByParentId(vendor.getId());
        for (Vendor child : children) {
            collectDescendants(child, result);
        }
    }
    
    /**
     * Time Complexity: O(n) where n is the number of descendants
     * Space Complexity: O(n) for the set
     */
    public Set<Long> getSubtreeVendorIds(Long vendorId) {
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        Set<Long> ids = new HashSet<>();
        collectVendorIds(vendor, ids);
        return ids;
    }
    
    private void collectVendorIds(Vendor vendor, Set<Long> ids) {
        ids.add(vendor.getId());
        List<Vendor> children = vendorRepository.findChildrenByParentId(vendor.getId());
        for (Vendor child : children) {
            collectVendorIds(child, ids);
        }
    }
    
    public List<Vendor> getAncestors(Long vendorId) {
        List<Vendor> ancestors = new ArrayList<>();
        Vendor vendor = vendorRepository.findById(vendorId)
            .orElseThrow(() -> new RuntimeException("Vendor not found"));
        
        while (vendor.getParentVendor() != null) {
            vendor = vendor.getParentVendor();
            ancestors.add(vendor);
        }
        Collections.reverse(ancestors);
        return ancestors;
    }
    
    public void validateNoCircularReference(Long vendorId, Long parentVendorId) {
        Set<Long> parentDescendants = getSubtreeVendorIds(parentVendorId);
        if (parentDescendants.contains(vendorId)) {
            throw new RuntimeException("Circular reference detected: Cannot set parent that is a descendant");
        }
    }
    
    public boolean isVendorInSubtree(Long rootVendorId, Long targetVendorId) {
        Set<Long> subtreeIds = getSubtreeVendorIds(rootVendorId);
        return subtreeIds.contains(targetVendorId);
    }
}

