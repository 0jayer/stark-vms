package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.AccountResponse;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.exception.InvalidCredentialsException;
import com.stark.vms_backend.repository.AppUserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AccountServiceImplTest {

    @Mock
    private AppUserRepository users;

    @InjectMocks
    private AccountServiceImpl accountService;

    @Test
    void getCurrentUser_existingUser_returnsAccountResponse() {
        AppUser user = new AppUser("jdoe", "jdoe@example.com", "hashed");
        when(users.findByUsername("jdoe")).thenReturn(Optional.of(user));

        AccountResponse response = accountService.getCurrentUser("jdoe");

        assertThat(response.username()).isEqualTo("jdoe");
        assertThat(response.email()).isEqualTo("jdoe@example.com");
    }

    @Test
    void getCurrentUser_unknownUser_throwsInvalidCredentialsException() {
        when(users.findByUsername("ghost")).thenReturn(Optional.empty());

        assertThatThrownBy(() -> accountService.getCurrentUser("ghost"))
                .isInstanceOf(InvalidCredentialsException.class);
    }
}

