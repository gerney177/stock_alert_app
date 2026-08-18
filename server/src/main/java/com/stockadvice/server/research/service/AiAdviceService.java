package com.stockadvice.server.research.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.stockadvice.server.global.exception.BusinessException;
import com.stockadvice.server.global.exception.ErrorCode;
import com.stockadvice.server.research.dto.AiAdviceRequest;
import com.stockadvice.server.research.dto.AiAdviceResponse;
import com.stockadvice.server.research.dto.NewsSummaryRequest;
import com.stockadvice.server.research.dto.NewsSummaryResponse;
import com.stockadvice.server.research.dto.MarketNewsItem;
import com.stockadvice.server.research.dto.MarketNewsSummaryRequest;
import com.stockadvice.server.research.dto.MarketNewsSummaryResponse;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
public class AiAdviceService {
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient;
    private final String openAiApiKey;

    public AiAdviceService(ObjectMapper objectMapper, @Value("${OPENAI_API_KEY:}") String openAiApiKey) {
        this.objectMapper = objectMapper;
        this.openAiApiKey = openAiApiKey;
        this.httpClient = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();
    }

    public NewsSummaryResponse summarizeForShareholders(NewsSummaryRequest request) {
        JsonNode result = callOpenAi(summarySystemPrompt(), summaryInput(request));
        return new NewsSummaryResponse(formatSummary(result));
    }

    public AiAdviceResponse generate(AiAdviceRequest request) {
        double returnPercent = ((request.currentPrice() - request.averagePurchasePrice())
                / request.averagePurchasePrice()) * 100;
        JsonNode result = callOpenAi(adviceSystemPrompt(), adviceInput(request, returnPercent));
        return new AiAdviceResponse(formatAdvice(result));
    }

    public MarketNewsSummaryResponse summarizeMarketBySector(MarketNewsSummaryRequest request) {
        JsonNode result = callOpenAi(marketSummarySystemPrompt(), marketSummaryInput(request));
        return new MarketNewsSummaryResponse(formatMarketSummary(result));
    }

