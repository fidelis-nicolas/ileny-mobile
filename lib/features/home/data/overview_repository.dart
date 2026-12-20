// ignore_for_file: prefer_initializing_formals
import 'package:dio/dio.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';

double _money(Object? value) => value == null ? 0 : (value as num).toDouble();

/// One day of "This week": its state and clock-in, as `/attendance/me/week` sends it.
class WeekDay {
  const WeekDay({required this.date, required this.label, required this.state, this.clockIn, this.clockOut, this.note});

  factory WeekDay.fromJson(Map<String, dynamic> json) => WeekDay(
        date: json['date'] as String,
        label: json['label'] as String,
        state: json['state'] as String,
        clockIn: json['clockIn'] as String?,
        clockOut: json['clockOut'] as String?,
        note: json['note'] as String?,
      );

  final String date;
  final String label;

  /// ON_TIME, LATE, HALF_DAY, ABSENT, ON_LEAVE, HOLIDAY, OFF or NOT_YET.
  final String state;
  final String? clockIn;
  final String? clockOut;
  final String? note;
}

class MyWeek {
  const MyWeek({required this.today, required this.days});

  factory MyWeek.fromJson(Map<String, dynamic> json) => MyWeek(
        today: json['today'] as String,
        days: (json['days'] as List).map((d) => WeekDay.fromJson(d as Map<String, dynamic>)).toList(),
      );

  final String today;
  final List<WeekDay> days;
}

/// One line of "For you".
class FeedItem {
  const FeedItem({required this.kind, required this.title, this.detail, required this.attention, this.target, this.due, this.amount});

  factory FeedItem.fromJson(Map<String, dynamic> json) => FeedItem(
        kind: json['kind'] as String,
        title: json['title'] as String,
        detail: json['detail'] as String?,
        attention: json['attention'] as bool? ?? false,
        target: json['target'] as String?,
        due: json['due'] as String?,
        amount: json['amount'] == null ? null : _money(json['amount']),
      );

  /// QUERY_REPLY, POLICY_TO_ACCEPT, PAYDAY or NEXT_OF_KIN.
  final String kind;
  final String title;
  final String? detail;

  /// Needs the person to act (copper dot) rather than news (grey dot).
  final bool attention;
  final String? target;
  final String? due;
  final double? amount;
}

/// This month's pay as payroll stands now, for the Pay tab's take-home figure.
class UpcomingPay {
  const UpcomingPay({
    required this.month,
    required this.year,
    required this.payDate,
    required this.approved,
    required this.gross,
    required this.tax,
    required this.pension,
    required this.lateness,
    required this.otherDeductions,
    required this.net,
  });

  factory UpcomingPay.fromJson(Map<String, dynamic> json) => UpcomingPay(
        month: json['month'] as int,
        year: json['year'] as int,
        payDate: json['payDate'] as String,
        approved: json['approved'] as bool? ?? false,
        gross: _money(json['gross']),
        tax: _money(json['tax']),
        pension: _money(json['pension']),
        lateness: _money(json['lateness']),
        otherDeductions: _money(json['otherDeductions']),
        net: _money(json['net']),
      );

  final int month;
  final int year;
  final String payDate;

  /// False while HR can still change it.
  final bool approved;
  final double gross;
  final double tax;
  final double pension;
  final double lateness;
  final double otherDeductions;
  final double net;
}

/// The signed-in employee's own summaries (backend OverviewController).
class OverviewRepository {
  OverviewRepository({required DioClient dioClient}) : _dioClient = dioClient;

  final DioClient _dioClient;

  Future<MyWeek> week() async {
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>('/attendance/me/week');
      return MyWeek.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<List<FeedItem>> feed() async {
    try {
      final response = await _dioClient.dio.get<List<dynamic>>('/me/feed');
      return response.data!.map((item) => FeedItem.fromJson(item as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// Null when no payroll includes the caller yet (the server answers 204).
  Future<UpcomingPay?> upcomingPay() async {
    try {
      final response = await _dioClient.dio.get<dynamic>('/payslips/me/upcoming');
      if (response.statusCode == 204 || response.data is! Map) return null;
      return UpcomingPay.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }
}
