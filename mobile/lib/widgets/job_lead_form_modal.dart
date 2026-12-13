import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/job_lead_model.dart';

/// 3-Section Create / View / Edit Dialog for **My Job** (ABA Bank SBL Pipeline).
///
/// Sections:
/// 1. Core Lead & Pipeline Data
/// 2. Financial, CBC & Credit Data (auto-calculates Net Cash Flow & LTV/Installment helpers)
/// 3. Collateral, Site Visit & Post-Disbursement
class JobLeadFormModal extends StatefulWidget {
  final JobLeadModel? initialLead;
  final String suggestedLeadCode;
  final Future<void> Function(JobLeadModel lead) onSave;
  final Future<void> Function(int id)? onDelete;

  const JobLeadFormModal({
    super.key,
    this.initialLead,
    required this.suggestedLeadCode,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<JobLeadFormModal> createState() => _JobLeadFormModalState();
}

class _JobLeadFormModalState extends State<JobLeadFormModal>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  // Section 1: Core Lead & Pipeline
  late final TextEditingController _leadCodeCtrl;
  late final TextEditingController _clientNameCtrl;
  late final TextEditingController _phoneCtrl;
  late String _clientType;
  late final TextEditingController _businessNameCtrl;
  late String _businessType;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _amountCtrl;
  late String _currency;
  late String _loanPurpose;
  late String _pipelineStage;
  late final TextEditingController _nextFollowUpCtrl;
  late final TextEditingController _quickNoteCtrl;

  // Section 2: Financial, CBC & Credit
  late final TextEditingController _businessYearsCtrl;
  late String _legalDocStatus;
  late final TextEditingController _monthlyRevCtrl;
  late final TextEditingController _monthlyExpCtrl;
  late final TextEditingController _existingDebtCtrl;
  late String _cbcStatus;
  late final TextEditingController _tenorMonthsCtrl;
  late final TextEditingController _installmentCtrl;

  // Section 3: Collateral, Site Visit & Post-Disbursement
  late String _collateralType;
  late final TextEditingController _collateralOwnerCtrl;
  late final TextEditingController _collateralLocCtrl;
  late final TextEditingController _collateralValCtrl;
  late final TextEditingController _siteVisitDateCtrl;
  late final TextEditingController _siteVisitFindingsCtrl;
  late String _landOfficeStatus;
  late final TextEditingController _disbursementDateCtrl;
  late String _repaymentHealth;

  bool get _isEditing => widget.initialLead != null;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final l = widget.initialLead;

    // 1. Core
    _leadCodeCtrl = TextEditingController(text: l?.leadCode ?? widget.suggestedLeadCode);
    _clientNameCtrl = TextEditingController(text: l?.clientName ?? '');
    _phoneCtrl = TextEditingController(text: l?.phoneNumber ?? '');
    _clientType = l?.clientType ?? JobLeadModel.clientTypes.first;
    _businessNameCtrl = TextEditingController(text: l?.businessName ?? '');
    _businessType = l?.businessType ?? JobLeadModel.businessTypes.first;
    _locationCtrl = TextEditingController(text: l?.locationArea ?? '');
    _amountCtrl = TextEditingController(
      text: l != null && l.requestedAmount > 0 ? _fmtNumInput(l.requestedAmount) : '',
    );
    _currency = l?.requestedCurrency ?? 'USD';
    _loanPurpose = l?.loanPurpose ?? JobLeadModel.loanPurposes.first;
    _pipelineStage = l?.pipelineStage ?? JobLeadModel.pipelineStages.first;
    _nextFollowUpCtrl = TextEditingController(
      text: l?.nextFollowUpDate ?? DateFormat('yyyy-MM-dd').format(DateTime.now()),
    );
    _quickNoteCtrl = TextEditingController(text: l?.quickNote ?? '');

    // 2. Financial & CBC
    _businessYearsCtrl = TextEditingController(text: l?.businessYears ?? '');
    _legalDocStatus = l?.legalDocStatus ?? JobLeadModel.legalDocStatuses.first;
    _monthlyRevCtrl = TextEditingController(
      text: l != null && l.monthlyRevenue > 0 ? _fmtNumInput(l.monthlyRevenue) : '',
    );
    _monthlyExpCtrl = TextEditingController(
      text: l != null && l.monthlyOperatingExpense > 0 ? _fmtNumInput(l.monthlyOperatingExpense) : '',
    );
    _existingDebtCtrl = TextEditingController(
      text: l != null && l.existingDebtMonthly > 0 ? _fmtNumInput(l.existingDebtMonthly) : '',
    );
    _cbcStatus = l?.cbcStatus ?? JobLeadModel.cbcStatuses.first;
    _tenorMonthsCtrl = TextEditingController(
      text: (l?.proposedTenorMonths ?? 24).toString(),
    );
    _installmentCtrl = TextEditingController(
      text: l != null && l.estimatedInstallment > 0 ? _fmtNumInput(l.estimatedInstallment) : '',
    );

    // 3. Collateral & Visit
    _collateralType = l?.collateralType ?? JobLeadModel.collateralTypes.first;
    _collateralOwnerCtrl = TextEditingController(text: l?.collateralOwner ?? '');
    _collateralLocCtrl = TextEditingController(text: l?.collateralLocation ?? '');
    _collateralValCtrl = TextEditingController(
      text: l != null && l.estimatedCollateralValue > 0 ? _fmtNumInput(l.estimatedCollateralValue) : '',
    );
    _siteVisitDateCtrl = TextEditingController(text: l?.siteVisitDate ?? '');
    _siteVisitFindingsCtrl = TextEditingController(text: l?.siteVisitFindings ?? '');
    _landOfficeStatus = l?.landOfficeStatus ?? JobLeadModel.landOfficeStatuses.first;
    _disbursementDateCtrl = TextEditingController(text: l?.disbursementDate ?? '');
    _repaymentHealth = l?.repaymentHealth ?? JobLeadModel.repaymentHealthOptions.first;
  }

