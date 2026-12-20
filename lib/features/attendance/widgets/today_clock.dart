import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/location/location_service.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/ileny_theme.dart';
import '../../auth/state/auth_state.dart';
import '../data/attendance_models.dart';
import '../data/attendance_repository.dart';
import '../screens/qr_scan_screen.dart';

/// Today's clock-in, as on the design's phone home screen: the arch-shaped [ClockButton], one
/// line saying where the day stands, and the QR code as the quieter alternative.
///
/// It owns loading today's record and all four clock actions (GPS and QR, in and out), so the
/// Home tab and the Attendance screen share one implementation of the geofence and QR rules.
/// [onChanged] fires after a successful clock so a host can refresh its own history.
class TodayClock extends StatefulWidget {
  const TodayClock({super.key, this.onChanged});

  final VoidCallback? onChanged;

  @override
  State<TodayClock> createState() => TodayClockState();
}

class TodayClockState extends State<TodayClock> {
  AttendanceResponse? _today;
  String? _overnightDate;
  bool _loading = true;
  bool _clocking = false;
  String? _error;
  final _locationService = LocationService();
  late DateTime _now;
  Timer? _ticker;

  /// How far the phone's clock is from the server's, and the organisation's UTC offset, both
  /// from `GET /time`. The face shows phone time plus [_skew] at [_offset]: the server's wall
  /// clock, ticking locally. Null until the server answers, or when it is older than that endpoint.
  Duration? _skew;
  Duration? _offset;

  /// Where the phone is against the branches, read before clock-in. Optional: checked quietly
  /// when location is already allowed, otherwise on a tap. The clock-in is checked by the server
  /// either way; this only tells the person before they try.
  LocationCheck? _where;
  bool _checkingWhere = false;

  String get _employeeId => context.read<AuthState>().currentUser!.employeeId!;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    // The face shows the time to the minute; a tick every 15s keeps it within a few seconds of
    // the minute changing without a timer per second. The time recorded is the server's.
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    reload();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// Re-reads today's record: after pull-to-refresh, or when the app comes back to the front.
  Future<void> reload() async {
    final repository = context.read<AttendanceRepository>();
    setState(() {
      _loading = true;
      _error = null;
    });
    // Not awaited with the rest: the face can tick on the phone's time until the server answers.
    unawaited(repository.serverTime().then((server) {
      if (server == null || !mounted) return;
      setState(() {
        _skew = server.instant.difference(DateTime.now().toUtc());
        _offset = server.offset;
      });
    }));
    unawaited(_checkWhere(ask: false));
    try {
      final roster = await repository.myRoster().onError<ApiException>((_, _) => null);
      final locations =
          roster == null ? await repository.myLocationSchedule().onError<ApiException>((_, _) => null) : null;
      // The server's "today", not the phone's: an overnight shift is filed under its start date.
      final serverToday = DateTime.tryParse(roster?.today ?? locations?.today ?? '') ?? DateTime.now();
      final todayIso = DateFormat('yyyy-MM-dd').format(serverToday);
      final workDate = roster?.attendanceDate ?? todayIso;
      final history = await repository.history(_employeeId, page: 0, size: 31);
      AttendanceResponse? today;
      for (final record in history.content) {
        if (record.attendanceDate == workDate) {
          today = record;
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _today = today;
        _overnightDate = workDate == todayIso ? null : workDate;
      });
    } on ApiException catch (e) {
      // A 403 here is an account that can clock in but not read its history. The button
      // still works; only the status line is unknown, so no error is shown for it.
      if (mounted && e.statusCode != 403) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkWhere({required bool ask}) async {
    final repository = context.read<AttendanceRepository>();
    setState(() => _checkingWhere = true);
    try {
      final position = ask ? await _locationService.getCurrentPosition() : await _locationService.positionIfAllowed();
      if (position == null) return;
      final where = await repository.locationCheck(position.latitude, position.longitude);
      if (mounted) setState(() => _where = where);
    } on LocationException catch (e) {
      if (mounted && ask) _showError(e.message);
    } on ApiException catch (e) {
      if (mounted && ask) _showError(e.message);
    } finally {
      if (mounted) setState(() => _checkingWhere = false);
    }
  }

  /// One line about where the phone is, or null when there is nothing worth saying.
  String? _whereLine() {
    final where = _where;
    if (where == null) return null;
    switch (where.state) {
      case 'AT_BRANCH':
        return 'You are at the ${where.branchName ?? 'branch'}';
      case 'OUTSIDE':
        final distance = where.distanceMeters;
        final far = distance == null ? 'out of range' : distance >= 1000
            ? '${(distance / 1000).toStringAsFixed(1)} km from'
            : '$distance m from';
        final range = where.radiusMeters == null ? '' : ' (you need to be within ${where.radiusMeters} m)';
        return distance == null ? 'You are out of range of ${where.branchName ?? 'your branch'}' : 'You are $far ${where.branchName ?? 'your branch'}$range';
      default:
        return null;
    }
  }

  Future<void> _run(Future<AttendanceResponse> Function() action, {bool explainGeofence = true}) async {
    setState(() => _clocking = true);
    try {
      final record = await action();
      if (!mounted) return;
      setState(() {
        _today = record;
        _where = null;
      });
      widget.onChanged?.call();
    } on LocationException catch (e) {
      if (mounted) _showError(e.message);
    } on ApiException catch (e) {
      if (mounted) _showError(explainGeofence ? _explainGeofenceError(e) : e.message);
    } finally {
      if (mounted) setState(() => _clocking = false);
    }
  }

  Future<void> _clockIn() {
    final repository = context.read<AttendanceRepository>();
    return _run(() async {
      final position = await _locationService.getCurrentPosition();
      return repository.clockIn(latitude: position.latitude, longitude: position.longitude);
    });
  }

  /// QR clock-in, for branches that post a code instead of (or as well as) relying on GPS.
  Future<void> _clockInWithQrCode() async {
    final qrToken = await _scanQrToken();
    if (qrToken == null || !mounted) return;
    final repository = context.read<AttendanceRepository>();
    await _run(() => repository.clockInWithQrCode(qrToken: qrToken), explainGeofence: false);
  }

  /// The geofence clock-out. It no longer matters how the day was opened: the backend validates
  /// the method used now. A day opened by hand or by a biometric device carries no proof of
  /// presence and is closed with none, which the backend reads as that record's own source.
  Future<void> _clockOut() {
    final source = _today?.source;
    final byLocation = source == 'GEOFENCE' || source == 'QR_CODE';
    final repository = context.read<AttendanceRepository>();
    final employeeId = _employeeId;
    return _run(() async {
      double? latitude;
      double? longitude;
      if (byLocation) {
        final position = await _locationService.getCurrentPosition();
        latitude = position.latitude;
        longitude = position.longitude;
      }
      return repository.clockOut(
        employeeId,
        source: byLocation ? 'GEOFENCE' : null,
        latitude: latitude,
        longitude: longitude,
      );
    });
  }

  /// QR clock-out, available whatever the day was opened with.
  Future<void> _clockOutWithQrCode() async {
    final qrToken = await _scanQrToken();
    if (qrToken == null || !mounted) return;
    final repository = context.read<AttendanceRepository>();
    final employeeId = _employeeId;
    await _run(() => repository.clockOut(employeeId, source: 'QR_CODE', qrToken: qrToken), explainGeofence: false);
  }

  Future<String?> _scanQrToken() {
    return Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const QrScanScreen()));
  }

