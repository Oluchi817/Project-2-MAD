import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';

class RemoteConfigService {
  RemoteConfigService._();
  static final RemoteConfigService instance = RemoteConfigService._();
  factory RemoteConfigService() => instance;

  final FirebaseRemoteConfig _rc = FirebaseRemoteConfig.instance;

  Future<void> init() async {
    await _rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: Duration.zero,
      ),
    );
    await _rc.setDefaults(const {
      'enable_ai_optimizer': true,
      'seasonal_theme': 'Tropical Summer',
      'primary_seed_hex': '#008080',
    });
    await _rc.fetchAndActivate();
  }

  Future<void> initAndFetch() => init();

  bool get isAiOptimizerEnabled => _rc.getBool('enable_ai_optimizer');
  String get seasonalTheme => _rc.getString('seasonal_theme');

  Color get primarySeedColor {
    final hex = _rc.getString('primary_seed_hex').replaceFirst('#', '');
    final value = int.tryParse('FF$hex', radix: 16);
    return value != null ? Color(value) : Colors.teal;
  }
}
