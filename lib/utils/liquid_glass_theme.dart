import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:kazumi/utils/constants.dart';
import 'package:kazumi/utils/storage.dart';

const Color kazumiDreamSeedColor = Color(0xFF8EA7FF);

class LiquidGlassTokens {
  static const double cardRadius = 30;
  static const double panelRadius = 34;
  static const double shellRadius = 38;
  static const double controlRadius = 24;
  static const double borderWidth = 0.8;
  static const double shellBlur = 38;
  static const double panelBlur = 26;
  static const double overlayBlur = 28;
  static const double controlBlur = 16;
  static const double shellPadding = 12;

  static BorderRadius radius(double value) => BorderRadius.circular(value);
}

enum LiquidGlassDepth { shell, panel, overlay, control }

ThemeData buildKazumiLiquidTheme({
  required Brightness brightness,
  String? fontFamily,
  Color? seedColor,
  ColorScheme? baseScheme,
  bool oledEnhance = false,
}) {
  final bool isLight = brightness == Brightness.light;
  final ColorScheme scheme = baseScheme ??
      ColorScheme.fromSeed(
        seedColor: seedColor ?? kazumiDreamSeedColor,
        brightness: brightness,
      );

  final Color background = isLight
      ? const Color(0xFFF6F4FF)
      : (oledEnhance ? Colors.black : const Color(0xFF101725));
  final Color glass = isLight
      ? const Color(0xFFFDFBFF).withValues(alpha: 0.62)
      : const Color(0xFF1A2234).withValues(alpha: 0.68);
  final Color glassStrong = isLight
      ? const Color(0xFFFFFFFF).withValues(alpha: 0.76)
      : const Color(0xFF222C42).withValues(alpha: 0.76);
  final Color outline = scheme.outlineVariant.withValues(
    alpha: isLight ? 0.22 : 0.2,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    brightness: brightness,
    colorScheme: scheme.copyWith(
      surface: glassStrong,
      surfaceContainer: glass,
      surfaceContainerLow: glass,
      surfaceContainerLowest: glassStrong,
      surfaceContainerHigh: glassStrong,
      surfaceContainerHighest: glassStrong,
      outlineVariant: outline,
    ),
    scaffoldBackgroundColor: background,
    canvasColor: Colors.transparent,
    progressIndicatorTheme: progressIndicatorTheme2024,
    sliderTheme: sliderTheme2024,
    pageTransitionsTheme: pageTransitionsTheme2024,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: glass,
      surfaceTintColor: Colors.transparent,
      shadowColor: scheme.primary.withValues(alpha: isLight ? 0.12 : 0.24),
      shape: RoundedRectangleBorder(
        borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.cardRadius),
        side: BorderSide(
          color: outline,
          width: LiquidGlassTokens.borderWidth,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: glassStrong,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.panelRadius),
        side: BorderSide(
          color: outline,
          width: LiquidGlassTokens.borderWidth,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: glassStrong,
      modalBackgroundColor: glassStrong,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(LiquidGlassTokens.panelRadius),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.transparent,
      shadowColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primary.withValues(alpha: isLight ? 0.16 : 0.24),
      labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: Colors.transparent,
      indicatorColor: scheme.primary.withValues(alpha: isLight ? 0.16 : 0.24),
      selectedIconTheme: IconThemeData(color: scheme.primary),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      selectedLabelTextStyle: TextStyle(
        fontWeight: FontWeight.w700,
        color: scheme.primary,
      ),
      unselectedLabelTextStyle: TextStyle(
        fontWeight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: isLight ? 3 : 1,
        backgroundColor: scheme.primary.withValues(
          alpha: isLight ? 0.92 : 0.88,
        ),
        foregroundColor: scheme.onPrimary,
        shadowColor: scheme.primary.withValues(alpha: isLight ? 0.24 : 0.3),
        shape: RoundedRectangleBorder(
          borderRadius: LiquidGlassTokens.radius(
            LiquidGlassTokens.controlRadius,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: isLight ? 2 : 1,
      hoverElevation: 0,
      focusElevation: 0,
      highlightElevation: 0,
      backgroundColor: glassStrong,
      foregroundColor: scheme.onSurface,
      splashColor: scheme.primary.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.controlRadius),
        side: BorderSide(
          color: outline,
          width: LiquidGlassTokens.borderWidth,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: glassStrong,
      selectedColor: scheme.primary.withValues(alpha: isLight ? 0.2 : 0.28),
      secondarySelectedColor: scheme.primary.withValues(
        alpha: isLight ? 0.2 : 0.28,
      ),
      disabledColor: glass,
      surfaceTintColor: Colors.transparent,
      side: BorderSide(color: outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: TextStyle(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: TextStyle(
        color: scheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      brightness: brightness,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: glassStrong,
      hintStyle: TextStyle(
        color: scheme.onSurfaceVariant.withValues(alpha: 0.9),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.controlRadius),
        borderSide: BorderSide(
          color: outline,
          width: LiquidGlassTokens.borderWidth,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.controlRadius),
        borderSide: BorderSide(
          color: outline,
          width: LiquidGlassTokens.borderWidth,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: LiquidGlassTokens.radius(LiquidGlassTokens.controlRadius),
        borderSide: BorderSide(
          color: scheme.primary.withValues(alpha: isLight ? 0.7 : 0.82),
          width: 1.4,
        ),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: outline.withValues(alpha: isLight ? 0.64 : 0.84),
    ),
  );
}

class LiquidGlassBackground extends StatelessWidget {
  final Widget child;

  const LiquidGlassBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Color topColor =
        isLight ? const Color(0xFFFFF3FA) : const Color(0xFF12192A);
    final Color bottomColor =
        isLight ? const Color(0xFFE7F2FF) : const Color(0xFF15111F);
    final Color midColor =
        isLight ? const Color(0xFFF0F3FF) : const Color(0xFF111B2D);
    final String backgroundImagePath = (GStorage.setting.get(
              SettingBoxKey.customBackgroundImagePath,
              defaultValue: '',
            ) ??
            '') as String;
    final File? backgroundFile =
        backgroundImagePath.isNotEmpty ? File(backgroundImagePath) : null;
    final bool hasCustomBackground =
        backgroundFile != null && backgroundFile.existsSync();

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, midColor, bottomColor],
          stops: const [0.0, 0.48, 1.0],
        ),
        image: hasCustomBackground
            ? DecorationImage(
                image: FileImage(backgroundFile),
                fit: BoxFit.cover,
                opacity: isLight ? 0.34 : 0.22,
                colorFilter: ColorFilter.mode(
                  (isLight
                          ? const Color(0xFFF9F2FF)
                          : const Color(0xFF0F1524))
                      .withValues(alpha: isLight ? 0.18 : 0.32),
                  BlendMode.srcATop,
                ),
              )
            : null,
      ),
      child: Stack(
        children: [
          if (hasCustomBackground)
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        topColor.withValues(alpha: isLight ? 0.72 : 0.78),
                        midColor.withValues(alpha: isLight ? 0.64 : 0.72),
                        bottomColor.withValues(alpha: isLight ? 0.76 : 0.82),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ),
            ),
          const Positioned.fill(
            child: IgnorePointer(child: _LiquidAtmosphere()),
          ),
          child,
        ],
      ),
    );
  }
}

class LiquidGlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color? tintColor;
  final double blurSigma;
  final LiquidGlassDepth depth;

  const LiquidGlassPanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(LiquidGlassTokens.panelRadius),
    ),
    this.tintColor,
    this.blurSigma = -1,
    this.depth = LiquidGlassDepth.panel,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    final Color blush =
        isLight ? const Color(0xFFFFE2F0) : const Color(0xFF4A2B46);
    final Color sky =
        isLight ? const Color(0xFFDCEBFF) : const Color(0xFF243B5D);
    final Color lilac =
        isLight ? const Color(0xFFECE4FF) : const Color(0xFF312B52);
    final double effectiveBlur = blurSigma >= 0
        ? blurSigma
        : switch (depth) {
            LiquidGlassDepth.shell => LiquidGlassTokens.shellBlur,
            LiquidGlassDepth.panel => LiquidGlassTokens.panelBlur,
            LiquidGlassDepth.overlay => LiquidGlassTokens.overlayBlur,
            LiquidGlassDepth.control => LiquidGlassTokens.controlBlur,
          };
    final double baseAlpha = switch (depth) {
      LiquidGlassDepth.shell => isLight ? 0.54 : 0.66,
      LiquidGlassDepth.panel => isLight ? 0.62 : 0.72,
      LiquidGlassDepth.overlay => isLight ? 0.7 : 0.78,
      LiquidGlassDepth.control => isLight ? 0.82 : 0.84,
    };
    final Color fill = tintColor ??
        Theme.of(context).colorScheme.surfaceContainerLow.withValues(
              alpha: baseAlpha,
            );
    final double tintStrength = switch (depth) {
      LiquidGlassDepth.shell => isLight ? 0.26 : 0.16,
      LiquidGlassDepth.panel => isLight ? 0.22 : 0.14,
      LiquidGlassDepth.overlay => isLight ? 0.3 : 0.18,
      LiquidGlassDepth.control => isLight ? 0.14 : 0.08,
    };
    final Color gradientStart = Color.alphaBlend(
      blush.withValues(alpha: tintStrength),
      fill,
    );
    final Color gradientMid = Color.alphaBlend(
      sky.withValues(alpha: tintStrength + 0.04),
      fill,
    );
    final Color gradientEnd = Color.alphaBlend(
      lilac.withValues(alpha: tintStrength),
      fill,
    );
    final double strokeAlpha = switch (depth) {
      LiquidGlassDepth.shell => isLight ? 0.18 : 0.16,
      LiquidGlassDepth.panel => isLight ? 0.2 : 0.18,
      LiquidGlassDepth.overlay => isLight ? 0.24 : 0.22,
      LiquidGlassDepth.control => isLight ? 0.28 : 0.24,
    };
    final Color stroke = Color.alphaBlend(
      Colors.white.withValues(alpha: isLight ? 0.5 : 0.08),
      Theme.of(context)
          .colorScheme
          .outlineVariant
          .withValues(alpha: strokeAlpha),
    );
    final double highlightAlpha = switch (depth) {
      LiquidGlassDepth.shell => isLight ? 0.42 : 0.08,
      LiquidGlassDepth.panel => isLight ? 0.48 : 0.1,
      LiquidGlassDepth.overlay => isLight ? 0.56 : 0.14,
      LiquidGlassDepth.control => isLight ? 0.38 : 0.12,
    };
    final Color highlight = Colors.white.withValues(alpha: highlightAlpha);
    final double shimmerAlpha = switch (depth) {
      LiquidGlassDepth.shell => isLight ? 0.05 : 0.08,
      LiquidGlassDepth.panel => isLight ? 0.08 : 0.1,
      LiquidGlassDepth.overlay => isLight ? 0.12 : 0.12,
      LiquidGlassDepth.control => isLight ? 0.06 : 0.08,
    };
    final Color shimmer = Theme.of(context).colorScheme.primary.withValues(
          alpha: shimmerAlpha,
        );
    final double shadowAlpha = switch (depth) {
      LiquidGlassDepth.shell => isLight ? 0.08 : 0.18,
      LiquidGlassDepth.panel => isLight ? 0.07 : 0.16,
      LiquidGlassDepth.overlay => isLight ? 0.09 : 0.22,
      LiquidGlassDepth.control => isLight ? 0.05 : 0.14,
    };
    final double shadowBlur = switch (depth) {
      LiquidGlassDepth.shell => 34,
      LiquidGlassDepth.panel => 28,
      LiquidGlassDepth.overlay => 24,
      LiquidGlassDepth.control => 16,
    };
    final Offset shadowOffset = switch (depth) {
      LiquidGlassDepth.shell => const Offset(0, 18),
      LiquidGlassDepth.panel => const Offset(0, 16),
      LiquidGlassDepth.overlay => const Offset(0, 12),
      LiquidGlassDepth.control => const Offset(0, 8),
    };

    return ClipRRect(
      borderRadius: borderRadius,
      clipBehavior: Clip.antiAlias,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: effectiveBlur,
          sigmaY: effectiveBlur,
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                gradientStart,
                gradientMid.withValues(
                  alpha: gradientMid.a *
                      switch (depth) {
                        LiquidGlassDepth.shell => 0.96,
                        LiquidGlassDepth.panel => 0.94,
                        LiquidGlassDepth.overlay => 0.92,
                        LiquidGlassDepth.control => 0.98,
                      },
                ),
                gradientEnd.withValues(
                  alpha: gradientEnd.a *
                      switch (depth) {
                        LiquidGlassDepth.shell => isLight ? 0.9 : 0.92,
                        LiquidGlassDepth.panel => isLight ? 0.88 : 0.9,
                        LiquidGlassDepth.overlay => isLight ? 0.84 : 0.88,
                        LiquidGlassDepth.control => isLight ? 0.96 : 0.98,
                      },
                ),
              ],
              stops: const [0.0, 0.42, 1.0],
            ),
            borderRadius: borderRadius,
            border: Border.all(
              color: stroke,
              width: LiquidGlassTokens.borderWidth,
            ),
            boxShadow: [
              if (isLight)
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.72),
                  blurRadius: 22,
                  offset: const Offset(-8, -8),
                  spreadRadius: -8,
                ),
              BoxShadow(
                color:
                    sky.withValues(alpha: isLight ? shadowAlpha * 0.7 : 0.06),
                blurRadius: shadowBlur + 8,
                offset: const Offset(6, 10),
                spreadRadius: -8,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: shadowAlpha),
                blurRadius: shadowBlur,
                offset: shadowOffset,
                spreadRadius: -10,
              ),
              BoxShadow(
                color: shimmer,
                blurRadius: 20,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  highlight,
                  blush.withValues(alpha: isLight ? 0.1 : 0.04),
                  Colors.white.withValues(alpha: isLight ? 0.08 : 0.03),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.16, 0.34, 0.62],
              ),
            ),
            child: Padding(
              padding: padding,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidAtmosphere extends StatelessWidget {
  const _LiquidAtmosphere();

  @override
  Widget build(BuildContext context) {
    final bool isLight = Theme.of(context).brightness == Brightness.light;
    return Stack(
      children: [
        _AtmosphereOrb(
          alignment: const Alignment(-1.05, -1.05),
          size: 380,
          color: isLight ? const Color(0xFFFFCFE4) : const Color(0xFF4B2C45),
        ),
        _AtmosphereOrb(
          alignment: const Alignment(1.1, -0.9),
          size: 320,
          color: isLight ? const Color(0xFFD7E7FF) : const Color(0xFF27425E),
        ),
        _AtmosphereOrb(
          alignment: const Alignment(0.3, -0.2),
          size: 240,
          color: isLight ? const Color(0xFFE9E1FF) : const Color(0xFF37305C),
        ),
        _AtmosphereOrb(
          alignment: const Alignment(0.9, 1.0),
          size: 300,
          color: isLight ? const Color(0xFFEAF7FF) : const Color(0xFF1C3449),
        ),
      ],
    );
  }
}

class _AtmosphereOrb extends StatelessWidget {
  final Alignment alignment;
  final double size;
  final Color color;

  const _AtmosphereOrb({
    required this.alignment,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                color.withValues(alpha: 0.34),
                color.withValues(alpha: 0.0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
