# Repository Package — README

**Package:** `com.stark.vms_backend.repository`  
**Path:** `src/main/java/com/stark/vms_backend/repository/`  
**Purpose:** Spring Data JPA repository interfaces. These are the **only** layer that talks to the database (via Hibernate/JPA). They are injected into service classes and are never called from controllers directly.

> Spring Data JPA auto-generates all SQL at runtime from the interface method signatures and the `JpaRepository` base. No implementation classes are written here.

---

## Files

```
repository/
├── AppUserRepository.java            — JpaRepository<AppUser, Long> + username/email lookups
├── DriverRepository.java             — JpaRepository<Driver, Long> + license uniqueness checks
├── MaintenanceRecordRepository.java  — JpaRepository<MaintenanceRecord, Long> + vehicle history, sumTotalCost, top-5 recent
├── PasswordResetTokenRepository.java — JpaRepository<PasswordResetToken, Long> + active token lookup/cleanup
├── VehicleDocumentRepository.java    — JpaRepository<VehicleDocument, Long> + vehicle docs, expiry counts, top-5 urgent
├── VehicleRepository.java            — JpaRepository<Vehicle, Long>, JpaSpecificationExecutor + status counts & driver lookup
├── VehicleSpecifications.java        — Dynamic JPA Specifications for search & status filtering
└── package-info.java                 — Package declaration only
```

### `AppUserRepository.java`

**Extends:** `JpaRepository<AppUser, Long>` (no `@Repository` annotation; Spring Data JPA registers the proxy automatically)

**What it does:** Provides standard CRUD operations for `AppUser` entities plus a custom username lookup.

**Inherited methods from `JpaRepository`** (commonly used):

| Method | SQL equivalent |
|---|---|
| `save(AppUser)` | `INSERT` or `UPDATE` |
| `findById(Long)` | `SELECT … WHERE id = ?` |
| `existsById(Long)` | `SELECT COUNT(*) WHERE id = ?` |
| `deleteById(Long)` | `DELETE WHERE id = ?` |
| `findAll()` | `SELECT *` |

**Custom method:**

| Method | Signature | SQL Generated | Returns |
|---|---|---|---|
| `findByUsername` | `Optional<AppUser> findByUsername(String username)` | `SELECT … FROM app_users WHERE username = ?` | `Optional<AppUser>` — empty if not found |

**Used by:**
- `AuthServiceImpl.login()` — looks up the user record by trimmed username to verify credentials
- `AdminSeeder.run()` — checks `findByUsername(username).isEmpty()` and calls `save(...)` at startup

**SOLID:**
- **SRP** — only data access for `AppUser`; no business rules.
- **DIP** — `AuthServiceImpl` depends on this interface (Spring injects the generated proxy at runtime).

---

### `VehicleRepository.java`

**Extends:** `JpaRepository<Vehicle, Long>`  
**Annotation:** `@Repository` (optional when extending `JpaRepository`, but explicit for clarity)

**What it does:** Provides standard CRUD for `Vehicle` entities plus two custom existence checks used to enforce vehicle number uniqueness.

**Inherited methods from `JpaRepository`** (commonly used):

| Method | SQL equivalent |
|---|---|
| `save(Vehicle)` | `INSERT` or `UPDATE` |
| `findById(Long)` | `SELECT … WHERE id = ?` |
| `findAll()` | `SELECT *` |
| `deleteById(Long)` | `DELETE WHERE id = ?` |
| `existsById(Long)` | `SELECT COUNT(*) WHERE id = ?` |

**Custom methods:**

| Method | SQL Generated | Used in | Purpose |
|---|---|---|---|
| `existsByVehicleNumber(String vehicleNumber)` | `SELECT COUNT(*) > 0 FROM vehicles WHERE vehicle_number = ?` | `VehicleServiceImpl.create()` | Check for duplicates before inserting |
| `existsByVehicleNumberAndIdNot(String vehicleNumber, Long id)` | `SELECT COUNT(*) > 0 FROM vehicles WHERE vehicle_number = ? AND id != ?` | `VehicleServiceImpl.update()` | Allow keeping the same number on update, while still blocking true duplicates |

**How the uniqueness check works:**