  String _fmtNumInput(double v) => v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  double _parseDouble(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '').trim()) ?? 0;

  int _parseInt(TextEditingController c, {int fallback = 24}) =>
      int.tryParse(c.text.replaceAll(',', '').trim()) ?? fallback;

  @override
  void dispose() {
    _tabController.dispose();
    _leadCodeCtrl.dispose();
    _clientNameCtrl.dispose();
    _phoneCtrl.dispose();
    _businessNameCtrl.dispose();
    _locationCtrl.dispose();
    _amountCtrl.dispose();
    _nextFollowUpCtrl.dispose();
    _quickNoteCtrl.dispose();
    _businessYearsCtrl.dispose();
    _monthlyRevCtrl.dispose();
    _monthlyExpCtrl.dispose();
    _existingDebtCtrl.dispose();
    _tenorMonthsCtrl.dispose();
    _installmentCtrl.dispose();
    _collateralOwnerCtrl.dispose();
    _collateralLocCtrl.dispose();
    _collateralValCtrl.dispose();
    _siteVisitDateCtrl.dispose();
    _siteVisitFindingsCtrl.dispose();
    _disbursementDateCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final initial = DateTime.tryParse(ctrl.text.trim()) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        ctrl.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) {
      _tabController.animateTo(0);
      return;
    }

    setState(() => _isSaving = true);
    final rev = _parseDouble(_monthlyRevCtrl);
    final exp = _parseDouble(_monthlyExpCtrl);
    final debt = _parseDouble(_existingDebtCtrl);
    final netCash = JobLeadModel.calculateNetCashFlow(
      revenue: rev,
      expense: exp,
      existingDebt: debt,
    );

    final lead = JobLeadModel(
      id: widget.initialLead?.id ?? 0,
      leadCode: _leadCodeCtrl.text.trim().isEmpty
          ? widget.suggestedLeadCode
          : _leadCodeCtrl.text.trim(),
      clientName: _clientNameCtrl.text.trim(),
      phoneNumber: _phoneCtrl.text.trim(),
      clientType: _clientType,
      businessName: _businessNameCtrl.text.trim(),
      businessType: _businessType,
      locationArea: _locationCtrl.text.trim().isEmpty ? null : _locationCtrl.text.trim(),
      requestedAmount: _parseDouble(_amountCtrl),
      requestedCurrency: _currency,
      loanPurpose: _loanPurpose,
      pipelineStage: _pipelineStage,
      nextFollowUpDate: _nextFollowUpCtrl.text.trim().isEmpty ? null : _nextFollowUpCtrl.text.trim(),
      quickNote: _quickNoteCtrl.text.trim().isEmpty ? null : _quickNoteCtrl.text.trim(),
      businessYears: _businessYearsCtrl.text.trim().isEmpty ? null : _businessYearsCtrl.text.trim(),
      legalDocStatus: _legalDocStatus,
      monthlyRevenue: rev,
      monthlyOperatingExpense: exp,
      existingDebtMonthly: debt,
      netCashFlow: netCash,
      cbcStatus: _cbcStatus,
      proposedTenorMonths: _parseInt(_tenorMonthsCtrl),
      estimatedInstallment: _parseDouble(_installmentCtrl),
      collateralType: _collateralType,
      collateralOwner: _collateralOwnerCtrl.text.trim().isEmpty ? null : _collateralOwnerCtrl.text.trim(),
      collateralLocation: _collateralLocCtrl.text.trim().isEmpty ? null : _collateralLocCtrl.text.trim(),
      estimatedCollateralValue: _parseDouble(_collateralValCtrl),
      siteVisitDate: _siteVisitDateCtrl.text.trim().isEmpty ? null : _siteVisitDateCtrl.text.trim(),
      siteVisitFindings: _siteVisitFindingsCtrl.text.trim().isEmpty ? null : _siteVisitFindingsCtrl.text.trim(),
      landOfficeStatus: _landOfficeStatus,
      disbursementDate: _disbursementDateCtrl.text.trim().isEmpty ? null : _disbursementDateCtrl.text.trim(),
      repaymentHealth: _repaymentHealth,
    );

    try {
      await widget.onSave(lead);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width > 900 ? 780.0 : screenSize.width * 0.94;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogWidth,
          maxHeight: screenSize.height * 0.88,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Top Header
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  border: Border(bottom: BorderSide(color: AppTheme.border)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.business_center_rounded, color: AppTheme.primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEditing
                                ? 'Edit Lead • ${_leadCodeCtrl.text}'
                                : 'New ABA SBL Lead (${widget.suggestedLeadCode})',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                          ),
                          const Text(
                            'Organized into 3 stages: fill Core first, update Financial & Collateral later.',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),

              // 3-Section TabBar
              Container(
                color: AppTheme.background,
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppTheme.primary,
                  unselectedLabelColor: AppTheme.textSecondary,
                  indicatorColor: AppTheme.primary,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  tabs: const [
                    Tab(text: '1. Core & Pipeline'),
                    Tab(text: '2. Financial & CBC'),
                    Tab(text: '3. Collateral & Visit'),
                  ],
                ),
              ),

              // Tab Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildCoreTab(),
                    _buildFinancialTab(),
                    _buildCollateralTab(),
                  ],
                ),
              ),

              // Footer Actions
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
                  border: Border(top: BorderSide(color: AppTheme.border)),
                ),
                child: Row(
                  children: [
                    if (_isEditing && widget.onDelete != null)
                      TextButton.icon(
                        onPressed: _isSaving
                            ? null
                            : () async {
                                final navigator = Navigator.of(context);
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Delete Lead?'),
                                    content: Text('Delete ${widget.initialLead!.leadCode} (${widget.initialLead!.clientName})?'),
                                    actions: [
                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
                                        onPressed: () => Navigator.pop(ctx, true),
                                        child: const Text('Delete'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true && mounted) {
                                  await widget.onDelete!(widget.initialLead!.id);
                                  navigator.pop();
                                }
                              },
                        icon: const Icon(Icons.delete_outline_rounded, color: AppTheme.danger, size: 18),
                        label: const Text('Delete', style: TextStyle(color: AppTheme.danger)),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 150,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _handleSubmit,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_rounded, size: 18),
                        label: Text(_isEditing ? 'Save Changes' : 'Save Lead'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCoreTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionBanner(
            'Core Lead & Pipeline Data',
            'Required details captured on first contact or referral.',
            Icons.person_search_rounded,
          ),
          const SizedBox(height: 16),
          _twoCol(
            TextFormField(
              controller: _leadCodeCtrl,
              decoration: const InputDecoration(labelText: 'Lead Code *', hintText: 'SBL-001'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _clientType,
              decoration: const InputDecoration(labelText: 'Client Type'),
              items: JobLeadModel.clientTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _clientType = v ?? _clientType),
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            TextFormField(
              controller: _clientNameCtrl,
              decoration: const InputDecoration(labelText: 'Client Name / Owner *', hintText: 'e.g. Sokha Chan'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Client name is required' : null,
            ),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone Number *', hintText: 'e.g. 012 889 456'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Phone number is required' : null,
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            TextFormField(
              controller: _businessNameCtrl,
              decoration: const InputDecoration(labelText: 'Business / Shop Name *', hintText: 'e.g. Sokha Mini Mart'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Business name is required' : null,
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _businessType,
              decoration: const InputDecoration(labelText: 'Business Type'),
              items: JobLeadModel.businessTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _businessType = v ?? _businessType),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _locationCtrl,
            decoration: const InputDecoration(
              labelText: 'Location Area (Sangkat / Khan / Province)',
              hintText: 'e.g. Sangkat Boeung Kak 1, Toul Kork, Phnom Penh',
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Requested Amount', hintText: '25000'),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
              isExpanded: true,
                    initialValue: _currency,
                    decoration: const InputDecoration(labelText: 'Currency'),
                    items: JobLeadModel.currencies.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _currency = v ?? 'USD'),
                  ),
                ),
              ],
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _loanPurpose,
              decoration: const InputDecoration(labelText: 'Loan Purpose'),
              items: JobLeadModel.loanPurposes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _loanPurpose = v ?? _loanPurpose),
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _pipelineStage,
              decoration: const InputDecoration(labelText: 'Pipeline Stage'),
              items: JobLeadModel.pipelineStages.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _pipelineStage = v ?? _pipelineStage),
            ),
            TextFormField(
              controller: _nextFollowUpCtrl,
              readOnly: true,
              onTap: () => _pickDate(_nextFollowUpCtrl),
              decoration: InputDecoration(
                labelText: 'Next Follow-up / Site Visit Date',
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Set Today',
                      icon: const Icon(Icons.today_rounded, size: 18),
                      onPressed: () => setState(() {
                        _nextFollowUpCtrl.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
                      }),
                    ),
                    IconButton(
                      tooltip: 'Pick Date',
                      icon: const Icon(Icons.calendar_month_rounded, size: 18),
                      onPressed: () => _pickDate(_nextFollowUpCtrl),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _quickNoteCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Quick Note',
              hintText: 'Key takeaway from call, referral source, urgent follow-up items...',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinancialTab() {
    final rev = _parseDouble(_monthlyRevCtrl);
    final exp = _parseDouble(_monthlyExpCtrl);
    final debt = _parseDouble(_existingDebtCtrl);
    final netCash = JobLeadModel.calculateNetCashFlow(revenue: rev, expense: exp, existingDebt: debt);
    final installment = _parseDouble(_installmentCtrl);
    final dscr = installment > 0 ? (netCash / installment) : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionBanner(
            'Financial, CBC & Credit Assessment',
            'Analyze monthly repayment capacity and Credit Bureau Cambodia (CBC) history.',
            Icons.calculate_rounded,
          ),
          const SizedBox(height: 16),
          _twoCol(
            TextFormField(
              controller: _businessYearsCtrl,
              decoration: const InputDecoration(labelText: 'Business Years / Age', hintText: 'e.g. 3.5 years or 18 months'),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _legalDocStatus,
              decoration: const InputDecoration(labelText: 'Legal Document Status'),
              items: JobLeadModel.legalDocStatuses.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _legalDocStatus = v ?? _legalDocStatus),
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            TextFormField(
              controller: _monthlyRevCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Monthly Revenue ($_currency)', hintText: '0'),
              onChanged: (_) => setState(() {}),
            ),
            TextFormField(
              controller: _monthlyExpCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Operating Expense ($_currency)', hintText: 'Stock, rent, staff, utilities'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            TextFormField(
              controller: _existingDebtCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Existing Debt / Month ($_currency)', hintText: '0'),
              onChanged: (_) => setState(() {}),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _cbcStatus,
              decoration: const InputDecoration(labelText: 'CBC Status'),
              items: JobLeadModel.cbcStatuses.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _cbcStatus = v ?? _cbcStatus),
            ),
          ),
          const SizedBox(height: 14),

          // Auto-Calculated Net Cash Flow Summary Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: netCash >= 0
                  ? AppTheme.success.withValues(alpha: 0.08)
                  : AppTheme.danger.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: netCash >= 0
                    ? AppTheme.success.withValues(alpha: 0.35)
                    : AppTheme.danger.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  netCash >= 0 ? Icons.trending_up_rounded : Icons.warning_amber_rounded,
                  color: netCash >= 0 ? AppTheme.success : AppTheme.danger,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Auto-Calculated Net Cash Flow (Revenue - Expense - Debt)',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${NumberFormat('#,##0.##').format(netCash)} $_currency / month',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: netCash >= 0 ? AppTheme.success : AppTheme.danger,
                        ),
                      ),
                    ],
                  ),
                ),
                if (installment > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      children: [
                        const Text('Coverage (DSCR)', style: TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                        Text(
                          '${dscr.toStringAsFixed(2)}x',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: dscr >= 1.25 ? AppTheme.success : AppTheme.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),
          _twoCol(
            TextFormField(
              controller: _tenorMonthsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Proposed Tenor (Months)', hintText: '24'),
              onChanged: (_) => setState(() {}),
            ),
            TextFormField(
              controller: _installmentCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Estimated Installment ($_currency/mo)',
                suffixIcon: TextButton(
                  onPressed: () {
                    final amt = _parseDouble(_amountCtrl);
                    final tenor = _parseInt(_tenorMonthsCtrl);
                    final est = JobLeadModel.estimateMonthlyInstallment(amount: amt, tenorMonths: tenor);
                    setState(() {
                      _installmentCtrl.text = est > 0 ? est.toStringAsFixed(0) : '';
                    });
                  },
                  child: const Text('Auto', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollateralTab() {
    final amt = _parseDouble(_amountCtrl);
    final colVal = _parseDouble(_collateralValCtrl);
    final ltv = (amt > 0 && colVal > 0) ? (amt / colVal) * 100 : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionBanner(
            'Collateral, Site Visit & Post-Disbursement',
            'Track collateral verification, land office registration, disbursement & repayment health.',
            Icons.home_work_rounded,
          ),
          const SizedBox(height: 16),
          _twoCol(
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _collateralType,
              decoration: const InputDecoration(labelText: 'Collateral Type'),
              items: JobLeadModel.collateralTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _collateralType = v ?? _collateralType),
            ),
            TextFormField(
              controller: _collateralOwnerCtrl,
              decoration: const InputDecoration(labelText: 'Collateral Owner Name', hintText: 'Owner on title/cert'),
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            TextFormField(
              controller: _collateralLocCtrl,
              decoration: const InputDecoration(labelText: 'Collateral Location'),
            ),
            TextFormField(
              controller: _collateralValCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Est. Collateral Value ($_currency)',
                suffix: ltv > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: ltv <= 70 ? AppTheme.success.withValues(alpha: 0.12) : AppTheme.warning.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'LTV ${ltv.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: ltv <= 70 ? AppTheme.success : AppTheme.warning,
                          ),
                        ),
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            TextFormField(
              controller: _siteVisitDateCtrl,
              readOnly: true,
              onTap: () => _pickDate(_siteVisitDateCtrl),
              decoration: InputDecoration(
                labelText: 'Last Site Visit Date',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  onPressed: () => _pickDate(_siteVisitDateCtrl),
                ),
              ),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _landOfficeStatus,
              decoration: const InputDecoration(labelText: 'Land Office / Title Reg. Status'),
              items: JobLeadModel.landOfficeStatuses.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _landOfficeStatus = v ?? _landOfficeStatus),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _siteVisitFindingsCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Site Visit Findings',
              hintText: 'Actual inventory observed, daily customer traffic, neighborhood, condition of property...',
            ),
          ),
          const SizedBox(height: 12),
          _twoCol(
            TextFormField(
              controller: _disbursementDateCtrl,
              readOnly: true,
              onTap: () => _pickDate(_disbursementDateCtrl),
              decoration: InputDecoration(
                labelText: 'Disbursement Date',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.calendar_month_rounded, size: 18),
                  onPressed: () => _pickDate(_disbursementDateCtrl),
                ),
              ),
            ),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _repaymentHealth,
              decoration: const InputDecoration(labelText: 'Post-Disbursement Repayment Health'),
              items: JobLeadModel.repaymentHealthOptions.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _repaymentHealth = v ?? _repaymentHealth),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionBanner(String title, String subtitle, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primaryLight.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppTheme.textPrimary)),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _twoCol(Widget left, Widget right) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            children: [
              left,
              const SizedBox(height: 12),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 12),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}
