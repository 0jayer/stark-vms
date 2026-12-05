package com.stark.vms_backend.repository;

import com.stark.vms_backend.entity.Vehicle;
import com.stark.vms_backend.entity.VehicleStatus;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.CriteriaQuery;
import jakarta.persistence.criteria.Expression;
import jakarta.persistence.criteria.Join;
import jakarta.persistence.criteria.JoinType;
import jakarta.persistence.criteria.Path;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import org.junit.jupiter.api.Test;
import org.springframework.data.jpa.domain.Specification;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.times;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class VehicleSpecificationsTest {

    @SuppressWarnings("unchecked")
    @Test
    void buildWithSearchStatusAndTypeConstructsCombinedPredicate() {
        Root<Vehicle> root = mock(Root.class);
        CriteriaQuery<?> query = mock(CriteriaQuery.class);
        CriteriaBuilder cb = mock(CriteriaBuilder.class);
        Join<Object, Object> driverJoin = mock(Join.class);
        Path<Object> path = mock(Path.class);
        Expression<String> lowerExpr = mock(Expression.class);
        Predicate predicate = mock(Predicate.class);

        when(root.join("driver", JoinType.LEFT)).thenReturn(driverJoin);
        when(root.get(anyString())).thenReturn(path);
        when(driverJoin.get("name")).thenReturn(path);
        when(cb.lower(any())).thenReturn(lowerExpr);
        when(cb.like(eq(lowerExpr), anyString())).thenReturn(predicate);
        when(cb.or(any(Predicate[].class))).thenReturn(predicate);
        when(cb.equal(any(), any())).thenReturn(predicate);
        when(cb.and(any(Predicate[].class))).thenReturn(predicate);

        Specification<Vehicle> spec = VehicleSpecifications.build("  Volvo ", VehicleStatus.ACTIVE, " Truck ");
        Predicate result = spec.toPredicate(root, query, cb);

        assertThat(result).isNotNull();
        verify(cb, times(5)).like(lowerExpr, "%volvo%");
        verify(cb).equal(path, VehicleStatus.ACTIVE);
        verify(cb).equal(lowerExpr, "truck");
    }

    @SuppressWarnings("unchecked")
    @Test
    void buildWithNullAndBlankFiltersReturnsSpecificationWithoutCallingFilters() {
        Root<Vehicle> root = mock(Root.class);
        CriteriaQuery<?> query = mock(CriteriaQuery.class);
        CriteriaBuilder cb = mock(CriteriaBuilder.class);

        Specification<Vehicle> spec = VehicleSpecifications.build("   ", null, "");
        Predicate result = spec.toPredicate(root, query, cb);

        assertThat(result).isNull();
    }
}
