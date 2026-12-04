// Claude Code PostToolUse hook for Edit/Write/MultiEdit (wired in
// .claude/settings.json).
//
// Formats the .dart file that was just written, with the SDK pinned in
// .fvmrc, so `dart format --set-exit-if-changed` in CI never fails on an
// agent's edit. Never blocks: any problem is reported and the hook exits 0.

import 'dart:convert';
import 'dart:io';

import '../sdk.dart';

Future<void> main() async {
  try {
    final input = jsonDecode(await stdin.transform(utf8.decoder).join());
    final toolInput = (input as Map<String, dynamic>)['tool_input'];
    final path = (toolInput as Map<String, dynamic>?)?['file_path'] as String?;
    if (path == null || !path.endsWith('.dart') || _isGenerated(path)) return;
    if (!File(path).existsSync()) return;

    final dart = siblingDart(resolveFlutter(quiet: true));
    final result = await Process.run(dart, [
      'format',
      path,
    ], runInShell: Platform.isWindows);
    if (result.exitCode != 0) {
      stderr.writeln('dart format failed on $path: ${result.stderr}');
    }
  } catch (e) {
    stderr.writeln('format hook skipped: $e');
  }
}

bool _isGenerated(String path) =>
    path.endsWith('.g.dart') ||
    path.endsWith('.freezed.dart') ||
    path.endsWith('.config.dart') ||
    path.endsWith('.gr.dart') ||
    path.endsWith('.mocks.dart');
