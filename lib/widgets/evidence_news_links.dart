import 'package:flutter/material.dart';

import '../models/stock_model.dart';
import '../screens/news_detail_screen.dart';

class EvidenceNewsLinks extends StatelessWidget {
  const EvidenceNewsLinks({
    super.key,
    required this.analysisText,
    required this.news,
  });

  final String analysisText;
  final List<StockNews> news;

  List<StockNews> get _matchedNews {
    final titles = <String>[];
    final sections = analysisText.split('근거 뉴스');
    for (final section in sections.skip(1)) {
      for (final line in section.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.startsWith('- ')) {
          titles.add(trimmed.substring(2).trim());
        } else if (trimmed.isEmpty && titles.isNotEmpty) {
          break;
        }
      }
    }
    final links = <StockNews>[];
    for (final title in titles) {
      final normalized = _normalize(title);
      for (final item in news) {
        if (item.link.isNotEmpty && _normalize(item.title) == normalized) {
          if (!links.any((existing) => existing.link == item.link)) {
            links.add(item);
          }
          break;
        }
      }
    }
    return links;
  }

  String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  @override
  Widget build(BuildContext context) {
    final links = _matchedNews;
    if (links.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Source Articles',
            style: TextStyle(color: Colors.lightBlueAccent, fontSize: 13)),
        const SizedBox(height: 6),
        ...links.map((item) => TextButton.icon(
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(vertical: 4),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => NewsDetailScreen(news: item)),
              ),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Expanded(
                child: Text(item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(decoration: TextDecoration.underline)),
              ),
            )),
      ]),
    );
  }
}
