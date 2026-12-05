package com.stark.vms_backend.dto;

import jakarta.validation.Validation;
import jakarta.validation.Validator;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;

class MaintenanceRecordRequestTest {

    private final Validator validator = Validation.buildDefaultValidatorFactory().getValidator();

    @Test
    void validRequestPassesValidation() {
        var req = new MaintenanceRecordRequest(
                LocalDate.of(2026, 5, 10),
                "Oil Change",
                new BigDecimal("120.00"),
                "Apex Auto",
                "Routine service");

        assertThat(validator.validate(req)).isEmpty();
    }

    @Test
    void negativeCostAndBlankFieldsFailValidation() {
        var req = new MaintenanceRecordRequest(
                null,
                "",
                new BigDecimal("-5.00"),
                " ",
                null);

        var violations = validator.validate(req);
        assertThat(violations).hasSize(4);
    }
}

