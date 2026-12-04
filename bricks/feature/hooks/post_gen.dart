import 'dart:io';

import 'package:mason/mason.dart';

const _importMarker = '// feature_brick:import_marker';
const _routeMarker = '// feature_brick:route_marker';

void run(HookContext context) {
  final featureName = context.vars['feature_name'].toString();
  final snake = featureName.snakeCase;
  final pascal = featureName.pascalCase;

  _wireRoutes(context, snake, pascal);
  _format(context, snake);

  context.logger.info(
    'Next: dart run build_runner build --delete-conflicting-outputs, fill in '
    'the model, repository, cubit and page, then dart run tool/verify.dart.',
  );
}

/// Adds the feature's route set to the one router: an import of
/// `<feature>_routes.dart` and a `...<Feature>Routes.routes,` entry, each
/// above its marker in `lib/app/router.dart`.
void _wireRoutes(HookContext context, String snake, String pascal) {
  final routerFile = File('lib/app/router.dart');
  if (!routerFile.existsSync()) {
    context.logger.warn(
      'lib/app/router.dart not found — skipping route wiring. '
      'Spread ${pascal}Routes.routes into the router by hand.',
    );
    return;
  }

  var content = routerFile.readAsStringSync();

  if (!content.contains(_importMarker) || !content.contains(_routeMarker)) {
    context.logger.warn(
      'lib/app/router.dart is missing the feature_brick markers — skipping '
      'automatic route wiring. Add the import and ...${pascal}Routes.routes '
      'by hand, and restore the markers to fix this for next time.',
    );
    return;
  }

  final importLine =
      "import '../features/$snake/presentation/${snake}_routes.dart';\n"
      '$_importMarker';
  final routeEntry = '    ...${pascal}Routes.routes,\n    $_routeMarker';

  content = content.replaceFirst(_importMarker, importLine);
  content = content.replaceFirst('    $_routeMarker', routeEntry);
  routerFile.writeAsStringSync(content);

  context.logger.success(
    'Wired ${pascal}Routes (/$snake) into lib/app/router.dart',
  );
}

/// Mason templates can't match `dart format` output exactly, and CI runs
/// `dart format --set-exit-if-changed`. Format what was just generated so
/// a fresh feature passes `tool/verify.dart` untouched.
void _format(HookContext context, String snake) {
  final targets = [
    'lib/features/$snake',
    'test/features/$snake',
    'lib/app/router.dart',
  ].where((p) => FileSystemEntity.typeSync(p) != FileSystemEntityType.notFound);

  try {
    final result = Process.runSync(
      'dart',
      ['format', ...targets],
      runInShell: Platform.isWindows,
    );
    if (result.exitCode != 0) {
      context.logger.warn(
        'dart format failed (${result.exitCode}); run it by hand on '
        'lib/features/$snake and test/features/$snake.',
      );
    }
  } on ProcessException {
    context.logger.warn(
      'dart is not on PATH; run dart format on the new feature by hand.',
    );
  }
}
