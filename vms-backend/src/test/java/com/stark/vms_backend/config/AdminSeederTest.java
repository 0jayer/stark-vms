package com.stark.vms_backend.config;

import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.repository.AppUserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.boot.DefaultApplicationArguments;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AdminSeederTest {

    @Mock
    private AppUserRepository users;

    @Mock
    private PasswordEncoder passwordEncoder;

    private AdminSeeder adminSeeder;

    @BeforeEach
    void setUp() {
        adminSeeder = new AdminSeeder(users, passwordEncoder, "admin", "secret123", "admin@stark-vms.local");
    }

    @Test
    void run_whenAdminDoesNotExist_encodesPasswordAndSavesUser() {
        when(users.findByUsername("admin")).thenReturn(Optional.empty());
        when(passwordEncoder.encode("secret123")).thenReturn("encoded-secret");

        adminSeeder.run(new DefaultApplicationArguments());

        ArgumentCaptor<AppUser> captor = ArgumentCaptor.forClass(AppUser.class);
        verify(users).save(captor.capture());
        assertEquals("admin", captor.getValue().getUsername());
        assertEquals("admin@stark-vms.local", captor.getValue().getEmail());
        assertEquals("encoded-secret", captor.getValue().getPasswordHash());
    }

    @Test
    void run_whenAdminAlreadyExists_doesNotEncodeOrSave() {
        when(users.findByUsername("admin")).thenReturn(Optional.of(new AppUser("admin", "existing-hash")));

        adminSeeder.run(new DefaultApplicationArguments());

        verify(passwordEncoder, never()).encode(anyString());
        verify(users, never()).save(any(AppUser.class));
    }
}

