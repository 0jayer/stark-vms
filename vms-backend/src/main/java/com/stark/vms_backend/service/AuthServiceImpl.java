package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.LoginRequest;
import com.stark.vms_backend.dto.LoginResponse;
import com.stark.vms_backend.dto.SignupRequest;
import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.exception.DuplicateEmailException;
import com.stark.vms_backend.exception.DuplicateUsernameException;
import com.stark.vms_backend.exception.InvalidCredentialsException;
import com.stark.vms_backend.repository.AppUserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Locale;

/**
 * SRP: sole responsibility is credential verification and registration; token creation is delegated to TokenService.
 * OCP: depends on TokenService abstraction — swap token strategies without touching this class.
 * DIP: depends on interfaces (AuthService, TokenService, AppUserRepository, PasswordEncoder),
 *      not concrete implementations.
 */
@Service
public class AuthServiceImpl implements AuthService {

    private final AppUserRepository users;
    private final PasswordEncoder passwordEncoder;
    private final TokenService tokenService;

    public AuthServiceImpl(AppUserRepository users,
                           PasswordEncoder passwordEncoder,
                           TokenService tokenService) {
        this.users = users;
        this.passwordEncoder = passwordEncoder;
        this.tokenService = tokenService;
    }

    @Override
    public LoginResponse login(LoginRequest request) {
        String identifier = request.username().trim();
        AppUser user = users.findByUsername(identifier)
                .or(() -> users.findByEmail(identifier.toLowerCase(Locale.ROOT)))
                .filter(u -> passwordEncoder.matches(request.password(), u.getPasswordHash()))
                .orElseThrow(InvalidCredentialsException::new);

        return buildLoginResponse(user);
    }

    @Override
    @Transactional
    public LoginResponse signup(SignupRequest request) {
        String username = request.username().trim();
        String email = request.email().trim().toLowerCase(Locale.ROOT);

        if (users.existsByUsername(username)) {
            throw new DuplicateUsernameException(username);
        }
        if (users.existsByEmail(email)) {
            throw new DuplicateEmailException(email);
        }

        AppUser created = users.save(new AppUser(
                username,
                email,
                passwordEncoder.encode(request.password())));
        return buildLoginResponse(created);
    }

    private LoginResponse buildLoginResponse(AppUser user) {
        String token = tokenService.generateToken(user);
        return new LoginResponse(token, tokenService.getTokenType(), tokenService.getExpiresIn());
    }
}
