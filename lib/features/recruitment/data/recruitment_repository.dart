import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/downloaded_file.dart';

typedef RecruitmentJson = Map<String, dynamic>;

extension RecruitmentFields on RecruitmentJson {
  String get id => text('id');
  String text(String key) => this[key] as String? ?? '';
  bool enabled(String key) => this[key] == true;
  int number(String key) => (this[key] as num?)?.toInt() ?? 0;
  List<RecruitmentJson> rows(String key) =>
      (this[key] as List?)?.cast<RecruitmentJson>() ?? const [];
  List<String> strings(String key) =>
      (this[key] as List?)?.cast<String>() ?? const [];
  RecruitmentJson object(String key) =>
      this[key] as RecruitmentJson? ?? const {};
}

class RecruitmentAccess {
  const RecruitmentAccess({
    required this.workspace,
    required this.internalJobs,
    required this.manage,
    required this.cvEnabled,
    required this.careersBaseUrl,
  });

  factory RecruitmentAccess.fromJson(RecruitmentJson json) => RecruitmentAccess(
    workspace: json.enabled('workspace'),
    internalJobs: json.enabled('internalJobs'),
    manage: json.enabled('manage'),
    cvEnabled: json.enabled('cvEnabled'),
    careersBaseUrl: json.text('careersBaseUrl'),
  );

  final bool workspace;
  final bool internalJobs;
  final bool manage;
  final bool cvEnabled;
  final String careersBaseUrl;

  Uri postingUrl(RecruitmentJson posting, {String? source}) {
    final base = Uri.parse(careersBaseUrl);
    // On an emulator the browser reaches the local careers service through
    // adb reverse. Deployed domains returned by the API are used as provided.
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((part) => part.isNotEmpty),
        'careers',
        posting.text('tenantSlug'),
        posting.text('slug'),
      ],
      queryParameters: source == null ? null : {'source': source},
    );
  }
}

class RecruitmentRepository {
  RecruitmentRepository({required DioClient dioClient}) : _dio = dioClient.dio;

  final Dio _dio;
  static const _root = '/recruitment';
  static const _jobs = '$_root/requisitions';
  static const pageSize = 30;

  Future<RecruitmentAccess> access() async =>
      RecruitmentAccess.fromJson(await _object('$_root/access'));

  Future<RecruitmentJson> directory() => _object('$_root/directory');

  Future<List<RecruitmentJson>> requisitions(int page) =>
      _list(_jobs, {'page': page});

  Future<RecruitmentJson> requisition(String id) => _object('$_jobs/$id');

  Future<void> saveRequisition(RecruitmentJson data, {String? id}) =>
      _write(id == null ? _jobs : '$_jobs/$id', data, edit: id != null);

  Future<void> reviewRequisition(
    String id,
    int version, {
    bool? approved,
    String? note,
  }) => _write(
    '$_jobs/$id/${approved == null ? 'request-approval' : 'review'}',
    {'version': version, 'approved': ?approved, 'note': ?note},
  );

  Future<List<RecruitmentJson>> postings(String job) =>
      _list('$_jobs/$job/postings');

  Future<void> savePosting(String job, RecruitmentJson data, {String? id}) =>
      _write(
        id == null ? '$_jobs/$job/postings' : '$_jobs/$job/postings/$id',
        data,
        edit: id != null,
      );

  Future<void> setPostingStatus(
    String job,
    RecruitmentJson posting, {
    bool close = false,
    DateTime? publishAt,
  }) => _write(
    '$_jobs/$job/postings/${posting.id}/${close ? 'close' : 'publish'}',
    {
      'version': posting.number('version'),
      'publishAt': ?publishAt?.toUtc().toIso8601String(),
    },
  );

  String _application(String job, String id) => '$_jobs/$job/applications/$id';

  Future<List<RecruitmentJson>> applications(
    String job,
    int page, {
    String? stage,
    String? source,
  }) => _list('$_jobs/$job/applications', {
    'page': page,
    'stage': ?stage,
    'source': ?source,
  });

  Future<RecruitmentJson> application(String job, String id) =>
      _object(_application(job, id));

  Future<void> move(
    String job,
    RecruitmentJson app,
    String stage,
    String? reason,
  ) => _write('${_application(job, app.id)}/stage', {
    'stage': stage,
    'reason': reason,
    'version': app.number('version'),
  });

  Future<void> score(String job, String id, List<RecruitmentJson> scores) =>
      _write('${_application(job, id)}/scorecard', {'scores': scores});

  Future<DownloadedFile> cv(String job, String id) =>
      _download('${_application(job, id)}/cv', 'candidate-cv.pdf');

