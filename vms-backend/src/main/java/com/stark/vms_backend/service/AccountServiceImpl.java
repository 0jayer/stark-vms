package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.AccountResponse;
import com.stark.vms_backend.dto.ChangePasswordRequest;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.exception.InvalidCredentialsException;
import com.stark.vms_backend.exception.InvalidCurrentPasswordException;
import com.stark.vms_backend.repository.AppUserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AccountServiceImpl implements AccountService {

    private final AppUserRepository users;
    private final PasswordEncoder passwordEncoder;

    public AccountServiceImpl(AppUserRepository users, PasswordEncoder passwordEncoder) {
        this.users = users;
        this.passwordEncoder = passwordEncoder;
    }

    @Override
    @Transactional(readOnly = true)
    public AccountResponse getCurrentUser(String username) {
        AppUser user = users.findByUsername(username)
                .orElseThrow(InvalidCredentialsException::new);
        return new AccountResponse(user.getId(), user.getUsername(), user.getEmail());
    }

    @Override
    @Transactional
    public void changePassword(String username, ChangePasswordRequest request) {
        AppUser user = users.findByUsername(username)
                .orElseThrow(InvalidCredentialsException::new);
        if (!passwordEncoder.matches(request.currentPassword(), user.getPasswordHash())) {
            throw new InvalidCurrentPasswordException();
        }
        user.updatePasswordHash(passwordEncoder.encode(request.newPassword()));
        users.save(user);
    }
}

