import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyConversionResult {
  final double convertedAmount;
  final double rate;
  final bool isOfflineFallback;

  const CurrencyConversionResult({
    required this.convertedAmount,
    required this.rate,
    required this.isOfflineFallback,
  });
}

class CurrencyService {
  static const Map<String, double> _defaultFallbackRates = {
    'EUR': 0.92,
    'GBP': 0.79,
    'JPY': 152.0,
    'CAD': 1.38,
    'USD': 1.0,
  };

  Future<CurrencyConversionResult> convertFromUsd({
    required double amountUsd,
    required String targetCurrency,
  }) async {
    final target = targetCurrency.toUpperCase();
    if (target == 'USD') {
      return CurrencyConversionResult(
        convertedAmount: amountUsd,
        rate: 1.0,
        isOfflineFallback: false,
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final cacheKey = 'fx_usd_$target';

    try {
      final uri = Uri.parse(
        'https://api.frankfurter.dev/v1/latest?base=USD&symbols=$target',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rates = data['rates'] as Map<String, dynamic>;
        final rate = (rates[target] as num).toDouble();
        await prefs.setDouble(cacheKey, rate);
        return CurrencyConversionResult(
          convertedAmount: amountUsd * rate,
          rate: rate,
          isOfflineFallback: false,
        );
      }
    } catch (_) {
      // Fall through to cached or static rate
    }

    final cachedRate =
        prefs.getDouble(cacheKey) ?? _defaultFallbackRates[target] ?? 1.0;
    return CurrencyConversionResult(
      convertedAmount: amountUsd * cachedRate,
      rate: cachedRate,
      isOfflineFallback: true,
    );
  }
}
