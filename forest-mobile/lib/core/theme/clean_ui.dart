import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Jenis ilustrasi header vector "Clean".
enum CleanHeroKind { landscape, login, profile, map, plain }

/// Header dengan ilustrasi vector (matahari, bukit, pohon pinus) yang
/// dipakai di seluruh layar. Tanpa garis tepi tebal, hanya bidang warna.
class CleanHero extends StatelessWidget {
  const CleanHero({
    super.key,
    this.kind = CleanHeroKind.plain,
    this.height = 132,
    this.title,
    this.subtitle,
    this.showBack = false,
    this.trailing,
    this.centerContent,
    this.titleSize = 22,
  });

  final CleanHeroKind kind;
  final double height;
  final String? title;
  final String? subtitle;
  final bool showBack;
  final List<Widget>? trailing;
  final Widget? centerContent;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: SizedBox(
        width: double.infinity,
        height: height + top,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _CleanHeroPainter(kind: kind, palette: p, topInset: top),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 10, 20, 16),
              child: centerContent != null
                  ? Center(child: centerContent)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 36,
                          child: Row(
                            children: [
                              if (showBack)
                                IconButton(
                                  tooltip: 'Kembali',
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  color: p.heroText,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 36,
                                    height: 36,
                                  ),
                                  splashRadius: 20,
                                ),
                              const Spacer(),
                              ...?trailing,
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (title != null)
                          Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.heroText,
                              fontSize: titleSize,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                              height: 1.15,
                            ),
                          ),
                        if (subtitle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: p.heroSub,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CleanHeroPainter extends CustomPainter {
  _CleanHeroPainter({
    required this.kind,
    required this.palette,
    required this.topInset,
  });

  final CleanHeroKind kind;
  final AppPalette palette;
  final double topInset;

  @override
  void paint(Canvas canvas, Size size) {
    final p = palette;
    final w = size.width;
    final h = size.height;
    final scale = w / 390.0;
    double sx(double v) => v * scale;
    double sy(double v) => v * scale;

    canvas.drawRect(Offset.zero & size, Paint()..color = p.heroSky);

    final login = kind == CleanHeroKind.login;
    final profile = kind == CleanHeroKind.profile;
    final compact = !login && !profile && (h - topInset) <= sy(140);
    // Pada header ringkas matahari digeser ke kiri dari aksi kanan agar teks
    // (judul, tombol kanan) tidak pernah tertimpa matahari.
    final sunX = sx(
      login
          ? 300
          : profile
          ? 316
          : compact
          ? 246
          : 306,
    );
    final sunY =
        topInset +
        sy(
          login
              ? 88
              : profile
              ? 54
              : 42,
        );
    final sunR = sy(login ? 42 : 28);

    canvas.drawCircle(
      Offset(sunX, sunY),
      sunR * 1.2,
      Paint()..color = p.heroSun.withValues(alpha: 0.14),
    );
    canvas.drawCircle(
      Offset(sunX, sunY),
      sunR,
      Paint()..color = p.heroSun.withValues(alpha: 0.92),
    );

    // Bukit jauh.
    final farHill = Path()
      ..moveTo(0, h - sy(40))
      ..cubicTo(sx(80), h - sy(76), sx(170), h - sy(80), sx(250), h - sy(56))
      ..cubicTo(sx(310), h - sy(40), sx(355), h - sy(46), sx(390), h - sy(62))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(farHill, Paint()..color = p.heroHill1);

    // Pinus belakang.
    if (login) {
      _pine(canvas, sx(72), h - sy(18), sy(62), sx(42), p.heroTree1);
      _pine(canvas, sx(322), h - sy(16), sy(54), sx(36), p.heroTree1);
    } else if (profile) {
      _pine(canvas, sx(52), h - sy(20), sy(56), sx(38), p.heroTree1);
      _pine(canvas, sx(340), h - sy(18), sy(48), sx(32), p.heroTree1);
    } else if (compact) {
      _pine(canvas, sx(290), h - sy(14), sy(36), sx(28), p.heroTree1);
    } else {
      _pine(canvas, sx(296), h - sy(16), sy(46), sx(32), p.heroTree1);
    }

    // Bukit dekat.
    final nearHill = Path()
      ..moveTo(0, h - sy(22))
      ..cubicTo(sx(100), h - sy(40), sx(200), h - sy(34), sx(290), h - sy(24))
      ..cubicTo(sx(335), h - sy(19), sx(365), h - sy(18), sx(390), h - sy(22))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(nearHill, Paint()..color = p.heroHill2);

    // Pinus depan.
    if (login) {
      _pine(canvas, sx(44), h - sy(4), sy(70), sx(48), p.heroTree2);
      _pine(canvas, sx(96), h - sy(4), sy(46), sx(32), p.heroTree2);
      _pine(canvas, sx(348), h - sy(4), sy(60), sx(42), p.heroTree2);
    } else if (profile) {
      _pine(canvas, sx(38), h - sy(4), sy(62), sx(44), p.heroTree2);
      _pine(canvas, sx(356), h - sy(4), sy(52), sx(36), p.heroTree2);
    } else if (compact) {
      _pine(canvas, sx(320), h - sy(4), sy(42), sx(32), p.heroTree2);
      _pine(canvas, sx(356), h - sy(4), sy(36), sx(28), p.heroTree2);
    } else {
      _pine(canvas, sx(316), h - sy(4), sy(52), sx(38), p.heroTree2);
      _pine(canvas, sx(356), h - sy(4), sy(44), sx(32), p.heroTree2);
    }
  }

  void _pine(
    Canvas canvas,
    double x,
    double baseY,
    double ph,
    double pw,
    Color color,
  ) {
    canvas.drawPath(_pinePath(x, baseY, ph, pw), Paint()..color = color);
  }

  Path _pinePath(double x, double baseY, double ph, double pw) {
    double px(double dx) => x - pw / 2 + dx * pw;
    double py(double dy) => baseY - ph + dy * ph;
    return Path()
      ..moveTo(px(0.5), py(0))
      ..lineTo(px(0.78), py(0.34))
      ..lineTo(px(0.62), py(0.34))
      ..lineTo(px(0.9), py(0.66))
      ..lineTo(px(0.7), py(0.66))
      ..lineTo(px(1), py(1))
      ..lineTo(px(0), py(1))
      ..lineTo(px(0.3), py(0.66))
      ..lineTo(px(0.1), py(0.66))
      ..lineTo(px(0.38), py(0.34))
      ..lineTo(px(0.22), py(0.34))
      ..close();
  }

  @override
  bool shouldRepaint(covariant _CleanHeroPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.palette != palette ||
      oldDelegate.topInset != topInset;
}

/// Jam tertutup logo pinus untuk hero login & splash.
class CleanLogoTile extends StatelessWidget {
  const CleanLogoTile({super.key, this.size = 64, this.radius = 18});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.sep),
      ),
      child: CustomPaint(painter: _LogoTilePainter(color: p.brandText)),
    );
  }
}

