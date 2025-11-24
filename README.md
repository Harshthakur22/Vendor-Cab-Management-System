# 🚖 Vendor Cab & Driver Onboarding & Multi-Level Vendor Hierarchy Management

## 📌 Overview

This project implements a *fleet and vendor management system* that enables:

* Multi-level vendor hierarchy (Super Vendor → Sub Vendors)
* Cab and driver onboarding
* Document verification and compliance tracking
* Delegation of access from Super Vendor to Sub-Vendors
* Centralized monitoring and overriding abilities

This system ensures smooth operations in large vendor networks and prevents unauthorized actions.

> Based on the case study: Vendor Cab and Driver Onboarding & Vendor Hierarchy Management 

---

# 🧩 System Use Case Summary

### ✔ N-Level Vendor Hierarchy

Vendors can operate at multiple hierarchical levels (parent–child).
Example:

> Super Vendor → Regional Vendor → City Vendor → Local Vendor 

This enables:

* Scalable vendor networks
* Local ownership
* Permission boundaries

---

### ✔ Role-Based Access

Each vendor level has specific access:

* Super Vendor — strategic control & override
* Sub-Vendor — local onboarding & driver management

Roles enforce:

* Controlled onboarding
* Restricted fleet access
* Limited vendor authority 

---

### ✔ Delegation of Authority

Super Vendors may delegate:

* Cab onboarding
* Driver onboarding
* Document handling
* Operational approvals

Delegation is:

* Reversible
* Selective
* Action-controlled 

---

### ✔ Document Verification & Compliance

Drivers and vehicles must upload:

* DL (Driving License)
* RC (Registration)
* Permit
* Pollution Certificate (PUC)

Expired or missing documents = *blocked operational access*. 

---

### ✔ Centralized Dashboard

Super Vendors can:

* View the entire vendor tree
* Monitor fleet activity
* Check pending verifications
* Temporarily disable resources 

---

# 🏗 System Architecture

## 🛠 Tech Stack

*Backend*

* Java 17+
* Spring Boot
* Spring Security
* Spring Data JPA
* Hibernate

*Database*

* MySQL / PostgreSQL

*Caching*

* Redis / Spring Cache

*Monitoring*

* Spring Boot Actuator
* Logs + metrics

---

## 📦 Layered Architecture


controller → service → repository → entity → database


* *Controller* — Exposes REST APIs
* *Service* — Handles business logic
* *Repository* — Data access
* *Entity* — Vendor, Cab, Driver, Document
* *Security* — JWT + RBAC

---

# 🧬 Entity Data Model (Conceptual)

### 🟢 Vendor

* id
* name
* type (SUPER, CITY, LOCAL)
* parentVendorId
* status

### 🟢 Vehicle

* id
* vendorId
* registrationNumber
* model
* isActive

### 🟢 Driver

* id
* vendorId
* name
* assignedVehicle

### 🟢 Document

* id
* driverId / vehicleId
* type (DL, RC, etc.)
* expiryDate
* status

---

# 🔐 Authentication (Evaluation Criterion)

> “Implement robust user authentication protocols to ensure secure access.” 

The system uses:

* JWT token authentication
* Role-based permissions
* Password hashing (BCrypt)

*Flow*

1. User logs in → JWT issued
2. Token is validated per request
3. Role & vendor scope checked
4. Unauthorized actions → Forbidden (403)

---

# 🗂 Multi-Level Vendor Hierarchy (Case Study)

Vendors can be nested *N-levels deep*:

* Parent manages children
* Permissions flow top-down
* Sub-vendors access their subtree only 

---

# 🤝 Super Vendor Delegation

A Super Vendor can:
✔ Assign access rights
✔ Allow sub-vendor to onboard drivers
✔ Limit permissions
✔ Revoke access anytime 

> Delegated actions are recorded as done “under Super Vendor’s name”.

---

# 🧾 Sub-Vendor Onboarding

Sub-vendors can onboard:

* 🟡 Cabs
* 🟡 Commercial vehicles
* 🟡 Drivers

They can upload driver documents:

* DL
* Permit
* RC
* Pollution Certificate (PUC) 

Expired docs:

* Block vehicle/driver
* Enforce compliance

---

# 🖥 Super Vendor Dashboard

Includes:

* Vendor network overview
* Fleet active/inactive counts
* Pending docs
* Compliance issues
* Override control 

---

# 💾 Caching Strategy (Evaluation Criterion)

> “Integrate caching mechanisms to enhance system response times.” 

### Cached Data

* Vendor subtree
* Dashboard metrics
* Frequently fetched documents

### Policies

* TTL-based eviction
* Manual invalidation on vendor update

---

# 🩺 System Monitoring (Evaluation Criterion)

> “Implement comprehensive monitoring tools to track system performance.” 

### Tools

* Spring Actuator
* Health / metrics endpoints
* Error logs

---

# 🧨 Error & Exception Handling (Evaluation Criterion)

> “Develop a robust error and exception handling framework.” 

Standard structure:

```
{
  "timestamp": "...",
  "errorCode": "INVALID_DOCUMENT",
  "message": "PUC has expired",
  "traceId": "..."
}
```

Handles:

* Expired documents
* Unauthorized actions
* Invalid vendor references
* Missing permission scopes

---

# ⚠ Handling System Failures (Evaluation Criterion)

> “Implement fault tolerant mechanisms to address system failures.” 

### Methods

* Atomic DB transactions
* Graceful fallback
* Retry on upload failure
* Data consistency via constraints
* Backup strategy for document store

---

# 🧠 OOP Design (Evaluation Criterion)

> “Leverage OOP principles such as encapsulation, inheritance and polymorphism.” 

Examples:

### ✔ Encapsulation

Entities contain private fields + services manage logic.

### ✔ Inheritance

BaseEntity: id, createdAt, updatedAt

### ✔ Polymorphism

Separate strategies:

* DocumentValidator
* VendorPermissions
* DelegationRules

---

# 🔀 Trade-offs in the System (Evaluation Criterion)

> “Clearly define and document trade-offs in terms of performance, scalability, and maintainability.” 

### Examples

| Decision              | Trade-off                      |
| --------------------- | ------------------------------ |
| Relational DB         | Strong constraints, joins cost |
| JWT auth              | Stateless, must protect token  |
| Centralized dashboard | Expensive to compute → cached  |
| Delegation model      | Flexible, adds complexity      |

---

# ⏱ Time & Space Complexity (Evaluation Criterion)

> “Conduct a thorough analysis of time and space complexity.” 

### Core Operations

| Operation             | Method     | Time                | Space     |
| --------------------- | ---------- | ------------------- | --------- |
| Fetch vendor subtree  | DFS/BFS    | O(V)                | O(V)      |
| Document verification | per driver | O(D)                | O(1)      |
| Dashboard metrics     | aggregated | O(N) or O(1) cached | O(1)-O(N) |

---

# 🏃 Demonstration Requirements (Mandatory)

> Include a demonstration video OR screenshots. 

📌 Create:

* /demo/demo-video.mp4
  or
* /demo/screenshots/*

Show:

* Vendor creation
* Cab onboarding
* Driver onboarding
* Document upload
* Dashboard view
* Delegation example

---

# 🚀 How to Run

## Prerequisites

* Java 17+
* Maven / Gradle
* MySQL/Postgres
* Redis (optional)

## Local Setup

```
git clone https://github.com/Harshthakur22/Cab-Vendor-Management
cd Cab-Vendor-Management
m
