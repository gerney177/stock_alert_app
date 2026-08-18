package com.stockadvice.server.global.response;

public record ApiResponse<T>(boolean success, String code, T data) {
    public static <T> ApiResponse<T> success(T data) {
        return new ApiResponse<>(true, "SUCCESS", data);
    }

    public static ApiResponse<Void> error(String code) {
        return new ApiResponse<>(false, code, null);
    }
}
