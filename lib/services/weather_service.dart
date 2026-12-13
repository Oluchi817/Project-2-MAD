import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WeatherReport {
  final double maxTempC;
  final int precipitationProb;
  final bool hasStormAlert;
  final bool isFromCache;

  const WeatherReport({
    required this.maxTempC,
    required this.precipitationProb,
    required this.hasStormAlert,
    this.isFromCache = false,
  });

  String get bannerText {
    final alert = hasStormAlert
        ? 'Storm warning (${precipitationProb}% rain)'
        : 'Clear/Mild (${maxTempC.toStringAsFixed(0)}°C, ${precipitationProb}% rain)';
    return isFromCache ? '$alert • Offline cache (may be outdated)' : alert;
  }

  Map<String, dynamic> toJson() => {
    'maxTempC': maxTempC,
    'precipitationProb': precipitationProb,
    'hasStormAlert': hasStormAlert,
  };

  factory WeatherReport.fromJson(
    Map<String, dynamic> map, {
    bool isFromCache = false,
  }) => WeatherReport(
    maxTempC: (map['maxTempC'] ?? 24.0).toDouble(),
    precipitationProb: (map['precipitationProb'] ?? 10) as int,
    hasStormAlert: (map['hasStormAlert'] ?? false) as bool,
    isFromCache: isFromCache,
  );
}

class WeatherService {
  static const _cachePrefix = 'cached_weather_';

  Future<WeatherReport> fetchForecast({
    required String destinationKey,
    double latitude = 38.7223, // Lisbon default
    double longitude = -9.1393,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_cachePrefix$destinationKey';

    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=$latitude&longitude=$longitude'
        '&daily=temperature_2m_max,precipitation_probability_max,weather_code'
        '&forecast_days=3&timezone=auto',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final daily = data['daily'] as Map<String, dynamic>;
        final maxTemp = ((daily['temperature_2m_max'] as List).first as num)
            .toDouble();
        final precip =
            ((daily['precipitation_probability_max'] as List).first as num)
                .toInt();
        final code = ((daily['weather_code'] as List).first as num).toInt();
        final storm = precip >= 65 || code >= 80;

        final report = WeatherReport(
          maxTempC: maxTemp,
          precipitationProb: precip,
          hasStormAlert: storm,
          isFromCache: false,
        );
        await prefs.setString(cacheKey, jsonEncode(report.toJson()));
        return report;
      }
    } catch (_) {
      // Fall through to cached offline weather
    }

    final cachedRaw = prefs.getString(cacheKey);
    if (cachedRaw != null) {
      return WeatherReport.fromJson(
        jsonDecode(cachedRaw) as Map<String, dynamic>,
        isFromCache: true,
      );
    }

    return const WeatherReport(
      maxTempC: 22.0,
      precipitationProb: 20,
      hasStormAlert: false,
      isFromCache: true,
    );
  }
}