    private JsonNode callOpenAi(String systemPrompt, String userPrompt) {
        if (openAiApiKey.isBlank() || openAiApiKey.startsWith("add_when")) {
            throw new BusinessException(ErrorCode.AI_SERVICE_NOT_CONFIGURED);
        }
        try {
            Map<String, Object> payload = Map.of(
                    "model", "gpt-4.1-mini",
                    "temperature", 0.2,
                    "response_format", Map.of("type", "json_object"),
                    "messages", List.of(
                            Map.of("role", "system", "content", systemPrompt),
                            Map.of("role", "user", "content", userPrompt)
                    )
            );
            HttpRequest request = HttpRequest.newBuilder(URI.create("https://api.openai.com/v1/chat/completions"))
                    .timeout(Duration.ofSeconds(45))
                    .header("Authorization", "Bearer " + openAiApiKey)
                    .header("Content-Type", "application/json")
                    .POST(HttpRequest.BodyPublishers.ofString(objectMapper.writeValueAsString(payload)))
                    .build();
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                throw new BusinessException(ErrorCode.AI_SERVICE_UNAVAILABLE);
            }
            JsonNode root = objectMapper.readTree(response.body());
            String content = root.path("choices").path(0).path("message").path("content").asText();
            JsonNode result = objectMapper.readTree(content);
            if (!result.isObject()) {
                throw new BusinessException(ErrorCode.AI_SERVICE_UNAVAILABLE);
            }
            return result;
        } catch (BusinessException exception) {
            throw exception;
        } catch (InterruptedException exception) {
            Thread.currentThread().interrupt();
            throw new BusinessException(ErrorCode.AI_SERVICE_UNAVAILABLE);
        } catch (IOException exception) {
            throw new BusinessException(ErrorCode.AI_SERVICE_UNAVAILABLE);
        }
    }

    private String summarySystemPrompt() {
        return """
                당신은 상장사 주주가 당일 정보를 빠르게 검토하도록 돕는 한국어 뉴스 리서치 도우미입니다.
                AIDER의 근거 중심 원칙을 적용하세요: 입력에 없는 사실, 기사 본문, 실적 수치, 공시 내용, 뉴스와 주가 사이의 인과관계를 추정하지 마세요.
                뉴스 제목은 '발행된 제목'일 뿐이므로 제목에서 직접 확인 가능한 범위만 요약하세요. 현재가와 금일 등락률은 관찰값이며 원인으로 단정하지 마세요.
                모든 항목은 한국어로, 간결하고 주주가 다음 확인 대상을 알 수 있는 문장으로 작성하세요.
                반드시 JSON 객체만 출력하세요.
                {
                  "headlineSummary": "오늘 뉴스 흐름을 한 문장으로 요약. 뉴스가 없으면 정보 부족이라고 명시",
                  "shareholderImplications": ["주주 관점의 확인 항목 1", "주주 관점의 확인 항목 2"],
                  "riskOrUnknowns": ["기사 제목만으로 확정할 수 없는 점 1", "추가 확인이 필요한 점 2"],
                  "evidence": ["입력 뉴스 제목을 그대로 복사한 근거 1", "입력 뉴스 제목을 그대로 복사한 근거 2"]
                }
                evidence에는 반드시 입력으로 전달된 뉴스 제목만 그대로 넣으세요. 매수·매도 권유나 목표가를 제시하지 마세요.
                """;
    }

    private String marketSummarySystemPrompt() {
        return """
                당신은 미국 증권시장의 당일 뉴스 제목을 섹터별로 정리하는 한국어 시장 리서치 도우미입니다.
                AIDER의 근거 중심·구조화 원칙을 엄격히 적용하세요. 입력은 기사 본문이 아닌 제목, 발행 매체, 발행 시각뿐입니다.

                분석 범위와 금지 사항:
                1. 입력 뉴스 제목에 직접 나타난 사실만 사용하세요. 제목에 없는 실적 수치, 기업 발언, 공시 내용, 금리 결정, 가격 변동 원인, 시장 전망을 추정하거나 보완하지 마세요.
                2. 뉴스 제목이 어느 섹터인지 명확하지 않으면 "Macro & Market"으로 분류하거나 제외하세요. 특정 기업이 언급됐다는 이유만으로 기업 전체의 전망이나 산업 영향력을 일반화하지 마세요.
                3. 섹터는 Technology & Semiconductors, Financials, Energy & Utilities, Healthcare, Consumer & Industrials, Macro & Market 중에서만 선택하세요. 근거가 있는 섹터만 반환하세요.
                4. 중복·유사 제목은 하나의 뉴스 흐름으로 합치되, 제목에 없는 공통 원인을 만들어 내지 마세요.
                5. 매수·매도·비중·목표가·수익률 예측을 제시하지 마세요. "상승", "하락" 등의 시장 반응은 입력 제목에 명시된 경우에만 인용할 수 있습니다.
                6. 모든 문장은 한국어로 작성하되 섹터명은 지정된 영문 표기를 유지하세요.

                출력 품질 규칙:
                - marketOverview는 입력 뉴스 전체에서 직접 관찰되는 시장 이슈만 한두 문장으로 정리하세요. 뉴스가 부족하면 정보 부족을 명시하세요.
                - 각 sectors 항목의 summary는 해당 섹터의 제목에서 확인되는 이슈만 한두 문장으로 요약하세요.
                - watchItems는 주주가 다음으로 원문 기사·공시·실적 자료에서 확인할 대상입니다. 확인되지 않은 결론을 쓰지 마세요.
                - evidence에는 입력 뉴스의 title을 글자 하나도 바꾸지 않고 그대로 복사하세요. 해당 섹터를 지지하는 제목만 최대 3개 넣으세요.
                - limitations에는 제목 기반 분석, 기사 문맥 부족, 뉴스 수집 시점 한계를 명시하세요.

                반드시 아래 JSON 객체만 출력하세요.
                {
                  "marketOverview": "시장 전체에서 제목으로 확인되는 이슈",
                  "sectors": [
                    {
                      "sector": "Technology & Semiconductors",
                      "summary": "해당 섹터 제목 기반 요약",
                      "watchItems": ["원문에서 추가 확인할 사항 1", "추가 확인 사항 2"],
                      "evidence": ["입력 제목을 그대로 복사"]
                    }
                  ],
                  "limitations": "제목 기반 분석의 한계"
                }
                """;
    }

    private String adviceSystemPrompt() {
        return """
                당신은 주식 보유자가 검토할 사항을 뉴스와 시세에 근거해 정리하는 한국어 AI 리서치 도우미입니다.
                AIDER의 구조화 원칙을 적용하세요: 코드로 계산된 평균단가 대비 수익률을 그대로 사용하고, 제공되지 않은 차트지표·실적수치·기사본문·시장전망을 만들지 마세요.
                뉴스 제목만으로 주가 변동의 원인을 단정하지 마세요. 근거가 부족하거나 신호가 충돌하면 stance를 '판단 보류'로 두세요.
                stance는 '매수', '유지', '매도', '판단 보류' 중 하나입니다. 단정적 수익 보장이나 목표가를 제시하지 마세요.
                반드시 JSON 객체만 출력하세요.
                {
                  "stance": "매수|유지|매도|판단 보류",
                  "confidence": "높음|보통|낮음",
                  "thesis": "현재 입력으로 확인되는 핵심 판단 근거",
                  "portfolioContext": "평균단가·보유 수량·수익률을 직접 언급한 보유 관점",
                  "catalysts": ["입력 뉴스 또는 당일 등락률에서 직접 확인되는 긍정/관찰 요인"],
                  "risks": ["입력 뉴스 또는 데이터 부족에서 확인되는 위험 요인"],
                  "nextChecks": ["다음으로 확인할 공시·실적·뉴스 등"],
                  "evidence": ["입력 뉴스 제목을 그대로 복사한 근거"],
                  "limitations": "입력 데이터의 한계와 투자 판단 유의사항"
                }
                evidence에는 반드시 입력으로 전달된 뉴스 제목만 그대로 넣으세요.
                """;
    }

    private String summaryInput(NewsSummaryRequest request) {
        return """
                [종목]
                회사명: %s
                티커: %s

                [관찰 시세]
                현재가: %.2f USD
                금일 등락률: %+.2f%%

                [당일 뉴스 제목]
                - %s
                """.formatted(
                request.companyName(), request.symbol(), request.currentPrice(), request.changePercent(),
                headlines(request.newsHeadlines())
        );
    }

    private String adviceInput(AiAdviceRequest request, double returnPercent) {
        return """
                [종목]
                회사명: %s
                티커: %s

                [사용자 보유 정보]
                보유 수량: %d주
                평균단가: %.2f USD
                현재가: %.2f USD
                평균단가 대비 수익률: %+.2f%%

                [관찰 시세]
                금일 등락률: %+.2f%%

                [당일 뉴스 제목]
                - %s
                """.formatted(
                request.companyName(), request.symbol(), request.holdingShares(), request.averagePurchasePrice(),
                request.currentPrice(), returnPercent, request.changePercent(), headlines(request.newsHeadlines())
        );
    }

    private String marketSummaryInput(MarketNewsSummaryRequest request) {
        StringBuilder builder = new StringBuilder("[당일 주요 증권 뉴스 입력]\n");
        for (int index = 0; index < request.news().size(); index++) {
            MarketNewsItem item = request.news().get(index);
            builder.append(index + 1).append(". 제목: ").append(item.title()).append("\n")
                    .append("   매체: ").append(item.publisher() == null ? "" : item.publisher()).append("\n")
                    .append("   발행 시각: ").append(item.publishedAt() == null ? "" : item.publishedAt()).append("\n");
        }
        return builder.toString();
    }

    private String formatMarketSummary(JsonNode result) {
        StringBuilder builder = new StringBuilder();
        appendTextSection(builder, "시장 개요", text(result, "marketOverview"));
        JsonNode sectors = result.path("sectors");
        if (sectors.isArray()) {
            for (JsonNode sector : sectors) {
                String name = text(sector, "sector");
                if (name.isBlank()) {
                    continue;
                }
                builder.append("[").append(name).append("]\n");
                builder.append(text(sector, "summary")).append("\n\n");
                appendSection(builder, "확인할 점", values(sector, "watchItems"));
                appendSection(builder, "근거 뉴스", values(sector, "evidence"));
            }
        }
        appendTextSection(builder, "한계", text(result, "limitations"));
        return builder.toString().trim();
    }

    private String formatSummary(JsonNode result) {
        StringBuilder builder = new StringBuilder();
        builder.append("주주 관점 요약\n").append(text(result, "headlineSummary")).append("\n\n");
        appendSection(builder, "주주가 확인할 점", values(result, "shareholderImplications"));
        appendSection(builder, "불확실성·추가 확인", values(result, "riskOrUnknowns"));
        appendSection(builder, "근거 뉴스", values(result, "evidence"));
        return builder.toString().trim();
    }

    private String formatAdvice(JsonNode result) {
        StringBuilder builder = new StringBuilder();
        builder.append("판단: ").append(text(result, "stance"));
        builder.append(" | 신뢰도: ").append(text(result, "confidence")).append("\n\n");
        appendTextSection(builder, "핵심 근거", text(result, "thesis"));
        appendTextSection(builder, "보유 관점", text(result, "portfolioContext"));
        appendSection(builder, "관찰할 촉매", values(result, "catalysts"));
        appendSection(builder, "위험 요인", values(result, "risks"));
        appendSection(builder, "다음 확인 사항", values(result, "nextChecks"));
        appendSection(builder, "근거 뉴스", values(result, "evidence"));
        appendTextSection(builder, "한계", text(result, "limitations"));
        return builder.toString().trim();
    }

    private void appendTextSection(StringBuilder builder, String title, String value) {
        if (value.isBlank()) {
            return;
        }
        builder.append(title).append("\n").append(value).append("\n\n");
    }

    private void appendSection(StringBuilder builder, String title, List<String> values) {
        if (values.isEmpty()) {
            return;
        }
        builder.append(title).append("\n");
        for (String value : values) {
            builder.append("- ").append(value).append("\n");
        }
        builder.append("\n");
    }

    private String text(JsonNode node, String field) {
        return node.path(field).asText("").trim();
    }

    private List<String> values(JsonNode node, String field) {
        List<String> values = new ArrayList<>();
        JsonNode array = node.path(field);
        if (!array.isArray()) {
            return values;
        }
        for (JsonNode value : array) {
            String text = value.asText("").trim();
            if (!text.isBlank()) {
                values.add(text);
            }
        }
        return values;
    }

    private String headlines(List<String> headlines) {
        return headlines.isEmpty() ? "오늘 수집된 뉴스 없음" : String.join("\n- ", headlines);
    }
}
