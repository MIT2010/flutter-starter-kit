// Layer boundaries, enforced. Each rule mirrors a line in
// docs/ai/INVARIANTS.md; change both together.
//
// The rules follow what the kit actually does, not a stricter textbook
// version: `domain/` and a cubit's state may use the feature's
// `data/models/` DTOs, and `core/` may read `app/auth_status_notifier.dart`.
// What they forbid is the shortcut that makes a feature hard to test or to
// change — a page reaching into a concrete repository, a feature reaching
// into another feature's internals, `core/` depending on a feature.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'source_files.dart';

void main() {
  final lib = handWrittenDartFiles('lib');

  List<String> violations(bool Function(SourceFile file, String target) bad) {
    return [
      for (final file in lib)
        for (final target in file.libImports)
          if (bad(file, target)) '${file.path} -> $target',
    ];
  }

  String? featureOf(String path) {
    final match = RegExp(r'^lib/features/([^/]+)/').firstMatch(path);
    return match?.group(1);
  }

  String? layerOf(String path) {
    final match = RegExp(
      r'^lib/features/[^/]+/(data|domain|presentation)/',
    ).firstMatch(path);
    return match?.group(1);
  }

  test('every feature has data/, domain/ and presentation/', () {
    final features = Directory('lib/features')
        .listSync()
        .whereType<Directory>()
        .map((d) => d.path.replaceAll(r'\', '/'));
    final missing = [
      for (final feature in features)
        for (final layer in ['data', 'domain', 'presentation'])
          if (!Directory('$feature/$layer').existsSync()) '$feature/$layer',
    ];
    expect(
      missing,
      isEmpty,
      reason:
          'No flat variant, even for a small feature. Generate it with '
          '`mason make feature`.',
    );
  });

  test('core/ never imports a feature', () {
    expect(
      violations(
        (f, t) =>
            f.path.startsWith('lib/core/') && t.startsWith('lib/features/'),
      ),
      isEmpty,
      reason:
          'core/ is shared infrastructure; move the shared piece into core/.',
    );
  });

  test('domain/ and presentation/ never import a concrete repository', () {
    expect(
      violations((f, t) {
        final layer = layerOf(f.path);
        return (layer == 'domain' || layer == 'presentation') &&
            layerOf(t) == 'data' &&
            t.contains('/data/repositories/');
      }),
      isEmpty,
      reason:
          'Depend on the domain/ interface; DI hands you the implementation.',
    );
  });

  test('a feature reaches another only via its domain/ or routes file', () {
    expect(
      violations((f, t) {
        final from = featureOf(f.path);
        final to = featureOf(t);
        final isRoutesApi = RegExp(
          r'^lib/features/[^/]+/presentation/[^/]+_routes\.dart$',
        ).hasMatch(t);
        return from != null &&
            to != null &&
            from != to &&
            layerOf(t) != 'domain' &&
            !isRoutesApi;
      }),
      isEmpty,
      reason:
          'Import the other feature\'s domain/ interface or its '
          '<name>_routes.dart, never its data/ or other presentation/ files. '
          'Shared UI goes in lib/app/widgets/.',
    );
  });

  test('presentation/ never talks to the network or storage directly', () {
    final offenders = [
      for (final file in lib)
        if (layerOf(file.path) == 'presentation')
          for (final line in file.lines)
            if (RegExp(
              r'''^import\s+['"]package:(dio|hive_ce|hive_ce_flutter)/''',
            ).hasMatch(line.trim()))
              '${file.path}: ${line.trim()}',
    ];
    expect(
      offenders,
      isEmpty,
      reason: 'Network and storage belong in data/, behind a repository.',
    );
  });

  test('only lib/app/di.dart imports the generated DI config', () {
    expect(
      violations(
        (f, t) => t.endsWith('di.config.dart') && f.path != 'lib/app/di.dart',
      ),
      isEmpty,
    );
  });

  test('feature code never registers dependencies by hand', () {
    final offenders = [
      for (final file in lib)
        if (file.path.startsWith('lib/features/'))
          for (final line in file.lines)
            if (RegExp(r'getIt\.register').hasMatch(line))
              '${file.path}: ${line.trim()}',
    ];
    expect(
      offenders,
      isEmpty,
      reason:
          'Annotate with @injectable / @lazySingleton and rerun build_runner.',
    );
  });
}
