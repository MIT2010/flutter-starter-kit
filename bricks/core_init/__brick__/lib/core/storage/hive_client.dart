import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

const _appBoxName = 'app_box';

/// Opens (and, on first launch, initializes) the single shared Hive box for
/// this app. Registered via [preResolve] so [HiveClient] can depend on an
/// already-open [Box] rather than every call site awaiting init itself.
///
/// Not `Hive.initFlutter()` on native platforms: that uses the documents
/// directory, which on Windows, macOS and Linux is the user's visible
/// Documents folder. Every app generated from this kit would drop a generic
/// `app_box.hive` there, where the user can see and delete it and where any
/// other kit-based app on the same machine opens the same file. The app
/// support directory is per-app and hidden on every platform (on Windows,
/// %APPDATA%\<company>\<product> from windows/runner/Runner.rc). Web keeps
/// `initFlutter()`: Hive stores boxes in IndexedDB there, and
/// `getApplicationSupportDirectory()` throws. See ADR-0002.
@module
abstract class StorageModule {
  @preResolve
  Future<Box<dynamic>> get appBox async {
    if (kIsWeb) {
      await Hive.initFlutter();
    } else {
      final dir = await getApplicationSupportDirectory();
      Hive.init(dir.path);
    }
    return Hive.openBox<dynamic>(_appBoxName);
  }
}

/// Thin wrapper around the shared Hive box.
///
/// This is the only class in the app that should talk to Hive directly —
/// everything else (interceptors, repositories) goes through this so the
/// storage engine can be swapped later without touching call sites.
@lazySingleton
class HiveClient {
  HiveClient(this._box);

  final Box<dynamic> _box;

  static const authTokenKey = 'auth_token';

  T? read<T>(String key) => _box.get(key) as T?;

  Future<void> write(String key, dynamic value) => _box.put(key, value);

  Future<void> delete(String key) => _box.delete(key);

  String? get authToken => read<String>(authTokenKey);

  Future<void> setAuthToken(String token) => write(authTokenKey, token);

  Future<void> clearAuthToken() => delete(authTokenKey);
}
