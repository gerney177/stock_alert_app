import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';
import '../models/stock_model.dart';

class AiAdviceException implements Exception {
  const AiAdviceException(this.message);

  final String message;
}

class AiAdviceService {
  AiAdviceService._();

  static const _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static Future<String> summarizeForShareholders({
    required String symbol,
    required String companyName,
    required double currentPrice,
    required double changePercent,
    required List<String> newsHeadlines,
  }) =>
      _post(
          'summary',
          {
            'symbol': symbol,
            'companyName': companyName,
            'currentPrice': currentPrice,
            'changePercent': changePercent,
            'newsHeadlines': newsHeadlines,
          },
          'summary');

  static Future<String> summarizeMarketNews(List<StockNews> news) => _post(
      'market-summary',
      {
        'news': news
            .take(20)
            .map((item) => {
                  'title': item.title,
                  'publisher': item.publisher,
                  'link': item.link,
                  'publishedAt': item.providerPublishTime,
                })
            .toList(),
      },
      'summary');

  static Future<String> requestAdvice({
    required String symbol,
    required String companyName,
    required int holdingShares,
    required double averagePurchasePrice,
    required double currentPrice,
    required double changePercent,
    required List<String> newsHeadlines,
  }) =>
      _post(
          'advice',
          {
            'symbol': symbol,
            'companyName': companyName,
            'holdingShares': holdingShares,
            'averagePurchasePrice': averagePurchasePrice,
            'currentPrice': currentPrice,
            'changePercent': changePercent,
            'newsHeadlines': newsHeadlines,
          },
          'advice');

  static Future<String> _post(
    String path,
    Map<String, Object> request,
    String responseKey,
  ) async {
    final token = await AuthService.accessToken();
    if (token == null) {
      throw const AiAdviceException('Sign in to use AI features.');
    }
    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/v1/research/$path'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(request),
          )
          .timeout(const Duration(seconds: 50));
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          payload['success'] != true) {
        throw AiAdviceException(_messageForCode(payload['code'] as String?));
      }
      return (payload['data'] as Map<String, dynamic>)[responseKey] as String;
    } on AiAdviceException {
      rethrow;
    } on Exception {
      throw const AiAdviceException(
          'Unable to get an AI response. Check your network and server.');
    }
  }

  static String _messageForCode(String? code) {
    if (code == 'AI_SERVICE_NOT_CONFIGURED') {
      return 'The OpenAI API key is not configured on the server.';
    }
    if (code == 'AI_SERVICE_UNAVAILABLE') {
      return 'The AI service is temporarily unavailable. Try again shortly.';
    }
    if (code == 'UNAUTHORIZED') {
      return 'Your session has expired. Please sign in again.';
    }
    return 'Unable to process the AI request.';
  }
}
