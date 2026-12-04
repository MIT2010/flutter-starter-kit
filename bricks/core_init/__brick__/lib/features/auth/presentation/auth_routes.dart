import 'package:go_router/go_router.dart';

import 'pages/login_page.dart';

/// The auth feature's routes and its public navigation API.
///
/// [loginPath] is also what `authRedirect` in `lib/app/router.dart` sends an
/// unauthenticated user to, so changing it here moves both.
abstract final class AuthRoutes {
  static const loginPath = '/login';
  static const loginName = 'login';

  static final routes = <RouteBase>[
    GoRoute(
      path: loginPath,
      name: loginName,
      builder: (context, state) => const LoginPage(),
    ),
  ];
}
