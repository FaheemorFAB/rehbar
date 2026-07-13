import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ── Kash Green Design Tokens ─────────────────────────────────────────────────

class RColors {
  // Dark palette
  static const bgMidnight = Color(0xFF080D08);
  static const bgSurface  = Color(0xFF0F1610);
  static const bgElevated = Color(0xFF162016);
  static const bgCard     = Color(0xFF1A271A);

  // Accent
  static const emerald    = Color(0xFF22C55E);
  static const emeraldDim = Color(0xFF16A34A);
  static const amber      = Color(0xFFF59E0B);
  static const amberDim   = Color(0xFFD97706);
  static const cyan       = Color(0xFF06B6D4);
  static const red        = Color(0xFFEF4444);
  static const purple     = Color(0xFF8B5CF6);

  // Text
  static const textPrimary = Color(0xFFF0FAF3);
  static const textMuted   = Color(0xFF6B7F6E);
  static const textFaint   = Color(0xFF374A39);

  // Borders
  static const borderSubtle = Color(0xFF1C2C1E);
  static const borderMid    = Color(0xFF253727);

  // Light palette mirrors
  static const lightBg       = Color(0xFFF5FDF6);
  static const lightSurface  = Color(0xFFFFFFFF);
  static const lightCard     = Color(0xFFF0F9F1);
  static const lightBorder   = Color(0xFFD1E9D4);
  static const lightTextPrimary = Color(0xFF0F1610);
  static const lightTextMuted   = Color(0xFF5A7A5C);
}

// ── ThemeData Factories ───────────────────────────────────────────────────────

class RTheme {
  static ThemeData dark() {
    return ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: RColors.bgMidnight,
      colorScheme: const ColorScheme.dark(
        primary:   RColors.emerald,
        secondary: RColors.amber,
        surface:   RColors.bgSurface,
        onPrimary: Colors.black,
        onSurface: RColors.textPrimary,
        error:     RColors.red,
      ),
      textTheme: _buildTextTheme(RColors.textPrimary, RColors.textMuted),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: RColors.textPrimary,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: RColors.bgCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: RColors.borderSubtle, width: 1),
        ),
      ),
      dividerColor: RColors.borderSubtle,
      iconTheme: const IconThemeData(color: RColors.textMuted),
      chipTheme: ChipThemeData(
        backgroundColor: RColors.bgElevated,
        selectedColor: Color(0x3322C55E),
        labelStyle: GoogleFonts.dmSans(color: RColors.textPrimary, fontSize: 12),
        side: const BorderSide(color: RColors.borderMid),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RColors.bgElevated,
        hintStyle: GoogleFonts.dmSans(color: RColors.textMuted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RColors.borderMid),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RColors.emerald, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: RColors.bgCard,
        contentTextStyle: GoogleFonts.dmSans(color: RColors.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static ThemeData light() {
    return ThemeData(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: RColors.lightBg,
      colorScheme: const ColorScheme.light(
        primary:   RColors.emeraldDim,
        secondary: RColors.amberDim,
        surface:   RColors.lightSurface,
        onPrimary: Colors.white,
        onSurface: RColors.lightTextPrimary,
        error:     RColors.red,
      ),
      textTheme: _buildTextTheme(RColors.lightTextPrimary, RColors.lightTextMuted),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: RColors.lightTextPrimary,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: RColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: RColors.lightBorder, width: 1),
        ),
      ),
      dividerColor: RColors.lightBorder,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RColors.lightCard,
        hintStyle: GoogleFonts.dmSans(color: RColors.lightTextMuted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: RColors.emeraldDim, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color muted) {
    return TextTheme(
      displayLarge:   GoogleFonts.dmSans(fontSize: 57, fontWeight: FontWeight.w700, color: primary, letterSpacing: -1.5),
      displayMedium:  GoogleFonts.dmSans(fontSize: 45, fontWeight: FontWeight.w700, color: primary, letterSpacing: -1.0),
      displaySmall:   GoogleFonts.dmSans(fontSize: 36, fontWeight: FontWeight.w600, color: primary, letterSpacing: -0.5),
      headlineLarge:  GoogleFonts.dmSans(fontSize: 32, fontWeight: FontWeight.w700, color: primary, letterSpacing: -0.5),
      headlineMedium: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w600, color: primary, letterSpacing: -0.3),
      headlineSmall:  GoogleFonts.dmSans(fontSize: 24, fontWeight: FontWeight.w600, color: primary),
      titleLarge:     GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w600, color: primary),
      titleMedium:    GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w600, color: primary),
      titleSmall:     GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
      bodyLarge:      GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w400, color: primary),
      bodyMedium:     GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w400, color: primary, height: 1.5),
      bodySmall:      GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w400, color: muted),
      labelLarge:     GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600, color: primary),
      labelMedium:    GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: primary),
      labelSmall:     GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w500, color: muted, letterSpacing: 0.5),
    );
  }
}

// ── Shared UI Widgets ─────────────────────────────────────────────────────────

class RCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final VoidCallback? onTap;
  final double radius;
  final bool glowing;

  const RCard({
    super.key,
    required this.child,
    this.padding,
    this.color,
    this.onTap,
    this.radius = 16,
    this.glowing = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = color ?? (isDark ? RColors.bgCard : RColors.lightSurface);
    final borderColor = isDark ? RColors.borderSubtle : RColors.lightBorder;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding ?? const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: glowing ? [
            BoxShadow(color: RColors.emerald.withValues(alpha: 0.12), blurRadius: 20, spreadRadius: 2),
          ] : null,
        ),
        child: child,
      ),
    );
  }
}

class RStatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;
  final bool pulsing;

  const RStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.pulsing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pulsing) _PulsingDot(color: color),
          if (icon != null && !pulsing) Icon(icon, size: 11, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (_, __) => Container(
      width: 7, height: 7,
      margin: const EdgeInsets.only(right: 5),
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: _anim.value),
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: widget.color.withValues(alpha: _anim.value * 0.6), blurRadius: 4, spreadRadius: 1)],
      ),
    ),
  );

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
}
