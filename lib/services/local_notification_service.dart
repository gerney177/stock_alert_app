import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/stock_model.dart';

class LocalNotificationService {
  LocalNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static const double _threshold = 5.0;

  static Future<void> initialize() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  static Future<bool> requestPermission() async {
    await initialize();
    final iOS = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await iOS?.requestPermissions(
          alert: true,
          badge: false,
          sound: true,
        ) ??
        false;
  }

  static Future<void> notifyForPriceThresholdCrossings(
    List<StockQuote> quotes,
  ) async {
    await initialize();
    final prefs = await SharedPreferences.getInstance();
    for (final quote in quotes) {
      final key = 'price_alert_state_${quote.symbol}';
      final isLargeMove = quote.regularMarketChangePercent.abs() >= _threshold;
      if (!isLargeMove) {
        await prefs.remove(key);
        continue;
      }
      final direction = quote.regularMarketChange >= 0 ? 'up' : 'down';
      final now = DateTime.now();
      final date = '${now.year}-${now.month}-${now.day}';
      final marker = '$date:$direction';
      if (prefs.getString(key) == marker) continue;

      final directionName = direction == 'up' ? 'Large Gain' : 'Large Decline';
      final sign = quote.regularMarketChangePercent >= 0 ? '+' : '';
      await _plugin.show(
        id: ('$key:$marker').hashCode & 0x7fffffff,
        title: '${quote.symbol} $directionName Detected',
        body:
            '${quote.shortName} $sign${quote.regularMarketChangePercent.toStringAsFixed(2)}% · Current Price \$${quote.regularMarketPrice.toStringAsFixed(2)}',
        notificationDetails: const NotificationDetails(
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: false,
            presentSound: true,
          ),
        ),
        payload: quote.symbol,
      );
      await prefs.setString(key, marker);
    }
  }
}
