import 'package:flutter/material.dart';

/// Palet warna MOVA — FINAL mengikuti UI Naomi (`app_theme.dart`).
///
/// Revisi V3: palet earthy (cream/olive/kuning/charcoal) DIGANTI oleh palet
/// Naomi — nuansa biru lembut, lavender, dan taupe hangat. Nama lama tetap
/// disediakan sebagai alias yang dipetakan ke palet Naomi, supaya seluruh layar
/// lama ikut berganti warna tanpa harus ditulis ulang satu per satu.
class MovaColors {
  const MovaColors._();

  // --- Palet Naomi (kanonik) -------------------------------------------------
  static const Color background = Color(0xFFFBF8F3);
  static const Color backgroundAlt = Color(0xFFF8F5EE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF2F5FA);
  static const Color border = Color(0xFFE6EAF2);

  static const Color textPrimary = Color(0xFF2C4257);
  static const Color textHeading = Color(0xFF334E68);
  static const Color textSecondary = Color(0xFF7A828A);
  static const Color textFaint = Color(0xFFA7AEB5);

  static const Color ringSoft = Color(0xFFDCE8F8);
  static const Color ringStrong = Color(0xFF7DA7D9);
  static const Color lavender = Color(0xFFC3B8D8);
  static const Color lavenderDeep = Color(0xFFA89CC8);

  static const Color cta = Color(0xFF826E65);
  static const Color ctaDark = Color(0xFF7A665D);

  static const Color good = Color(0xFF4CAF7D);
  static const Color goodSurface = Color(0xFFE6F5EC);
  static const Color warning = Color(0xFFE99D62);
  static const Color warningSurface = Color(0xFFFFF4EC);

  static const Color white = Color(0xFFFFFFFF);
  static const Color info = ringStrong;

  // --- Alias kompatibilitas (layar lama memakai nama earthy) -----------------
  // Semua dipetakan ke palet Naomi di atas.
  static const Color cream = background;
  static const Color charcoal = textPrimary;
  static const Color olive = ringStrong;
  static const Color oliveDark = lavenderDeep;
  static const Color yellow = cta;
  static const Color yellowDark = warning;
  static const Color alert = warning;
  static const Color alertBg = warningSurface;
  static const Color warn = warning;
  static const Color warnBg = warningSurface;
  static const Color goodBg = goodSurface;
  static const Color textMuted = textSecondary;
  static const Color divider = border;
}

/// Ukuran/radius standar mengikuti UI Naomi.
class MovaSizes {
  const MovaSizes._();

  static const double cardRadius = 22;
  static const double pillRadius = 999;
  static const double screenPadding = 20;
  static const double cardPadding = 16;
  static const double gap = 14;
}