class _LogoTilePainter extends CustomPainter {
  _LogoTilePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pw = w * 0.42;
    final ph = h * 0.62;
    final x = w * 0.5;
    final baseY = h * 0.82;
    double px(double dx) => x - pw / 2 + dx * pw;
    double py(double dy) => baseY - ph + dy * ph;
    final path = Path()
      ..moveTo(px(0.5), py(0))
      ..lineTo(px(0.78), py(0.34))
      ..lineTo(px(0.62), py(0.34))
      ..lineTo(px(0.9), py(0.66))
      ..lineTo(px(0.7), py(0.66))
      ..lineTo(px(1), py(1))
      ..lineTo(px(0), py(1))
      ..lineTo(px(0.3), py(0.66))
      ..lineTo(px(0.1), py(0.66))
      ..lineTo(px(0.38), py(0.34))
      ..lineTo(px(0.22), py(0.34))
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _LogoTilePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Navigasi bawah 4 item: Beranda, Lapor, Tugas, Profil.
enum CleanTab { home, report, dispatch, profile }

/// Floating island nav: pil 60 px menggantung dengan margin 20 px, pil lembut
/// di belakang tab aktif. Ranger lapangan punya 4 tab (Beranda, Lapor, Tugas,
/// Profil); operator & admin 3 tab (tanpa Lapor).
class CleanBottomNav extends StatelessWidget {
  const CleanBottomNav({
    super.key,
    required this.active,
    required this.onTap,
    required this.role,
    this.taskBadge = 0,
  });

  final CleanTab? active;
  final ValueChanged<CleanTab> onTap;
  final String role;
  final int taskBadge;

  bool get _isFieldRanger => role != 'operator' && role != 'admin';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = <Widget>[
      Expanded(
        child: _item(
          context,
          CleanTab.home,
          'Beranda',
          Icons.home_outlined,
          Icons.home_rounded,
        ),
      ),
      if (_isFieldRanger)
        Expanded(
          child: _item(
            context,
            CleanTab.report,
            'Lapor',
            Icons.post_add_outlined,
            Icons.post_add_rounded,
          ),
        ),
      Expanded(
        child: _item(
          context,
          CleanTab.dispatch,
          'Tugas',
          Icons.assignment_outlined,
          Icons.assignment_rounded,
          badge: taskBadge,
        ),
      ),
      Expanded(
        child: _item(
          context,
          CleanTab.profile,
          'Profil',
          Icons.person_outline_rounded,
          Icons.person_rounded,
        ),
      ),
    ];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: p.sep),
            boxShadow: [
              if (!p.isDark)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.07),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
            ],
          ),
          child: SizedBox(height: 60, child: Row(children: items)),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    CleanTab tab,
    String label,
    IconData icon,
    IconData activeIcon, {
    int badge = 0,
  }) {
    final p = context.palette;
    final isActive = active == tab;
    final color = isActive ? p.brandText : p.navInactive;
    Widget iconWidget = Icon(
      isActive ? activeIcon : icon,
      size: 22,
      color: color,
    );
    if (badge > 0) {
      iconWidget = Badge(
        isLabelVisible: true,
        label: Text('$badge'),
        backgroundColor: p.critFill,
        textColor: Colors.white,
        child: iconWidget,
      );
    }
    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onTap(tab),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: isActive ? p.brandSoft : Colors.transparent,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(height: 26, child: Center(child: iconWidget)),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: color,
                      fontSize: 10.5,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Label grup kecil huruf kapital dengan tracking +6%.
class GroupLabel extends StatelessWidget {
  const GroupLabel(
    this.label, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(4, 12, 4, 8),
  });

  final String label;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: padding,
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: p.labelColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.66,
        ),
      ),
    );
  }
}

/// Pil status lembut (latar solid, teks berwarna) yang konsisten.
class SoftBadge extends StatelessWidget {
  const SoftBadge({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar inisial nama di header (mis. "AP" untuk Andi Putra).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.size = 34});

  final String name;
  final double size;

  static String initialsOf(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first
          .substring(0, math.min(2, parts.first.length))
          .toUpperCase();
    }
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: p.surface,
        shape: BoxShape.circle,
        border: Border.all(color: p.sep),
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: p.brandText,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
