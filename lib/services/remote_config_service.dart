import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';

class RemoteConfigService {
  static final RemoteConfigService instance = RemoteConfigService._();
  RemoteConfigService._();

  final FirebaseRemoteConfig _rc = FirebaseRemoteConfig.instance;

  Future<void> init() async {
    await _rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(minutes: 5),
      ),
    );
    await _rc.setDefaults(const {
      'enable_ai_optimizer': true,
      'seasonal_theme': 'tropical',
    });
    try {
      await _rc.fetchAndActivate();
    } catch (_) {
      // Uses defaults offline
    }
  }

  bool get isAiOptimizerEnabled => _rc.getBool('enable_ai_optimizer');
  String get seasonalTheme => _rc.getString('seasonal_theme');

  Color get primarySeedColor {
    switch (seasonalTheme.toLowerCase()) {
      case 'sunset':
        return Colors.deepOrange;
      case 'rainforest':
        return Colors.green.shade800;
      default:
        return Colors.teal;
    }
  }
}