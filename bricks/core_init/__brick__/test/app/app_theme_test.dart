import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{project_name}}/app/theme/app_color_scheme.dart';
import 'package:{{project_name}}/app/theme/app_spacing.dart';
import 'package:{{project_name}}/app/theme/app_theme.dart';

void main() {
  test('without a seed, the scheme comes from the placeholder seed', () {
    final theme = buildAppTheme(brightness: Brightness.light);
    final expected = ColorScheme.fromSeed(seedColor: placeholderSeedColor);
    expect(theme.colorScheme.primary, expected.primary);
  });

  test('a runtime seed derives the whole scheme from that colour', () {
    const brand = Color(0xFF00897B);
    final theme = buildAppTheme(brightness: Brightness.dark, seedColor: brand);
    final expected = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.dark,
    );
    expect(theme.colorScheme, expected);
    expect(theme.brightness, Brightness.dark);
  });

  test('the spacing scale is always installed', () {
    final theme = buildAppTheme(brightness: Brightness.light);
    expect(theme.extension<AppSpacing>(), isNotNull);
  });
}
