import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_color_utilities/material_color_utilities.dart';

import 'sensus_tokens.dart';

class SystemCorePalettes {
  final TonalPalette primary;
  final TonalPalette secondary;
  final TonalPalette tertiary;
  final TonalPalette neutral;
  final TonalPalette neutralVariant;

  const SystemCorePalettes({
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.neutral,
    required this.neutralVariant,
  });
}

class SystemDynamicColorService {
  static const MethodChannel _channel = MethodChannel(
    'io.material.plugins/dynamic_color',
  );

  static Future<SystemCorePalettes?> getCorePalettes() async {
    try {
      final List<dynamic>? result = await _channel.invokeMethod<List<dynamic>>(
        'getCorePalette',
      );
      if (result == null || result.length < 65) return null;

      final ints = result.cast<int>();
      final primary = TonalPalette.fromList(ints.sublist(0, 13));
      final secondary = TonalPalette.fromList(ints.sublist(13, 26));
      final tertiary = TonalPalette.fromList(ints.sublist(26, 39));
      final neutral = TonalPalette.fromList(ints.sublist(39, 52));
      final neutralVariant = TonalPalette.fromList(ints.sublist(52, 65));

      return SystemCorePalettes(
        primary: primary,
        secondary: secondary,
        tertiary: tertiary,
        neutral: neutral,
        neutralVariant: neutralVariant,
      );
    } catch (error) {
      debugPrint('Dynamic color unavailable: $error');
      return null;
    }
  }

  static ColorScheme createScheme(
    SystemCorePalettes palettes,
    Brightness brightness,
  ) {
    final isDark = brightness == Brightness.dark;
    final primaryHct = Hct.fromInt(palettes.primary.get(40));

    final scheme = DynamicScheme(
      sourceColorHct: primaryHct,
      variant: Variant.tonalSpot,
      isDark: isDark,
      contrastLevel: SensusOpacity.transparent,
      primaryPalette: palettes.primary,
      secondaryPalette: palettes.secondary,
      tertiaryPalette: palettes.tertiary,
      neutralPalette: palettes.neutral,
      neutralVariantPalette: palettes.neutralVariant,
    );

    return ColorScheme(
      brightness: brightness,
      primary: Color(scheme.primary),
      onPrimary: Color(scheme.onPrimary),
      primaryContainer: Color(scheme.primaryContainer),
      onPrimaryContainer: Color(scheme.onPrimaryContainer),
      secondary: Color(scheme.secondary),
      onSecondary: Color(scheme.onSecondary),
      secondaryContainer: Color(scheme.secondaryContainer),
      onSecondaryContainer: Color(scheme.onSecondaryContainer),
      tertiary: Color(scheme.tertiary),
      onTertiary: Color(scheme.onTertiary),
      tertiaryContainer: Color(scheme.tertiaryContainer),
      onTertiaryContainer: Color(scheme.onTertiaryContainer),
      error: Color(scheme.error),
      onError: Color(scheme.onError),
      errorContainer: Color(scheme.errorContainer),
      onErrorContainer: Color(scheme.onErrorContainer),
      surface: Color(scheme.surface),
      onSurface: Color(scheme.onSurface),
      surfaceContainerLowest: Color(scheme.surfaceContainerLowest),
      surfaceContainerLow: Color(scheme.surfaceContainerLow),
      surfaceContainer: Color(scheme.surfaceContainer),
      surfaceContainerHigh: Color(scheme.surfaceContainerHigh),
      surfaceContainerHighest: Color(scheme.surfaceContainerHighest),
      onSurfaceVariant: Color(scheme.onSurfaceVariant),
      outline: Color(scheme.outline),
      outlineVariant: Color(scheme.outlineVariant),
      shadow: Color(scheme.shadow),
      scrim: Color(scheme.scrim),
      inverseSurface: Color(scheme.inverseSurface),
      onInverseSurface: Color(scheme.inverseOnSurface),
      inversePrimary: Color(scheme.inversePrimary),
    );
  }
}
