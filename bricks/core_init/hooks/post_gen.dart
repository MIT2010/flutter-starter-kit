import 'dart:io';

import 'package:mason/mason.dart';

/// Runs after `mason make core_init`, in the generated project's folder.
///
/// Builds the project's own graphify code graph (AST only, a few seconds)
/// so the first AI session can use `graphify query` straight away, then
/// prints the steps that can't be automated from here: code generation,
/// verification, and registering the project in the shared context.
void run(HookContext context) {
  final name = context.vars['project_name'].toString();
  final logger = context.logger;

  try {
    final result = Process.runSync('graphify', [
      'update',
      '.',
    ], runInShell: Platform.isWindows);
    if (result.exitCode == 0) {
      logger.success('Built the graphify code graph in graphify-out/.');
    } else {
      logger.warn('graphify update failed; run `graphify update .` later.');
    }
  } on ProcessException {
    logger.info('graphify is not installed; skip the graph for now.');
  }

  logger
    ..info('')
    ..info('Next steps for $name:')
    ..info('  1. flutter pub get')
    ..info('  2. dart run build_runner build --delete-conflicting-outputs')
    ..info('  3. dart run tool/verify.dart   (every step should PASS)')
    ..info('  4. git init && git add . && git commit -m "Initial commit"')
    ..info('')
    ..info('Shared context (skip what does not exist on this machine):')
    ..info('  - Add $name to ~/Documents/Claude Workspace/PROYEK.md')
    ..info(
      '  - Create the Obsidian note "01 - Proyek/$name/$name - STATE.md" '
      '(format in docs/ai/WORKFLOW.md), or run /simpan-konteks once',
    )
    ..info('')
    ..info('AI agents: start with CLAUDE.md.');
}
