package com.vendor.entity;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.EqualsAndHashCode;
import lombok.NoArgsConstructor;

import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "vendors")
@Data
@EqualsAndHashCode(callSuper = true)
@NoArgsConstructor
@AllArgsConstructor
@JsonIgnoreProperties({"hibernateLazyInitializer", "handler"})
public class Vendor extends BaseEntity {
    
    @Column(nullable = false, unique = true)
    private String name;
    
    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private VendorType type;
    
    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "parent_vendor_id")
    @JsonIgnoreProperties({"parentVendor", "childVendors", "vehicles", "drivers", "users"})
    private Vendor parentVendor;
    
    @OneToMany(mappedBy = "parentVendor", cascade = CascadeType.ALL, orphanRemoval = true)
    @JsonIgnoreProperties({"parentVendor", "childVendors", "vehicles", "drivers", "users"})
    private List<Vendor> childVendors = new ArrayList<>();
    
    @Column(nullable = false)
    private Boolean active = true;
    
    @Column(length = 500)
    private String address;
    
    @Column(length = 20)
    private String contactNumber;
    
    @Column(nullable = true)
    private String email;
    
    // Helper methods
    public void addChildVendor(Vendor child) {
        childVendors.add(child);
        child.setParentVendor(this);
    }
    
    public void removeChildVendor(Vendor child) {
        childVendors.remove(child);
        child.setParentVendor(null);
    }
}

