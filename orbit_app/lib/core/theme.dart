import 'package:material_ui/material_ui.dart';

/// Zentrale Stelle fuer das Aussehen der App.
/// Alle Farben und Stile werden hier geaendert, nicht in einzelnen Bildschirmen.
class OrbitTheme {
  // PLATZHALTER: Ersetze diese Farbe durch deine Markenfarbe.
  // Aus dieser einen Farbe berechnet Flutter ein passendes Farbschema.
  static const Color _seed = Color(0xFF6C5CE7);

  static const Color _darkBackground = Color(0xFF0B0B10);
  static const Color _lightBackground = Color(0xFFF7F7FB);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark ? _darkBackground : _lightBackground,
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF12121A) : Colors.white,
        indicatorColor: scheme.primary.withValues(alpha: 0.18),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
