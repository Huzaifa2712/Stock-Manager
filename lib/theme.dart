import 'package:flutter/material.dart';

import 'models.dart';

const kPrimary = Color(0xFF1E8A56);
const kPrimaryDark = Color(0xFF145A39);
const kBg = Color(0xFFF3F5F4);
const kInk = Color(0xFF1B2620);
const kMuted = Color(0xFF6B7A72);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kPrimary);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    cardTheme: const CardThemeData(color: Colors.white, elevation: 0, margin: EdgeInsets.zero),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
    pageTransitionsTheme: PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
    }),
  );
}

/// Colors for each section, based on its name.
({Color bg, Color accent, IconData icon}) sectionStyle(String name) {
  final n = name.toLowerCase();
  if (n.contains('groc') || n.contains('kiryana')) {
    return (bg: const Color(0xFFE3F6EA), accent: kPrimary, icon: Icons.shopping_basket_rounded);
  }
  if (n.contains('med') || n.contains('dawa')) {
    return (bg: const Color(0xFFE4EFFD), accent: const Color(0xFF2378D8), icon: Icons.medication_rounded);
  }
  if (n.contains('clean') || n.contains('safai')) {
    return (bg: const Color(0xFFE2F4F7), accent: const Color(0xFF128AA0), icon: Icons.cleaning_services_rounded);
  }
  return (bg: const Color(0xFFF0EAFB), accent: const Color(0xFF7C4DD6), icon: Icons.category_rounded);
}

Color statusColor(StockStatus s) {
  switch (s) {
    case StockStatus.out:
      return const Color(0xFFD93A2F);
    case StockStatus.expired:
      return const Color(0xFFD9530D);
    case StockStatus.low:
      return const Color(0xFFD98A0D);
    case StockStatus.expiring:
      return const Color(0xFF7C4DD6);
    case StockStatus.ok:
      return kPrimary;
  }
}

String statusLabel(StockStatus s) {
  switch (s) {
    case StockStatus.out:
      return 'Out';
    case StockStatus.expired:
      return 'Expired';
    case StockStatus.low:
      return 'Low';
    case StockStatus.expiring:
      return 'Expiring';
    case StockStatus.ok:
      return 'In stock';
  }
}
