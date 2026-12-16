import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'widgets/fx.dart';

/// Brand colours – change these to match the client's logo.
class Brand {
  static const navy = Color(0xFF17090B); // near-black with a red tint (logo black), used in hero areas
  static const primary = Color(0xFFC8161F); // A1 Blowers logo red
  static const accent = Color(0xFFFF6A3D); // warm coral, makes the red gradient glow
  static const gold = Color(0xFFF5B942); // small premium highlights
  static const ink = Color(0xFF1A1A1A); // main text
  static const muted = Color(0xFF6F6A6B); // secondary text
  static const line = Color(0xFFEFE8E8);
  static const bg = Color(0xFFF8F5F5);
  static const hot = Color(0xFFEF4444);
  static const warm = Color(0xFFF59E0B);
  static const cold = Color(0xFF3B82F6);

  /// Brand gradient for buttons, icons and small accents.
  static const gradient = LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Deep gradient for headers and hero cards.
  static const hero = LinearGradient(
    colors: [navy, Color(0xFF5A0A12), primary],
    stops: [0, 0.55, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // One light shadow only: several large blurred shadows are what made scrolling feel slow.
  static List<BoxShadow> shadow([Color c = const Color(0xFF2A1215)]) => [
        BoxShadow(color: c.withValues(alpha: 0.07), blurRadius: 16, offset: const Offset(0, 6)),
      ];

  static Color rating(String? r) => switch (r) {
        'hot' => hot,
        'warm' => warm,
        'cold' => cold,
        _ => muted,
      };
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.primary,
    primary: Brand.primary,
    secondary: Brand.accent,
    surface: Colors.white,
    onSurface: Brand.ink,
  );
  final radius = BorderRadius.circular(16);
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: GoogleFonts.plusJakartaSans().fontFamily);
  final text = base.textTheme.apply(bodyColor: Brand.ink, displayColor: Brand.ink);
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: Brand.bg,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: Brand.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      foregroundColor: Brand.ink,
      titleTextStyle: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.w800, color: Brand.ink, letterSpacing: -0.4),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Brand.line)),
    ),
    dividerTheme: const DividerThemeData(color: Brand.line, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: Brand.line)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: Brand.line)),
      focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: const BorderSide(color: Brand.primary, width: 1.6)),
      prefixIconColor: Brand.muted,
      labelStyle: const TextStyle(color: Brand.muted),
      hintStyle: const TextStyle(color: Brand.muted),
    ),
    // NOTE: minimumSize must have a finite width, otherwise buttons inside a Row crash.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: GoogleFonts.plusJakartaSans(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.w800, color: Brand.ink),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
    popupMenuTheme: PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: const Color(0x332A1215),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Brand.primary.withValues(alpha: 0.12),
      selectedIconTheme: const IconThemeData(color: Brand.primary),
      unselectedIconTheme: const IconThemeData(color: Brand.muted),
      selectedLabelTextStyle: const TextStyle(color: Brand.primary, fontWeight: FontWeight.w700),
      unselectedLabelTextStyle: const TextStyle(color: Brand.muted, fontWeight: FontWeight.w500),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      side: const BorderSide(color: Brand.line),
      backgroundColor: Colors.white,
      labelStyle: const TextStyle(fontWeight: FontWeight.w600, color: Brand.ink),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Brand.primary : null),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.ink,
      shape: RoundedRectangleBorder(borderRadius: radius),
    ),
  );
}

/// White rounded card with a soft shadow (no hard border). Tappable when [onTap] is set.
class PremiumCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;
  const PremiumCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.radius = 22});

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white),
        boxShadow: Brand.shadow(),
      ),
      child: child,
    );
    return onTap == null ? card : Pressable(onTap: onTap, pressedScale: 0.975, child: card);
  }
}

