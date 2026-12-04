// Shared helpers for the architecture tests in this folder.
//
// These tests read the project's own source files from disk, so they run
// from the project root (where `flutter test` always runs) and need no
// extra dependency. They exist so the rules in CLAUDE.md and
// docs/ai/INVARIANTS.md fail CI when broken, instead of relying on a
// reviewer (human or AI) to notice.

import 'dart:io';

/// The package name, used to resolve `package:<name>/...` imports.
const packageName = '{{project_name}}';

/// One hand-written Dart file under `lib/` or `test/`.
class SourceFile {
  SourceFile(this.path, this.lines);

  /// Path relative to the project root, always with `/` separators.
  final String path;
  final List<String> lines;

  /// Imports of this file, resolved to project-relative paths under `lib/`.
  /// Imports of other packages and `dart:` libraries are left out.
  List<String> get libImports {
    final result = <String>[];
    final dir = path.substring(0, path.lastIndexOf('/'));
    for (final line in lines) {
      final match = _importPattern.firstMatch(line.trim());
      if (match == null) continue;
      final uri = match.group(1)!;
      if (uri.startsWith('package:$packageName/')) {
        result.add('lib/${uri.substring('package:$packageName/'.length)}');
      } else if (!uri.contains(':')) {
        result.add(_normalize('$dir/$uri'));
      }
    }
    return result;
  }

  static final _importPattern = RegExp(
    r'''^(?:import|export)\s+['"]([^'"]+)['"]''',
  );
}

/// Generated files are rebuilt by build_runner and exempt from every rule.
bool isGenerated(String path) =>
    path.endsWith('.g.dart') ||
    path.endsWith('.freezed.dart') ||
    path.endsWith('.config.dart') ||
    path.endsWith('.gr.dart') ||
    path.endsWith('.mocks.dart');

/// Every hand-written `.dart` file under [root] (`lib` or `test`).
List<SourceFile> handWrittenDartFiles(String root) {
  final dir = Directory(root);
  if (!dir.existsSync()) return const [];
  return dir
      .listSync(recursive: true)
      .whereType<File>()
      .map((f) => f.path.replaceAll(r'\', '/'))
      .where((p) => p.endsWith('.dart') && !isGenerated(p))
      .map((p) => SourceFile(_relative(p), File(p).readAsLinesSync()))
      .toList();
}

String _relative(String path) {
  final cwd = Directory.current.path.replaceAll(r'\', '/');
  final rel = path.startsWith(cwd) ? path.substring(cwd.length + 1) : path;
  return rel.startsWith('./') ? rel.substring(2) : rel;
}

String _normalize(String path) {
  final out = <String>[];
  for (final part in path.split('/')) {
    if (part == '..') {
      if (out.isNotEmpty) out.removeLast();
    } else if (part != '.' && part.isNotEmpty) {
      out.add(part);
    }
  }
  return out.join('/');
}
