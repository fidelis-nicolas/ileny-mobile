import 'dart:convert';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/network/auth_interceptor.dart';
import 'package:mobile/core/network/dio_client.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/state/auth_state.dart';
import 'package:mobile/features/recruitment/data/recruitment_repository.dart';
import 'package:mobile/features/recruitment/screens/internal_jobs_screen.dart';
import 'package:mobile/features/recruitment/screens/recruitment_screen.dart';

void main() {
  testWidgets('Recruiter can reach a candidate and advance the stage', (
    tester,
  ) async {
    final repository = _FakeRecruitment();
    await tester.pumpWidget(
      _root(
        repository,
        const RecruitmentScreen(
          access: RecruitmentAccess(
            workspace: true,
            internalJobs: false,
            manage: true,
            cvEnabled: true,
            careersBaseUrl: 'http://localhost',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Teacher'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Applications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ada Demo'));
    await tester.pumpAndSettle();
    expect(find.text('Applied'), findsOneWidget);
    await tester.tap(find.text('Move candidate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save decision'));
    await tester.pumpAndSettle();
    expect(repository.currentStage, 'REVIEW');
    expect(find.text('In review'), findsOneWidget);
  });

  testWidgets(
    'Internal application keeps its answers and request ID when retried',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repository = _FakeRecruitment();
      await tester.pumpWidget(
        _root(repository, const InternalJobScreen(slug: 'teacher')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Primary 5');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final screenScroll = find.byType(Scrollable).first;
      await tester.ensureVisible(find.byType(CheckboxListTile));
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Submit application'),
        120,
        scrollable: screenScroll,
      );
      await tester.tap(find.text('Submit application'));
      await tester.pumpAndSettle();
      expect(find.text('Try again.'), findsOneWidget);
      expect(find.text('Primary 5'), findsOneWidget);
      await tester.tap(find.text('Submit application'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Application received'),
        120,
        scrollable: screenScroll,
      );
      expect(find.text('Application received'), findsOneWidget);
      expect(repository.requests.length, 2);
      expect(repository.requests.toSet().length, 1);
      expect(repository.lastAnswers, [
        {'questionId': 'q1', 'answer': 'Primary 5'},
      ]);
    },
  );

  test(
    'A refreshed multipart request keeps the form and surfaces a conflict',
    () async {
      final token = _MemoryToken();
      final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'));
      final adapter = _MultipartAdapter();
      dio.httpClientAdapter = adapter;
      var refreshes = 0;
      var expired = false;
      dio.interceptors.add(
        AuthInterceptor(
          dio: dio,
          tokenStorage: token,
          refresh: () async {
            refreshes++;
            token.value = 'refreshed';
            return token.value;
          },
          onSessionExpired: () => expired = true,
        ),
      );
      final body = FormData.fromMap({
        'application': MultipartFile.fromString(
          '{"requestId":"same"}',
          contentType: DioMediaType('application', 'json'),
        ),
        'cv': MultipartFile.fromBytes(
          Uint8List.fromList([37, 80, 68, 70]),
          filename: 'sample.pdf',
          contentType: DioMediaType('application', 'pdf'),
        ),
      });
      await expectLater(
        dio.post<void>(
          '/recruitment/internal/teacher/applications',
          data: body,
        ),
        throwsA(
          isA<DioException>().having(
            (error) => error.response?.statusCode,
            'status',
            409,
          ),
        ),
      );
      expect(refreshes, 1);
      expect(expired, false);
      expect(adapter.headers, ['Bearer original', 'Bearer refreshed']);
      expect(adapter.bodies, everyElement(contains('{"requestId":"same"}')));
      expect(adapter.bodies, everyElement(contains('sample.pdf')));
      dio.close();
    },
  );
}

Widget _root(RecruitmentRepository repository, Widget page) {
  final token = TokenStorage();
  final dio = DioClient(
    tokenStorage: token,
    cookieJar: CookieJar(),
    onSessionExpired: () {},
  );
  return MultiProvider(
    providers: [
      Provider<RecruitmentRepository>.value(value: repository),
      ChangeNotifierProvider(
        create: (_) => AuthState(
          authRepository: AuthRepository(dioClient: dio, tokenStorage: token),
        ),
      ),
    ],
    child: MaterialApp(home: page),
  );
}

class _FakeRecruitment implements RecruitmentRepository {
  String currentStage = 'APPLIED';
  final requests = <String>[];
  List<RecruitmentJson>? lastAnswers;
  static const _job = {
    'id': 'job',
    'title': 'Teacher',
    'approvalState': 'APPROVED',
    'employmentType': 'FULL_TIME',
    'headcount': 1,
    'applicationCount': 1,
    'canManage': true,
    'stageTemplate': 'STANDARD',
    'criteria': ['Relevant teaching experience'],
  };

  RecruitmentJson get _application => {
    'id': 'app',
    'contact': {'firstName': 'Ada', 'lastName': 'Demo'},
    'stage': currentStage,
    'source': 'DIRECT',
    'receiptStatus': 'SENT',
    'version': 1,
  };

  @override
  Future<List<RecruitmentJson>> requisitions(int page) async => [_job];

  @override
  Future<RecruitmentJson> requisition(String id) async => _job;

  @override
  Future<List<RecruitmentJson>> applications(
    String job,
    int page, {
    String? stage,
    String? source,
  }) async => [_application];

  @override
  Future<RecruitmentJson> application(String job, String id) async => {
    'application': _application,
    'canMove': true,
  };

  @override
  Future<RecruitmentJson> hiring(String job, String id) async => const {};

  @override
  Future<void> move(
    String job,
    RecruitmentJson app,
    String stage,
    String? reason,
  ) async {
    currentStage = stage;
  }

  @override
  Future<RecruitmentJson> internalJob(String slug) async => {
    'slug': slug,
    'title': 'Internal vacancy',
    'employer': 'School',
    'description': 'Teach at the main campus.',
    'questions': [
      {'id': 'q1', 'prompt': 'Which class have you taught?', 'required': true},
    ],
    'privacyVersion': 'v1',
    'version': 1,
    'privacyNotice': 'Applicant privacy notice.',
  };

  @override
  Future<void> applyInternal(
    RecruitmentJson job,
    List<RecruitmentJson> answers,
    String requestId,
    XFile? cv,
  ) async {
    requests.add(requestId);
    lastAnswers = answers;
    if (requests.length == 1) throw ApiException(message: 'Try again.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MemoryToken extends TokenStorage {
  String value = 'original';

  @override
  String get accessToken => value;
}

class _MultipartAdapter implements HttpClientAdapter {
  final headers = <String>[];
  final bodies = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    headers.add(options.headers['Authorization'] as String);
    bodies.add(
      utf8.decode(
        (await requestStream!.toList()).expand((chunk) => chunk).toList(),
      ),
    );
    return ResponseBody.fromString(
      '{"message":"Conflict"}',
      headers.length == 1 ? 401 : 409,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
