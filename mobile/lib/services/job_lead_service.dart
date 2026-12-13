import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../models/job_lead_model.dart';

/// Offline-first SQLite repository for **My Job** (ABA Bank Small Business Loan Officer CRM).
class JobLeadService {
  final AppDatabase _db = AppDatabase.instance;

  /// Generates the next sequential Lead Code (`SBL-001`, `SBL-002`, ...).
  Future<String> generateNextLeadCode() async {
    final db = await _db.database;
    final rows = await db.query('job_leads', columns: ['lead_code']);
    int maxNum = 0;
    final regex = RegExp(r'SBL-(\d+)', caseSensitive: false);
    for (final row in rows) {
      final code = row['lead_code'] as String? ?? '';
      final match = regex.firstMatch(code);
      if (match != null) {
        final numVal = int.tryParse(match.group(1) ?? '') ?? 0;
        if (numVal > maxNum) maxNum = numVal;
      }
    }
    return 'SBL-${(maxNum + 1).toString().padLeft(3, '0')}';
  }

  /// Fetch all leads with optional filtering by pipeline stage, follow-up window, or search query.
  Future<List<JobLeadModel>> getLeads({
    String? pipelineStage,
    String? followUpFilter, // 'ALL' | 'TODAY' | 'OVERDUE' | 'UPCOMING'
    String? search,
  }) async {
    final db = await _db.database;
    final List<String> whereParts = [];
    final List<Object?> whereArgs = [];

    if (pipelineStage != null && pipelineStage.isNotEmpty && pipelineStage != 'ALL') {
      whereParts.add('pipeline_stage = ?');
      whereArgs.add(pipelineStage);
    }

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (followUpFilter == 'TODAY') {
      whereParts.add('next_follow_up_date = ?');
      whereArgs.add(todayStr);
    } else if (followUpFilter == 'OVERDUE') {
      whereParts.add(
        "next_follow_up_date IS NOT NULL AND next_follow_up_date != '' AND next_follow_up_date < ? AND pipeline_stage NOT IN ('Closed - Won', 'Closed - Lost')",
      );
      whereArgs.add(todayStr);
    } else if (followUpFilter == 'UPCOMING') {
      final weekLater = DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 7)));
      whereParts.add(
        "next_follow_up_date IS NOT NULL AND next_follow_up_date >= ? AND next_follow_up_date <= ?",
      );
      whereArgs.addAll([todayStr, weekLater]);
    }

    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim()}%';
      whereParts.add(
        '(lead_code LIKE ? OR client_name LIKE ? OR business_name LIKE ? OR phone_number LIKE ? OR location_area LIKE ?)',
      );
      whereArgs.addAll([q, q, q, q, q]);
    }

    final rows = await db.query(
      'job_leads',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: "CASE WHEN next_follow_up_date IS NULL OR next_follow_up_date = '' THEN 1 ELSE 0 END, next_follow_up_date ASC, id DESC",
    );

    return rows.map(JobLeadModel.fromMap).toList();
  }

  Future<JobLeadModel> createLead(JobLeadModel lead) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    final code = lead.leadCode.trim().isEmpty
        ? await generateNextLeadCode()
        : lead.leadCode.trim();

    final map = lead.copyWith(leadCode: code).toDbMap();
    map['created_at'] = now;
    map['updated_at'] = now;

    final id = await db.insert('job_leads', map);
    final inserted = await db.query('job_leads', where: 'id = ?', whereArgs: [id]);
    return JobLeadModel.fromMap(inserted.first);
  }

  Future<JobLeadModel> updateLead(JobLeadModel lead) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    final map = lead.toDbMap();
    map['updated_at'] = now;

    await db.update('job_leads', map, where: 'id = ?', whereArgs: [lead.id]);
    final updated = await db.query('job_leads', where: 'id = ?', whereArgs: [lead.id]);
    return JobLeadModel.fromMap(updated.first);
  }

  Future<JobLeadModel> updatePipelineStage(int id, String newStage) async {
    final db = await _db.database;
    await db.update(
      'job_leads',
      {
        'pipeline_stage': newStage,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    final updated = await db.query('job_leads', where: 'id = ?', whereArgs: [id]);
    return JobLeadModel.fromMap(updated.first);
  }

  Future<void> deleteLead(int id) async {
    final db = await _db.database;
    await db.delete('job_leads', where: 'id = ?', whereArgs: [id]);
  }

  /// Inserts one realistic sample ABA Bank Small Business Loan Officer lead (`SBL-001`)
  /// when the officer wants to preview all 3 sections populated.
  Future<JobLeadModel> insertSampleLead() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final code = await generateNextLeadCode();
    return createLead(
      JobLeadModel(
        id: 0,
        leadCode: code,
        clientName: 'Sokha Chan',
        phoneNumber: '012 889 456',
        clientType: 'Existing ABA Client',
        businessName: 'Sokha Mini Mart & Wholesale',
        businessType: 'Retail/Shop',
        locationArea: 'Sangkat Boeung Kak 1, Khan Toul Kork, Phnom Penh',
        requestedAmount: 25000,
        requestedCurrency: 'USD',
        loanPurpose: 'Working Capital',
        pipelineStage: 'Site Visit Scheduled',
        nextFollowUpDate: today,
        quickNote: 'Needs stock expansion before peak season. Verify shop patent & stock turnover.',
        businessYears: '4 years',
        legalDocStatus: 'Patent/License Available',
        monthlyRevenue: 14500,
        monthlyOperatingExpense: 10200,
        existingDebtMonthly: 450,
        netCashFlow: 3850,
        cbcStatus: 'Clean',
        proposedTenorMonths: 36,
        estimatedInstallment: 890,
        collateralType: 'Hard Title',
        collateralOwner: 'Sokha Chan & Spouse',
        collateralLocation: 'Khan Sen Sok, Phnom Penh',
        estimatedCollateralValue: 65000,
        siteVisitDate: today,
        siteVisitFindings: 'Busy corner shop, high daily foot traffic, ~\$18k inventory on shelves.',
        landOfficeStatus: 'Not Started',
        disbursementDate: null,
        repaymentHealth: 'On Time',
      ),
    );
  }

  /// Exports all leads as an RFC-4180 CSV string for Excel / reporting.
  Future<String> exportCsv() async {
    final leads = await getLeads();
    const headers = [
      'lead_code',
      'client_name',
      'phone_number',
      'client_type',
      'business_name',
      'business_type',
      'location_area',
      'requested_amount',
      'currency',
      'loan_purpose',
      'pipeline_stage',
      'next_follow_up_date',
      'quick_note',
      'business_years',
      'legal_doc_status',
      'monthly_revenue',
      'monthly_operating_expense',
      'existing_debt_monthly',
      'net_cash_flow',
      'cbc_status',
      'proposed_tenor_months',
      'estimated_installment',
      'collateral_type',
      'collateral_owner',
      'collateral_location',
      'estimated_collateral_value',
      'site_visit_date',
      'site_visit_findings',
      'land_office_status',
      'disbursement_date',
      'repayment_health',
    ];

    String esc(Object? v) {
      final s = (v ?? '').toString().replaceAll('"', '""');
      return '"$s"';
    }

    final buffer = StringBuffer()..writeln(headers.join(','));
    for (final l in leads) {
      buffer.writeln([
        l.leadCode,
        l.clientName,
        l.phoneNumber,
        l.clientType,
        l.businessName,
        l.businessType,
        l.locationArea,
        l.requestedAmount,
        l.requestedCurrency,
        l.loanPurpose,
        l.pipelineStage,
        l.nextFollowUpDate,
        l.quickNote,
        l.businessYears,
        l.legalDocStatus,
        l.monthlyRevenue,
        l.monthlyOperatingExpense,
        l.existingDebtMonthly,
        l.netCashFlow,
        l.cbcStatus,
        l.proposedTenorMonths,
        l.estimatedInstallment,
        l.collateralType,
        l.collateralOwner,
        l.collateralLocation,
        l.estimatedCollateralValue,
        l.siteVisitDate,
        l.siteVisitFindings,
        l.landOfficeStatus,
        l.disbursementDate,
        l.repaymentHealth,
      ].map(esc).join(','));
    }
    return buffer.toString();
  }
}
