package com.stockadvice.server.research.controller;

import com.stockadvice.server.global.response.ApiResponse;
import com.stockadvice.server.research.dto.AiAdviceRequest;
import com.stockadvice.server.research.dto.AiAdviceResponse;
import com.stockadvice.server.research.dto.NewsSummaryRequest;
import com.stockadvice.server.research.dto.NewsSummaryResponse;
import com.stockadvice.server.research.dto.MarketNewsSummaryRequest;
import com.stockadvice.server.research.dto.MarketNewsSummaryResponse;
import com.stockadvice.server.research.service.AiAdviceService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/research")
public class AiAdviceController {
    private final AiAdviceService aiAdviceService;

    public AiAdviceController(AiAdviceService aiAdviceService) {
        this.aiAdviceService = aiAdviceService;
    }

    @PostMapping("/summary")
    public ApiResponse<NewsSummaryResponse> summary(@Valid @RequestBody NewsSummaryRequest request) {
        return ApiResponse.success(aiAdviceService.summarizeForShareholders(request));
    }

    @PostMapping("/advice")
    public ApiResponse<AiAdviceResponse> advice(@Valid @RequestBody AiAdviceRequest request) {
        return ApiResponse.success(aiAdviceService.generate(request));
    }

    @PostMapping("/market-summary")
    public ApiResponse<MarketNewsSummaryResponse> marketSummary(
            @Valid @RequestBody MarketNewsSummaryRequest request) {
        return ApiResponse.success(aiAdviceService.summarizeMarketBySector(request));
    }
}
