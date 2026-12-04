// Claude Code Stop hook (wired in .claude/settings.json).
//
// Keeps the code graph current without anyone remembering to: when a
// .dart file under lib/ or test/ is newer than graphify-out/graph.json,
// run `graphify update .` (AST-only, a few seconds per project). Never
// blocks the agent from stopping; a missing graphify is silently skipped.
//
// It does not write the STATE note — choosing what goes there is a
// judgment call, made by /simpan-konteks.

import 'dart:io';

import '../sdk.dart' show projectRoot;

Future<void> main() async {
  final root = projectRoot();
  final graph = File('$root/graphify-out/graph.json');
  if (graph.existsSync() && !_codeNewerThan(root, graph.lastModifiedSync())) {
    return;
  }
  try {
    final result = await Process.run(
      'graphify',
      ['update', '.'],
      workingDirectory: root,
      runInShell: Platform.isWindows,
    );
    if (result.exitCode == 0) {
      stdout.writeln('graphify: graph updated.');
    }
  } on ProcessException {
    // graphify not installed on this machine; nothing to keep in sync.
  }
}

bool _codeNewerThan(String root, DateTime time) {
  for (final dir in ['lib', 'test']) {
    final d = Directory('$root/$dir');
    if (!d.existsSync()) continue;
    for (final entity in d.listSync(recursive: true)) {
      if (entity is File &&
          entity.path.endsWith('.dart') &&
          entity.lastModifiedSync().isAfter(time)) {
        return true;
      }
    }
  }
  return false;
}
