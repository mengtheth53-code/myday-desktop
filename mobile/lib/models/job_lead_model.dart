/// Data model for **My Job** — ABA Bank Small Business Loan Officer Lead & Pipeline CRM.
/// Organized into 3 workflow sections:
/// 1. Core Lead & Pipeline Data
/// 2. Financial, CBC & Credit Data
/// 3. Collateral, Site Visit & Post-Disbursement
class JobLeadModel {
  // Constants for structured dropdowns
  static const List<String> clientTypes = [
    'New Lead',
    'Existing ABA Client',
  ];

  static const List<String> businessTypes = [
    'Retail/Shop',
    'Service',
    'Workshop/Craft',
    'Food/Cafe',
    'Other',
  ];

  static const List<String> currencies = ['USD', 'KHR'];

  static const List<String> loanPurposes = [
    'Working Capital',
    'CAPEX',
    'Expansion',
    'Mixed',
  ];

  static const List<String> pipelineStages = [
    'New Lead',
    'Site Visit Scheduled',
    'Docs & CBC Check',
    'Credit Review',
    'Collateral & Disbursement',
    'Active & Monitoring',
    'Closed - Won',
    'Closed - Lost',
  ];

  static const List<String> legalDocStatuses = [
    'Patent/License Available',
    'Informal/Local Only',
    'Pending',
  ];

  static const List<String> cbcStatuses = [
    'Not Checked',
    'Clean',
    'Minor Delay',
    'Issue',
    'Needs Review',
  ];

  static const List<String> collateralTypes = [
    'Hard Title',
    'Soft Title',
    'Shop/Stall Cert',
    'Deposit/Guarantee',
    'None/Other',
  ];

  static const List<String> landOfficeStatuses = [
    'Not Started',
    'In Process',
    'Completed',
  ];

  static const List<String> repaymentHealthOptions = [
    'On Time',
    'Watchlist',
    'Delinquent - Follow Up',
  ];

  final int id;

  // 1. Core Lead & Pipeline Data
  final String leadCode;
  final String clientName;
  final String phoneNumber;
  final String clientType;
  final String businessName;
  final String businessType;
  final String? locationArea;
  final double requestedAmount;
  final String requestedCurrency;
  final String loanPurpose;
  final String pipelineStage;
  final String? nextFollowUpDate;
  final String? quickNote;

  // 2. Financial, CBC & Credit Data
  final String? businessYears;
  final String legalDocStatus;
  final double monthlyRevenue;
  final double monthlyOperatingExpense;
  final double existingDebtMonthly;
  final double netCashFlow;
  final String cbcStatus;
  final int proposedTenorMonths;
  final double estimatedInstallment;

  // 3. Collateral, Site Visit & Post-Disbursement
  final String collateralType;
  final String? collateralOwner;
  final String? collateralLocation;
  final double estimatedCollateralValue;
  final String? siteVisitDate;
  final String? siteVisitFindings;
  final String landOfficeStatus;
  final String? disbursementDate;
  final String repaymentHealth;

  final String? createdAt;
  final String? updatedAt;

  const JobLeadModel({
    required this.id,
    required this.leadCode,
    required this.clientName,
    required this.phoneNumber,
    this.clientType = 'New Lead',
    required this.businessName,
    this.businessType = 'Retail/Shop',
    this.locationArea,
    this.requestedAmount = 0,
    this.requestedCurrency = 'USD',
    this.loanPurpose = 'Working Capital',
    this.pipelineStage = 'New Lead',
    this.nextFollowUpDate,
    this.quickNote,
    this.businessYears,
    this.legalDocStatus = 'Patent/License Available',
    this.monthlyRevenue = 0,
    this.monthlyOperatingExpense = 0,
    this.existingDebtMonthly = 0,
    this.netCashFlow = 0,
    this.cbcStatus = 'Not Checked',
    this.proposedTenorMonths = 24,
    this.estimatedInstallment = 0,
    this.collateralType = 'Hard Title',
    this.collateralOwner,
    this.collateralLocation,
    this.estimatedCollateralValue = 0,
    this.siteVisitDate,
    this.siteVisitFindings,
    this.landOfficeStatus = 'Not Started',
    this.disbursementDate,
    this.repaymentHealth = 'On Time',
    this.createdAt,
    this.updatedAt,
  });

