import 'package:flutter/material.dart';

import '../models/stock_model.dart';
import '../services/ai_advice_service.dart';
import 'evidence_news_links.dart';

class MarketNewsSummaryCard extends StatefulWidget {
  const MarketNewsSummaryCard({super.key, required this.news});

  final List<StockNews> news;

  @override
  State<MarketNewsSummaryCard> createState() => _MarketNewsSummaryCardState();
}

class _MarketNewsSummaryCardState extends State<MarketNewsSummaryCard> {
  bool _loading = false;
  String? _summary;
  String? _error;

  Future<void> _generate() async {
    if (widget.news.isEmpty) {
      setState(() => _error = 'Load market news before generating a summary.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await AiAdviceService.summarizeMarketNews(widget.news);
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
      margin: const EdgeInsets.only(top: 24, bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.45)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.pie_chart_outline, color: Colors.purpleAccent),
          SizedBox(width: 8),
          Text('News Summary',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 6),
        const Text(
          'Organize today’s major market news into sector-level insights.',
          style: TextStyle(color: Colors.white70, height: 1.4),
        ),
        const SizedBox(height: 14),
        if (_error != null) ...[
          _message(_error!, Colors.red.withValues(alpha: 0.14)),
          const SizedBox(height: 12),
        ],
        if (hasSummary) ...[
          _message(_summary!, const Color(0xFF1C1C1E)),
          EvidenceNewsLinks(analysisText: _summary!, news: widget.news),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.purpleAccent,
            foregroundColor: Colors.black,
            minimumSize: const Size.fromHeight(46),
          ),
          onPressed: _loading ? null : _generate,
          icon: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome),
          label: Text(_loading
              ? 'AI is summarizing sectors...'
              : hasSummary
                  ? 'Refresh Sector Summary'
                  : 'Generate Sector Summary'),
        ),
      ]),
    );
  }

  Widget _message(String message, Color background) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(message,
            style: const TextStyle(color: Colors.white, height: 1.55)),
      );
}
