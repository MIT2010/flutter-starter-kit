import 'package:go_router/go_router.dart';

import '../core/logging/app_navigator_observer.dart';
import '../features/auth/presentation/auth_routes.dart';
import '../features/example_feature/presentation/example_feature_routes.dart';
import 'auth_status_notifier.dart';
import 'di.dart';
// feature_brick:import_marker — do not remove; `mason make feature` inserts new feature route imports above this line.

/// Where an authenticated user lands after logging in.
const homePath = '/';

/// Single router instance for the whole app.
///
/// Each feature owns its routes in `presentation/<feature>_routes.dart`
/// and is spread into the list below, so adding a feature adds one line
/// here (the `feature` brick writes it). Never create a second [GoRouter]
/// or a parallel navigation mechanism.
final appRouter = GoRouter(
  initialLocation: homePath,
  refreshListenable: getIt<AuthStatusNotifier>(),
  observers: [getIt<AppNavigatorObserver>()],
  redirect: (context, state) =>
      authRedirect(getIt<AuthStatusNotifier>().status, state.matchedLocation),
  routes: [
    ...ExampleFeatureRoutes.routes,
    ...AuthRoutes.routes,
    // feature_brick:route_marker — do not remove; `mason make feature` inserts new route sets above this line.
  ],
);

/// The auth guard, as a pure function so it can be tested without a
/// widget tree (test/app/auth_redirect_test.dart).
///
/// Returns the path to redirect to, or `null` to let navigation through.
String? authRedirect(AuthStatus status, String matchedLocation) {
  // Auth check hasn't resolved yet — do NOT redirect. Treating "unknown"
  // the same as "unauthenticated" here would bounce an already-logged-in
  // user to /login on every cold start. See ADR-0003 for the incident this
  // guards against.
  if (status == AuthStatus.unknown) return null;

  final isGoingToLogin = matchedLocation == AuthRoutes.loginPath;
  if (status == AuthStatus.unauthenticated && !isGoingToLogin) {
    return AuthRoutes.loginPath;
  }
  if (status == AuthStatus.authenticated && isGoingToLogin) {
    return homePath;
  }
  return null;
}

/// Guard for a route that needs a typed [GoRouterState.extra].
///
/// Returns [fallback] (a redirect path) when `state.extra` is not a [T],
/// and `null` (no redirect) when it is. Put it in a route's `redirect` so
/// the `builder` can cast `state.extra` without a force-unwrap:
///
/// ```dart
/// GoRoute(
///   path: '/result',
///   name: 'result',
///   redirect: (context, state) => requireExtra<ResultArgs>(state, fallback: '/'),
///   builder: (context, state) => ResultPage(args: state.extra! as ResultArgs),
/// ),
/// ```
///
/// Why: `state.extra` is in-memory only and does not survive a full page
/// reload on Flutter Web, a deep link, or browser back/forward to a stale
/// history entry. A `builder` that does `state.extra! as ResultArgs` with
/// no guard throws uncaught inside `build`, where `errorBuilder` can't
/// catch it. The same applies to a path/query parameter a route can't
/// function without — validate it here and redirect instead of crashing.
String? requireExtra<T>(GoRouterState state, {required String fallback}) {
  return state.extra is T ? null : fallback;
}
