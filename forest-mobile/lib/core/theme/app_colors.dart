import 'package:flutter/material.dart';

/// Palet warna "Clean" untuk tema terang dan gelap The Forest Watch.
///
/// Nilai diambil dari token desain Clean (Light & Dark) di `figma-plugin`.
/// Tema Material menyematkan salah satu instance ini sebagai [ThemeExtension]
/// sehingga widget cukup memakai `context.palette`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.isDark,
    required this.pageBg,
    required this.surface,
    required this.surfaceAlt,
    required this.text,
    required this.secondary,
    required this.tertiary,
    required this.sep,
    required this.brand,
    required this.brandText,
    required this.brandSoft,
    required this.brandDeep,
    required this.onBrand,
    required this.critText,
    required this.critFill,
    required this.critSoft,
    required this.warnText,
    required this.warnFill,
    required this.warnSoft,
    required this.warnOn,
    required this.infoText,
    required this.infoFill,
    required this.infoSoft,
    required this.okText,
    required this.okFill,
    required this.okSoft,
    required this.heroSky,
    required this.heroHill1,
    required this.heroHill2,
    required this.heroTree1,
    required this.heroTree2,
    required this.heroSun,
    required this.heroRing,
    required this.heroText,
    required this.heroSub,
    required this.navBg,
    required this.navInactive,
    required this.labelColor,
  });

  final bool isDark;

  // Permukaan & teks.
  final Color pageBg;
  final Color surface;
  final Color surfaceAlt;
  final Color text;
  final Color secondary;
  final Color tertiary;
  final Color sep;

  // Aksen hijau hutan.
  final Color brand;
  final Color brandText;
  final Color brandSoft;
  final Color brandDeep;
  final Color onBrand;

  // Status.
  final Color critText;
  final Color critFill;
  final Color critSoft;
  final Color warnText;
  final Color warnFill;
  final Color warnSoft;
  final Color warnOn;
  final Color infoText;
  final Color infoFill;
  final Color infoSoft;
  final Color okText;
  final Color okFill;
  final Color okSoft;

  // Header ilustrasi vector.
  final Color heroSky;
  final Color heroHill1;
  final Color heroHill2;
  final Color heroTree1;
  final Color heroTree2;
  final Color heroSun;
  final Color heroRing;
  final Color heroText;
  final Color heroSub;

  // Navigasi & label.
  final Color navBg;
  final Color navInactive;
  final Color labelColor;

  static const AppPalette light = AppPalette(
    isDark: false,
    pageBg: Color(0xFFEDEFEA),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF0F2EE),
    text: Color(0xFF141A16),
    secondary: Color(0xFF5E6A61),
    tertiary: Color(0xFF8B958D),
    sep: Color(0xFFE4E8E2),
    brand: Color(0xFF1C6B3C),
    brandText: Color(0xFF1C6B3C),
    brandSoft: Color(0xFFE8F2EB),
    brandDeep: Color(0xFF124A29),
    onBrand: Color(0xFFFFFFFF),
    critText: Color(0xFFA3221B),
    critFill: Color(0xFFB3261E),
    critSoft: Color(0xFFFBEAE8),
    warnText: Color(0xFF8A5A00),
    warnFill: Color(0xFFC58A1A),
    warnSoft: Color(0xFFFCF3E2),
    warnOn: Color(0xFF231A00),
    infoText: Color(0xFF1F5FA8),
    infoFill: Color(0xFF1F5FA8),
    infoSoft: Color(0xFFEAF1FA),
    okText: Color(0xFF1C6B3C),
    okFill: Color(0xFF1C6B3C),
    okSoft: Color(0xFFE8F2EB),
    heroSky: Color(0xFFE4EFE6),
    heroHill1: Color(0xFFD2E6D8),
    heroHill2: Color(0xFFB9DAC4),
    heroTree1: Color(0xFF6AA37F),
    heroTree2: Color(0xFF3F7C55),
    heroSun: Color(0xFFE7B84E),
    heroRing: Color(0xFF7FB391),
    heroText: Color(0xFF12241A),
    heroSub: Color(0xFF456153),
    navBg: Color(0xFFF7F8F5),
    navInactive: Color(0xFF8B958D),
    labelColor: Color(0xFF6A746C),
  );

  static const AppPalette dark = AppPalette(
    isDark: true,
    pageBg: Color(0xFF080A09),
    surface: Color(0xFF151B17),
    surfaceAlt: Color(0xFF1C2420),
    text: Color(0xFFF3F6F3),
    secondary: Color(0xFFA3AEA6),
    tertiary: Color(0xFF77837B),
    sep: Color(0xFF242E28),
    brand: Color(0xFF8BE0A8),
    brandText: Color(0xFF8BE0A8),
    brandSoft: Color(0xFF14271B),
    brandDeep: Color(0xFF0B1F13),
    onBrand: Color(0xFF0B1F13),
    critText: Color(0xFFF2A09A),
    critFill: Color(0xFFC0392F),
    critSoft: Color(0xFF2A1512),
    warnText: Color(0xFFEAC46B),
    warnFill: Color(0xFFD9A441),
    warnSoft: Color(0xFF2A2110),
    warnOn: Color(0xFF231A00),
    infoText: Color(0xFF8CB8F0),
    infoFill: Color(0xFF2F6DB5),
    infoSoft: Color(0xFF132030),
    okText: Color(0xFF8BE0A8),
    okFill: Color(0xFF2E8B57),
    okSoft: Color(0xFF14271B),
    heroSky: Color(0xFF0F1D15),
    heroHill1: Color(0xFF15281D),
    heroHill2: Color(0xFF1B3325),
    heroTree1: Color(0xFF2C5A3F),
    heroTree2: Color(0xFF3A7051),
    heroSun: Color(0xFFD9C98B),
    heroRing: Color(0xFF5E8E6F),
    heroText: Color(0xFFF3F6F3),
    heroSub: Color(0xFFA9BBAF),
    navBg: Color(0xFF0D1110),
    navInactive: Color(0xFF77837B),
    labelColor: Color(0xFF8C978F),
  );

  @override
  AppPalette copyWith({
    bool? isDark,
    Color? pageBg,
    Color? surface,
    Color? surfaceAlt,
    Color? text,
    Color? secondary,
    Color? tertiary,
    Color? sep,
    Color? brand,
    Color? brandText,
    Color? brandSoft,
    Color? brandDeep,
    Color? onBrand,
    Color? critText,
    Color? critFill,
    Color? critSoft,
    Color? warnText,
    Color? warnFill,
    Color? warnSoft,
    Color? warnOn,
    Color? infoText,
    Color? infoFill,
    Color? infoSoft,
    Color? okText,
    Color? okFill,
    Color? okSoft,
    Color? heroSky,
    Color? heroHill1,
    Color? heroHill2,
    Color? heroTree1,
    Color? heroTree2,
    Color? heroSun,
    Color? heroRing,
    Color? heroText,
    Color? heroSub,
    Color? navBg,
    Color? navInactive,
    Color? labelColor,
  }) {
    return AppPalette(
      isDark: isDark ?? this.isDark,
      pageBg: pageBg ?? this.pageBg,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      text: text ?? this.text,
      secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary,
      sep: sep ?? this.sep,
      brand: brand ?? this.brand,
      brandText: brandText ?? this.brandText,
      brandSoft: brandSoft ?? this.brandSoft,
      brandDeep: brandDeep ?? this.brandDeep,
      onBrand: onBrand ?? this.onBrand,
      critText: critText ?? this.critText,
      critFill: critFill ?? this.critFill,
      critSoft: critSoft ?? this.critSoft,
      warnText: warnText ?? this.warnText,
      warnFill: warnFill ?? this.warnFill,
      warnSoft: warnSoft ?? this.warnSoft,
      warnOn: warnOn ?? this.warnOn,
      infoText: infoText ?? this.infoText,
      infoFill: infoFill ?? this.infoFill,
      infoSoft: infoSoft ?? this.infoSoft,
      okText: okText ?? this.okText,
      okFill: okFill ?? this.okFill,
      okSoft: okSoft ?? this.okSoft,
      heroSky: heroSky ?? this.heroSky,
      heroHill1: heroHill1 ?? this.heroHill1,
      heroHill2: heroHill2 ?? this.heroHill2,
      heroTree1: heroTree1 ?? this.heroTree1,
      heroTree2: heroTree2 ?? this.heroTree2,
      heroSun: heroSun ?? this.heroSun,
      heroRing: heroRing ?? this.heroRing,
      heroText: heroText ?? this.heroText,
      heroSub: heroSub ?? this.heroSub,
      navBg: navBg ?? this.navBg,
      navInactive: navInactive ?? this.navInactive,
      labelColor: labelColor ?? this.labelColor,
    );
  }

  @override
  AppPalette lerp(covariant ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return AppPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      pageBg: mix(pageBg, other.pageBg),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      text: mix(text, other.text),
      secondary: mix(secondary, other.secondary),
      tertiary: mix(tertiary, other.tertiary),
      sep: mix(sep, other.sep),
      brand: mix(brand, other.brand),
      brandText: mix(brandText, other.brandText),
      brandSoft: mix(brandSoft, other.brandSoft),
      brandDeep: mix(brandDeep, other.brandDeep),
      onBrand: mix(onBrand, other.onBrand),
      critText: mix(critText, other.critText),
      critFill: mix(critFill, other.critFill),
      critSoft: mix(critSoft, other.critSoft),
      warnText: mix(warnText, other.warnText),
      warnFill: mix(warnFill, other.warnFill),
      warnSoft: mix(warnSoft, other.warnSoft),
      warnOn: mix(warnOn, other.warnOn),
      infoText: mix(infoText, other.infoText),
      infoFill: mix(infoFill, other.infoFill),
      infoSoft: mix(infoSoft, other.infoSoft),
      okText: mix(okText, other.okText),
      okFill: mix(okFill, other.okFill),
      okSoft: mix(okSoft, other.okSoft),
      heroSky: mix(heroSky, other.heroSky),
      heroHill1: mix(heroHill1, other.heroHill1),
      heroHill2: mix(heroHill2, other.heroHill2),
      heroTree1: mix(heroTree1, other.heroTree1),
      heroTree2: mix(heroTree2, other.heroTree2),
      heroSun: mix(heroSun, other.heroSun),
      heroRing: mix(heroRing, other.heroRing),
      heroText: mix(heroText, other.heroText),
      heroSub: mix(heroSub, other.heroSub),
      navBg: mix(navBg, other.navBg),
      navInactive: mix(navInactive, other.navInactive),
      labelColor: mix(labelColor, other.labelColor),
    );
  }
}

/// Akses palet aktif dari [BuildContext]; jatuh ke palet terang bila tema
/// belum memasang [AppPalette] (mis. widget test dengan `MaterialApp` polos).
extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
