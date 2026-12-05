package com.stark.vms_backend.dto;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;

public record MaintenanceRecordRequest(
        @NotNull(message = "Service date is required")
        LocalDate serviceDate,
        @NotBlank(message = "Maintenance type is required")
        @Size(max = 100, message = "Maintenance type must not exceed 100 characters")
        String maintenanceType,
        @NotNull(message = "Cost is required")
        @DecimalMin(value = "0.00", message = "Cost must be 0 or greater")
        BigDecimal cost,
        @NotBlank(message = "Workshop is required")
        @Size(max = 150, message = "Workshop must not exceed 150 characters")
        String workshop,
        @Size(max = 500, message = "Notes must not exceed 500 characters")
        String notes) {
}

