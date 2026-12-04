import 'package:go_router/go_router.dart';

import 'pages/example_feature_page.dart';

/// The example feature's routes and its public navigation API.
///
/// `lib/app/router.dart` spreads [routes] into the one `GoRouter`. Other
/// features navigate here by name (`context.goNamed(ExampleFeatureRoutes.name)`)
/// and may import this file for that; it is the only file outside
/// `domain/` another feature is allowed to import (docs/ai/INVARIANTS.md #3).
abstract final class ExampleFeatureRoutes {
  static const path = '/';
  static const name = 'example-feature';

  static final routes = <RouteBase>[
    GoRoute(
      path: path,
      name: name,
      builder: (context, state) => const ExampleFeaturePage(),
    ),
  ];
}
