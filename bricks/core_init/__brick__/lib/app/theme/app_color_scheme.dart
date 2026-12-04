import 'package:flutter/material.dart';

/// Placeholder colour scheme — a starting point, not a final visual identity.
///
/// This starter kit ships no design system and no opinion on your palette.
/// Replace the seed colour (or this whole function) freely; nothing else
/// in the app depends on these specific values.
///
/// Derive the whole scheme from one seed via [ColorScheme.fromSeed], as
/// below. Don't hand-assign a partial `ColorScheme` — that leaves half the
/// Material 3 roles on Flutter's defaults, and the mismatch only shows up
/// on the screens that happen to use those roles.
///
/// [seedColor] overrides the placeholder seed at runtime. Two downstream
/// apps needed this independently: one reads the partner's brand colour
/// from the registered device's data, the other from a remote-config
/// endpoint. Either way the whole scheme is still derived from one seed.
ColorScheme appColorScheme({required Brightness brightness, Color? seedColor}) {
  return ColorScheme.fromSeed(
    seedColor: seedColor ?? placeholderSeedColor,
    brightness: brightness,
  );
}

/// The kit's placeholder seed. Replace it with the project's brand colour.
const placeholderSeedColor = Colors.indigo;
