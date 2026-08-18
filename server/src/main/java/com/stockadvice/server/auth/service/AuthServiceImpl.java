package com.stockadvice.server.auth.service;

import com.stockadvice.server.auth.dto.AuthResponse;
import com.stockadvice.server.auth.dto.LoginRequest;
import com.stockadvice.server.auth.dto.SignUpRequest;
import com.stockadvice.server.global.exception.BusinessException;
import com.stockadvice.server.global.exception.ErrorCode;
import com.stockadvice.server.global.security.JwtTokenProvider;
import com.stockadvice.server.user.entity.User;
import com.stockadvice.server.user.repository.UserRepository;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class AuthServiceImpl implements AuthService {
    private final UserRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtTokenProvider jwtTokenProvider;

    public AuthServiceImpl(UserRepository userRepository, PasswordEncoder passwordEncoder, JwtTokenProvider jwtTokenProvider) {
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.jwtTokenProvider = jwtTokenProvider;
    }

    @Override
    @Transactional
    public AuthResponse signUp(SignUpRequest request) {
        String email = request.email().trim().toLowerCase();
        if (userRepository.existsByEmail(email)) {
            throw new BusinessException(ErrorCode.EMAIL_ALREADY_REGISTERED);
        }
        User user = userRepository.save(new User(email, passwordEncoder.encode(request.password())));
        return response(user);
    }

    @Override
    public AuthResponse login(LoginRequest request) {
        String email = request.email().trim().toLowerCase();
        User user = userRepository.findByEmail(email)
                .orElseThrow(() -> new BusinessException(ErrorCode.INVALID_CREDENTIALS));
        if (!passwordEncoder.matches(request.password(), user.getPasswordHash())) {
            throw new BusinessException(ErrorCode.INVALID_CREDENTIALS);
        }
        return response(user);
    }

    private AuthResponse response(User user) {
        return new AuthResponse(user.getId(), user.getEmail(), jwtTokenProvider.createToken(user.getId()));
    }
}
