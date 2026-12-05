package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class VehicleDocumentNotFoundException extends ApiException {

    public VehicleDocumentNotFoundException(Long id) {
        super(HttpStatus.NOT_FOUND, "Vehicle document with ID " + id + " not found");
    }
}