  /// Auto-calculated monthly net cash flow = revenue - operating expense - existing debt.
  static double calculateNetCashFlow({
    required double revenue,
    required double expense,
    required double existingDebt,
  }) {
    return revenue - expense - existingDebt;
  }

  /// Rough equal-principal-and-interest monthly estimate (default 1.0% monthly flat/reducing approximation)
  /// purely as a quick field helper when the officer doesn't enter a custom quote.
  static double estimateMonthlyInstallment({
    required double amount,
    required int tenorMonths,
    double monthlyRatePercent = 0.9,
  }) {
    if (amount <= 0 || tenorMonths <= 0) return 0;
    final principalPart = amount / tenorMonths;
    final interestPart = amount * (monthlyRatePercent / 100.0);
    return principalPart + interestPart;
  }

  double get ltvPercent {
    if (estimatedCollateralValue <= 0 || requestedAmount <= 0) return 0;
    return (requestedAmount / estimatedCollateralValue) * 100;
  }

  factory JobLeadModel.fromMap(Map<String, dynamic> map) {
    final rev = (map['monthly_revenue'] as num?)?.toDouble() ?? 0;
    final exp = (map['monthly_operating_expense'] as num?)?.toDouble() ?? 0;
    final debt = (map['existing_debt_monthly'] as num?)?.toDouble() ?? 0;
    final storedNet = (map['net_cash_flow'] as num?)?.toDouble();

    return JobLeadModel(
      id: map['id'] as int? ?? 0,
      leadCode: map['lead_code'] as String? ?? 'SBL-001',
      clientName: map['client_name'] as String? ?? '',
      phoneNumber: map['phone_number'] as String? ?? '',
      clientType: map['client_type'] as String? ?? 'New Lead',
      businessName: map['business_name'] as String? ?? '',
      businessType: map['business_type'] as String? ?? 'Retail/Shop',
      locationArea: map['location_area'] as String?,
      requestedAmount: (map['requested_amount'] as num?)?.toDouble() ?? 0,
      requestedCurrency: map['requested_currency'] as String? ?? 'USD',
      loanPurpose: map['loan_purpose'] as String? ?? 'Working Capital',
      pipelineStage: map['pipeline_stage'] as String? ?? 'New Lead',
      nextFollowUpDate: map['next_follow_up_date'] as String?,
      quickNote: map['quick_note'] as String?,
      businessYears: map['business_years'] as String?,
      legalDocStatus: map['legal_doc_status'] as String? ?? 'Patent/License Available',
      monthlyRevenue: rev,
      monthlyOperatingExpense: exp,
      existingDebtMonthly: debt,
      netCashFlow: storedNet ?? calculateNetCashFlow(revenue: rev, expense: exp, existingDebt: debt),
      cbcStatus: map['cbc_status'] as String? ?? 'Not Checked',
      proposedTenorMonths: (map['proposed_tenor_months'] as num?)?.toInt() ?? 24,
      estimatedInstallment: (map['estimated_installment'] as num?)?.toDouble() ?? 0,
      collateralType: map['collateral_type'] as String? ?? 'Hard Title',
      collateralOwner: map['collateral_owner'] as String?,
      collateralLocation: map['collateral_location'] as String?,
      estimatedCollateralValue: (map['estimated_collateral_value'] as num?)?.toDouble() ?? 0,
      siteVisitDate: map['site_visit_date'] as String?,
      siteVisitFindings: map['site_visit_findings'] as String?,
      landOfficeStatus: map['land_office_status'] as String? ?? 'Not Started',
      disbursementDate: map['disbursement_date'] as String?,
      repaymentHealth: map['repayment_health'] as String? ?? 'On Time',
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toDbMap() {
    final computedNet = calculateNetCashFlow(
      revenue: monthlyRevenue,
      expense: monthlyOperatingExpense,
      existingDebt: existingDebtMonthly,
    );
    return {
      'lead_code': leadCode,
      'client_name': clientName,
      'phone_number': phoneNumber,
      'client_type': clientType,
      'business_name': businessName,
      'business_type': businessType,
      'location_area': locationArea,
      'requested_amount': requestedAmount,
      'requested_currency': requestedCurrency,
      'loan_purpose': loanPurpose,
      'pipeline_stage': pipelineStage,
      'next_follow_up_date': nextFollowUpDate,
      'quick_note': quickNote,
      'business_years': businessYears,
      'legal_doc_status': legalDocStatus,
      'monthly_revenue': monthlyRevenue,
      'monthly_operating_expense': monthlyOperatingExpense,
      'existing_debt_monthly': existingDebtMonthly,
      'net_cash_flow': computedNet,
      'cbc_status': cbcStatus,
      'proposed_tenor_months': proposedTenorMonths,
      'estimated_installment': estimatedInstallment,
      'collateral_type': collateralType,
      'collateral_owner': collateralOwner,
      'collateral_location': collateralLocation,
      'estimated_collateral_value': estimatedCollateralValue,
      'site_visit_date': siteVisitDate,
      'site_visit_findings': siteVisitFindings,
      'land_office_status': landOfficeStatus,
      'disbursement_date': disbursementDate,
      'repayment_health': repaymentHealth,
    };
  }

  JobLeadModel copyWith({
    int? id,
    String? leadCode,
    String? clientName,
    String? phoneNumber,
    String? clientType,
    String? businessName,
    String? businessType,
    String? locationArea,
    double? requestedAmount,
    String? requestedCurrency,
    String? loanPurpose,
    String? pipelineStage,
    String? nextFollowUpDate,
    String? quickNote,
    String? businessYears,
    String? legalDocStatus,
    double? monthlyRevenue,
    double? monthlyOperatingExpense,
    double? existingDebtMonthly,
    double? netCashFlow,
    String? cbcStatus,
    int? proposedTenorMonths,
    double? estimatedInstallment,
    String? collateralType,
    String? collateralOwner,
    String? collateralLocation,
    double? estimatedCollateralValue,
    String? siteVisitDate,
    String? siteVisitFindings,
    String? landOfficeStatus,
    String? disbursementDate,
    String? repaymentHealth,
    String? createdAt,
    String? updatedAt,
  }) {
    return JobLeadModel(
      id: id ?? this.id,
      leadCode: leadCode ?? this.leadCode,
      clientName: clientName ?? this.clientName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      clientType: clientType ?? this.clientType,
      businessName: businessName ?? this.businessName,
      businessType: businessType ?? this.businessType,
      locationArea: locationArea ?? this.locationArea,
      requestedAmount: requestedAmount ?? this.requestedAmount,
      requestedCurrency: requestedCurrency ?? this.requestedCurrency,
      loanPurpose: loanPurpose ?? this.loanPurpose,
      pipelineStage: pipelineStage ?? this.pipelineStage,
      nextFollowUpDate: nextFollowUpDate ?? this.nextFollowUpDate,
      quickNote: quickNote ?? this.quickNote,
      businessYears: businessYears ?? this.businessYears,
      legalDocStatus: legalDocStatus ?? this.legalDocStatus,
      monthlyRevenue: monthlyRevenue ?? this.monthlyRevenue,
      monthlyOperatingExpense: monthlyOperatingExpense ?? this.monthlyOperatingExpense,
      existingDebtMonthly: existingDebtMonthly ?? this.existingDebtMonthly,
      netCashFlow: netCashFlow ?? this.netCashFlow,
      cbcStatus: cbcStatus ?? this.cbcStatus,
      proposedTenorMonths: proposedTenorMonths ?? this.proposedTenorMonths,
      estimatedInstallment: estimatedInstallment ?? this.estimatedInstallment,
      collateralType: collateralType ?? this.collateralType,
      collateralOwner: collateralOwner ?? this.collateralOwner,
      collateralLocation: collateralLocation ?? this.collateralLocation,
      estimatedCollateralValue: estimatedCollateralValue ?? this.estimatedCollateralValue,
      siteVisitDate: siteVisitDate ?? this.siteVisitDate,
      siteVisitFindings: siteVisitFindings ?? this.siteVisitFindings,
      landOfficeStatus: landOfficeStatus ?? this.landOfficeStatus,
      disbursementDate: disbursementDate ?? this.disbursementDate,
      repaymentHealth: repaymentHealth ?? this.repaymentHealth,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
