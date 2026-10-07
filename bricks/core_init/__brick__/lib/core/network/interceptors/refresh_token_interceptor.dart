import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import '../../../app/auth_status_notifier.dart';
import '../../storage/hive_client.dart';

/// Endpoints that must NEVER trigger a refresh-and-retry.
///
/// Refreshing on a 401 from the login endpoint itself would retry a failed
/// login forever — this is a known production bug pattern. Extend this list
/// with any other unauthenticated endpoint (register, forgot-password, the
/// refresh endpoint itself) that can legitimately return 401/403.
const refreshExcludedPaths = <String>{'/auth/login', '/auth/refresh'};

const retriedAfterRefreshKey = 'retriedAfterRefresh';

/// Pure decision function, kept separate from [RefreshTokenInterceptor] so
/// the login/auth exclusion can be unit-tested without touching Dio or
/// GetIt. A failed login (or a failed refresh call itself) must never
/// trigger another refresh-and-retry — that's the infinite-loop bug this
/// guards against.
bool shouldAttemptRefresh(DioException err) {
  final isUnauthorized = err.response?.statusCode == 401;
  final isExcludedPath = refreshExcludedPaths.contains(err.requestOptions.path);
  final alreadyRetried =
      err.requestOptions.extra[retriedAfterRefreshKey] == true;
  return isUnauthorized && !isExcludedPath && !alreadyRetried;
}

/// Why a refresh produced no token.
enum RefreshFailure {
  /// The server refused the refresh (401/403, or a body without an
  /// access token): the session is over.
  rejected,

  /// The refresh never got a verdict (offline, timeout, 5xx). The token
  /// may still be good, so the session is kept and only this request
  /// fails. Ending the session here logs people out on a flaky connection.
  transient,

  /// The session changed while the refresh was in flight (logout, or a
  /// new login): the result belongs to a session that no longer exists.
  superseded,
}

typedef RefreshResult = ({String? token, RefreshFailure? failure});

/// Classifies an exception thrown by the refresh call.
RefreshFailure classifyRefreshError(Object error) {
  if (error is DioException) {
    final status = error.response?.statusCode;
    if (status == 401 || status == 403) return RefreshFailure.rejected;
  }
  return RefreshFailure.transient;
}

/// A refreshed token is stored only if the session that asked for it is
/// still the current one. Without this, a refresh that resolved after a
/// logout wrote the token back (the logged-out user was signed in again on
/// the next cold start), and one that resolved after a fresh login
/// replaced the new user's token with the previous user's.
bool shouldStoreRefreshedToken({
  required String? sentWith,
  required String? current,
}) => sentWith != null && sentWith == current;

/// The original request, re-armed for one retry with [token].
///
/// A [FormData] body is single-use (Dio finalises it while sending), so it
/// is cloned; reusing it makes every multipart upload that hits an expired
/// token fail after a successful refresh.
RequestOptions retryOptionsFor(RequestOptions original, String token) {
  final data = original.data;
  return original.copyWith(
    data: data is FormData ? data.clone() : data,
    headers: {...original.headers, 'Authorization': 'Bearer $token'},
    extra: {...original.extra, retriedAfterRefreshKey: true},
  );
}

/// Refreshes the access token on a 401 and retries the original request
/// exactly once. Only a refused refresh ends the session; see
/// [RefreshFailure].
///
/// Concurrent 401s share one refresh via [_pendingRefresh] instead of each
/// racing to refresh (and, with [shouldStoreRefreshedToken], seeing each
/// other's saved token as a changed session).
///
/// NOT attached by default. The default third interceptor is
/// [SessionExpiryInterceptor] (401 -> log out), because most backends this
/// kit targets issue a single opaque token with no refresh endpoint. Swap
/// this in for [SessionExpiryInterceptor] in `dio_client.dart` if your
/// backend does issue refresh tokens — see docs/decisions/ADR-0012 — and
/// update the interceptor list, `expectedInterceptorCount`, and
/// `dio_client_test.dart` together.
///
/// Defining this class is not enough on its own — it must actually be added
/// to the shared [Dio] instance's interceptor list, see `dio_client.dart`.
@injectable
class RefreshTokenInterceptor extends Interceptor {
  RefreshTokenInterceptor(this._hiveClient, this._authStatusNotifier);

  final HiveClient _hiveClient;
  final AuthStatusNotifier _authStatusNotifier;

  static Future<RefreshResult>? _pendingRefresh;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (!shouldAttemptRefresh(err) || _hiveClient.authToken == null) {
      handler.next(err);
      return;
    }

    final future = _pendingRefresh ??= _refresh();
    final result = await future;
    // Clear only if nobody started a newer attempt meanwhile.
    if (identical(_pendingRefresh, future)) _pendingRefresh = null;

    final token = result.token;
    if (token == null) {
      // Only a refused refresh ends the session; a network failure keeps
      // the token for the next try, and a superseded one is already over.
      if (result.failure == RefreshFailure.rejected) {
        await _authStatusNotifier.markUnauthenticated();
      }
      handler.next(err);
      return;
    }

    final retryOptions = retryOptionsFor(err.requestOptions, token);
    try {
      handler.resolve(await GetIt.instance<Dio>().fetch<dynamic>(retryOptions));
    } on DioException catch (retryError) {
      handler.next(retryError);
    } catch (e) {
      // Anything else must still complete the handler, or the original
      // request hangs forever.
      handler.next(DioException(requestOptions: retryOptions, error: e));
    }
  }

  /// Calls the refresh endpoint on a bare [Dio] instance — deliberately not
  /// the shared one, so this call never re-enters this same interceptor.
  Future<RefreshResult> _refresh() async {
    final sentWith = _hiveClient.authToken;
    try {
      final refreshDio = Dio(
        BaseOptions(baseUrl: GetIt.instance<Dio>().options.baseUrl),
      );
      final response = await refreshDio.post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': _hiveClient.read<String>('refresh_token')},
      );
      final body = response.data;
      final token = body is Map ? body['accessToken'] : null;
      if (token is! String || token.isEmpty) {
        return (token: null, failure: RefreshFailure.rejected);
      }
      if (!shouldStoreRefreshedToken(
        sentWith: sentWith,
        current: _hiveClient.authToken,
      )) {
        return (token: null, failure: RefreshFailure.superseded);
      }
      await _hiveClient.setAuthToken(token);
      return (token: token, failure: null);
    } catch (e) {
      return (token: null, failure: classifyRefreshError(e));
    }
  }
}