  /// The backend's geofence message already states the distance; add what to do about it.
  String _explainGeofenceError(ApiException e) {
    if (e.statusCode == 403 && e.message.toLowerCase().contains('geofence')) {
      return '${e.message}. Move within range of your branch and try again.';
    }
    return e.message;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// The time on the button: the server's, in the organisation's zone, when it is known.
  String _faceTime() {
    if (_skew == null || _offset == null) return DateFormat('HH:mm').format(_now);
    // A UTC DateTime shifted by the offset formats as the organisation's wall time.
    return DateFormat('HH:mm').format(_now.toUtc().add(_skew!).add(_offset!));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final clockedIn = _today?.clockIn != null && _today?.clockOut == null;
    final completed = _today?.clockOut != null;

    final label = _clocking
        ? 'Sending…'
        : completed
            ? 'Done for today'
            : clockedIn
                ? 'Clock out'
                : 'Clock in';

    final branch = clockedIn ? _today?.clockInBranch : _today?.clockOutBranch;
    final status = _loading
        ? 'Checking today…'
        : completed
            ? 'Clocked out at ${formatClock(_today!.clockOut)}'
            : clockedIn
                ? 'Clocked in at ${formatClock(_today!.clockIn)}'
                : 'Not clocked in yet';

    return Column(
      children: [
        if (_overnightDate != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Overnight shift from ${formatDay(_overnightDate)}',
              style: TextStyle(fontSize: 14, color: c.inkMuted),
            ),
          ),
        ClockButton(
          time: _faceTime(),
          label: label,
          active: !clockedIn && !completed,
          onPressed: _loading || _clocking || completed
              ? null
              : clockedIn
                  ? _clockOut
                  : _clockIn,
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            branch == null ? status : '$status · $branch',
            textAlign: TextAlign.center,
            style: tabular.copyWith(fontSize: 15, color: c.inkSoft),
          ),
        ),
        if (!clockedIn && !completed && !_loading) ...[
          const SizedBox(height: 6),
          if (_whereLine() != null)
            Text(
              _whereLine()!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: _where?.state == 'OUTSIDE' ? c.attentionInk : c.inkMuted),
            )
          else
            TextButton(
              onPressed: _checkingWhere ? null : () => _checkWhere(ask: true),
              child: Text(_checkingWhere ? 'Checking where you are…' : 'Check I am in range'),
            ),
        ],
        if (_error != null) ...[
          const SizedBox(height: 6),
          Text(_error!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: c.attentionInk)),
        ],
        if (!completed)
          TextButton.icon(
            onPressed: _clocking || _loading ? null : (clockedIn ? _clockOutWithQrCode : _clockInWithQrCode),
            icon: const Icon(Icons.qr_code_scanner, size: 18),
            label: Text(clockedIn ? 'Clock out with a QR code' : 'Clock in with a QR code'),
          ),
      ],
    );
  }
}
