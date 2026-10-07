import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:{{project_name}}/core/network/interceptors/refresh_token_interceptor.dart';

DioException _errorFor(
  String path, {
  int? statusCode = 401,
  bool alreadyRetried = false,
}) {
  final requestOptions = RequestOptions(
    path: path,
    extra: alreadyRetried ? {'retriedAfterRefresh': true} : {},
  );
  return DioException(
    requestOptions: requestOptions,
    response: statusCode == null
        ? null
        : Response(requestOptions: requestOptions, statusCode: statusCode),
  );
}

void main() {
  group('shouldAttemptRefresh', () {
    test(
      'is false for a 401 from the login endpoint '
      '(regression guard: a failed login must never trigger a refresh loop)',
      () {
        expect(shouldAttemptRefresh(_errorFor('/auth/login')), isFalse);
      },
    );

    test('is false for a 401 from the refresh endpoint itself', () {
      expect(shouldAttemptRefresh(_errorFor('/auth/refresh')), isFalse);
    });

    test('is false when the request was already retried once', () {
      expect(
        shouldAttemptRefresh(_errorFor('/users/me', alreadyRetried: true)),
        isFalse,
      );
    });

    test('is false for non-401 errors', () {
      expect(
        shouldAttemptRefresh(_errorFor('/users/me', statusCode: 500)),
        isFalse,
      );
    });

    test('is true for a first-time 401 on a normal endpoint', () {
      expect(shouldAttemptRefresh(_errorFor('/users/me')), isTrue);
    });
  });

  group('classifyRefreshError', () {
    test('a refused refresh (401/403) ends the session', () {
      expect(
        classifyRefreshError(_errorFor('/auth/refresh')),
        RefreshFailure.rejected,
      );
      expect(
        classifyRefreshError(_errorFor('/auth/refresh', statusCode: 403)),
        RefreshFailure.rejected,
      );
    });

    test('offline, timeout and 5xx keep the session (regression guard: a '
        'flaky connection must not log the user out)', () {
      expect(
        classifyRefreshError(_errorFor('/auth/refresh', statusCode: null)),
        RefreshFailure.transient,
      );
      expect(
        classifyRefreshError(_errorFor('/auth/refresh', statusCode: 502)),
        RefreshFailure.transient,
      );
      expect(classifyRefreshError(Exception('boom')), RefreshFailure.transient);
    });
  });

  test('shouldStoreRefreshedToken refuses a token for a session that ended '
      'or changed while the refresh was in flight', () {
    expect(shouldStoreRefreshedToken(sentWith: 'a', current: 'a'), isTrue);
    expect(shouldStoreRefreshedToken(sentWith: 'a', current: null), isFalse);
    expect(shouldStoreRefreshedToken(sentWith: 'a', current: 'b'), isFalse);
    expect(shouldStoreRefreshedToken(sentWith: null, current: null), isFalse);
  });

  test('retryOptionsFor clones a multipart body and marks the retry', () {
    final form = FormData.fromMap({
      'name': 'n',
      'photo': MultipartFile.fromBytes([1, 2, 3], filename: 'photo.jpg'),
    });
    final original = RequestOptions(path: '/users/me/photo', data: form);

    final retry = retryOptionsFor(original, 'new-token');

    expect(retry.data, isA<FormData>());
    expect(identical(retry.data, form), isFalse);
    expect((retry.data as FormData).files.single.key, 'photo');
    expect(retry.headers['Authorization'], 'Bearer new-token');
    expect(original.headers.containsKey('Authorization'), isFalse);
    expect(
      shouldAttemptRefresh(
        DioException(
          requestOptions: retry,
          response: Response(requestOptions: retry, statusCode: 401),
        ),
      ),
      isFalse,
    );
  });
}
