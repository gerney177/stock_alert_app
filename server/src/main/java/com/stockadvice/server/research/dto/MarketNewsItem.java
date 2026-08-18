package com.stockadvice.server.research.dto;

import jakarta.validation.constraints.NotBlank;

public record MarketNewsItem(
        @NotBlank String title,
        String publisher,
        String link,
        String publishedAt
) {
}
