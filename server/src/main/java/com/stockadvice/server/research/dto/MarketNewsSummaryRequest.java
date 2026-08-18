package com.stockadvice.server.research.dto;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotEmpty;
import java.util.List;

public record MarketNewsSummaryRequest(
        @NotEmpty List<@Valid MarketNewsItem> news
) {
}
