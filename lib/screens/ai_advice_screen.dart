import 'package:flutter/material.dart';

import '../models/stock_model.dart';
import '../services/ai_advice_service.dart';

class AiAdviceScreen extends StatefulWidget {
  const AiAdviceScreen({
    super.key,
    required this.symbol,
    required this.companyName,
    required this.quote,
    required this.news,
  });

  final String symbol;
  final String companyName;
  final StockQuote? quote;
  final List<StockNews> news;

  @override
  State<AiAdviceScreen> createState() => _AiAdviceScreenState();
}

class _AiAdviceScreenState extends State<AiAdviceScreen> {
  final _sharesController = TextEditingController();
  final _averagePriceController = TextEditingController();
  bool _isLoadingAdvice = false;
  bool _isLoadingSummary = true;
  String? _summary;
  String? _summaryError;
  String? _advice;
  String? _adviceError;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  @override
  void dispose() {
    _sharesController.dispose();
    _averagePriceController.dispose();
    super.dispose();
  }

  List<String> get _headlines =>
      widget.news.take(8).map((news) => news.title).toList();

  Future<void> _loadSummary() async {
    final quote = widget.quote;
    if (quote == null) {
      setState(() {
        _isLoadingSummary = false;
        _summaryError =
            'Current price is unavailable, so a news summary cannot be created.';
      });
      return;
    }
    setState(() {
      _isLoadingSummary = true;
      _summaryError = null;
    });
    try {
      final result = await AiAdviceService.summarizeForShareholders(
        symbol: widget.symbol,
        companyName: widget.companyName,
        currentPrice: quote.regularMarketPrice,
        changePercent: quote.regularMarketChangePercent,
        newsHeadlines: _headlines,
      );
      if (mounted) setState(() => _summary = result);
    } on AiAdviceException catch (error) {
      if (mounted) setState(() => _summaryError = error.message);
    } finally {
      if (mounted) setState(() => _isLoadingSummary = false);
    }
  }

  Future<void> _requestAdvice() async {
    final shares = int.tryParse(_sharesController.text.trim());
    final averagePrice = double.tryParse(_averagePriceController.text.trim());
    if (shares == null ||
        shares <= 0 ||
        averagePrice == null ||
        averagePrice <= 0) {
      setState(
          () => _adviceError = 'Enter a valid average cost and share count.');
      return;
    }
    final quote = widget.quote;
    if (quote == null) {
      setState(() => _adviceError = 'Load the current price and try again.');
      return;
    }
    setState(() {
      _isLoadingAdvice = true;
      _adviceError = null;
    });
    try {
      final result = await AiAdviceService.requestAdvice(
        symbol: widget.symbol,
        companyName: widget.companyName,
        holdingShares: shares,
        averagePurchasePrice: averagePrice,
        currentPrice: quote.regularMarketPrice,
        changePercent: quote.regularMarketChangePercent,
        newsHeadlines: _headlines,
      );
      if (mounted) setState(() => _advice = result);
    } on AiAdviceException catch (error) {
      if (mounted) setState(() => _adviceError = error.message);
    } finally {
      if (mounted) setState(() => _isLoadingAdvice = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quote = widget.quote;
    final isUp = (quote?.regularMarketChangePercent ?? 0) >= 0;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('Shareholder News Research')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.symbol,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold)),
          Text(widget.companyName, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: const Color(0xFF1C1C1E),
                borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('Current Price',
                        style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text(
                        quote == null
                            ? '-'
                            : '\$${quote.regularMarketPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                  ])),
              Text(
                  quote == null
                      ? '-'
                      : '${isUp ? '+' : ''}${quote.regularMarketChangePercent.toStringAsFixed(2)}%',
                  style: TextStyle(
                      color: isUp ? Colors.tealAccent : Colors.redAccent,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ]),
          ),
          const SizedBox(height: 24),
          const Text("Shareholder News Summary",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _summaryCard(),
          const SizedBox(height: 28),
          const Text('AI Advice',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text(
              'Enter Average Cost and Shares Held to analyze today’s news with the current price.',
              style: TextStyle(color: Colors.white70, height: 1.4)),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
                child: _numberInput(
                    _averagePriceController, 'Average Cost', 'USD')),
            const SizedBox(width: 12),
            Expanded(
                child:
                    _numberInput(_sharesController, 'Shares Held', 'shares')),
          ]),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: _isLoadingAdvice ? null : _requestAdvice,
            icon: const Icon(Icons.auto_awesome),
            label:
                Text(_isLoadingAdvice ? 'AI is analyzing...' : 'Get AI Advice'),
          ),
          const SizedBox(height: 16),
          if (_adviceError != null) _errorCard(_adviceError!),
          if (_advice != null) ...[
            const Text('AI Advice Results',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: const Color(0xFF111827),
                  border: Border.all(
                      color: Colors.blueAccent.withValues(alpha: 0.45)),
                  borderRadius: BorderRadius.circular(14)),
              child: Text(_advice!,
                  style: const TextStyle(color: Colors.white, height: 1.55)),
            ),
          ],
          const SizedBox(height: 20),
          const Text(
              'AI analysis is for reference and based on news and available price data. It does not guarantee returns.',
              style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.45)),
        ],
      ),
    );
  }

  Widget _summaryCard() {
    if (_isLoadingSummary) {
      return const Padding(
          padding: EdgeInsets.all(16),
          child: Center(child: CircularProgressIndicator()));
    }
    if (_summaryError != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _errorCard(_summaryError!),
        TextButton.icon(
            onPressed: _loadSummary,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry Summary')),
      ]);
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xFF111827),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: Colors.lightBlueAccent.withValues(alpha: 0.35))),
      child: Text(_summary ?? 'Unable to load the news summary.',
          style: const TextStyle(color: Colors.white, height: 1.55)),
    );
  }

  Widget _numberInput(
      TextEditingController controller, String label, String suffix) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey),
        suffixText: suffix,
        suffixStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: const Color(0xFF1C1C1E),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
      ),
    );
  }

  Widget _errorCard(String message) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12)),
        child: Text(message, style: const TextStyle(color: Colors.white70)),
      );
}
