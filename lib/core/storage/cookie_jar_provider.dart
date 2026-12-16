import 'dart:io';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:path_provider/path_provider.dart';

import 'secure_cookie_storage.dart';

/// The refresh token only exists as an httpOnly cookie scoped to
/// `/api/v1/auth` (see plan.txt section 4) — dio does not persist cookies
/// on its own, so this jar is what makes the refresh flow survive an app
/// restart. It is persisted to secure storage, never to a plain file; see
/// [SecureCookieStorage].
Future<PersistCookieJar> createPersistedCookieJar() async {
  final storage = SecureCookieStorage();
  final directory = await getApplicationSupportDirectory();
  // Where versions up to 1.0.1 kept the jar as plaintext files.
  await storage.migrateFromFileStorage(Directory('${directory.path}/.cookies'));
  return PersistCookieJar(storage: storage);
}
