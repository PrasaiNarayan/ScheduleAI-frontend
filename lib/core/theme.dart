import 'package:flutter/material.dart';

// ── Allergen colours ──────────────────────────────────────────────────────────
const Map<String, Color> allergenColors = {
  'A': Color(0xFFC8E6C9), // nuts   - green
  'B': Color(0xFFBBDEFB), // dairy  - blue
  'C': Color(0xFFFFE0B2), // gluten - orange
  'D': Color(0xFFE1BEE7), // soy    - purple
  'E': Color(0xFFFFF9C4), // egg    - yellow
  'F': Color(0xFFB2EBF2), // fish   - teal
};

const Map<String, Color> allergenTextColors = {
  'A': Color(0xFF1B5E20),
  'B': Color(0xFF0D47A1),
  'C': Color(0xFFBF360C),
  'D': Color(0xFF4A148C),
  'E': Color(0xFF827717),
  'F': Color(0xFF006064),
};

const Map<String, String> allergenNames = {
  'A': 'Nuts',
  'B': 'Dairy',
  'C': 'Gluten',
  'D': 'Soy',
  'E': 'Egg',
  'F': 'Fish',
};

Color allergenColor(String? code) =>
    allergenColors[code] ?? const Color(0xFFE0E0E0);

Color allergenText(String? code) =>
    allergenTextColors[code] ?? const Color(0xFF424242);

String allergenName(String? code) =>
    code != null && code.isNotEmpty ? '${allergenNames[code] ?? code} ($code)' : '—';

// ── Colour palette ────────────────────────────────────────────────────────────
class AppColors {
  static const background  = Color(0xFFF7F6F2); // warm cream
  static const surface     = Color(0xFFFFFFFF);
  static const surface2    = Color(0xFFF0EDE6);
  static const border      = Color(0xFFD8D5CC);
  static const borderDark  = Color(0xFF1C1C1A);
  static const text        = Color(0xFF1C1C1A);
  static const textDim     = Color(0xFF555550);
  static const textMuted   = Color(0xFF888880);
  static const accent      = Color(0xFFE8A020); // amber
  static const accentDim   = Color(0xFFFDEFC8);
  static const ok          = Color(0xFF166534);
  static const okBg        = Color(0xFFDCFCE7);
  static const warn        = Color(0xFF856404);
  static const warnBg      = Color(0xFFFFF3CD);
  static const err         = Color(0xFF991B1B);
  static const errBg       = Color(0xFFFEE2E2);
  static const info        = Color(0xFF0369A1);
  static const infoBg      = Color(0xFFE0F2FE);
  static const locked      = Color(0xFFE8A020);
  static const lockedBg    = Color(0xFFFDEFC8);
}

// ── Theme ─────────────────────────────────────────────────────────────────────
ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.light(
      primary:    AppColors.accent,
      onPrimary:  AppColors.borderDark,
      surface:    AppColors.surface,
      onSurface:  AppColors.text,
      outline:    AppColors.border,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.borderDark,
      foregroundColor: Color(0xFFF5F3EE),
      elevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Color(0xFFF5F3EE),
        letterSpacing: 0.05,
      ),
    ),
    cardTheme: CardTheme(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: AppColors.border, width: 0.5),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      labelStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.borderDark,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        textStyle: const TextStyle(
          fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.02,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textDim,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        textStyle: const TextStyle(fontSize: 13),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border, thickness: 0.5, space: 0,
    ),
    textTheme: const TextTheme(
      titleLarge:  TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.text),
      titleMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text),
      titleSmall:  TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.text),
      bodyLarge:   TextStyle(fontSize: 14, color: AppColors.text),
      bodyMedium:  TextStyle(fontSize: 13, color: AppColors.textDim),
      bodySmall:   TextStyle(fontSize: 11, color: AppColors.textMuted),
      labelLarge:  TextStyle(fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.08, color: AppColors.textMuted),
    ),
  );
}

// ── Text styles ───────────────────────────────────────────────────────────────
class AppText {
  static const mono = TextStyle(fontFamily: 'JetBrainsMono', fontSize: 12, color: AppColors.text);
  static const monoMuted = TextStyle(fontFamily: 'JetBrainsMono', fontSize: 11, color: AppColors.textMuted);
  static const caps = TextStyle(fontSize: 10, fontWeight: FontWeight.w600, letterSpacing: 0.08, color: AppColors.textMuted);
  static const sectionHead = TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.1, color: AppColors.textMuted);
}

// ── Status colours ────────────────────────────────────────────────────────────
Color planStatusColor(String status) {
  switch (status) {
    case 'solved':    return AppColors.ok;
    case 'partial':   return AppColors.warn;
    case 'failed':    return AppColors.err;
    case 'published': return AppColors.info;
    case 'archived':  return AppColors.textMuted;
    default:          return AppColors.textMuted;
  }
}

Color planStatusBg(String status) {
  switch (status) {
    case 'solved':    return AppColors.okBg;
    case 'partial':   return AppColors.warnBg;
    case 'failed':    return AppColors.errBg;
    case 'published': return AppColors.infoBg;
    default:          return AppColors.surface2;
  }
}

// Display label for status — 'published' shows as 'approved' in UI
String planStatusLabel(String status) {
  if (status == 'published') return 'approved';
  return status;
}