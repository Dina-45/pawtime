import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF161B33);
  static const lime = Color(0xFFDCF05A);
  static const background = Color(0xFFF3F4F8);
  static const peach = Color(0xFFF9D2BE);
  static const blue = Color(0xFFC9D8FA);
  static const green = Color(0xFFC8EBD6);

  // Secondary text: readable in light AND dark mode
  static const muted = Color(0xFF7A7F8C);

  // Dark mode palette
  static const darkBackground = Color(0xFF0E1222);
  static const darkCard = Color(0xFF1B2138);
  static const darkChip = Color(0xFF272E4A);
  static const darkText = Color(0xFFE8EAF2);

  // ---- Colors that depend on the current theme ----
  // Used as AppColors.card(context) etc. Light mode looks exactly as before.

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  /// Background of cards, input fields, bottom sheets
  static Color card(BuildContext context) =>
      isDark(context) ? darkCard : Colors.white;

  /// Main text on cards
  static Color text(BuildContext context) =>
      isDark(context) ? darkText : navy;

  /// Small tags inside cards (e.g. "Energy: High")
  static Color chip(BuildContext context) =>
      isDark(context) ? darkChip : background;

  /// Main buttons and selected items: navy in light, lime in dark
  static Color accent(BuildContext context) =>
      isDark(context) ? lime : navy;

  /// Background of a disabled button (e.g. "Save" before a photo is taken)
  static Color disabled(BuildContext context) =>
      isDark(context) ? darkChip : const Color(0xFFE0E0E0);

  /// Text/icons on top of [accent]
  static Color onAccent(BuildContext context) =>
      isDark(context) ? navy : lime;
}
