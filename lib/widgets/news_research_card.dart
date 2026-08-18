import 'package:flutter/material.dart';

import '../models/stock_model.dart';

class NewsResearchCard extends StatelessWidget {
  const NewsResearchCard({
    super.key,
    required this.news,
    required this.onTap,
  });

  final List<StockNews> news;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF111827),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blueAccent.withValues(alpha: 0.5)),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.auto_awesome, color: Colors.lightBlueAccent, size: 20),
              SizedBox(width: 8),
              Text('AI News Research',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              Spacer(),
              Icon(Icons.chevron_right, color: Colors.white70),
            ]),
            const SizedBox(height: 8),
            const Text(
                'Review a shareholder-focused news summary and AI Advice based on Average Cost and Shares Held.',
                style: TextStyle(color: Colors.white70, height: 1.4)),
            const SizedBox(height: 12),
            Text("Today's news: ${news.length} articles to analyze",
                style: const TextStyle(
                    color: Colors.lightBlueAccent,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
