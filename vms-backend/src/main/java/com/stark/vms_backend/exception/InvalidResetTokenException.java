package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class InvalidResetTokenException extends ApiException {

    public InvalidResetTokenException() {
        super(HttpStatus.BAD_REQUEST, "Invalid or expired password reset code");
    }
}

