package com.stark.vms_backend.exception;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import static org.junit.jupiter.api.Assertions.assertEquals;

class AuthExceptionsTest {

    @Test
    void duplicateUsernameException_hasConflictStatus() {
        DuplicateUsernameException ex = new DuplicateUsernameException("alice");
        assertEquals(HttpStatus.CONFLICT, ex.getStatus());
        assertEquals("Username 'alice' is already taken", ex.getMessage());
    }

    @Test
    void duplicateEmailException_hasConflictStatus() {
        DuplicateEmailException ex = new DuplicateEmailException("alice@gmail.com");
        assertEquals(HttpStatus.CONFLICT, ex.getStatus());
        assertEquals("Email 'alice@gmail.com' is already registered", ex.getMessage());
    }

    @Test
    void invalidResetTokenException_hasBadRequestStatus() {
        InvalidResetTokenException ex = new InvalidResetTokenException();
        assertEquals(HttpStatus.BAD_REQUEST, ex.getStatus());
        assertEquals("Invalid or expired password reset code", ex.getMessage());
    }
}

