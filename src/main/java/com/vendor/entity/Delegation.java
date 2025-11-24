package com.vendor.entity;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;

import java.util.HashSet;
import java.util.Set;

@Entity
@Table(name = "delegations")
@Data
@EqualsAndHashCode(callSuper = true)
@NoArgsConstructor
@AllArgsConstructor
@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
public class Delegation extends BaseEntity {
    
    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "super_vendor_id", nullable = false)
    @JsonIgnoreProperties({"vehicles", "drivers", "users", "parentVendor", "childVendors"})
    private Vendor superVendor;
    
    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "delegated_vendor_id", nullable = false)
    @JsonIgnoreProperties({"vehicles", "drivers", "users", "parentVendor", "childVendors"})
    private Vendor delegatedVendor;
    
    @ElementCollection(fetch = FetchType.EAGER)
    @Enumerated(EnumType.STRING)
    @CollectionTable(name = "delegation_scopes", joinColumns = @JoinColumn(name = "delegation_id"))
    @Column(name = "scope")
    private Set<DelegationScope> scopes = new HashSet<>();
    
    @Column(nullable = false)
    private Boolean active = true;
    
    public void addScope(DelegationScope scope) {
        scopes.add(scope);
    }
    
    public void removeScope(DelegationScope scope) {
        scopes.remove(scope);
    }
    
    public boolean hasScope(DelegationScope scope) {
        return active && scopes.contains(scope);
    }
}

