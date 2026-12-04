import 'package:flutter_test/flutter_test.dart';
import 'package:{{project_name}}/app/auth_status_notifier.dart';
import 'package:{{project_name}}/app/router.dart';
import 'package:{{project_name}}/features/auth/presentation/auth_routes.dart';

void main() {
  const login = AuthRoutes.loginPath;

  group('authRedirect', () {
    test('never redirects while auth status is unknown (cold start)', () {
      // The regression this guards: treating "not checked yet" as "logged
      // out" sent an already-logged-in user to /login on every cold start.
      expect(authRedirect(AuthStatus.unknown, homePath), isNull);
      expect(authRedirect(AuthStatus.unknown, '/anything'), isNull);
      expect(authRedirect(AuthStatus.unknown, login), isNull);
    });

    test('sends an unauthenticated user to login', () {
      expect(authRedirect(AuthStatus.unauthenticated, homePath), login);
      expect(authRedirect(AuthStatus.unauthenticated, '/settings'), login);
    });

    test('lets an unauthenticated user stay on login', () {
      expect(authRedirect(AuthStatus.unauthenticated, login), isNull);
    });

    test('sends an authenticated user away from login to home', () {
      expect(authRedirect(AuthStatus.authenticated, login), homePath);
    });

    test('lets an authenticated user go anywhere else', () {
      expect(authRedirect(AuthStatus.authenticated, homePath), isNull);
      expect(authRedirect(AuthStatus.authenticated, '/settings'), isNull);
    });
  });
}
