package com.stockadvice.server.auth.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;

import com.stockadvice.server.auth.dto.SignUpRequest;
import com.stockadvice.server.global.security.JwtTokenProvider;
import com.stockadvice.server.user.entity.User;
import com.stockadvice.server.user.repository.UserRepository;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

@ExtendWith(MockitoExtension.class)
class AuthServiceImplTest {
    @Mock private UserRepository userRepository;
    @Mock private PasswordEncoder passwordEncoder;
    @Mock private JwtTokenProvider jwtTokenProvider;
    @InjectMocks private AuthServiceImpl authService;

    @Test
    void signUpCreatesUserAndReturnsToken() {
        when(userRepository.existsByEmail("user@example.com")).thenReturn(false);
        when(passwordEncoder.encode("password123")).thenReturn("hashed-password");
        when(userRepository.save(any(User.class))).thenAnswer(invocation -> {
            User user = invocation.getArgument(0);
            java.lang.reflect.Field id = User.class.getDeclaredField("id");
            id.setAccessible(true);
            id.set(user, 1L);
            return user;
        });
        when(jwtTokenProvider.createToken(1L)).thenReturn("test-token");

        var response = authService.signUp(new SignUpRequest("USER@example.com", "password123"));

        assertThat(response.email()).isEqualTo("user@example.com");
        assertThat(response.accessToken()).isEqualTo("test-token");
    }
}
