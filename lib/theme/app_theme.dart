import 'package:flutter/material.dart';

/// Mode de thème courant (clair / sombre), écouté par MaterialApp.
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(
  ThemeMode.light,
);

class AppTheme {
  AppTheme._();

  static const Color seedColor = Color(0xFF1B8A3C);
  static const Color deep = Color(0xFF07402A);
  static const Color mint = Color(0xFF35D08A);

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deep, seedColor],
  );

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final radius = BorderRadius.circular(18);
    final shape = RoundedRectangleBorder(borderRadius: radius);
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: c, width: w),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF071610) : const Color(0xFFF1F8F4),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final p in TargetPlatform.values) p: const _Depth3D(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: deep,
        foregroundColor: Colors.white,
        centerTitle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 8,
        shadowColor: seedColor.withValues(alpha: 0.25),
        shape: shape,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: border(scheme.outlineVariant),
        enabledBorder: border(scheme.outlineVariant),
        focusedBorder: border(scheme.primary, 2),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(88, 54),
          elevation: 6,
          shadowColor: seedColor,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          shape: shape,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: seedColor,
        foregroundColor: Colors.white,
        elevation: 10,
      ),
      listTileTheme: ListTileThemeData(shape: shape),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: shape,
      ),
    );
  }
}

/// Transition entre les pages : la nouvelle page pivote en profondeur.
class _Depth3D extends PageTransitionsBuilder {
  const _Depth3D();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: curve,
      child: child,
      builder: (context, child) {
        final rest = 1 - curve.value;
        return Opacity(
          opacity: curve.value.clamp(0.0, 1.0),
          child: Transform(
            alignment: Alignment.centerRight,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(-0.35 * rest),
            child: child,
          ),
        );
      },
    );
  }
}
