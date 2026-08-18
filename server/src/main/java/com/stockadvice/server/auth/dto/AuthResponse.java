package com.stockadvice.server.auth.dto;

public record AuthResponse(Long userId, String email, String accessToken) {
}
