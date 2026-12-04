// One command that answers "is this change done?":
//
//   dart run tool/verify.dart            format check, analyze, test
//   dart run tool/verify.dart --fix      format the files instead of checking
//   dart run tool/verify.dart --codegen  run build_runner first
//
// It runs the same gates as CI (.github/workflows/ci.yml), using the Flutter
// SDK pinned in .fvmrc when that version is installed through FVM, so a
// newer `flutter` on PATH can't produce a result CI would disagree with.
// The architecture tests (test/architecture/) run as part of `flutter test`.
//
// Exit code 0 means every step passed. AI agents: run this before saying a
// task is finished, and quote the summary it prints.

import 'dart:io';

import 'sdk.dart';

Future<void> main(List<String> args) async {
  final fix = args.contains('--fix');
  final codegen = args.contains('--codegen');

  final flutter = resolveFlutter();
  final dart = siblingDart(flutter);
  stdout.writeln('Using Flutter: $flutter');
  _warnAboutPathsWithSpaces();

  final steps = <(String, String, List<String>)>[
    ('pub get', flutter, ['pub', 'get']),
    if (codegen)
      (
        'build_runner',
        dart,
        ['run', 'build_runner', 'build', '--delete-conflicting-outputs'],
      ),
    if (fix)
      ('format', dart, ['format', 'lib', 'test', 'tool'])
    else
      (
        'format check',
        dart,
        [
          'format',
          '--output=none',
          '--set-exit-if-changed',
          'lib',
          'test',
          'tool',
        ],
      ),
    ('analyze', flutter, ['analyze']),
    ('test', flutter, ['test']),
  ];

  final results = <String, bool>{};
  for (final (name, exe, stepArgs) in steps) {
    stdout.writeln('\n== $name ==');
    final ok = await _run(exe, stepArgs);
    results[name] = ok;
    if (!ok) break;
  }

  stdout.writeln('\n== summary ==');
  for (final (name, _, _) in steps) {
    final status = switch (results[name]) {
      true => 'PASS',
      false => 'FAIL',
      null => 'SKIPPED',
    };
    stdout.writeln('  $status  $name');
  }
  exit(
    results.values.every((ok) => ok) && results.length == steps.length ? 0 : 1,
  );
}

/// Native-asset hooks (hive_ce_flutter compiles zlib) fail on Windows when
/// the project or the pub cache path contains a space. Say so up front.
void _warnAboutPathsWithSpaces() {
  if (!Platform.isWindows) return;
  final pubCache =
      Platform.environment['PUB_CACHE'] ??
      '${Platform.environment['LOCALAPPDATA']}\\Pub\\Cache';
  for (final (label, path) in [
    ('project path', Directory.current.path),
    ('pub cache (PUB_CACHE)', pubCache),
  ]) {
    if (path.contains(' ')) {
      stdout.writeln(
        'Warning: the $label contains a space ($path). If `flutter test` '
        'fails with "Building native assets failed", point it at a path '
        'without spaces, e.g. set PUB_CACHE=C:\\pub-cache and rerun. '
        'See docs/QUICKSTART.md.',
      );
    }
  }
}

Future<bool> _run(String exe, List<String> args) async {
  final process = await Process.start(
    exe,
    args,
    runInShell: Platform.isWindows,
  );
  await Future.wait([
    stdout.addStream(process.stdout),
    stderr.addStream(process.stderr),
  ]);
  return await process.exitCode == 0;
}
