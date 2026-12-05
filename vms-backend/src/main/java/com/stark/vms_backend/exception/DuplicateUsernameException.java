package com.stark.vms_backend.exception;

import org.springframework.http.HttpStatus;

public class DuplicateUsernameException extends ApiException {

    public DuplicateUsernameException(String username) {
        super(HttpStatus.CONFLICT, "Username '" + username + "' is already taken");
    }
}

