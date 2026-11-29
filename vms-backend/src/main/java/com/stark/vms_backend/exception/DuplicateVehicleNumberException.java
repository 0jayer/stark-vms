package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class DuplicateVehicleNumberException extends ApiException {

    public DuplicateVehicleNumberException(String vehicleNumber) {
        super(HttpStatus.CONFLICT, "Vehicle with number '" + vehicleNumber + "' already exists");
    }
}
