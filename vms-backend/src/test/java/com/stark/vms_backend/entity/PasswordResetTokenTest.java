package com.stark.vms_backend.entity;

import org.junit.jupiter.api.Test;

import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class PasswordResetTokenTest {

    @Test
    void constructor_setsDefaultsAndUnused() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "hash");
        Instant expiresAt = Instant.parse("2026-12-05T14:00:00Z");

        PasswordResetToken token = new PasswordResetToken(user, "token-hash", expiresAt);

        assertEquals(user, token.getUser());
        assertEquals("token-hash", token.getTokenHash());
        assertEquals(expiresAt, token.getExpiresAt());
        assertFalse(token.isUsed());
    }

    @Test
    void isExpired_returnsFalseBeforeExpiryAndTrueAtOrAfterExpiry() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "hash");
        Instant expiresAt = Instant.parse("2026-12-05T14:00:00Z");
        PasswordResetToken token = new PasswordResetToken(user, "token-hash", expiresAt);

        assertFalse(token.isExpired(expiresAt.minusSeconds(1)));
        assertTrue(token.isExpired(expiresAt));
        assertTrue(token.isExpired(expiresAt.plusSeconds(1)));
    }

    @Test
    void markUsed_marksTokenAsUsed() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "hash");
        PasswordResetToken token = new PasswordResetToken(
                user, "token-hash", Instant.parse("2026-12-05T14:00:00Z"));

        token.markUsed();

        assertTrue(token.isUsed());
    }
}

