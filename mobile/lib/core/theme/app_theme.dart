import 'package:flutter/material.dart';
import '../accessibility/accessibility_controller.dart';

/// Elderly-first accessible theme supporting High Contrast & Reduce Motion.
class AppTheme {
  static ThemeData build(AccessibilityController accessibility) {
    final hc = accessibility.highContrast;
    final colorScheme = hc
        ? const ColorScheme.dark(
            primary: Color(0xFFFFD60A),
            onPrimary: Colors.black,
            secondary: Color(0xFF38BDF8),
            onSecondary: Colors.black,
            surface: Color(0xFF0A0A0A),
            onSurface: Colors.white,
            error: Color(0xFFFF6B6B),
          )
        : ColorScheme.fromSeed(
            seedColor: const Color(0xFF14539A),
            brightness: Brightness.light,
            surface: const Color(0xFFF8FAFC),
          );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: hc ? Colors.black : const Color(0xFFF4F7FB),
      pageTransitionsTheme: accessibility.reduceMotion
          ? const PageTransitionsTheme(
              builders: {
                TargetPlatform.android: _NoAnimationTransitionsBuilder(),
                TargetPlatform.iOS: _NoAnimationTransitionsBuilder(),
                TargetPlatform.windows: _NoAnimationTransitionsBuilder(),
                TargetPlatform.linux: _NoAnimationTransitionsBuilder(),
              },
            )
          : const PageTransitionsTheme(),
      cardTheme: CardThemeData(
        color: hc ? const Color(0xFF141414) : Colors.white,
        elevation: hc ? 0 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: hc ? const Color(0xFFFFD60A) : const Color(0xFFCBD5E1),
            width: hc ? 2.5 : 1.2,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(88, 58),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        bodyLarge: TextStyle(fontSize: 19, height: 1.4),
        bodyMedium: TextStyle(fontSize: 16, height: 1.35),
      ),
    );
  }
}

class _NoAnimationTransitionsBuilder extends PageTransitionsBuilder {
  const _NoAnimationTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}
