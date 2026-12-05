package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.AccountResponse;
import com.stark.vms_backend.dto.ChangePasswordRequest;

public interface AccountService {

    AccountResponse getCurrentUser(String username);

    void changePassword(String username, ChangePasswordRequest request);
}

