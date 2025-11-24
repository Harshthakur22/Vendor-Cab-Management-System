package com.vendor.util;

import com.vendor.entity.DelegationScope;
import com.vendor.entity.User;
import com.vendor.entity.Vendor;
import com.vendor.entity.VendorType;
import com.vendor.repository.UserRepository;
import com.vendor.service.DelegationService;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class SecurityUtil {
    
    private final UserRepository userRepository;
    private final DelegationService delegationService;
    
    public User getCurrentUser() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            return null;
        }
        String username = authentication.getName();
        return userRepository.findByUsername(username)
            .orElseThrow(() -> new RuntimeException("User not found"));
    }
    
    public Long getCurrentVendorId() {
        User user = getCurrentUser();
        return user != null && user.getVendor() != null ? user.getVendor().getId() : null;
    }
    
    public boolean hasRole(String role) {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null) {
            return false;
        }
        return authentication.getAuthorities().stream()
            .anyMatch(a -> a.getAuthority().equals(role));
    }
    
    /**
     * Check if current user has permission to perform action, considering both roles and delegations
     */
    public boolean hasPermission(DelegationScope scope) {
        User user = getCurrentUser();
        if (user == null || user.getVendor() == null) {
            return false;
        }
        
        Vendor vendor = user.getVendor();
        
        // Super Vendor Admin has all permissions
        if (hasRole("ROLE_SUPER_VENDOR_ADMIN")) {
            return true;
        }
        
        // Check if vendor has delegation for this scope
        if (vendor.getType() != VendorType.SUPER) {
            return delegationService.hasDelegationForScope(vendor.getId(), scope);
        }
        
        return false;
    }
    
    /**
     * Check if current user can override actions (Super Vendor only)
     */
    public boolean canOverrideActions() {
        return hasRole("ROLE_SUPER_VENDOR_ADMIN");
    }
}