- **On create:** `existsByVehicleNumber("ABC-123")` — if `true`, throw `DuplicateVehicleNumberException` before saving.
- **On update (ID=5, new number="ABC-123"):** `existsByVehicleNumberAndIdNot("ABC-123", 5)` — returns `false` if the only vehicle with that number is the one being updated (i.e., no actual duplicate). Returns `true` if another vehicle already has that number.

**SOLID:**
- **SRP** — only data access for `Vehicle`.
- **OCP** — adding new query methods (e.g., `findByStatus`) requires only adding a method signature; no existing code changes.
- **DIP** — `VehicleServiceImpl` injects `VehicleRepository` interface; the Spring proxy is substituted at runtime (and mocked in tests).

---

## Summary Table

| Repository | Entity | PK Type | Custom Methods |
|---|---|---|---|
| `AppUserRepository` | `AppUser` | `Long` | `findByUsername`, `findByEmail`, `existsByUsername`, `existsByEmail` |
| `DriverRepository` | `Driver` | `Long` | `existsByLicenseNumber`, `existsByLicenseNumberAndIdNot` |
| `MaintenanceRecordRepository` | `MaintenanceRecord` | `Long` | `findByVehicleIdOrderByServiceDateDescIdDesc`, `deleteByVehicleId`, `sumTotalCost`, `findTop5ByOrderByServiceDateDescIdDesc` |
| `PasswordResetTokenRepository` | `PasswordResetToken` | `Long` | `findTopByUserAndUsedFalseOrderByCreatedAtDesc`, `deleteByUser` |
| `VehicleDocumentRepository` | `VehicleDocument` | `Long` | `findByVehicleIdOrderByExpiryDateAscIdDesc`, `deleteByVehicleId`, `countByExpiryDateBefore`, `countByExpiryDateBetween`, `findTop5ByExpiryDateLessThanEqualOrderByExpiryDateAsc` |
| `VehicleRepository` | `Vehicle` | `Long` | `existsByVehicleNumber`, `existsByVehicleNumberAndIdNot`, `findByDriverId`, `countByStatus` + `JpaSpecificationExecutor` |

---

## Key Patterns & Notes for Future Sessions

- **Spring Data method naming convention:** Method names are parsed by Spring to generate JPQL. `findBy`, `existsBy`, `countBy`, `deleteBy` are prefixes; field names follow (`VehicleNumber`, `Id`); `And`/`Or` combine predicates; `Not` negates. The full grammar is in Spring Data JPA docs.
- **`Optional<AppUser>` vs direct return:** `findByUsername` returns `Optional` to force the caller to handle the "not found" case explicitly. `AuthServiceImpl` calls `.orElseThrow(() -> new InvalidCredentialsException())`.
- **`existsByVehicleNumberAndIdNot` avoids a false positive on self-update:** Without the `AndIdNot` part, updating vehicle 5 to keep its own number "ABC-123" would trigger `existsByVehicleNumber("ABC-123")` → `true` → `DuplicateVehicleNumberException`, even though no actual duplicate exists.
- **No `@Query` annotations** — all queries are derived from method names. If a complex query is needed in future (e.g., JPQL join, native SQL), use `@Query("...")` on the method.
- **Pre-normalized / trimmed inputs:** Repository methods do not normalize strings themselves. `VehicleServiceImpl` normalizes `vehicleNumber` (via `VehicleNumberNormalizer`) before calling `existsByVehicleNumber` / `existsByVehicleNumberAndIdNot`, and `AuthServiceImpl` trims `username` before calling `findByUsername`.
- **In tests:** There are currently no `@DataJpaTest` repository tests. Repositories are mocked with Mockito (`@Mock` / `Mockito.mock()`) in service and config unit tests (`AuthServiceImplTest`, `VehicleServiceImplTest`, `AdminSeederTest`), while `@WebMvcTest` controller slices mock services via `@MockitoBean`.
- **Transactions:** `VehicleRepository` methods run inside `VehicleServiceImpl`'s `@Transactional` boundary (`@Transactional(readOnly = true)` on `list()` and `getById()`). `AuthServiceImpl` has no `@Transactional` annotation, so `AppUserRepository.findByUsername` uses Spring Data JPA's default repository-level transaction.

