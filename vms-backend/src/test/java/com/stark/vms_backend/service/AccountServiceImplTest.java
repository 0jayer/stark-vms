package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.AccountResponse;
import com.stark.vms_backend.dto.ChangePasswordRequest;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.exception.InvalidCredentialsException;
import com.stark.vms_backend.exception.InvalidCurrentPasswordException;
import com.stark.vms_backend.repository.AppUserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AccountServiceImplTest {

    @Mock
    private AppUserRepository users;

    @Mock
    private PasswordEncoder passwordEncoder;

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

    @Test
    void changePassword_validCurrentPassword_updatesHashAndSaves() {
        AppUser user = new AppUser("jdoe", "jdoe@example.com", "old-hash");
        when(users.findByUsername("jdoe")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("oldPass1", "old-hash")).thenReturn(true);
        when(passwordEncoder.encode("newPass1")).thenReturn("new-hash");

        accountService.changePassword("jdoe", new ChangePasswordRequest("oldPass1", "newPass1"));

        assertThat(user.getPasswordHash()).isEqualTo("new-hash");
        verify(users).save(user);
    }

    @Test
    void changePassword_wrongCurrentPassword_throwsInvalidCurrentPasswordException() {
        AppUser user = new AppUser("jdoe", "jdoe@example.com", "old-hash");
        when(users.findByUsername("jdoe")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("wrongPass", "old-hash")).thenReturn(false);

        assertThatThrownBy(() -> accountService.changePassword(
                "jdoe", new ChangePasswordRequest("wrongPass", "newPass1")))
                .isInstanceOf(InvalidCurrentPasswordException.class);
    }
}

