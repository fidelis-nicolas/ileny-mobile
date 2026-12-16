import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Backs the cookie jar with the platform keystore instead of plain files.
///
/// The jar's only cookie that matters is the refresh token: a 7-day credential that mints new
/// sessions. Kept as a file in app storage it was readable from a rooted device and, worse,
/// swept into Android's automatic cloud backup and restorable onto another phone. Secure
/// storage is encrypted with a device-bound key that neither backup carries.
///
/// The jar stores one JSON value per key (each host, plus its `.index` and `.domains`
/// bookkeeping), so this maps those keys straight onto secure-storage entries.
class SecureCookieStorage implements Storage {
  SecureCookieStorage({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              // iOS keychain items otherwise travel in encrypted backups and
              // device migrations; this one must stay on the phone that signed in.
              iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
            );

  static const _prefix = 'cookie_jar/';

  final FlutterSecureStorage _secureStorage;
  String _scope = _prefix;

  /// Namespaced like FileStorage's directory, so jars with different settings never share keys.
  static String scopeFor(bool persistSession, bool ignoreExpires) =>
      '${_prefix}ie${ignoreExpires ? 1 : 0}_ps${persistSession ? 1 : 0}/';

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {
    _scope = scopeFor(persistSession, ignoreExpires);
  }

  @override
  Future<String?> read(String key) => _secureStorage.read(key: '$_scope$key');

  @override
  Future<void> write(String key, String value) =>
      _secureStorage.write(key: '$_scope$key', value: value);

  @override
  Future<void> delete(String key) => _secureStorage.delete(key: '$_scope$key');

  @override
  Future<void> deleteAll(List<String> keys) async {
    for (final key in keys) {
      await delete(key);
    }
  }

  /// One-time move of cookies written by the earlier file-backed jar, so updating the app does
  /// not sign anyone out. FileStorage kept each key as a file named after it under
  /// `<dir>/ie{0|1}_ps{0|1}/`. Every file is copied across, then the directory is deleted so
  /// the plaintext token no longer sits on disk or in a backup.
  Future<void> migrateFromFileStorage(Directory legacyDir) async {
    if (!legacyDir.existsSync()) return;
    try {
      for (final scopeDir in legacyDir.listSync().whereType<Directory>()) {
        final scopeName = scopeDir.uri.pathSegments.where((s) => s.isNotEmpty).last;
        for (final file in scopeDir.listSync().whereType<File>()) {
          final key = file.uri.pathSegments.last;
          await _secureStorage.write(
            key: '$_prefix$scopeName/$key',
            value: await file.readAsString(),
          );
        }
      }
    } catch (_) {
      // Never worth failing app start over: a lost cookie costs one sign-in.
    } finally {
      // Deleted even if a copy failed: a plaintext refresh token left behind is the problem
      // this class exists to solve.
      try {
        await legacyDir.delete(recursive: true);
      } catch (_) {}
    }
  }
}
