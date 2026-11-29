package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class VehicleNotFoundException extends ApiException {

    public VehicleNotFoundException(Long id) {
        super(HttpStatus.NOT_FOUND, "Vehicle with ID " + id + " not found");
    }
}