  Future<void> retryReceipt(String job, String id) =>
      _write('${_application(job, id)}/retry-receipt', null);

  Future<DownloadedFile> exportApplication(String id) =>
      _download('$_root/privacy/applications/$id/export', 'application.json');

  Future<void> eraseApplication(String id) => _request(() async {
    await _dio.delete<void>('$_root/privacy/applications/$id');
  });

  Future<RecruitmentJson> hiring(String job, String id) =>
      _object('${_application(job, id)}/hiring');

  Future<void> addInterview(String job, String id, RecruitmentJson data) =>
      _write('${_application(job, id)}/interviews', data);

  Future<void> cancelInterview(String job, String id, String slot) =>
      _write('${_application(job, id)}/interviews/$slot/cancel', null);

  Future<DownloadedFile> calendar(String job, String id, String slot) =>
      _download(
        '${_application(job, id)}/interviews/$slot/calendar',
        'interview.ics',
      );

  Future<void> saveOffer(
    String job,
    String id,
    RecruitmentJson data, {
    String? offer,
  }) {
    final path = '${_application(job, id)}/offers';
    return _write(
      offer == null ? path : '$path/$offer',
      data,
      edit: offer != null,
    );
  }

  Future<void> offerAction(
    String job,
    String id,
    RecruitmentJson offer,
    String action, {
    bool? approved,
    String? note,
  }) => _write('${_application(job, id)}/offers/${offer.id}/$action', {
    'version': offer.number('version'),
    'approved': ?approved,
    'note': ?note,
  });

  Future<RecruitmentJson> enrolment(String job, String id) =>
      _object('${_application(job, id)}/enrolment');

  Future<void> hire(String job, String id, int version, int? probationDays) =>
      _write('${_application(job, id)}/hire', {
        'enrolmentVersion': version,
        'probationDays': ?probationDays,
      });

  Future<void> retryDelivery(String job, String id) =>
      _write('${_application(job, id)}/retry-notifications', null);

  Future<RecruitmentJson> funnel(int days, {String? job}) =>
      _object('$_root/funnel', {'days': days, 'job': ?job});

  Future<RecruitmentJson> support() => _object('$_root/support');

  Future<List<RecruitmentJson>> internalJobs(int page) =>
      _list('$_root/internal', {'page': page});

  Future<RecruitmentJson> internalJob(String slug) =>
      _object('$_root/internal/$slug');

  Future<void> applyInternal(
    RecruitmentJson job,
    List<RecruitmentJson> answers,
    String requestId,
    XFile? cv,
  ) async {
    final application = {
      'answers': answers,
      'requestId': requestId,
      'privacyVersion': job.text('privacyVersion'),
      'postingVersion': job.number('version'),
      'acknowledged': true,
    };
    final data = FormData();
    data.files.add(
      MapEntry(
        'application',
        MultipartFile.fromString(
          jsonEncode(application),
          contentType: DioMediaType('application', 'json'),
        ),
      ),
    );
    if (cv != null) {
      data.files.add(
        MapEntry(
          'cv',
          MultipartFile.fromBytes(
            await cv.readAsBytes(),
            filename: cv.name,
            contentType: DioMediaType('application', 'pdf'),
          ),
        ),
      );
    }
    await _request(
      () => _dio.post<void>(
        '$_root/internal/${job.text('slug')}/applications',
        data: data,
        options: Options(receiveTimeout: const Duration(seconds: 45)),
      ),
    );
  }

  Future<RecruitmentJson> _object(String path, [RecruitmentJson? query]) =>
      _request(
        () async => (await _dio.get<RecruitmentJson>(
          path,
          queryParameters: query,
        )).data!,
      );

  Future<List<RecruitmentJson>> _list(String path, [RecruitmentJson? query]) =>
      _request(
        () async => (await _dio.get<List>(
          path,
          queryParameters: query,
        )).data!.cast<RecruitmentJson>(),
      );

  Future<void> _write(
    String path,
    RecruitmentJson? data, {
    bool edit = false,
  }) => _request(() async {
    await _dio.request<void>(
      path,
      data: data,
      options: Options(method: edit ? 'PUT' : 'POST'),
    );
  });

  Future<DownloadedFile> _download(String path, String fallback) =>
      _request(() async {
        final response = await _dio.get<List<int>>(
          path,
          options: Options(responseType: ResponseType.bytes),
        );
        return DownloadedFile(
          bytes: response.data!,
          filename: filenameFromContentDisposition(
            response.headers.value('content-disposition'),
            fallback,
          ),
        );
      });

  Future<T> _request<T>(Future<T> Function() send) async {
    try {
      return await send();
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }
}
