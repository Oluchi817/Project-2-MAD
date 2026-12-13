import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/christmas_theme.dart';

class RemoteConfigService {
  static final RemoteConfigService instance = RemoteConfigService._internal();
  final FirebaseRemoteConfig _rc;
  bool? _localAiOverride;
  String? _localThemeOverride;

  RemoteConfigService._internal({FirebaseRemoteConfig? remoteConfig})
    : _rc = remoteConfig ?? FirebaseRemoteConfig.instance;

  factory RemoteConfigService({FirebaseRemoteConfig? remoteConfig}) {
    if (remoteConfig != null) {
      return RemoteConfigService._internal(remoteConfig: remoteConfig);
    }
    return instance;
  }

  Future<void> init() => initialize();

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey('override_enable_ai_optimizer')) {
        _localAiOverride = prefs.getBool('override_enable_ai_optimizer');
      }
      if (prefs.containsKey('override_seasonal_theme')) {
        _localThemeOverride = prefs.getString('override_seasonal_theme');
      }
    } catch (_) {}

    try {
      await _rc.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(minutes: 1),
        ),
      );

      await _rc.setDefaults(const {
        'enable_ai_optimizer': true,
        'seasonal_theme': 'Christmas Holiday 🎄',
        'enable_christmas_theme': true,
      });

      await _rc.fetchAndActivate();
    } catch (_) {}
  }

  bool get isAiOptimizerEnabled =>
      _localAiOverride ?? _rc.getBool('enable_ai_optimizer');

  Future<void> setAiOptimizerEnabled(bool enabled) async {
    _localAiOverride = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('override_enable_ai_optimizer', enabled);
    } catch (_) {}
  }

  String get seasonalTheme =>
      _localThemeOverride ?? _rc.getString('seasonal_theme');

  bool get isChristmasThemeEnabled {
    try {
      return _rc.getBool('enable_christmas_theme');
    } catch (_) {
      return true;
    }
  }

  Color get primarySeedColor => TropicaChristmasTheme.evergreen;
}
