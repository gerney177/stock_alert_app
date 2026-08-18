import 'package:flutter/material.dart';

import '../models/stock_model.dart';
import '../services/ai_advice_service.dart';
import 'evidence_news_links.dart';

class StockAiAdviceCard extends StatefulWidget {
  const StockAiAdviceCard({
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
  State<StockAiAdviceCard> createState() => _StockAiAdviceCardState();
}

class _StockAiAdviceCardState extends State<StockAiAdviceCard> {
  final _averagePriceController = TextEditingController();
  final _sharesController = TextEditingController();
  bool _loading = false;
  String? _advice;
  String? _error;

  @override
  void dispose() {
    _averagePriceController.dispose();
    _sharesController.dispose();
    super.dispose();
  }

  Future<void> _requestAdvice() async {
    final averagePrice = double.tryParse(_averagePriceController.text.trim());
    final shares = int.tryParse(_sharesController.text.trim());
    final quote = widget.quote;
    if (averagePrice == null ||
        averagePrice <= 0 ||
        shares == null ||
        shares <= 0) {
      setState(() => _error = 'Enter a valid average cost and share count.');
      return;
    }
    if (quote == null) {
      setState(() => _error = 'Load the current price and try again.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final advice = await AiAdviceService.requestAdvice(
        symbol: widget.symbol,
        companyName: widget.companyName,
        holdingShares: shares,
        averagePurchasePrice: averagePrice,
        currentPrice: quote.regularMarketPrice,
        changePercent: quote.regularMarketChangePercent,
        newsHeadlines: widget.news.take(8).map((news) => news.title).toList(),
      );
      if (mounted) setState(() => _advice = advice);
    } on AiAdviceException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.auto_awesome, color: Colors.lightBlueAccent),
          SizedBox(width: 8),
          Text('AI Advice',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 6),
        const Text(
            "Analyze average cost, share count, today's news, and current price together.",
            style: TextStyle(color: Colors.white70, height: 1.4)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: _input(_averagePriceController, 'Average Cost', 'USD')),
          const SizedBox(width: 12),
          Expanded(child: _input(_sharesController, 'Shares Held', 'shares')),
        ]),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              minimumSize: const Size.fromHeight(48)),
          onPressed: _loading ? null : _requestAdvice,
          icon: const Icon(Icons.auto_awesome),
          label: Text(_loading ? 'AI is analyzing...' : 'Get AI Advice'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          _message(_error!, Colors.red.withValues(alpha: 0.14)),
        ],
        if (_advice != null) ...[
          const SizedBox(height: 18),
          const Text('AI Advice Results',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          _message(_advice!, const Color(0xFF1C1C1E)),
          EvidenceNewsLinks(analysisText: _advice!, news: widget.news),
        ],
        const SizedBox(height: 14),
        const Text(
            'AI analysis is for reference only and does not guarantee returns.',
            style: TextStyle(color: Colors.grey, fontSize: 12)),
      ]),
    );
  }

  Widget _input(
          TextEditingController controller, String label, String suffix) =>
      TextField(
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

  Widget _message(String message, Color background) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: background, borderRadius: BorderRadius.circular(12)),
        child: Text(message,
            style: const TextStyle(color: Colors.white, height: 1.55)),
      );
}
