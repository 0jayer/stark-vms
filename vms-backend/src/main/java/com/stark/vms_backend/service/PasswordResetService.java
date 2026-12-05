package com.stark.vms_backend.service;

import com.stark.vms_backend.dto.ForgotPasswordRequest;
import com.stark.vms_backend.dto.ResetPasswordRequest;

public interface PasswordResetService {

    void requestReset(ForgotPasswordRequest request);

    void resetPassword(ResetPasswordRequest request);
}

