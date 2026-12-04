// Claude Code SessionStart hook (wired in .claude/settings.json).
//
// Whatever this prints is added to the session's context, so it stays
// short: the project, where its state lives, and whether the code graph is
// usable. The cross-project KONTEKS-AKTIF.md is loaded by the user-level
// hook in ~/.claude/settings.json, not here, so it isn't printed twice.

import 'dart:io';

import '../sdk.dart' show projectRoot;

void main() {
  final root = projectRoot();
  final lines = <String>[
    'Project: {{project_name}} ($root).',
    'Mandatory loop (CLAUDE.md): Obsidian -> graphify -> skill -> change -> '
        '`dart run tool/verify.dart` -> `graphify update .` -> Obsidian -> '
        '/simpan-konteks.',
    'Resume earlier work with /lanjutkan. State note: Obsidian '
        '"01 - Proyek/{{project_name}}/{{project_name}} - STATE.md".',
    _graphStatus(root),
  ];
  stdout.writeln(lines.join('\n'));
}

String _graphStatus(String root) {
  final graph = File('$root/graphify-out/graph.json');
  if (!graph.existsSync()) {
    return 'graphify: no graph yet. Run `graphify update .` before structural '
        'questions.';
  }
  final built = graph.lastModifiedSync();
  final stale = _dartFilesNewerThan(root, built);
  return stale
      ? 'graphify: graph is older than the code. Run `graphify update .` first.'
      : 'graphify: graph is current (graphify-out/graph.json).';
}

bool _dartFilesNewerThan(String root, DateTime time) {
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
