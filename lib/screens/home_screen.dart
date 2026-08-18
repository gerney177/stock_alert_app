import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/stock_model.dart';
import '../services/local_notification_service.dart';
import '../services/yahoo_service.dart';
import '../widgets/news_card.dart';
import '../widgets/market_news_summary_card.dart';
import 'search_screen.dart';
import 'stock_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> _watchlist = ['AAPL', 'TSLA', 'MSFT', 'GOOGL', 'NVDA'];
  List<StockQuote> _quotes = [];
  List<StockNews> _news = [];
  bool _isLoading = false;
  bool _isEditing = false;
  bool _showAllMarketNews = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWatchlist();
  }

  Future<void> _loadWatchlist() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('watchlist');
    if (saved != null && saved.isNotEmpty && mounted) {
      setState(() => _watchlist = saved);
    }
    await _refresh();
  }

  Future<void> _saveWatchlist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('watchlist', _watchlist);
  }

  Future<void> _refresh() async {
    if (mounted) setState(() => _isLoading = true);
    List<StockQuote>? quotes;
    List<StockNews>? news;
    final errors = <String>[];
    await Future.wait([
      () async {
        try {
          quotes = await YahooService.fetchQuotes(_watchlist);
        } on MarketDataException catch (e) {
          errors.add('Quotes: ${e.message}');
        } catch (_) {
          errors.add('Unable to load quotes.');
        }
      }(),
      () async {
        try {
          news = await YahooService.fetchHotMarketNews();
        } on MarketDataException catch (e) {
          errors.add('News: ${e.message}');
        } catch (_) {
          errors.add('Unable to load news.');
        }
      }(),
    ]);
    if (!mounted) return;
    setState(() {
      if (quotes != null) _quotes = quotes!;
      if (news != null) _news = news!;
      _error = errors.isEmpty ? null : errors.join('\n');
      _isLoading = false;
    });
    if (quotes != null) {
      await LocalNotificationService.notifyForPriceThresholdCrossings(quotes!);
    }
  }

  Future<void> _enableNotifications() async {
    try {
      final granted = await LocalNotificationService.requestPermission();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(granted
              ? 'Price alerts are enabled.'
              : 'Please enable notifications in iPhone Settings.')));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Unable to request notification permission.')));
      }
    }
  }

  void _add(String symbol) {
    if (_watchlist.contains(symbol)) return;
    setState(() => _watchlist.add(symbol));
    _saveWatchlist();
    _refresh();
  }

  void _remove(String symbol) {
    setState(() {
      _watchlist.remove(symbol);
      _quotes.removeWhere((quote) => quote.symbol == symbol);
    });
    _saveWatchlist();
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      final quote = _quotes.removeAt(oldIndex);
      _quotes.insert(newIndex, quote);
      final visible = _quotes.map((quote) => quote.symbol).toList();
      _watchlist = [
        ...visible,
        ..._watchlist.where((symbol) => !visible.contains(symbol))
      ];
    });
    _saveWatchlist();
  }

  Widget _quoteCard(StockQuote quote) {
    final up = quote.regularMarketChange >= 0;
    final largeMove = quote.regularMarketChangePercent.abs() >= 5;
    final color = up ? Colors.greenAccent : Colors.redAccent;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(12),
          border: largeMove ? Border.all(color: color, width: 2) : null),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(quote.symbol,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          if (largeMove)
            Text(up ? 'Large gain detected' : 'Large decline detected',
                style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          SizedBox(
              width: 155,
              child: Text(quote.shortName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey))),
        ]),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('\$${quote.regularMarketPrice.toStringAsFixed(2)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          Text(
              '${up ? '+' : ''}${quote.regularMarketChangePercent.toStringAsFixed(2)}%',
              style: TextStyle(color: color)),
        ]),
      ]),
    );
  }

  Widget _errorBanner() => _error == null
      ? const SizedBox.shrink()
      : Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            const Icon(Icons.cloud_off_outlined, color: Colors.redAccent),
            const SizedBox(width: 8),
            Expanded(
                child: Text(_error!,
                    style: const TextStyle(color: Colors.white70))),
            TextButton(onPressed: _refresh, child: const Text('Try again')),
          ]),
        );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
            title: const Text('Watchlist',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
            actions: [
              IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  tooltip: 'Enable price alerts',
                  onPressed: _enableNotifications),
              IconButton(
                  icon: Icon(_isEditing ? Icons.done : Icons.edit),
                  tooltip: 'Edit watchlist',
                  onPressed: () => setState(() => _isEditing = !_isEditing)),
              IconButton(
                  icon: const Icon(Icons.search),
                  tooltip: 'Search stocks',
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => SearchScreen(onAddStock: _add)))),
            ]),
        body: _isLoading && _quotes.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text('U.S. stock monitoring · 5% move detection',
                          style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 12),
                      _errorBanner(),
                      if (_isEditing)
                        ReorderableListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _quotes.length,
                            onReorderItem: _reorder,
                            itemBuilder: (_, index) => Row(
                                    key: ValueKey(_quotes[index].symbol),
                                    children: [
                                      IconButton(
                                          onPressed: () =>
                                              _remove(_quotes[index].symbol),
                                          icon: const Icon(Icons.remove_circle,
                                              color: Colors.redAccent)),
                                      Expanded(
                                          child: _quoteCard(_quotes[index])),
                                      const Icon(Icons.drag_handle)
                                    ]))
                      else
                        ..._quotes.map((quote) => Dismissible(
                            key: Key(quote.symbol),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _remove(quote.symbol),
                            background: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: const Icon(Icons.delete)),
                            child: GestureDetector(
                                onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => StockDetailScreen(
                                            symbol: quote.symbol,
                                            shortName: quote.shortName))),
                                child: _quoteCard(quote)))),
                      const SizedBox(height: 24),
                      Row(children: [
                        const Expanded(
                            child: Text("Today's Hot Market News",
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold))),
                        if (_news.length > 2)
                          IconButton(
                            tooltip: _showAllMarketNews
                                ? 'Collapse news'
                                : 'Show more news',
                            icon: Icon(_showAllMarketNews
                                ? Icons.expand_less
                                : Icons.expand_more),
                            onPressed: () => setState(
                                () => _showAllMarketNews = !_showAllMarketNews),
                          ),
                      ]),
                      if (_news.isEmpty)
                        const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                                'No major market news is available today.',
                                style: TextStyle(color: Colors.grey))),
                      ..._news
                          .take(_showAllMarketNews ? _news.length : 2)
                          .map((item) => NewsCard(news: item)),
                      MarketNewsSummaryCard(news: _news),
                    ]),
              ),
      );
}
