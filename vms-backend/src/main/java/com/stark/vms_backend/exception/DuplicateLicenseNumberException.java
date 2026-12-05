package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class DuplicateLicenseNumberException extends ApiException {

    public DuplicateLicenseNumberException(String licenseNumber) {
        super(HttpStatus.CONFLICT, "Driver with license number '" + licenseNumber + "' already exists");
    }
}

