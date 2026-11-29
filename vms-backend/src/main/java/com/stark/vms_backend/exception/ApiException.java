package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

/**
 * OCP: base class for domain exceptions that map to an HTTP status.
 * New domain exceptions extending ApiException are handled automatically by GlobalExceptionHandler.
 */
public abstract class ApiException extends RuntimeException {

    private final HttpStatus status;

    protected ApiException(HttpStatus status, String message) {
        super(message);
        this.status = status;
    }

    public HttpStatus getStatus() {
        return status;
    }
}

