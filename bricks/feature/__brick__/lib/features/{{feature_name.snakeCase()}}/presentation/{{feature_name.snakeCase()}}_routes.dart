import 'package:go_router/go_router.dart';

import 'pages/{{feature_name.snakeCase()}}_page.dart';

/// The {{feature_name.snakeCase()}} feature's routes and its public navigation API.
///
/// `lib/app/router.dart` spreads [routes] into the one `GoRouter`. Navigate
/// here by name: `context.goNamed({{feature_name.pascalCase()}}Routes.name)`. Another feature
/// may import this file for that (docs/ai/INVARIANTS.md #3).
abstract final class {{feature_name.pascalCase()}}Routes {
  static const path = '/{{feature_name.snakeCase()}}';
  static const name = '{{feature_name.paramCase()}}';

  static final routes = <RouteBase>[
    GoRoute(
      path: path,
      // `name:` is required: AppNavigatorObserver logs route.settings.name,
      // which go_router only fills from a GoRoute's own `name:`.
      name: name,
      builder: (context, state) => const {{feature_name.pascalCase()}}Page(),
    ),
  ];
}
