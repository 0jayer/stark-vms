package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class DriverNotFoundException extends ApiException {

    public DriverNotFoundException(Long id) {
        super(HttpStatus.NOT_FOUND, "Driver with ID " + id + " not found");
    }
}

