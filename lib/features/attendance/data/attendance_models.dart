class AttendanceResponse {
  const AttendanceResponse({
    required this.id,
    required this.employeeId,
    required this.employeeFullName,
    required this.attendanceDate,
    this.clockIn,
    this.clockOut,
    this.workHours,
    required this.source,
    this.clockOutSource,
    this.clockInBranch,
    this.clockOutBranch,
    required this.status,
  });

  factory AttendanceResponse.fromJson(Map<String, dynamic> json) {
    return AttendanceResponse(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String,
      employeeFullName: json['employeeFullName'] as String? ?? '',
      attendanceDate: json['attendanceDate'] as String,
      clockIn: json['clockIn'] as String?,
      clockOut: json['clockOut'] as String?,
      workHours: (json['workHours'] as num?)?.toDouble(),
      source: json['source'] as String,
      clockOutSource: json['clockOutSource'] as String?,
      clockInBranch: (json['clockInBranch'] as Map<String, dynamic>?)?['name'] as String?,
      clockOutBranch: (json['clockOutBranch'] as Map<String, dynamic>?)?['name'] as String?,
      status: json['status'] as String,
    );
  }

  final String id;
  final String employeeId;
  final String employeeFullName;
  final String attendanceDate;
  final String? clockIn;
  final String? clockOut;
  final double? workHours;
  /// How the day was opened.
  final String source;

  /// How the day was closed, which need not match [source]. Null while still
  /// clocked in, and on records written before the clock-out method was kept.
  final String? clockOutSource;
  final String? clockInBranch;
  final String? clockOutBranch;

  final String status;
}

class AttendanceRosterWeek {
  const AttendanceRosterWeek({required this.today, required this.attendanceDate, required this.days});

  factory AttendanceRosterWeek.fromJson(Map<String, dynamic> json) {
    return AttendanceRosterWeek(
      today: json['today'] as String,
      attendanceDate: json['attendanceDate'] as String,
      days: (json['days'] as List<dynamic>)
          .map((entry) => AttendanceRosterDay.fromJson(entry as Map<String, dynamic>))
          .toList(),
    );
  }

  final String today;
  final String attendanceDate;
  final List<AttendanceRosterDay> days;
}

class AttendanceRosterDay {
  const AttendanceRosterDay({required this.date, required this.availability, this.name, this.startsAt, this.endsAt});

  factory AttendanceRosterDay.fromJson(Map<String, dynamic> json) {
    return AttendanceRosterDay(
      date: DateTime.parse(json['date'] as String),
      availability: json['availability'] as String,
      name: json['shiftName'] as String?,
      startsAt: json['startsAt'] as String?,
      endsAt: json['endsAt'] as String?,
    );
  }

  final DateTime date;
  final String availability;
  final String? name;
  final String? startsAt;
  final String? endsAt;
}

class AttendanceLocationSchedule {
  const AttendanceLocationSchedule({required this.today, this.primaryBranch, required this.assignments});

  factory AttendanceLocationSchedule.fromJson(Map<String, dynamic> json) {
    return AttendanceLocationSchedule(
      today: json['today'] as String,
      primaryBranch: (json['primaryBranch'] as Map<String, dynamic>?)?['name'] as String?,
      assignments: (json['assignments'] as List<dynamic>)
          .map((entry) => AttendanceBranchAssignment.fromJson(entry as Map<String, dynamic>))
          .toList(),
    );
  }

  final String today;
  final String? primaryBranch;
  final List<AttendanceBranchAssignment> assignments;
}

class AttendanceBranchAssignment {
  const AttendanceBranchAssignment({required this.branch, required this.startsOn, required this.endsOn});

  factory AttendanceBranchAssignment.fromJson(Map<String, dynamic> json) {
    return AttendanceBranchAssignment(
      branch: (json['branch'] as Map<String, dynamic>)['name'] as String,
      startsOn: DateTime.parse(json['startsOn'] as String),
      endsOn: DateTime.parse(json['endsOn'] as String),
    );
  }

  final String branch;
  final DateTime startsOn;
  final DateTime endsOn;
}

/// A correction request and its approval state. Note there is no field for
/// proposed times — the record carries only the employee's reason, which is
/// why approving one does not itself change the attendance record.
class AttendanceCorrection {
  const AttendanceCorrection({
    required this.id,
    required this.attendanceId,
    required this.employeeId,
    required this.reason,
    required this.status,
    this.approvedAt,
  });

