package com.stark.vms_backend.entity;

import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;

class MaintenanceRecordTest {

    @Test
    void constructorAndGettersStoreFields() {
        Vehicle vehicle = new Vehicle(1L, "ABC-123", "Stark", "Truck", "Volvo", "FH16", VehicleStatus.ACTIVE);
        LocalDate date = LocalDate.of(2026, 5, 10);
        BigDecimal cost = new BigDecimal("245.50");

        MaintenanceRecord record = new MaintenanceRecord(
                10L, vehicle, date, "Oil Change", cost, "Apex Auto", "Synthetic 5W-30");

        assertThat(record.getId()).isEqualTo(10L);
        assertThat(record.getVehicle()).isSameAs(vehicle);
        assertThat(record.getServiceDate()).isEqualTo(date);
        assertThat(record.getMaintenanceType()).isEqualTo("Oil Change");
        assertThat(record.getCost()).isEqualByComparingTo("245.50");
        assertThat(record.getWorkshop()).isEqualTo("Apex Auto");
        assertThat(record.getNotes()).isEqualTo("Synthetic 5W-30");
    }
}

