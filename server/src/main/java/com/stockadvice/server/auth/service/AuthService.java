package com.stockadvice.server.auth.service;

import com.stockadvice.server.auth.dto.AuthResponse;
import com.stockadvice.server.auth.dto.LoginRequest;
import com.stockadvice.server.auth.dto.SignUpRequest;

public interface AuthService {
    AuthResponse signUp(SignUpRequest request);
    AuthResponse login(LoginRequest request);
}
