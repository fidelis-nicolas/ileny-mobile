import 'package:dio/dio.dart';

import '../../core/network/api_exception.dart';
import '../../core/network/dio_client.dart';
import '../../core/network/downloaded_file.dart';

class PolicyVersion {
  PolicyVersion.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      title = json['title'] as String,
      description = json['description'] as String?,
      kind = json['kind'] as String,
      number = json['versionNumber'] as int,
      current = json['current'] as bool,
      canAcknowledge = json['canAcknowledge'] as bool,
      acknowledgedAt = DateTime.tryParse(
        json['acknowledgedAt'] as String? ?? '',
      );

  final String id;
  final String title;
  final String? description;
  final String kind;
  final int number;
  final bool current;
  final bool canAcknowledge;
  final DateTime? acknowledgedAt;

  String get kindLabel => switch (kind) {
    'HANDBOOK' => 'Handbook',
    'SOP' => 'SOP',
    _ => 'Policy',
  };
}

class PolicyPage {
  const PolicyPage({required this.versions, required this.hasNext});

  final List<PolicyVersion> versions;
  final bool hasNext;
}

class PolicyRepository {
  PolicyRepository({required DioClient dioClient}) : _dio = dioClient.dio;

  final Dio _dio;

  Future<PolicyPage> mine({required bool history, required int page}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/policies/mine',
        queryParameters: {'history': history, 'page': page},
      );
      final json = response.data!;
      return PolicyPage(
        versions: (json['versions'] as List<dynamic>)
            .map((row) => PolicyVersion.fromJson(row as Map<String, dynamic>))
            .toList(),
        hasNext: json['hasNext'] as bool,
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<DownloadedFile> download(PolicyVersion version) async {
    try {
      final response = await _dio.get<List<int>>(
        '/policies/versions/${version.id}/pdf',
        options: Options(responseType: ResponseType.bytes),
      );
      return DownloadedFile(
        bytes: response.data!,
        filename: attachmentFilename(
          '${version.title} v${version.number}',
          'document.pdf',
        ),
      );
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }

  Future<void> acknowledge(String id) async {
    try {
      await _dio.post<void>('/policies/versions/$id/acknowledge');
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    }
  }
}
