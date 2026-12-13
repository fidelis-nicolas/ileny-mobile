class PayrollCycleResponse {
  const PayrollCycleResponse({
    required this.id,
    required this.month,
    required this.year,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.employeeCount,
    required this.totalGross,
    required this.totalDeductions,
    required this.totalNet,
    this.totalEmployerContributions = 0,
    double? totalEmployerCost,
    this.employeesWithoutPay = const [],
    this.oneOffItemsPending = false,
    this.calculationRevision,
    this.statutoryPending = false,
    this.statutoryReviewRequired = false,
  }) : totalEmployerCost = totalEmployerCost ?? totalGross;

  factory PayrollCycleResponse.fromJson(Map<String, dynamic> json) {
    final statutory = json['statutory'] as Map<String, dynamic>?;
    return PayrollCycleResponse(
      id: json['id'] as String,
      month: json['month'] as int,
      year: json['year'] as int,
      startDate: json['startDate'] as String,
      endDate: json['endDate'] as String,
      status: json['status'] as String,
      employeeCount: json['employeeCount'] as int,
      totalGross: (json['totalGross'] as num).toDouble(),
      totalDeductions: (json['totalDeductions'] as num).toDouble(),
      totalNet: (json['totalNet'] as num).toDouble(),
      totalEmployerContributions:
          (json['totalEmployerContributions'] as num?)?.toDouble() ?? 0,
      totalEmployerCost: (json['totalEmployerCost'] as num?)?.toDouble(),
      oneOffItemsPending: json['oneOffItemsPending'] as bool? ?? false,
      calculationRevision: json['calculationRevision'] as int?,
      statutoryPending: statutory?['pending'] as bool? ?? false,
      statutoryReviewRequired: statutory?['approvalBlocked'] as bool? ?? false,
      employeesWithoutPay: (json['employeesWithoutPay'] as List<dynamic>? ?? [])
          .map(
            (row) =>
                PayrollEmployeeWithoutPay.fromJson(row as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }

  final String id;
  final int month;
  final int year;
  final String startDate;
  final String endDate;
  final String status;
  final int employeeCount;
  final double totalGross;
  final double totalDeductions;
  final double totalNet;
  final double totalEmployerContributions;
  final double totalEmployerCost;
  final List<PayrollEmployeeWithoutPay> employeesWithoutPay;
  final bool oneOffItemsPending;
  final int? calculationRevision;
  final bool statutoryPending;
  final bool statutoryReviewRequired;
}

class PayrollEmployeeWithoutPay {
  const PayrollEmployeeWithoutPay({
    required this.id,
    required this.name,
    required this.number,
  });

  factory PayrollEmployeeWithoutPay.fromJson(Map<String, dynamic> json) {
    return PayrollEmployeeWithoutPay(
      id: json['employeeId'] as String,
      name: json['employeeName'] as String,
      number: json['employeeNumber'] as String,
    );
  }

  final String id;
  final String name;
  final String number;
}

class PayrollRunResponse {
  const PayrollRunResponse({
    required this.id,
    required this.employeeId,
    required this.employeeFullName,
    required this.employeeNumber,
    this.departmentName,
    required this.grossSalary,
    required this.deductions,
    required this.netSalary,
    required this.status,
    this.employerContributions = 0,
    double? employerCost,
    this.employerContributionLines = const [],
    this.oneOffEarnings = const [],
    this.oneOffDeductions = const [],
    this.statutoryAmounts = const [],
  }) : employerCost = employerCost ?? grossSalary;

  factory PayrollRunResponse.fromJson(Map<String, dynamic> json) {
    return PayrollRunResponse(
      id: json['id'] as String,
      employeeId: json['employeeId'] as String,
      employeeFullName: json['employeeFullName'] as String? ?? '',
      employeeNumber: json['employeeNumber'] as String? ?? '',
      departmentName: json['departmentName'] as String?,
      grossSalary: (json['grossSalary'] as num).toDouble(),
      deductions: (json['deductions'] as num).toDouble(),
      netSalary: (json['netSalary'] as num).toDouble(),
      status: json['status'] as String,
      employerContributions:
          (json['employerContributions'] as num?)?.toDouble() ?? 0,
      employerCost: (json['employerCost'] as num?)?.toDouble(),
      employerContributionLines:
          (json['employerContributionLines'] as List<dynamic>? ?? [])
              .map(
                (row) => PayrollLineItem.fromJson(row as Map<String, dynamic>),
              )
              .toList(growable: false),
      oneOffEarnings: _oneOffLines(json['earnings'] as List<dynamic>?),
      oneOffDeductions: _oneOffLines(json['deductionLines'] as List<dynamic>?),
      statutoryAmounts: (json['statutoryAmounts'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>()
          .map(PayrollStatutoryAmount.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final String employeeId;
  final String employeeFullName;
  final String employeeNumber;
  final String? departmentName;
  final double grossSalary;
  final double deductions;
  final double netSalary;
  final String status;
  final double employerContributions;
  final double employerCost;
  final List<PayrollLineItem> employerContributionLines;
  final List<PayrollLineItem> oneOffEarnings;
  final List<PayrollLineItem> oneOffDeductions;
  final List<PayrollStatutoryAmount> statutoryAmounts;

  static List<PayrollLineItem> _oneOffLines(List<dynamic>? rows) => (rows ?? [])
      .cast<Map<String, dynamic>>()
      .where((row) => row['oneOffType'] != null)
      .map(PayrollLineItem.fromJson)
      .toList(growable: false);
}

class PayrollStatutoryAmount {
  const PayrollStatutoryAmount({
    required this.scheme,
    required this.status,
    this.employeeAmount,
    this.exemptionBasis,
    this.ruleVersion,
    this.missingReason,
    this.legacyRetained = false,
  });

  factory PayrollStatutoryAmount.fromJson(Map<String, dynamic> json) {
    return PayrollStatutoryAmount(
      scheme: json['scheme'] as String,
      status: json['status'] as String,
      employeeAmount: (json['employeeAmount'] as num?)?.toDouble(),
      exemptionBasis: json['exemptionBasis'] as String?,
      ruleVersion:
          (json['calculation'] as Map<String, dynamic>?)?['ruleVersion']
              as String?,
      missingReason: json['missingReason'] as String?,
      legacyRetained: json['legacyRetained'] as bool? ?? false,
    );
  }

  final String scheme;
  final String status;
  final double? employeeAmount;
  final String? exemptionBasis;
  final String? ruleVersion;
  final String? missingReason;
  final bool legacyRetained;

  String get schemeLabel => scheme == 'PENSION' ? 'Pension' : scheme;

  String get statusLabel => switch (status) {
    'UNCONFIGURED' => 'Unconfigured',
    'MISSING' =>
      legacyRetained
          ? 'Missing amount. Recurring items still apply.'
          : 'Missing amount',
    'ENTERED' => 'Awaiting review',
    'CALCULATED' => 'Calculated',
    'REVIEWED' => 'Reviewed',
    'NOT_APPLICABLE' => 'Not applicable',
    _ => status,
  };
}

class PayrollLineItem {
  const PayrollLineItem({
    required this.name,
    required this.amount,
    this.oneOffType,
  });

  factory PayrollLineItem.fromJson(Map<String, dynamic> json) {
    return PayrollLineItem(
      name: json['name'] as String,
      amount: (json['amount'] as num).toDouble(),
      oneOffType: json['oneOffType'] as String?,
    );
  }

  final String name;
  final double amount;
  final String? oneOffType;

  String get label {
    final typeLabel = switch (oneOffType) {
      'BONUS' => 'Bonus',
      'COMMISSION' => 'Commission',
      'OVERTIME' => 'Overtime',
      'REIMBURSEMENT' => 'Reimbursement',
      'ARREARS' => 'Arrears',
      'SALARY_ADVANCE_RECOVERY' => 'Salary advance recovery',
      _ => null,
    };
    return typeLabel == null ? name : '$typeLabel · $name';
  }
}
