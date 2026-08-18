import 'package:flutter/material.dart';
import '../models/stock_model.dart';

// Lightweight line chart drawn with CustomPainter — no extra chart package
// dependency needed for a simple 60-day price line.
class StockLineChart extends StatelessWidget {
  final List<ChartPoint> points;

  const StockLineChart({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const SizedBox(
        height: 220,
        child: Center(
          child: Text('No chart data available',
              style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    final closes = points.map((p) => p.close).toList();
    final maxClose = closes.reduce((a, b) => a > b ? a : b);
    final minClose = closes.reduce((a, b) => a < b ? a : b);
    final isUp = points.last.close >= points.first.close;
    final color = isUp ? Colors.greenAccent : Colors.redAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('\$${maxClose.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
            Text('Last ${points.length} days',
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        SizedBox(
          height: 220,
          width: double.infinity,
          child: CustomPaint(
            painter: _LineChartPainter(closes: closes, color: color),
          ),
        ),
        Align(
          alignment: Alignment.topLeft,
          child: Text('\$${minClose.toStringAsFixed(2)}',
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ),
      ],
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> closes;
  final Color color;

  _LineChartPainter({required this.closes, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final maxY = closes.reduce((a, b) => a > b ? a : b);
    final minY = closes.reduce((a, b) => a < b ? a : b);
    final range = (maxY - minY) == 0 ? 1.0 : (maxY - minY);

    final linePath = Path();
    final fillPath = Path();

    for (int i = 0; i < closes.length; i++) {
      final x = closes.length == 1 ? 0.0 : size.width * i / (closes.length - 1);
      final normalized = (closes[i] - minY) / range;
      final y = size.height - (normalized * size.height);

      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.closes != closes || oldDelegate.color != color;
  }
}
