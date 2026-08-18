import 'package:flutter/material.dart';

import '../models/stock_model.dart';
import '../services/ai_advice_service.dart';
import 'evidence_news_links.dart';

class ShareholderNewsSummaryCard extends StatefulWidget {
  const ShareholderNewsSummaryCard({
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
  State<ShareholderNewsSummaryCard> createState() =>
      _ShareholderNewsSummaryCardState();
}

class _ShareholderNewsSummaryCardState
    extends State<ShareholderNewsSummaryCard> {
  bool _loading = false;
  String? _summary;
  String? _error;

  Future<void> _loadSummary() async {
    final quote = widget.quote;
    if (quote == null) {
      setState(() => _error =
          'Current price is unavailable, so a news summary cannot be created.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await AiAdviceService.summarizeForShareholders(
        symbol: widget.symbol,
        companyName: widget.companyName,
        currentPrice: quote.regularMarketPrice,
        changePercent: quote.regularMarketChangePercent,
        newsHeadlines: widget.news.take(8).map((news) => news.title).toList(),
      );
      if (mounted) setState(() => _summary = summary);
    } on AiAdviceException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasSummary = _summary != null;
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: Colors.lightBlueAccent.withValues(alpha: 0.45)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.summarize_outlined, color: Colors.lightBlueAccent),
          SizedBox(width: 8),
          Text('News Summary',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 6),
        const Text("Review today's news in a shareholder-focused summary.",
            style: TextStyle(color: Colors.white70, height: 1.4)),
        const SizedBox(height: 14),
        if (!hasSummary && _error == null)
          const Text(
              'Tap the button below to summarize news headlines with the current price.',
              style: TextStyle(color: Colors.grey, height: 1.4)),
        if (_error != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(_error!,
                style: const TextStyle(color: Colors.white70, height: 1.4)),
          ),
          const SizedBox(height: 12),
        ],
        if (hasSummary) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_summary!,
                  style: const TextStyle(color: Colors.white, height: 1.55)),
              EvidenceNewsLinks(analysisText: _summary!, news: widget.news),
            ]),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.lightBlueAccent.withValues(alpha: 0.9),
            foregroundColor: Colors.black,
            minimumSize: const Size.fromHeight(46),
          ),
          onPressed: _loading ? null : _loadSummary,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(_loading
              ? 'AI is summarizing...'
              : hasSummary
                  ? 'Refresh AI News Summary'
                  : 'View AI News Summary'),
        ),
      ]),
    );
  }
}
