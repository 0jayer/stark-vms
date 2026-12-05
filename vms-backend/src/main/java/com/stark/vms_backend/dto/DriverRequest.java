package com.stark.vms_backend.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record DriverRequest(
        @NotBlank(message = "Driver name is required")
        @Size(max = 100, message = "Driver name must not exceed 100 characters")
        String name,
        @NotBlank(message = "Phone number is required")
        @Size(max = 30, message = "Phone number must not exceed 30 characters")
        String phone,
        @NotBlank(message = "License number is required")
        @Size(max = 50, message = "License number must not exceed 50 characters")
        String licenseNumber,
        @NotNull(message = "License expiry date is required")
        LocalDate licenseExpiry,
        @Size(max = 500, message = "Notes must not exceed 500 characters")
        String notes) {
}