/// Section card with a title, used across screens.
class SectionCard extends StatelessWidget {
  final String? title;
  final IconData? icon;
  final List<Widget> children;
  final EdgeInsets padding;
  const SectionCard({super.key, this.title, this.icon, required this.children, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) => PremiumCard(
        padding: padding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null) ...[
            Row(children: [
              if (icon != null) ...[IconBadge(icon: icon!, size: 34), const SizedBox(width: 10)],
              Text(title!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Brand.ink)),
            ]),
            const SizedBox(height: 16),
          ],
          ...children,
        ]),
      );
}

/// Small rounded square with a tinted icon.
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  final bool solid;
  const IconBadge({super.key, required this.icon, this.color = Brand.primary, this.size = 42, this.solid = false});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: solid ? null : color.withValues(alpha: 0.10),
          gradient: solid ? LinearGradient(colors: [color, Color.lerp(color, Colors.white, 0.25)!]) : null,
          borderRadius: BorderRadius.circular(size * 0.32),
        ),
        child: Icon(icon, color: solid ? Colors.white : color, size: size * 0.52),
      );
}

/// Deep blue gradient panel with soft glowing circles in the background.
class HeroPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final BorderRadius borderRadius;
  final bool animated;
  const HeroPanel({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.borderRadius = const BorderRadius.all(Radius.circular(26)), this.animated = true});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          gradient: Brand.hero,
          borderRadius: borderRadius,
          boxShadow: [BoxShadow(color: Brand.navy.withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Stack(children: [
            if (animated) const Positioned.fill(child: AuroraBackground()) else ...[
              const Positioned(top: -70, right: -50, child: _Glow(size: 220, color: Brand.accent, alpha: 0.35)),
              const Positioned(bottom: -90, left: -60, child: _Glow(size: 240, color: Color(0xFF8E0E1C), alpha: 0.30)),
            ],
            Padding(padding: padding, child: child),
          ]),
        ),
      );
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;
  final double alpha;
  const _Glow({required this.size, required this.color, required this.alpha});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)]),
        ),
      );
}

/// Frosted see-through box for use on top of [HeroPanel].
class GlassBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final double radius;
  const GlassBox({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.radius = 18});
  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          colors: [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0.06)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: child,
    );
    return onTap == null ? box : Pressable(onTap: onTap, pressedScale: 0.97, child: box);
  }
}

/// Full-width gradient button.
class GradientButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final double height;
  const GradientButton({super.key, required this.onPressed, required this.child, this.height = 56});
  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onPressed == null ? 0.6 : 1,
        child: Pressable(
          onTap: onPressed,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Brand.primary.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 8))],
            ),
            child: Shine(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                decoration: const BoxDecoration(gradient: Brand.gradient),
                alignment: Alignment.center,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                  child: IconTheme.merge(data: const IconThemeData(color: Colors.white), child: child),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Title + small subtitle used at the top of a section.
class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.subtitle, this.trailing});
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Brand.ink, letterSpacing: -0.3)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: const TextStyle(fontSize: 13, color: Brand.muted)),
            ],
          ]),
        ),
        if (trailing != null) trailing!,
      ]);
}

/// Friendly empty-state message.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  const EmptyState({super.key, required this.icon, required this.title, this.message});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
        child: Column(children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [Brand.primary.withValues(alpha: 0.12), Brand.accent.withValues(alpha: 0.12)]),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 38, color: Brand.primary),
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(message!, textAlign: TextAlign.center, style: const TextStyle(color: Brand.muted)),
          ],
        ]),
      );
}

/// Centers content and limits width on tablets / desktop web.
class MaxWidth extends StatelessWidget {
  final double width;
  final Widget child;
  const MaxWidth({super.key, this.width = 560, required this.child});
  @override
  Widget build(BuildContext context) =>
      Center(heightFactor: 1, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: width), child: child));
}

String initials(String? s) {
  final parts = (s ?? '').trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(p[0])).toList();
  if (parts.isEmpty) return '?';
  return (parts.first[0] + (parts.length > 1 ? parts[1][0] : '')).toUpperCase();
}
