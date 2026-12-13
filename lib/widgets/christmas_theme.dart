import 'dart:math';

import 'package:flutter/material.dart';

/// Centralized Christmas / Holiday Edition palette and Material 3 ThemeData
/// for TropicaGuide.
///
/// Uses deep Evergreen, Cranberry Red, Warm Gold, and Crisp Snow surfaces
/// so every screen (S1-S6) inherits festive styling automatically while
/// maintaining strong contrast and readability.
class TropicaChristmasTheme {
  // Core holiday brand colors
  static const Color evergreen = Color(0xFF1B5E20); // Primary forest green
  static const Color pineDark = Color(0xFF0D3B14); // Deep pine header/accent
  static const Color cranberryRed = Color(0xFFB71C1C); // Festive red CTA/badge
  static const Color warmGold = Color(0xFFD4AF37); // Gold ornament highlight
  static const Color snowBackground = Color(0xFFFAF9F6); // Warm snow canvas
  static const Color frostCard = Color(0xFFFFFFFF); // Crisp card surface

  /// Builds the full Material 3 Christmas ThemeData used by MaterialApp.
  static ThemeData buildTheme() {
    final baseScheme = ColorScheme.fromSeed(
      seedColor: evergreen,
      primary: evergreen,
      secondary: cranberryRed,
      tertiary: warmGold,
      surface: snowBackground,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: snowBackground,

      // Festive Evergreen AppBar with crisp white text & gold bottom border
      appBarTheme: const AppBarTheme(
        backgroundColor: evergreen,
        foregroundColor: Colors.white,
        elevation: 2,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        iconTheme: IconThemeData(color: Colors.white),
      ),

      // Elevated buttons styled in Cranberry Red with white text
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: cranberryRed,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      // Outlined buttons with Evergreen borders
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: evergreen,
          side: const BorderSide(color: evergreen, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),

      // FloatingActionButton styled like a festive red & gold gift badge
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: cranberryRed,
        foregroundColor: Colors.white,
      ),

      // Cards accented with a subtle evergreen/gold border
      cardTheme: CardThemeData(
        color: frostCard,
        elevation: 1.5,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: evergreen.withValues(alpha: 0.22), width: 1),
        ),
      ),

      // Input fields with snowy fill and evergreen focus ring
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: evergreen.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: evergreen, width: 2),
        ),
      ),

      // Chips and seasonal badges
      chipTheme: ChipThemeData(
        backgroundColor: evergreen.withValues(alpha: 0.1),
        selectedColor: cranberryRed,
        labelStyle: const TextStyle(color: pineDark),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}

/// Reusable festive holiday banner displayed at the top of screens
/// (e.g., S1 Auth / Remote Config status & S2 Trips Dashboard).
class ChristmasHolidayBanner extends StatelessWidget {
  final String title;
  final String subtitle;

  const ChristmasHolidayBanner({
    super.key,
    this.title = '🎄 Holiday Edition • Winter Wonderland',
    this.subtitle =
        'Plan magical Christmas & New Year group getaways together!',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            TropicaChristmasTheme.pineDark,
            TropicaChristmasTheme.evergreen,
            TropicaChristmasTheme.cranberryRed,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TropicaChristmasTheme.warmGold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.ac_unit,
            color: TropicaChristmasTheme.warmGold,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.card_giftcard,
            color: TropicaChristmasTheme.warmGold,
            size: 22,
          ),
        ],
      ),
    );
  }
}

/// Lightweight, non-interactive snowfall overlay wrapped in [IgnorePointer]
/// so snowflakes gently drift across the UI without blocking any taps,
/// drag-and-drop gestures, or automated widget tests.
class SnowfallOverlay extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final int flakeCount;

  const SnowfallOverlay({
    super.key,
    required this.child,
    this.enabled = true,
    this.flakeCount = 28,
  });

  @override
  State<SnowfallOverlay> createState() => _SnowfallOverlayState();
}

class _SnowfallOverlayState extends State<SnowfallOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Snowflake> _flakes;

  @override
  void initState() {
    super.initState();
    final rng = Random(42);
    // Pre-generate deterministic snowflake positions, radii, and fall speeds
    _flakes = List.generate(widget.flakeCount, (_) {
      return _Snowflake(
        x: rng.nextDouble(),
        y: rng.nextDouble(),
        radius: 1.8 + rng.nextDouble() * 2.6,
        speed: 0.15 + rng.nextDouble() * 0.35,
        drift: (rng.nextDouble() - 0.5) * 0.08,
      );
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );

    if (widget.enabled) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return Stack(
      children: [
        widget.child,
        // IgnorePointer guarantees touches pass straight through to buttons/lists
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return CustomPaint(
                  painter: _SnowPainter(
                    flakes: _flakes,
                    progress: _controller.value,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _Snowflake {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double drift;

  const _Snowflake({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.drift,
  });
}

class _SnowPainter extends CustomPainter {
  final List<_Snowflake> flakes;
  final double progress;

  _SnowPainter({required this.flakes, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFB3E5FC).withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    for (final flake in flakes) {
      final dy = ((flake.y + progress * (1 + flake.speed)) % 1.0) * size.height;
      final dx =
          ((flake.x + sin(progress * 2 * pi + flake.y * 6) * flake.drift) %
              1.0) *
          size.width;
      canvas.drawCircle(Offset(dx, dy), flake.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
