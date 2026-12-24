// ignore_for_file: prefer_initializing_formals
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/page_response.dart';
import 'attendance_models.dart';

class AttendanceRepository {
  AttendanceRepository({required DioClient dioClient}) : _dioClient = dioClient;

  final DioClient _dioClient;

  /// Self-service clock-in: omits `employeeId` so the backend resolves the
  /// employee from the authenticated user rather than trusting a client-sent
  /// id. `source: GEOFENCE` makes the backend verify `latitude`/`longitude`
  /// against the geofences of the employee's permitted branches.
  Future<AttendanceResponse> clockIn({
    required double latitude,
    required double longitude,
  }) {
    return _clockIn({
      'source': 'GEOFENCE',
      'latitude': latitude,
      'longitude': longitude,
    });
  }

  /// QR clock-in: the employee scans the code posted at their branch and the
  /// backend checks the token against the employee's permitted branches.
  ///
  /// The backend gates this on a paid subscription and on `QR_CODE` being in
  /// the tenant's `allowedAttendanceSources`; both refusals come back as 403s
  /// whose messages the UI shows as-is.
  Future<AttendanceResponse> clockInWithQrCode({required String qrToken}) {
    return _clockIn({'source': 'QR_CODE', 'qrToken': qrToken});
  }

  Future<AttendanceResponse> _clockIn(Map<String, dynamic> data) {
    return _punch('/attendance/clock-in', data);
  }

  /// Sends one tap of the clock button. The tap gets one Idempotency-Key, and a request that
  /// never got an answer (the connection dropped, or the reply timed out) is sent once more with
  /// the same key: the server recognises it and returns the record the first one made, instead
  /// of "Already clocked in today". A refusal the server did answer is never retried.
  Future<AttendanceResponse> _punch(String path, Map<String, dynamic> data) async {
    final options = Options(headers: {'Idempotency-Key': const Uuid().v4()});
    for (var attempt = 1; ; attempt++) {
      try {
        final response = await _dioClient.dio.post<Map<String, dynamic>>(path, data: data, options: options);
        return AttendanceResponse.fromJson(response.data!);
      } on DioException catch (e) {
        final unanswered = e.type == DioExceptionType.connectionError ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.connectionTimeout;
        if (unanswered && attempt < 2) continue;
        throw ApiException.fromDioException(e);
      }
    }
  }

  /// The server's time in the organisation's timezone, for the clock face. Null when the server
  /// is older than this endpoint, and the face then falls back to the phone's clock.
  Future<ServerTime?> serverTime() async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>('/time');
      return ServerTime.fromJson(response.data!);
    } on DioException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Clock-out runs the same source validation as clock-in, but against the
  /// method being used *now*: [source] need not be the one the day was opened
  /// with, so a QR clock-in at the gate can be closed by GPS from a desk where
  /// the organisation allows both.
  ///
  /// The evidence still has to match the method — GEOFENCE needs
  /// `latitude`/`longitude` inside the branch radius, QR_CODE a freshly scanned
  /// [qrToken]. The backend uses the clock-in's source when no method or proof is supplied.
  Future<AttendanceResponse> clockOut(
    String employeeId, {
    String? source,
    double? latitude,
    double? longitude,
    String? qrToken,
  }) {
    return _punch('/attendance/$employeeId/clock-out', {
      'source': ?source,
      'latitude': ?latitude,
      'longitude': ?longitude,
      'qrToken': ?qrToken,
    });
  }

  Future<AttendanceRosterWeek?> myRoster() async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>('/attendance/roster/me');
      return AttendanceRosterWeek.fromJson(response.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDioException(e);
    }
  }

  /// Where the phone is against the employee's branches. Null when the server is older than this
  /// endpoint or the account may not clock in, so the screen simply says nothing.
  Future<LocationCheck?> locationCheck(double latitude, double longitude) async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>(
        '/attendance/me/location-check',
        queryParameters: {'lat': latitude, 'lng': longitude},
      );
      return LocationCheck.fromJson(response.data!);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 404 || code == 403) return null;
      throw ApiException.fromDioException(e);
    }
  }

  /// The signed-in employee's lateness charges, newest first.
  Future<List<LatenessCharge>> myLatenessCharges() async {
    try {
      final response = await _dioClient.dio.get<List<dynamic>>('/attendance-penalties/me');
      return (response.data ?? const [])
          .map((item) => LatenessCharge.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return const [];
      throw ApiException.fromDioException(e);
    }
  }

  /// Asks for a lateness charge to be waived; a manager decides.
  Future<void> askForWaiver(String chargeId, String reason) async {
    try {
      await _dioClient.dio.post<void>('/attendance-penalties/me/$chargeId/waiver-request', data: {'reason': reason});
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AttendanceLocationSchedule?> myLocationSchedule() async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>(
        '/attendance/location-assignments/me',
      );
      return AttendanceLocationSchedule.fromJson(response.data!);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDioException(e);
    }
  }

  Future<PageResponse<AttendanceResponse>> history(
    String employeeId, {
    int page = 0,
    int size = 20,
  }) async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>(
        '/attendance/employee/$employeeId',
        queryParameters: {'page': page, 'size': size},
      );
      return PageResponse.fromJson(response.data!, AttendanceResponse.fromJson);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AttendanceSummaryResponse> summary(
    String employeeId, {
    required int month,
    required int year,
  }) async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>(
        '/attendance/summary/$employeeId',
        queryParameters: {'month': month, 'year': year},
      );
      return AttendanceSummaryResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Flags a problem with one of the caller's own attendance records. Like
  /// clock-in, it omits any employee id — the backend resolves the employee
  /// from the authenticated user.
  ///
  /// Two things this deliberately cannot do, both backend contract rather than
  /// client limitation: it raises a note against an *existing* record (a date
  /// with no record at all 404s with "No attendance record found for that
  /// date"), and it proposes no times — approval records that the employee's
  /// account of the day was accepted, and the register still has to be
  /// overwritten separately for hours and pay to change.
  ///
  /// Whoever does that overwriting is HR, at every scope: approving a correction
  /// and writing the corrected entry take the tenant-wide `attendance:approve`
  /// and `attendance:update`, neither of which has a `:dept` form and neither of
  /// which a head of department holds. This app calls neither — submitting is
  /// `attendance:create`, which every employee has, so a head of department
  /// files a correction here exactly as their staff do.
  Future<AttendanceCorrection> submitCorrection({
    required String date,
    required String reason,
  }) async {
    try {
      final response = await _dioClient.dio.post<Map<String, dynamic>>(
        '/attendance/corrections',
        data: {'date': date, 'reason': reason},
      );
      return AttendanceCorrection.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Org-wide attendance for a single day — the existing endpoint the Home
  /// KPI tile's "today's attendance rate" is sourced from (see plan.txt
  /// Phase 1); not a new report endpoint.
  Future<List<AttendanceResponse>> daily({DateTime? date}) async {
    try {
      final response = await _dioClient.dio.get<List<dynamic>>(
        '/attendance/daily',
        queryParameters: date != null ? {'date': _isoDate(date)} : null,
      );
      return response.data!
          .map((e) => AttendanceResponse.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<AttendanceResponse> kioskPunch(String token, String action) async {
    try {
      final response = await _dioClient.dio.post<Map<String, dynamic>>(
        '/attendance/kiosk/punch', data: {'token': token, 'action': action});
      return AttendanceResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  String _isoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
