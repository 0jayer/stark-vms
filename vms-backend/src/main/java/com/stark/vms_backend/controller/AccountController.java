package com.stark.vms_backend.controller;

import com.stark.vms_backend.dto.AccountResponse;
import com.stark.vms_backend.service.AccountService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/account")
public class AccountController {

    private final AccountService accountService;

    public AccountController(AccountService accountService) {
        this.accountService = accountService;
    }

    @GetMapping
    public ResponseEntity<AccountResponse> getCurrentUser(Authentication authentication) {
        return ResponseEntity.ok(accountService.getCurrentUser(authentication.getName()));
    }
}

