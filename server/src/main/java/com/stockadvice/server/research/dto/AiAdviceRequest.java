package com.stockadvice.server.research.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Positive;
import java.util.List;

public record AiAdviceRequest(
        @NotBlank String symbol,
        @NotBlank String companyName,
        @NotNull @Positive Integer holdingShares,
        @NotNull @Positive Double averagePurchasePrice,
        @NotNull Double currentPrice,
        @NotNull Double changePercent,
        @NotNull List<String> newsHeadlines
) {
}
