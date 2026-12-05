package com.stark.vms_backend.dto;

import jakarta.validation.ConstraintViolation;
import jakarta.validation.Validation;
import jakarta.validation.Validator;
import org.junit.jupiter.api.Test;

import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class AuthDtoValidationTest {

    private final Validator validator = Validation.buildDefaultValidatorFactory().getValidator();

    @Test
    void signupRequest_validPayloadHasNoViolations() {
        Set<ConstraintViolation<SignupRequest>> violations = validator.validate(
                new SignupRequest("alice", "alice@gmail.com", "secret123"));

        assertTrue(violations.isEmpty());
    }

    @Test
    void signupRequest_invalidFieldsProduceViolations() {
        Set<ConstraintViolation<SignupRequest>> violations = validator.validate(
                new SignupRequest("ab", "not-an-email", "123"));

        assertFalse(violations.isEmpty());
    }

    @Test
    void forgotPasswordRequest_requiresValidEmail() {
        assertTrue(validator.validate(new ForgotPasswordRequest("alice@gmail.com")).isEmpty());
        assertFalse(validator.validate(new ForgotPasswordRequest("bad-email")).isEmpty());
    }

    @Test
    void resetPasswordRequest_validatesEmailCodeAndPasswordLength() {
        assertTrue(validator.validate(
                new ResetPasswordRequest("alice@gmail.com", "123456", "newpass123")).isEmpty());
        assertFalse(validator.validate(
                new ResetPasswordRequest("bad", "", "123")).isEmpty());
    }
}

