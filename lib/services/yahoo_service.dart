import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/stock_model.dart';

class MarketDataException implements Exception {
  final String message;
  const MarketDataException(this.message);
}

class YahooService {
  YahooService._();

  static const _host = 'query1.finance.yahoo.com';
  static const _timeout = Duration(seconds: 12);
  static const _cacheDuration = Duration(minutes: 15);
  static const _headers = {
    'User-Agent': 'Mozilla/5.0',
    'Accept': 'application/json'
  };

  static Uri _uri(String path, Map<String, String> query) =>
      Uri.https(_host, path, query);

  static String _messageForStatus(int status) {
    if (status == 401 || status == 403) {
      return 'Market data access is restricted.';
    }
    if (status == 404) return 'Requested stock data was not found.';
    if (status == 429) return 'Too many requests. Try again shortly.';
    return 'The market data service is unavailable. Try again shortly.';
  }

  static dynamic _decode(String body) {
    try {
      return json.decode(body);
    } on FormatException {
      throw const MarketDataException(
          'Market data response format is invalid.');
    }
  }

  static Future<http.Response> _get(Uri uri) async {
    MarketDataException? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final response =
            await http.get(uri, headers: _headers).timeout(_timeout);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }
        final retryable = response.statusCode == 408 ||
            response.statusCode == 429 ||
            response.statusCode >= 500;
        lastError = MarketDataException(_messageForStatus(response.statusCode));
        if (!retryable) throw lastError;
      } on TimeoutException {
        lastError = const MarketDataException('Server response timed out.');
      } on MarketDataException {
        rethrow;
      } catch (_) {
        lastError = const MarketDataException(
            'Check your internet connection and try again.');
      }
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    }
    throw lastError ?? const MarketDataException('Unable to load market data.');
  }

  static String _cacheKey(Uri uri) =>
      'market_cache_${base64UrlEncode(utf8.encode(uri.toString()))}';

  static Future<void> _saveCache(Uri uri, String body) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _cacheKey(uri);
      await prefs.setString(key, body);
      await prefs.setInt(
          '${key}_saved_at', DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  static Future<dynamic> _readCache(Uri uri) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = _cacheKey(uri);
      final savedAt = prefs.getInt('${key}_saved_at');
      final body = prefs.getString(key);
      if (savedAt == null || body == null) return null;
      if (DateTime.now()
              .difference(DateTime.fromMillisecondsSinceEpoch(savedAt)) >
          _cacheDuration) {
        return null;
      }
      return _decode(body);
    } catch (_) {
      return null;
    }
  }

  static Future<dynamic> _getJson(Uri uri) async {
    try {
      final response = await _get(uri);
      final result = _decode(response.body);
      await _saveCache(uri, response.body);
      return result;
    } on MarketDataException {
      final cached = await _readCache(uri);
      if (cached != null) return cached;
      rethrow;
    }
  }

  static Future<List<Map<String, String>>> searchStocks(String query) async {
    if (query.trim().isEmpty) return [];
    final data = await _getJson(_uri('/v1/finance/search', {
      'q': query.trim(),
      'quotesCount': '12',
      'newsCount': '0',
    })) as Map<String, dynamic>;
    final quotes = data['quotes'];
    if (quotes is! List) return [];
    return quotes
        .whereType<Map>()
        .map((item) {
          final quote = Map<String, dynamic>.from(item);
          return <String, String>{
            'symbol': quote['symbol']?.toString() ?? '',
            'shortName': quote['shortname']?.toString() ??
                quote['longname']?.toString() ??
                quote['symbol']?.toString() ??
                '',
          };
        })
        .where((quote) => quote['symbol']!.isNotEmpty)
        .toList();
  }

  static Future<StockQuote?> _fetchQuote(String symbol) async {
    final data = await _getJson(_uri('/v8/finance/chart/$symbol', {
      'interval': '1d',
      'range': '1d',
    })) as Map<String, dynamic>;
    final result =
        data['chart'] is Map ? (data['chart'] as Map)['result'] : null;
    if (result is! List || result.isEmpty || result.first is! Map) return null;
    final meta = (result.first as Map)['meta'];
    return meta is Map
        ? StockQuote.fromChartMeta(Map<String, dynamic>.from(meta))
        : null;
  }

  static Future<List<StockQuote>> fetchQuotes(List<String> symbols) async {
    if (symbols.isEmpty) return [];
    final errors = <MarketDataException>[];
    final results = await Future.wait(symbols.map((symbol) async {
      try {
        return await _fetchQuote(symbol);
      } on MarketDataException catch (error) {
        errors.add(error);
        return null;
      }
    }));
    final quotes = results.whereType<StockQuote>().toList();
    if (quotes.isEmpty && errors.isNotEmpty) throw errors.first;
    return quotes;
  }

  static Future<List<ChartPoint>> fetchHistory(String symbol,
      {int days = 60}) async {
    final now = DateTime.now();
    final start = now
            .subtract(Duration(days: (days * 1.6).round()))
            .millisecondsSinceEpoch ~/
        1000;
    final end = now.millisecondsSinceEpoch ~/ 1000;
    final data = await _getJson(_uri('/v8/finance/chart/$symbol', {
      'period1': '$start',
      'period2': '$end',
      'interval': '1d',
    })) as Map<String, dynamic>;
    final result =
        data['chart'] is Map ? (data['chart'] as Map)['result'] : null;
    if (result is! List || result.isEmpty || result.first is! Map) return [];
    final root = result.first as Map;
    final timestamps = root['timestamp'];
    final indicators = root['indicators'];
    final quoteList = indicators is Map ? indicators['quote'] : null;
    final closes =
        quoteList is List && quoteList.isNotEmpty && quoteList.first is Map
            ? (quoteList.first as Map)['close']
            : null;
    if (timestamps is! List || closes is! List) return [];
    final points = <ChartPoint>[];
    for (var index = 0;
        index < timestamps.length && index < closes.length;
        index++) {
      if (timestamps[index] is num && closes[index] is num) {
        points.add(ChartPoint(
            date: DateTime.fromMillisecondsSinceEpoch(
                (timestamps[index] as num).toInt() * 1000),
            close: (closes[index] as num).toDouble()));
      }
    }
    return points.length > days ? points.sublist(points.length - days) : points;
  }

  static Future<List<StockNews>> fetchNews(String symbol) async {
    final data = await _getJson(_uri('/v1/finance/search', {
      'q': symbol,
      'quotesCount': '0',
      'newsCount': '15',
    })) as Map<String, dynamic>;
    final news = data['news'];
    if (news is! List) return [];
    return news
        .whereType<Map>()
        .map((item) => StockNews.fromJson(Map<String, dynamic>.from(item))
            .withRelatedSymbol(symbol))
        .toList();
  }

  static Future<List<StockNews>> fetchHotMarketNews() async {
    const queries = ['stock market', 'earnings', 'Federal Reserve'];
    final errors = <MarketDataException>[];
    final lists = await Future.wait(queries.map((query) async {
      try {
        return await _fetchNewsQuery(query);
      } on MarketDataException catch (error) {
        errors.add(error);
        return <StockNews>[];
      }
    }));
    if (lists.every((items) => items.isEmpty) && errors.isNotEmpty) {
      throw errors.first;
    }
    final merged = <String, StockNews>{};
    for (final list in lists) {
      for (final item in list) {
        if (item.link.isNotEmpty) merged.putIfAbsent(item.link, () => item);
      }
    }
    final ordered = merged.values.toList()
      ..sort((a, b) => (b.publishDate?.millisecondsSinceEpoch ?? 0)
          .compareTo(a.publishDate?.millisecondsSinceEpoch ?? 0));
    final today = ordered.where((item) => item.isFromToday).toList();
    return (today.isNotEmpty ? today : ordered).take(20).toList();
  }

  static Future<List<StockNews>> _fetchNewsQuery(String query) async {
    final data = await _getJson(_uri('/v1/finance/search', {
      'q': query,
      'quotesCount': '0',
      'newsCount': '12',
    })) as Map<String, dynamic>;
    final news = data['news'];
    if (news is! List) return [];
    return news
        .whereType<Map>()
        .map((item) => StockNews.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  static Future<List<StockNews>> fetchWatchlistNews(List<String> symbols,
      {bool todayOnly = true}) async {
    if (symbols.isEmpty) return [];
    final errors = <MarketDataException>[];
    final lists = await Future.wait(symbols.map((symbol) async {
      try {
        return await fetchNews(symbol);
      } on MarketDataException catch (error) {
        errors.add(error);
        return <StockNews>[];
      }
    }));
    if (lists.every((items) => items.isEmpty) && errors.isNotEmpty) {
      throw errors.first;
    }
    final merged = <String, StockNews>{};
    for (final list in lists) {
      for (final article in list) {
        final key = article.link.isNotEmpty ? article.link : article.title;
        if (key.isEmpty) continue;
        final existing = merged[key];
        if (existing == null) {
          merged[key] = article;
        } else {
          var combined = existing;
          for (final symbol in article.relatedSymbols) {
            combined = combined.withRelatedSymbol(symbol);
          }
          merged[key] = combined;
        }
      }
    }
    var result = merged.values.toList();
    if (todayOnly) result = result.where((item) => item.isFromToday).toList();
    result.sort((a, b) => (int.tryParse(b.providerPublishTime) ?? 0)
        .compareTo(int.tryParse(a.providerPublishTime) ?? 0));
    return result;
  }
}
