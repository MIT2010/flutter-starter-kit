// The Flutter SDK this project is pinned to, shared by tool/verify.dart
// and the Claude Code hooks in tool/hooks/. A newer `flutter` on PATH can
// produce different format/analyze results than CI, so everything that
// runs the toolchain resolves it here.

import 'dart:convert';
import 'dart:io';

/// The FVM-installed SDK matching `.fvmrc`, else `flutter` on PATH.
///
/// Looks in `FVM_CACHE_PATH`, `C:/fvm` (Windows) and `~/fvm`. Pass
/// [quiet] to suppress the fallback note (hooks use this).
String resolveFlutter({bool quiet = false}) {
  final exe = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final fvmrc = File('.fvmrc');
  if (fvmrc.existsSync()) {
    final version =
        (jsonDecode(fvmrc.readAsStringSync())
                as Map<String, dynamic>)['flutter']
            as String?;
    if (version != null) {
      final home = Platform.environment['FVM_CACHE_PATH'];
      final candidates = [
        if (home != null) '$home/versions/$version/bin/$exe',
        if (Platform.isWindows) 'C:/fvm/versions/$version/bin/$exe',
        '${Platform.environment['HOME'] ?? Platform.environment['USERPROFILE']}'
            '/fvm/versions/$version/bin/$exe',
      ];
      for (final path in candidates) {
        if (File(path).existsSync()) return path;
      }
      if (!quiet) {
        stdout.writeln(
          'Note: Flutter $version from .fvmrc is not installed through FVM; '
          'falling back to `flutter` on PATH. Run `fvm install` to match CI.',
        );
      }
    }
  }
  return exe;
}

/// The `dart` executable next to [flutter], or `dart` on PATH.
String siblingDart(String flutter) {
  final exe = Platform.isWindows ? 'dart.bat' : 'dart';
  final slash = flutter.lastIndexOf('/');
  return slash == -1 ? exe : '${flutter.substring(0, slash)}/$exe';
}

/// The project root: `CLAUDE_PROJECT_DIR` when run as a Claude Code hook,
/// otherwise the current directory.
String projectRoot() =>
    Platform.environment['CLAUDE_PROJECT_DIR'] ?? Directory.current.path;
