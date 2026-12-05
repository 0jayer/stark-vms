package com.stark.vms_backend.repository;

import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleStatus;
import jakarta.persistence.criteria.JoinType;
import org.springframework.data.jpa.domain.Specification;

import java.util.ArrayList;
import java.util.List;

/**
 * Reusable JPA Criteria {@link Specification} predicates for filtering vehicles.
 */
public final class VehicleSpecifications {

    private VehicleSpecifications() {
    }

    public static Specification<Vehicle> build(
            String search,
            VehicleStatus status,
            String type) {
        List<Specification<Vehicle>> specs = new ArrayList<>();
        if (search != null && !search.isBlank()) {
            specs.add(searchContains(search));
        }
        if (status != null) {
            specs.add(hasStatus(status));
        }
        if (type != null && !type.isBlank()) {
            specs.add(hasType(type));
        }
        return Specification.allOf(specs);
    }

    public static Specification<Vehicle> searchContains(String query) {
        String pattern = "%" + query.trim().toLowerCase() + "%";
        return (root, cq, cb) -> {
            var driverJoin = root.join("driver", JoinType.LEFT);
            return cb.or(
                    cb.like(cb.lower(root.get("vehicleNumber")), pattern),
                    cb.like(cb.lower(root.get("company")), pattern),
                    cb.like(cb.lower(root.get("brand")), pattern),
                    cb.like(cb.lower(root.get("model")), pattern),
                    cb.like(cb.lower(driverJoin.get("name")), pattern));
        };
    }

    public static Specification<Vehicle> hasStatus(VehicleStatus status) {
        return (root, cq, cb) -> cb.equal(root.get("status"), status);
    }

    public static Specification<Vehicle> hasType(String type) {
        String normalized = type.trim().toLowerCase();
        return (root, cq, cb) -> cb.equal(cb.lower(root.get("type")), normalized);
    }
}

