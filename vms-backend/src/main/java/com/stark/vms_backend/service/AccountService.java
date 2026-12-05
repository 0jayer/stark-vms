package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.AccountResponse;

public interface AccountService {

    AccountResponse getCurrentUser(String username);
}

