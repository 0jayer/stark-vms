package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.LoginRequest;
import com.stark.vms_backend.dto.LoginResponse;
import com.stark.vms_backend.dto.SignupRequest;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.exception.DuplicateEmailException;
import com.stark.vms_backend.exception.DuplicateUsernameException;
import com.stark.vms_backend.exception.InvalidCredentialsException;
import com.stark.vms_backend.repository.AppUserRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AuthServiceImplTest {

    @Mock
    private AppUserRepository users;

    @Mock
    private PasswordEncoder passwordEncoder;

    @Mock
    private TokenService tokenService;

    private AuthServiceImpl authService;

    @BeforeEach
    void setUp() {
        authService = new AuthServiceImpl(users, passwordEncoder, tokenService);
    }

    @Test
    void login_validCredentials_returnsTokenFromTokenService() {
        AppUser user = new AppUser("admin", "hashed-password");
        when(users.findByUsername("admin")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("secret", "hashed-password")).thenReturn(true);
        when(tokenService.generateToken(user)).thenReturn("generated-token");
        when(tokenService.getTokenType()).thenReturn("Bearer");
        when(tokenService.getExpiresIn()).thenReturn(3600L);

        LoginResponse response = authService.login(new LoginRequest("admin", "secret"));

        assertNotNull(response);
        assertEquals("generated-token", response.token());
        assertEquals("Bearer", response.tokenType());
        assertEquals(3600L, response.expiresIn());
        verify(tokenService).generateToken(user);
    }

    @Test
    void login_trimsUsernameBeforeLookup() {
        AppUser user = new AppUser("admin", "hashed-password");
        when(users.findByUsername("admin")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("secret", "hashed-password")).thenReturn(true);
        when(tokenService.generateToken(user)).thenReturn("generated-token");
        when(tokenService.getTokenType()).thenReturn("Bearer");
        when(tokenService.getExpiresIn()).thenReturn(3600L);

        authService.login(new LoginRequest("  admin  ", "secret"));

        verify(users).findByUsername("admin");
    }

    @Test
    void login_unknownUser_throwsInvalidCredentialsException() {
        when(users.findByUsername("unknown")).thenReturn(Optional.empty());

        assertThrows(InvalidCredentialsException.class,
                () -> authService.login(new LoginRequest("unknown", "secret")));
        verify(tokenService, never()).generateToken(null);
    }

    @Test
    void login_wrongPassword_throwsInvalidCredentialsException() {
        AppUser user = new AppUser("admin", "hashed-password");
        when(users.findByUsername("admin")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("wrong", "hashed-password")).thenReturn(false);

        assertThrows(InvalidCredentialsException.class,
                () -> authService.login(new LoginRequest("admin", "wrong")));
        verify(tokenService, never()).generateToken(null);
    }

    @Test
    void login_byEmail_returnsTokenFromTokenService() {
        AppUser user = new AppUser("alice", "alice@gmail.com", "hashed-password");
        when(users.findByUsername("Alice@gmail.com")).thenReturn(Optional.empty());
        when(users.findByEmail("alice@gmail.com")).thenReturn(Optional.of(user));
        when(passwordEncoder.matches("secret", "hashed-password")).thenReturn(true);
        when(tokenService.generateToken(user)).thenReturn("generated-token");
        when(tokenService.getTokenType()).thenReturn("Bearer");
        when(tokenService.getExpiresIn()).thenReturn(3600L);

        LoginResponse response = authService.login(new LoginRequest("Alice@gmail.com", "secret"));

        assertEquals("generated-token", response.token());
        verify(users).findByEmail("alice@gmail.com");
    }

    @Test
    void signup_validRequest_savesUserAndReturnsToken() {
        when(users.existsByUsername("alice")).thenReturn(false);
        when(users.existsByEmail("alice@gmail.com")).thenReturn(false);
        when(passwordEncoder.encode("secret123")).thenReturn("encoded-pw");
        when(users.save(any(AppUser.class))).thenAnswer(inv -> inv.getArgument(0));
        when(tokenService.generateToken(any(AppUser.class))).thenReturn("signup-token");
        when(tokenService.getTokenType()).thenReturn("Bearer");
        when(tokenService.getExpiresIn()).thenReturn(3600L);

        LoginResponse response = authService.signup(
                new SignupRequest(" alice ", " Alice@Gmail.com ", "secret123"));

        ArgumentCaptor<AppUser> captor = ArgumentCaptor.forClass(AppUser.class);
        verify(users).save(captor.capture());
        assertEquals("alice", captor.getValue().getUsername());
        assertEquals("alice@gmail.com", captor.getValue().getEmail());
        assertEquals("encoded-pw", captor.getValue().getPasswordHash());
        assertEquals("signup-token", response.token());
    }

    @Test
    void signup_duplicateUsername_throwsDuplicateUsernameException() {
        when(users.existsByUsername("alice")).thenReturn(true);

        assertThrows(DuplicateUsernameException.class, () -> authService.signup(
                new SignupRequest("alice", "alice@gmail.com", "secret123")));
        verify(users, never()).save(any(AppUser.class));
    }

    @Test
    void signup_duplicateEmail_throwsDuplicateEmailException() {
        when(users.existsByUsername("alice")).thenReturn(false);
        when(users.existsByEmail("alice@gmail.com")).thenReturn(true);

        assertThrows(DuplicateEmailException.class, () -> authService.signup(
                new SignupRequest("alice", "alice@gmail.com", "secret123")));
        verify(users, never()).save(any(AppUser.class));
    }
}
