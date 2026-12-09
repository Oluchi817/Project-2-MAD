import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class WeatherReport {
  final double tempFahrenheit;
  final int weatherCode;
  final bool isStormAlert;
  final bool isStale;
  final String summary;

  const WeatherReport({
    required this.tempFahrenheit,
    required this.weatherCode,
    required this.isStormAlert,
    required this.isStale,
    required this.summary,
  });

  Map<String, dynamic> toJson() => {
        'tempFahrenheit': tempFahrenheit,
        'weatherCode': weatherCode,
        'isStormAlert': isStormAlert,
        'summary': summary,
      };

  factory WeatherReport.fromJson(
    Map<String, dynamic> map, {
    required bool isStale,
  }) {
    return WeatherReport(
      tempFahrenheit: (map['tempFahrenheit'] as num?)?.toDouble() ?? 78.0,
      weatherCode: (map['weatherCode'] as num?)?.toInt() ?? 0,
      isStormAlert: map['isStormAlert'] as bool? ?? false,
      isStale: isStale,
      summary: map['summary'] as String? ?? 'Clear skies',
    );
  }
}

class WeatherService {
  static const _cachePrefix = 'weather_cache_';

  Future<WeatherReport> fetchForecast({
    required String tripId,
    double latitude = 18.4655,
    double longitude = -66.1057,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cacheKey = '$_cachePrefix$tripId';

    try {
      final uri = Uri.parse(
        'https://api.open-meteo.com/v1/forecast'
        '?latitude=$latitude&longitude=$longitude'
        '&current=temperature_2m,weather_code'
        '&temperature_unit=fahrenheit',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final current = body['current'] as Map<String, dynamic>;
        final temp = (current['temperature_2m'] as num).toDouble();
        final code = (current['weather_code'] as num).toInt();
        final storm = code >= 80;

        final report = WeatherReport(
          tempFahrenheit: temp,
          weatherCode: code,
          isStormAlert: storm,
          isStale: false,
          summary: storm
              ? 'Storm / Heavy Rain Alert (${temp.round()}°F)'
              : 'Good Travel Weather (${temp.round()}°F)',
        );
        await prefs.setString(cacheKey, jsonEncode(report.toJson()));
        return report;
      }
    } catch (_) {
      // Offline/API down -> fall through to cached forecast
    }

    final cachedRaw = prefs.getString(cacheKey);
    if (cachedRaw != null) {
      return WeatherReport.fromJson(
        jsonDecode(cachedRaw) as Map<String, dynamic>,
        isStale: true,
      );
    }

    return const WeatherReport(
      tempFahrenheit: 80.0,
      weatherCode: 1,
      isStormAlert: false,
      isStale: true,
      summary: 'Offline default forecast (80°F)',
    );
  }
}
