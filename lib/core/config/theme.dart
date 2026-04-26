import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart'; // Assurez-vous que ce fichier existe

// --- EXTENSION POUR LA SIGNATURE VENDEUR ---
class AppThemeExtension extends ThemeExtension<AppThemeExtension> {
  final Color? sellerSignature;
  final Color? sellerBackground;

  const AppThemeExtension({
    required this.sellerSignature,
    required this.sellerBackground,
  });

  // Helper pour un accès rapide dans les widgets
  static AppThemeExtension of(BuildContext context) {
    return Theme.of(context).extension<AppThemeExtension>()!;
  }

  @override
  AppThemeExtension copyWith({Color? sellerSignature, Color? sellerBackground}) {
    return AppThemeExtension(
      sellerSignature: sellerSignature ?? this.sellerSignature,
      sellerBackground: sellerBackground ?? this.sellerBackground,
    );
  }

  @override
  AppThemeExtension lerp(ThemeExtension<AppThemeExtension>? other, double t) {
    if (other is! AppThemeExtension) return this;
    return AppThemeExtension(
      sellerSignature: Color.lerp(sellerSignature, other.sellerSignature, t),
      sellerBackground: Color.lerp(sellerBackground, other.sellerBackground, t),
    );
  }
}

class AppTheme {
  // --- THÈME CLAIR ---
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.background,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      
      extensions: <ThemeExtension<dynamic>>[
        const AppThemeExtension(
          sellerSignature: Colors.orangeAccent,
          sellerBackground: Color(0xFFFFF9F2),
        ),
      ],

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
        iconTheme: IconThemeData(color: AppColors.textPrimary),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),

      textTheme: const TextTheme(
        displayLarge: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: AppColors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: AppColors.textPrimary, fontSize: 16),
        bodyMedium: TextStyle(color: AppColors.textSecondary, fontSize: 14),
      ),

      elevatedButtonTheme: _elevatedButtonTheme(AppColors.primary, Colors.white),
      inputDecorationTheme: _inputTheme(AppColors.border, AppColors.primary, Colors.white),
    );
  }

  // --- THÈME SOMBRE ---
  static ThemeData get darkTheme {
    const Color darkSurface = Color(0xFF1A1A1A);
    const Color darkBg = Color(0xFF121212);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.primary, 
      scaffoldBackgroundColor: darkBg,
      splashFactory: InkSparkle.splashFactory,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: darkSurface,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSurface: Colors.white,
      ),

      extensions: <ThemeExtension<dynamic>>[
        const AppThemeExtension(
          sellerSignature: Colors.orangeAccent,
          sellerBackground: Color(0xFF1E1A15),
        ),
      ],

      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        iconTheme: IconThemeData(color: Colors.white),
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),

      textTheme: const TextTheme(
        displayLarge: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: Colors.white70, fontSize: 16),
        bodyMedium: TextStyle(color: Colors.white54, fontSize: 14),
      ),

      elevatedButtonTheme: _elevatedButtonTheme(AppColors.primary, Colors.white),
      inputDecorationTheme: _inputTheme(Colors.white12, AppColors.primary, Colors.white10),
    );
  }

  static ElevatedButtonThemeData _elevatedButtonTheme(Color bg, Color fg) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: bg, foregroundColor: fg,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      ),
    );
  }

  static InputDecorationTheme _inputTheme(Color borderColor, Color focusColor, Color fill) {
    return InputDecorationTheme(
      filled: true, fillColor: fill,
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: focusColor, width: 2)),
    );
  }
}