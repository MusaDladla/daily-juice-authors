import 'package:flutter/material.dart';

import '../template/template_spec.dart';

/// The colour and icon of each part of a Daily Juice, used everywhere that
/// part appears (form section, focus preview, progress). One calm accent
/// for all parts; the icons tell them apart. Green, amber and red are left
/// for meaning (done / near the limit / problem).
class SectionStyle {
  const SectionStyle(this.color, this.icon);

  final Color color;
  final IconData icon;

  /// Deep teal: the single editing accent.
  static const accent = Brand.teal;

  static const title = SectionStyle(accent, Icons.title);
  static const date = SectionStyle(accent, Icons.event_outlined);
  static const scripture = SectionStyle(accent, Icons.menu_book_outlined);
  static const message = SectionStyle(accent, Icons.notes);
  static const furtherStudy = SectionStyle(accent, Icons.bookmarks_outlined);

  /// In form order.
  static const all = [title, date, scripture, message, furtherStudy];
}

/// App colours: deep teal headers and coral for the one main action on
/// each screen, around the grey Daily Juice template itself.
class Brand {
  Brand._();

  /// Headers, selected states and the editing accent.
  static const teal = Color(0xFF0F5F5A);

  /// Teal text on [tealSoft].
  static const tealDark = Color(0xFF0B4A46);

  /// Tints: chips, the filter switch, empty progress.
  static const tealSoft = Color(0xFFD9EEEA);

  /// The one main action on a screen (with [ink] text).
  static const coral = Color(0xFFFF9A76);

  /// Card and field outlines.
  static const line = Color(0xFFDDE8E6);

  static const charcoal = Color(0xFF3D3D39);
  static const ink = Color(0xFF1C1C1A);
  static const background = Color(0xFFF2F6F5);
  static const stripe = Color(0xFFE1DFE0);
  static const muted = Color(0xFF5F6664);
  static const warning = Color(0xFFB54708);
  static const error = Color(0xFFB42318);
  static const ok = Color(0xFF2E7D32);

  static const condensed = TemplateSpec.condensed;

  /// The coral main-action button style (dark text, for contrast).
  static ButtonStyle mainAction({double height = 56}) => FilledButton.styleFrom(
    backgroundColor: coral,
    foregroundColor: ink,
    disabledBackgroundColor: coral.withValues(alpha: 0.5),
    minimumSize: Size(64, height),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: heading(20).copyWith(letterSpacing: 1.2),
  );

  static TextStyle heading(double size, {Color color = ink}) => TextStyle(
    fontFamily: condensed,
    fontWeight: FontWeight.w700,
    fontSize: size,
    letterSpacing: 0.5,
    color: color,
    height: 1.1,
  );

  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: teal,
      primary: teal,
      onPrimary: Colors.white,
      secondaryContainer: tealSoft,
      onSecondaryContainer: tealDark,
      surface: Colors.white,
      error: error,
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    return base.copyWith(
      scaffoldBackgroundColor: background,
      appBarTheme: AppBarTheme(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: heading(24, color: Colors.white),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: line),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFAFBFB),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFCFDAD8)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: teal, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: heading(
            20,
            color: Colors.white,
          ).copyWith(letterSpacing: 1.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: teal,
          backgroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: teal, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: heading(17).copyWith(letterSpacing: 0.8),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Two-way switch in a teal header ("WRITE" / "SEE THE PAGE").
class BandTabs extends StatelessWidget implements PreferredSizeWidget {
  const BandTabs({super.key, required this.controller, required this.tabs});

  final TabController controller;
  final List<Widget> tabs;

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
    child: Container(
      height: 44,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0x33000000),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: controller,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
        ),
        dividerColor: Colors.transparent,
        labelColor: Brand.tealDark,
        unselectedLabelColor: Colors.white,
        labelStyle: Brand.heading(17).copyWith(letterSpacing: 0.8),
        unselectedLabelStyle: Brand.heading(17).copyWith(letterSpacing: 0.8),
        splashBorderRadius: BorderRadius.circular(9),
        tabs: tabs,
      ),
    ),
  );
}