  factory AttendanceCorrection.fromJson(Map<String, dynamic> json) {
    return AttendanceCorrection(
      id: json['id'] as String,
      attendanceId: json['attendanceId'] as String,
      employeeId: json['employeeId'] as String,
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String,
      approvedAt: json['approvedAt'] as String?,
    );
  }

  final String id;
  final String attendanceId;
  final String employeeId;
  final String reason;

  /// PENDING, APPROVED, or REJECTED.
  final String status;
  final String? approvedAt;
}

class AttendanceSummaryResponse {
  const AttendanceSummaryResponse({
    required this.employeeId,
    required this.employeeFullName,
    required this.month,
    required this.year,
    required this.daysPresent,
    required this.daysAbsent,
    required this.daysLate,
    required this.totalWorkHours,
  });

  factory AttendanceSummaryResponse.fromJson(Map<String, dynamic> json) {
    return AttendanceSummaryResponse(
      employeeId: json['employeeId'] as String,
      employeeFullName: json['employeeFullName'] as String? ?? '',
      month: json['month'] as int,
      year: json['year'] as int,
      daysPresent: json['daysPresent'] as int,
      daysAbsent: json['daysAbsent'] as int,
      daysLate: json['daysLate'] as int,
      totalWorkHours: (json['totalWorkHours'] as num?)?.toDouble() ?? 0,
    );
  }

  final String employeeId;
  final String employeeFullName;
  final int month;
  final int year;
  final int daysPresent;
  final int daysAbsent;
  final int daysLate;
  final double totalWorkHours;
}

/// `GET /time`: the server's moment and the organisation's timezone.
///
/// [now] keeps the organisation's UTC offset (e.g. +01:00) separately from the instant, because
/// the clock face shows the organisation's wall time, not the phone's, and [DateTime] alone
/// can only be UTC or the phone's own zone.
class ServerTime {
  ServerTime({required this.instant, required this.offset, required this.timezone});

  final DateTime instant;
  final Duration offset;
  final String timezone;

  factory ServerTime.fromJson(Map<String, dynamic> json) {
    final now = json['now'] as String;
    final match = RegExp(r'([+-])(\d{2}):(\d{2})$').firstMatch(now);
    var offset = Duration.zero;
    if (match != null) {
      offset = Duration(hours: int.parse(match.group(2)!), minutes: int.parse(match.group(3)!));
      if (match.group(1) == '-') offset = -offset;
    }
    return ServerTime(
      instant: DateTime.parse(now).toUtc(),
      offset: offset,
      timezone: json['timezone'] as String? ?? '',
    );
  }
}

/// Where the phone is against the branches the employee may clock in at, from
/// `GET /attendance/me/location-check`. Read before clock-in so the screen can say "You're at the
/// Ikeja branch" or how far off they are; the clock-in itself is still checked by the server.
class LocationCheck {
  LocationCheck({required this.state, this.branchName, this.distanceMeters, this.radiusMeters});

  /// AT_BRANCH, OUTSIDE, NOT_SET (no branch has a location yet) or NO_BRANCH.
  final String state;
  final String? branchName;
  final int? distanceMeters;
  final int? radiusMeters;

  factory LocationCheck.fromJson(Map<String, dynamic> json) => LocationCheck(
        state: json['state'] as String? ?? 'NOT_SET',
        branchName: json['branchName'] as String?,
        distanceMeters: (json['distanceMeters'] as num?)?.round(),
        radiusMeters: (json['radiusMeters'] as num?)?.round(),
      );
}

/// One of the signed-in employee's lateness charges, from `GET /attendance-penalties/me`.
class LatenessCharge {
  LatenessCharge({
    required this.id,
    required this.date,
    required this.rule,
    required this.amount,
    required this.payrollStatus,
    required this.waived,
    this.waiverRequestStatus,
    this.declineReason,
    required this.canAsk,
  });

  final String id;
  final String date;
  final String rule;
  final double amount;
  final String payrollStatus;
  final bool waived;

  /// PENDING, APPROVED or DECLINED once asked; null before.
  final String? waiverRequestStatus;
  final String? declineReason;
  final bool canAsk;

  factory LatenessCharge.fromJson(Map<String, dynamic> json) => LatenessCharge(
        id: json['id'] as String,
        date: json['date'] as String,
        rule: json['rule'] as String? ?? 'Lateness',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        payrollStatus: json['payrollStatus'] as String? ?? 'OPEN',
        waived: json['waived'] as bool? ?? false,
        waiverRequestStatus: json['waiverRequestStatus'] as String?,
        declineReason: json['declineReason'] as String?,
        canAsk: json['canAsk'] as bool? ?? false,
      );
}
