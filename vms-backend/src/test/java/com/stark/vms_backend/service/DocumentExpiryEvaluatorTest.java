package com.stark.vms_backend.service;

import com.stark.vms_backend.entity.DocumentExpiryStatus;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;

import static org.assertj.core.api.Assertions.assertThat;

class DocumentExpiryEvaluatorTest {

    private final DocumentExpiryEvaluator evaluator = new DocumentExpiryEvaluator();
    private final LocalDate today = LocalDate.of(2026, 6, 1);

    @Test
    void evaluateReturnsExpiredWhenBeforeToday() {
        assertThat(evaluator.evaluate(today.minusDays(1), today))
                .isEqualTo(DocumentExpiryStatus.EXPIRED);
    }

    @Test
    void evaluateReturnsExpiringSoonWithin30DaysInclusive() {
        assertThat(evaluator.evaluate(today, today))
                .isEqualTo(DocumentExpiryStatus.EXPIRING_SOON);
        assertThat(evaluator.evaluate(today.plusDays(30), today))
                .isEqualTo(DocumentExpiryStatus.EXPIRING_SOON);
    }

    @Test
    void evaluateReturnsValidBeyond30Days() {
        assertThat(evaluator.evaluate(today.plusDays(31), today))
                .isEqualTo(DocumentExpiryStatus.VALID);
    }
}

