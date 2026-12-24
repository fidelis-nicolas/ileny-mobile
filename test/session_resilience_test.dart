import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/core/network/auth_interceptor.dart';
import 'package:mobile/core/network/dio_client.dart';
import 'package:mobile/core/storage/secure_cookie_storage.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/state/auth_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('AuthInterceptor', () {
    Future<({bool expired, int refreshes, Object? error})> run(
      Future<String> Function() refresh,
    ) async {
      final token = TokenStorage();
      await token.save('stale');
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
        ..httpClientAdapter = _Adapter((_) => _json(401, {}));
      var expired = false;
      var refreshes = 0;
      dio.interceptors.add(AuthInterceptor(
        dio: dio,
        tokenStorage: token,
        refresh: () {
          refreshes++;
          return refresh();
        },
        onSessionExpired: () => expired = true,
      ));
      Object? error;
      try {
        await dio.get<void>('/anything');
      } catch (e) {
        error = e;
      }
      return (expired: expired, refreshes: refreshes, error: error);
    }

    test('keeps the session when the refresh cannot reach the server', () async {
      final result = await run(() => Future.error(_offline()));
      expect(result.expired, isFalse);
      expect(result.error, isA<DioException>());
    });

    test('keeps the session when the refresh hits a server error', () async {
      final result = await run(() => Future.error(_status(503)));
      expect(result.expired, isFalse);
    });

    test('ends the session when the server rejects the refresh cookie', () async {
      final result = await run(() => Future.error(_status(401)));
      expect(result.expired, isTrue);
    });

    test('concurrent 401s share one refresh', () async {
      final token = TokenStorage();
      await token.save('stale');
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
        ..httpClientAdapter = _Adapter((options) => options.headers['Authorization'] == 'Bearer fresh'
            ? _json(200, {'ok': true})
            : _json(401, {}));
      var refreshes = 0;
      dio.interceptors.add(AuthInterceptor(
        dio: dio,
        tokenStorage: token,
        refresh: () async {
          refreshes++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          await token.save('fresh');
          return 'fresh';
        },
        onSessionExpired: () {},
      ));
      await Future.wait([dio.get<void>('/a'), dio.get<void>('/b'), dio.get<void>('/c')]);
      expect(refreshes, 1);
    });
  });

  group('cold start', () {
    Future<AuthState> boot(ResponseBody Function(RequestOptions) respond) async {
      final client = DioClient(
        tokenStorage: TokenStorage(),
        cookieJar: CookieJar(),
        onSessionExpired: () {},
      );
      client.authDio.httpClientAdapter = _Adapter(respond);
      client.dio.httpClientAdapter = _Adapter(respond);
      final state = AuthState(
        authRepository: AuthRepository(dioClient: client, tokenStorage: TokenStorage()),
      );
      await state.bootstrap();
      return state;
    }

    test('no signal on launch shows the retry screen, not sign-in', () async {
      final state = await boot((_) => throw _offline());
      expect(state.status, AuthStatus.offline);
      expect(state.offlineMessage, isNotNull);
    });

    test('a rejected cookie on launch means signed out', () async {
      final state = await boot((_) => _json(401, {'message': 'No refresh token cookie present.'}));
      expect(state.status, AuthStatus.unauthenticated);
    });

    test('a refresh that works but a profile that cannot load is offline, not stuck', () async {
      final state = await boot((options) => options.path.endsWith('/auth/refresh')
          ? _json(200, {'accessToken': 'fresh', 'refreshToken': '', 'tokenType': 'Bearer', 'expiresIn': 900})
          : _json(503, {'message': 'Service unavailable'}));
      expect(state.status, AuthStatus.offline);
    });
  });

  group('SecureCookieStorage', () {
    test('moves cookies out of the old plaintext files and deletes them', () async {
      final dir = await Directory.systemTemp.createTemp('cookies');
      final legacy = Directory('${dir.path}/.cookies');
      // The layout FileStorage used: <dir>/ie0_ps1/<key>.
      final scope = Directory('${legacy.path}/ie0_ps1')..createSync(recursive: true);
      File('${scope.path}/api.ileny.app').writeAsStringSync('{"refresh_token":"cookie"}');
      File('${scope.path}/.index').writeAsStringSync('["api.ileny.app"]');

      final storage = SecureCookieStorage();
      await storage.migrateFromFileStorage(legacy);
      await storage.init(true, false);

      expect(await storage.read('api.ileny.app'), '{"refresh_token":"cookie"}');
      expect(await storage.read('.index'), '["api.ileny.app"]');
      expect(legacy.existsSync(), isFalse);
      await dir.delete(recursive: true);
    });

    test('round-trips through a persisted jar', () async {
      final uri = Uri.parse('https://api.ileny.app/api/v1/auth/refresh');
      final jar = PersistCookieJar(storage: SecureCookieStorage());
      await jar.saveFromResponse(uri, [Cookie('refresh_token', 'abc')..path = '/api/v1/auth']);

      final reopened = PersistCookieJar(storage: SecureCookieStorage());
      final cookies = await reopened.loadForRequest(uri);
      expect(cookies.single.value, 'abc');
    });
  });
}

DioException _offline() => DioException(
      requestOptions: RequestOptions(path: '/auth/refresh'),
      type: DioExceptionType.connectionError,
    );

DioException _status(int code) {
  final options = RequestOptions(path: '/auth/refresh');
  return DioException(
    requestOptions: options,
    response: Response<void>(requestOptions: options, statusCode: code),
    type: DioExceptionType.badResponse,
  );
}

ResponseBody _json(int status, Map<String, dynamic> body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      respond(options);

  @override
  void close({bool force = false}) {}
}
