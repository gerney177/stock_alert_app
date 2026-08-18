package com.stockadvice.server.research.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.util.List;

public record NewsSummaryRequest(
        @NotBlank String symbol,
        @NotBlank String companyName,
        @NotNull Double currentPrice,
        @NotNull Double changePercent,
        @NotNull List<String> newsHeadlines
) {
}
