package com.stark.vms_backend.service;

import com.stark.vms_backend.entity.DocumentExpiryStatus;
import org.springframework.stereotype.Component;

import java.time.LocalDate;

/**
 * Evaluates whether a document's expiry date is EXPIRED, EXPIRING_SOON (within 30 days), or VALID.
 */
@Component
public class DocumentExpiryEvaluator {

    public static final int EXPIRING_SOON_DAYS = 30;

    public DocumentExpiryStatus evaluate(LocalDate expiryDate, LocalDate today) {
        if (expiryDate.isBefore(today)) {
            return DocumentExpiryStatus.EXPIRED;
        }
        if (!expiryDate.isAfter(today.plusDays(EXPIRING_SOON_DAYS))) {
            return DocumentExpiryStatus.EXPIRING_SOON;
        }
        return DocumentExpiryStatus.VALID;
    }

    public DocumentExpiryStatus evaluate(LocalDate expiryDate) {
        return evaluate(expiryDate, LocalDate.now());
    }
}

