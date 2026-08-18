class StockQuote {
  final String symbol;
  final String shortName;
  final double regularMarketPrice;
  final double regularMarketChange;
  final double regularMarketChangePercent;
  final double previousClose;

  StockQuote({
    required this.symbol,
    required this.shortName,
    required this.regularMarketPrice,
    required this.regularMarketChange,
    required this.regularMarketChangePercent,
    required this.previousClose,
  });

  factory StockQuote.fromJson(Map<String, dynamic> json) {
    return StockQuote(
      symbol: json['symbol'] ?? '',
      shortName: json['shortName'] ?? json['symbol'] ?? '',
      regularMarketPrice: (json['regularMarketPrice'] ?? 0.0).toDouble(),
      regularMarketChange: (json['regularMarketChange'] ?? 0.0).toDouble(),
      regularMarketChangePercent:
          (json['regularMarketChangePercent'] ?? 0.0).toDouble(),
      previousClose:
          (json['previousClose'] ?? json['regularMarketPrice'] ?? 0.0)
              .toDouble(),
    );
  }

  // Yahoo's v7/finance/quote endpoint now requires auth, so we use the
  // still-public v8/finance/chart endpoint instead and derive change/% from
  // its `meta` block (regularMarketPrice vs chartPreviousClose).
  factory StockQuote.fromChartMeta(Map<String, dynamic> meta) {
    final price = (meta['regularMarketPrice'] ?? 0.0).toDouble();
    final previousClose =
        (meta['chartPreviousClose'] ?? meta['previousClose'] ?? price)
            .toDouble();
    final change = price - previousClose;
    final changePercent =
        previousClose != 0 ? (change / previousClose) * 100 : 0.0;
    return StockQuote(
      symbol: meta['symbol'] ?? '',
      shortName: meta['shortName'] ?? meta['longName'] ?? meta['symbol'] ?? '',
      regularMarketPrice: price,
      regularMarketChange: change,
      regularMarketChangePercent: changePercent,
      previousClose: previousClose,
    );
  }
}

class ChartPoint {
  final DateTime date;
  final double close;

  ChartPoint({required this.date, required this.close});
}

class StockNews {
  final String title;
  final String publisher;
  final String link;
  final String providerPublishTime; // epoch seconds, as a string
  final String thumbnail;
  final List<String> relatedSymbols;

  StockNews({
    required this.title,
    required this.publisher,
    required this.link,
    required this.providerPublishTime,
    required this.thumbnail,
    this.relatedSymbols = const [],
  });

  // Local (device) date/time this article was published, derived from the
  // epoch-seconds string Yahoo returns.
  DateTime? get publishDate {
    final epochSeconds = int.tryParse(providerPublishTime);
    if (epochSeconds == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(epochSeconds * 1000);
  }

  bool get isFromToday {
    final date = publishDate;
    if (date == null) return false;
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  factory StockNews.fromJson(Map<String, dynamic> json) {
    var thumb = '';
    if (json['thumbnail'] != null && json['thumbnail']['resolutions'] != null) {
      List resolutions = json['thumbnail']['resolutions'];
      if (resolutions.isNotEmpty) {
        thumb = resolutions[0]['url'] ?? '';
      }
    }
    return StockNews(
      title: json['title'] ?? '',
      publisher: json['publisher'] ?? '',
      link: json['link'] ?? '',
      providerPublishTime: json['providerPublishTime']?.toString() ?? '',
      thumbnail: thumb,
    );
  }

  // Returns a copy tagged with an additional related stock symbol
  // (used when merging the same article across multiple watchlist symbols).
  StockNews withRelatedSymbol(String symbol) {
    if (relatedSymbols.contains(symbol)) return this;
    return StockNews(
      title: title,
      publisher: publisher,
      link: link,
      providerPublishTime: providerPublishTime,
      thumbnail: thumbnail,
      relatedSymbols: [...relatedSymbols, symbol],
    );
  }
}
