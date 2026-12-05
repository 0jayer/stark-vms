package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.AccountResponse;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.exception.InvalidCredentialsException;
import com.stark.vms_backend.repository.AppUserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AccountServiceImpl implements AccountService {

    private final AppUserRepository users;

    public AccountServiceImpl(AppUserRepository users) {
        this.users = users;
    }

    @Override
    @Transactional(readOnly = true)
    public AccountResponse getCurrentUser(String username) {
        AppUser user = users.findByUsername(username)
                .orElseThrow(InvalidCredentialsException::new);
        return new AccountResponse(user.getId(), user.getUsername(), user.getEmail());
    }
}

