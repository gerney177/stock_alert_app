import 'package:flutter/material.dart';
import '../models/stock_model.dart';
import '../services/yahoo_service.dart';
import '../widgets/news_card.dart';
import '../widgets/shareholder_news_summary_card.dart';
import '../widgets/stock_ai_advice_card.dart';
import '../widgets/stock_line_chart.dart';

class StockDetailScreen extends StatefulWidget {
  final String symbol;
  final String shortName;
  const StockDetailScreen(
      {super.key, required this.symbol, required this.shortName});
  @override
  State<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends State<StockDetailScreen> {
  bool _loading = true;
  StockQuote? _quote;
  List<ChartPoint> _history = [];
  List<StockNews> _news = [];
  String? _error;
  bool _showAllNews = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    List<StockQuote>? quotes;
    List<ChartPoint>? history;
    List<StockNews>? news;
    final errors = <String>[];
    await Future.wait([
      () async {
        try {
          quotes = await YahooService.fetchQuotes([widget.symbol]);
        } on MarketDataException catch (e) {
          errors.add('Quotes: ${e.message}');
        } catch (_) {
          errors.add('Unable to load quotes.');
        }
      }(),
      () async {
        try {
          history = await YahooService.fetchHistory(widget.symbol);
        } on MarketDataException catch (e) {
          errors.add('Chart: ${e.message}');
        } catch (_) {
          errors.add('Unable to load chart data.');
        }
      }(),
      () async {
        try {
          news = await YahooService.fetchNews(widget.symbol);
        } on MarketDataException catch (e) {
          errors.add('News: ${e.message}');
        } catch (_) {
          errors.add('Unable to load news.');
        }
      }(),
    ]);
    if (!mounted) return;
    setState(() {
      if (quotes != null) _quote = quotes!.isEmpty ? null : quotes!.first;
      if (history != null) _history = history!;
      if (news != null) _news = news!;
      _error = errors.isEmpty ? null : errors.join('\n');
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(title: Text(widget.symbol)),
        body: _loading && _quote == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (_error != null)
                        Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(10)),
                            child: Row(children: [
                              Expanded(
                                  child: Text(_error!,
                                      style: const TextStyle(
                                          color: Colors.white70))),
                              TextButton(
                                  onPressed: _load,
                                  child: const Text('Try again'))
                            ])),
                      Text(_quote?.shortName ?? widget.shortName,
                          style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 8),
                      if (_quote != null)
                        Text(
                            '\$${_quote!.regularMarketPrice.toStringAsFixed(2)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold)),
                      const SizedBox(height: 20),
                      Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: const Color(0xFF1C1C1E),
                              borderRadius: BorderRadius.circular(12)),
                          child: StockLineChart(points: _history)),
                      const SizedBox(height: 24),
                      ShareholderNewsSummaryCard(
                        symbol: widget.symbol,
                        companyName: _quote?.shortName ?? widget.shortName,
                        quote: _quote,
                        news: _news,
                      ),
                      StockAiAdviceCard(
                        symbol: widget.symbol,
                        companyName: _quote?.shortName ?? widget.shortName,
                        quote: _quote,
                        news: _news,
                      ),
                      Row(children: [
                        const Expanded(
                          child: Text('Related News',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold)),
                        ),
                        if (_news.length > 2)
                          IconButton(
                            tooltip: _showAllNews
                                ? 'Collapse news'
                                : 'Show more news',
                            icon: Icon(_showAllNews
                                ? Icons.expand_less
                                : Icons.expand_more),
                            onPressed: () =>
                                setState(() => _showAllNews = !_showAllNews),
                          ),
                      ]),
                      ..._news.take(_showAllNews ? _news.length : 2).map(
                          (item) =>
                              NewsCard(news: item, showSymbolTags: false)),
                    ]),
              ),
      );
}
