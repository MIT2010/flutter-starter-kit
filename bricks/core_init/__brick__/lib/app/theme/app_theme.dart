import 'package:flutter/material.dart';

import 'app_color_scheme.dart';
import 'app_spacing.dart';

/// Wires the placeholder [ColorScheme] and the [AppSpacing] scale into a
/// [ThemeData]. The colour scheme is a replaceable placeholder; the
/// spacing scale is a valueless mechanism. See the files in this
/// directory and `docs/decisions/ADR-0013-spacing-scaffold.md`.
///
/// Pass [seedColor] when the brand colour arrives at runtime (remote
/// config, a partner's settings): rebuild the theme with it, typically from
/// a notifier or cubit above `MaterialApp`.
ThemeData buildAppTheme({required Brightness brightness, Color? seedColor}) {
  return ThemeData(
    colorScheme: appColorScheme(brightness: brightness, seedColor: seedColor),
    extensions: const [AppSpacing.standard()],
    fontFamily: 'Roboto',
    useMaterial3: true,
  );
}
