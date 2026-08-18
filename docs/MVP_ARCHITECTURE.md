# 이메일 로그인 기반 MVP 설계

## 목적

Stock Advice with News의 1차 버전은 이메일·비밀번호 회원가입을 통해 사용자를 식별하고, 사용자별 관심종목과 보유 기간 정보를 저장하며, 뉴스 근거를 포함한 AI 리서치 카드를 제공한다. 분석 결과는 정보 정리와 리서치 보조용이며 거래 지시를 제공하지 않는다.

## 서버 구성

기존 Flutter iOS 앱과 별도로 `server/`에 Spring Boot API를 둔다. AIDER 저장소에서는 Spring Boot/JPA 계층 구조, PostgreSQL 모델링 방식, Yahoo Finance 연동, 구조화된 AI 결과 처리 방식을 필요한 부분만 참고한다. 기존 매매기록·전략·매수/매도 신호 도메인은 가져오지 않는다.

OpenAI 키는 서버 환경변수 `OPENAI_API_KEY`에만 둔다. 앱은 키에 접근하지 않으며, 서버의 인증된 API만 호출한다. 개발용 DB는 PostgreSQL이며 환경변수로 접속 정보를 주입한다.

## 데이터 모델

| 모델 | MVP 필드 | 역할 |
|---|---|---|
| User | id, email, passwordHash, createdAt | 이메일 회원 계정 |
| WatchlistItem | id, userId, symbol, createdAt | 사용자별 관심종목 |
| HoldingProfile | id, userId, symbol, startedAt, averagePurchasePrice | 직접 입력한 보유 시작일과 선택 평균 매입가 |
| NewsResearch | id, userId, symbol, date, payloadJson, createdAt | 종목·날짜 기준으로 캐시한 AI 리서치 결과 |

비밀번호는 BCrypt 해시만 저장한다. 평균 매입가는 선택 입력이며, AI 결과에서 거래 지시나 목표 가격을 만들지 않는다.

## 인증 흐름

회원가입은 이메일 형식과 8자 이상 비밀번호를 검증한 뒤 계정을 생성한다. 로그인은 비밀번호를 검증하고 JWT 접근 토큰을 반환한다. Flutter는 토큰을 iOS Keychain 기반 보안 저장소에 보관하고, API 요청에 Bearer 토큰을 첨부한다. 이메일 인증·비밀번호 재설정·소셜 로그인·새로고침 토큰은 1차 MVP 범위에서 제외한다.

## API 범위

| 메서드 | 경로 | 인증 | 역할 |
|---|---|---|---|
| POST | /api/v1/auth/signup | 불필요 | 이메일 회원가입 |
| POST | /api/v1/auth/login | 불필요 | 로그인 및 JWT 발급 |
| GET | /api/v1/watchlist | JWT | 내 관심종목 목록 |
| POST | /api/v1/watchlist | JWT | 관심종목 추가 |
| DELETE | /api/v1/watchlist/{symbol} | JWT | 관심종목 삭제 |
| PUT | /api/v1/holdings/{symbol} | JWT | 보유 시작일·평균 매입가 저장 |
| GET | /api/v1/holdings/{symbol} | JWT | 보유 정보 조회 |
| POST | /api/v1/research/{symbol} | JWT | 뉴스 기반 AI 리서치 생성/조회 |

모든 응답은 공통 응답 형식을 사용하고, 컨트롤러는 검증과 서비스 호출만 수행한다.

## AI 리서치 출력

AI 결과는 다음 필드만 포함한다: `newsSummary`, `confirmedFacts`, `positiveCatalysts`, `negativeCatalysts`, `holdingPeriodContext`, `uncertainties`, `nextChecks`, `sourceArticles`. 각 결과는 뉴스 기사 URL과 발행 시각을 근거로 포함한다. `buy`, `sell`, `hold`, 목표가, 매수/매도 수량, 단정적 거래 권유는 금지한다.

## 성공 기준

회원가입 후 로그인한 사용자는 자신의 관심종목과 보유 정보를 다른 사용자와 분리해 저장한다. 종목 리서치 화면은 당일 뉴스와 출처가 연결된 구조화된 AI 결과를 표시한다. 키는 앱 코드·저장소·로그에 없고, 단위 테스트에서는 실제 OpenAI 호출이 발생하지 않는다.
