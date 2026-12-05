package com.stark.vms_backend.repository;

import com.stark.vms_backend.entity.AppUser;
import com.stark.vms_backend.entity.PasswordResetToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface PasswordResetTokenRepository extends JpaRepository<PasswordResetToken, Long> {
    Optional<PasswordResetToken> findTopByUserAndUsedFalseOrderByExpiresAtDesc(AppUser user);
}

