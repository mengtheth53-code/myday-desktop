import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_snackbar.dart';
import '../core/theme/app_theme.dart';
import '../models/job_lead_model.dart';
import '../services/job_lead_service.dart';
import '../widgets/job_lead_form_modal.dart';

/// **My Job** — ABA Bank Small Business Loan Officer Offline CRM & Pipeline Screen.
///
/// Features:
/// - 6–8 key summary columns in the Main Table (Lead Code, Client/Business, Phone, Amount, Purpose, Stage, Next Follow-up)
/// - Morning Pipeline Filters: `pipeline_stage` & `next_follow_up_date` (Today / Overdue / Upcoming / All) + live search
/// - 3-Section View/Edit Modal for Core, Financial/CBC, and Collateral/Site Visit data
class MyJobScreen extends StatefulWidget {
  const MyJobScreen({super.key});

  @override
  State<MyJobScreen> createState() => _MyJobScreenState();
}

class _MyJobScreenState extends State<MyJobScreen> {
  final _service = JobLeadService();
  final _searchCtrl = TextEditingController();

  List<JobLeadModel> _allLeads = [];
  List<JobLeadModel> _filteredLeads = [];
  bool _isLoading = true;
  String _selectedStage = 'ALL';
  String _followUpFilter = 'ALL'; // ALL, TODAY, OVERDUE, UPCOMING

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.dataVersion.addListener(_onExternalDataChanged);
    _loadLeads();
  }

  @override
  void dispose() {
    AppDatabase.instance.dataVersion.removeListener(_onExternalDataChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onExternalDataChanged() {
    if (mounted) _loadLeads();
  }

  Future<void> _loadLeads() async {
    setState(() => _isLoading = true);
    try {
      final all = await _service.getLeads();
      final filtered = await _service.getLeads(
        pipelineStage: _selectedStage,
        followUpFilter: _followUpFilter,
        search: _searchCtrl.text,
      );
      if (mounted) {
        setState(() {
          _allLeads = all;
          _filteredLeads = filtered;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppSnackBar.showError(context, 'Failed to load My Job leads: $e', onRetry: _loadLeads);
      }
    }
  }

  Future<void> _openFormModal([JobLeadModel? existing]) async {
    final suggestedCode = existing?.leadCode ?? await _service.generateNextLeadCode();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => JobLeadFormModal(
        initialLead: existing,
        suggestedLeadCode: suggestedCode,
        onSave: (lead) async {
          if (existing == null) {
            await _service.createLead(lead);
            if (mounted) AppSnackBar.showSuccess(context, 'Lead ${lead.leadCode} saved locally!');
          } else {
            await _service.updateLead(lead);
            if (mounted) AppSnackBar.showSuccess(context, 'Lead ${lead.leadCode} updated!');
          }
          await _loadLeads();
        },
        onDelete: existing == null
            ? null
            : (id) async {
                await _service.deleteLead(id);
                if (mounted) AppSnackBar.showInfo(context, 'Lead ${existing.leadCode} removed.');
                await _loadLeads();
              },
      ),
    );
  }

  Future<void> _insertSampleLead() async {
    try {
      final sample = await _service.insertSampleLead();
      if (mounted) {
        AppSnackBar.showSuccess(context, 'Sample ABA lead ${sample.leadCode} added!');
      }
      await _loadLeads();
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Failed to insert sample: $e');
    }
  }

  Future<void> _exportCsv() async {
    try {
      final csv = await _service.exportCsv();
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Export My Job Pipeline CSV',
        fileName: 'aba_sbl_pipeline_$today.csv',
        mimeType: 'text/csv',
        bytes: Uint8List.fromList(utf8.encode(csv)),
      );
      if (savedUri == null) return;
      if (mounted) {
        final displayPath = savedUri.scheme == 'file' ? savedUri.toFilePath() : savedUri.toString();
        AppSnackBar.showSuccess(context, 'CSV exported to $displayPath');
      }
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'CSV export failed: $e');
    }
  }

  Future<void> _quickChangeStage(JobLeadModel lead, String newStage) async {
    await _service.updatePipelineStage(lead.id, newStage);
    if (mounted) {
      AppSnackBar.showSuccess(context, '${lead.leadCode} moved to "$newStage"');
    }
    await _loadLeads();
  }

  @override
  Widget build(BuildContext context) {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final dueTodayCount = _allLeads.where((l) => l.nextFollowUpDate == todayStr).length;
    final overdueCount = _allLeads.where((l) {
      final d = l.nextFollowUpDate ?? '';
      return d.isNotEmpty &&
          d.compareTo(todayStr) < 0 &&
          l.pipelineStage != 'Closed - Won' &&
          l.pipelineStage != 'Closed - Lost';
    }).length;
    final activeUsdVolume = _allLeads
        .where((l) => l.requestedCurrency == 'USD' && l.pipelineStage != 'Closed - Lost')
        .fold<double>(0, (sum, l) => sum + l.requestedAmount);
    final wonOrActiveCount = _allLeads
        .where((l) => l.pipelineStage == 'Active & Monitoring' || l.pipelineStage == 'Closed - Won')
        .length;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openFormModal(),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Lead', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _loadLeads,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            // Header Banner
            _buildHeaderBanner(),
            const SizedBox(height: 16),

            // Morning KPI Strip
            _buildKpiGrid(
              total: _allLeads.length,
              todayAndOverdue: dueTodayCount + overdueCount,
              overdue: overdueCount,
              usdVolume: activeUsdVolume,
              disbursed: wonOrActiveCount,
            ),
            const SizedBox(height: 16),

            // Filter & Search Bar
            _buildFilterBar(dueTodayCount, overdueCount),
            const SizedBox(height: 16),

            // Data Content
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_filteredLeads.isEmpty)
              _buildEmptyState()
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 820) {
                    return _buildDesktopTable(todayStr);
                  }
                  return _buildMobileLeadCards(todayStr);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF005B82), Color(0xFF0A2E4D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Job • ABA Small Business Loan Pipeline',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 4),
                Text(
                  '100% Offline SQLite Workspace: Leads, Site Visits, Credit/CBC & Collateral Tracking.',
                  style: TextStyle(color: Color(0xFFBAE6FD), fontSize: 12),
                ),
              ],
            ),
          ),
          if (!kIsWeb && _allLeads.isNotEmpty)
            OutlinedButton.icon(
              onPressed: _exportCsv,
              icon: const Icon(Icons.download_rounded, size: 16, color: Colors.white),
              label: const Text('CSV', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid({
    required int total,
    required int todayAndOverdue,
    required int overdue,
    required double usdVolume,
    required int disbursed,
  }) {
    final items = [
      _KpiData(
        label: 'Total Pipeline Leads',
        value: '$total',
        subtitle: 'Active + Closed records',
        color: AppTheme.primary,
        icon: Icons.people_alt_rounded,
      ),
      _KpiData(
        label: 'Follow-up Priority',
        value: '$todayAndOverdue',
        subtitle: overdue > 0 ? '$overdue overdue to call!' : 'Today & scheduled',
        color: overdue > 0 ? AppTheme.danger : AppTheme.warning,
        icon: Icons.notifications_active_rounded,
      ),
      _KpiData(
        label: 'Pipeline Volume (USD)',
        value: '\$${NumberFormat.compact().format(usdVolume)}',
        subtitle: NumberFormat('#,##0').format(usdVolume),
        color: AppTheme.info,
        icon: Icons.attach_money_rounded,
      ),
      _KpiData(
        label: 'Active / Disbursed',
        value: '$disbursed',
        subtitle: 'Monitoring & Closed-Won',
        color: AppTheme.success,
        icon: Icons.verified_rounded,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 820 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 94,
          ),
          itemCount: items.length,
          itemBuilder: (_, idx) {
            final item = items[idx];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: item.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: item.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(item.value, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                        Text(item.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppTheme.textSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(item.subtitle, style: TextStyle(fontSize: 10, color: item.color, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterBar(int todayCount, int overdueCount) {
    final followUpChips = [
      ('ALL', 'All Follow-ups'),
      ('TODAY', 'Today ($todayCount)'),
      ('OVERDUE', 'Overdue ($overdueCount)'),
      ('UPCOMING', 'Next 7 Days'),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 280,
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => _loadLeads(),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'Search SBL code, client, shop, phone...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            onPressed: () {
                              _searchCtrl.clear();
                              _loadLeads();
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedStage,
                  isExpanded: true,
                  isDense: true,
                  decoration: const InputDecoration(labelText: 'Pipeline Stage', isDense: true),
                  items: [
                    const DropdownMenuItem(value: 'ALL', child: Text('All Pipeline Stages', overflow: TextOverflow.ellipsis)),
                    ...JobLeadModel.pipelineStages.map(
                      (s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis)),
                    ),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedStage = v ?? 'ALL');
                    _loadLeads();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: followUpChips.map((chip) {
                final selected = _followUpFilter == chip.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(chip.$2),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _followUpFilter = chip.$1);
                      _loadLeads();
                    },
                    selectedColor: AppTheme.primaryLight,
                    labelStyle: TextStyle(
                      color: selected ? AppTheme.primary : AppTheme.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  /// Desktop Main Table displaying the 7 key core columns recommended in the spec.
  Widget _buildDesktopTable(String todayStr) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(AppTheme.background),
            columnSpacing: 20,
            dataRowMinHeight: 58,
            dataRowMaxHeight: 66,
            columns: const [
              DataColumn(label: Text('Code', style: TextStyle(fontWeight: FontWeight.w700))),
              DataColumn(label: Text('Client / Business', style: TextStyle(fontWeight: FontWeight.w700))),
              DataColumn(label: Text('Phone', style: TextStyle(fontWeight: FontWeight.w700))),
              DataColumn(label: Text('Amount', style: TextStyle(fontWeight: FontWeight.w700))),
              DataColumn(label: Text('Purpose', style: TextStyle(fontWeight: FontWeight.w700))),
              DataColumn(label: Text('Stage', style: TextStyle(fontWeight: FontWeight.w700))),
              DataColumn(label: Text('Next Follow-up', style: TextStyle(fontWeight: FontWeight.w700))),
              DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.w700))),
            ],
            rows: _filteredLeads.map((lead) {
              final stageColor = _stageColor(lead.pipelineStage);
              final followUp = lead.nextFollowUpDate ?? '-';
              final isOverdue = lead.nextFollowUpDate != null &&
                  lead.nextFollowUpDate!.isNotEmpty &&
                  lead.nextFollowUpDate!.compareTo(todayStr) < 0 &&
                  lead.pipelineStage != 'Closed - Won' &&
                  lead.pipelineStage != 'Closed - Lost';
              final isToday = lead.nextFollowUpDate == todayStr;

              return DataRow(
                onSelectChanged: (_) => _openFormModal(lead),
                cells: [
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        lead.leadCode,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppTheme.primary),
                      ),
                    ),
                  ),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(lead.clientName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        Text(
                          '${lead.businessName} • ${lead.businessType}',
                          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  DataCell(Text(lead.phoneNumber, style: const TextStyle(fontSize: 13))),
                  DataCell(
                    Text(
                      _formatCurrency(lead.requestedAmount, lead.requestedCurrency),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                  ),
                  DataCell(Text(lead.loanPurpose, style: const TextStyle(fontSize: 12))),
                  DataCell(
                    PopupMenuButton<String>(
                      tooltip: 'Quick update stage',
                      onSelected: (stage) => _quickChangeStage(lead, stage),
                      itemBuilder: (_) => JobLeadModel.pipelineStages
                          .map((s) => PopupMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 13))))
                          .toList(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: stageColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          lead.pipelineStage,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: stageColor),
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Text(
                      followUp,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: (isOverdue || isToday) ? FontWeight.w800 : FontWeight.w500,
                        color: isOverdue
                            ? AppTheme.danger
                            : isToday
                                ? AppTheme.warning
                                : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'View / Edit 3-Section Details',
                          icon: const Icon(Icons.edit_note_rounded, color: AppTheme.primary),
                          onPressed: () => _openFormModal(lead),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLeadCards(String todayStr) {
    return Column(
      children: _filteredLeads.map((lead) {
        final stageColor = _stageColor(lead.pipelineStage);
        final isToday = lead.nextFollowUpDate == todayStr;
        final isOverdue = lead.nextFollowUpDate != null &&
            lead.nextFollowUpDate!.isNotEmpty &&
            lead.nextFollowUpDate!.compareTo(todayStr) < 0 &&
            lead.pipelineStage != 'Closed - Won' &&
            lead.pipelineStage != 'Closed - Lost';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _openFormModal(lead),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: AppTheme.primaryLight, borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          lead.leadCode,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.primary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lead.clientName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: stageColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          lead.pipelineStage,
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: stageColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${lead.businessName} (${lead.businessType})',
                    style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _infoPill(Icons.phone_rounded, lead.phoneNumber),
                      _infoPill(Icons.payments_rounded, _formatCurrency(lead.requestedAmount, lead.requestedCurrency)),
                      _infoPill(Icons.work_outline_rounded, lead.loanPurpose),
                      if (lead.nextFollowUpDate != null && lead.nextFollowUpDate!.isNotEmpty)
                        _infoPill(
                          Icons.event_rounded,
                          'Follow-up: ${lead.nextFollowUpDate}',
                          color: isOverdue
                              ? AppTheme.danger
                              : isToday
                                  ? AppTheme.warning
                                  : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _infoPill(IconData icon, String text, {Color? color}) {
    final c = color ?? AppTheme.textSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12, color: c, fontWeight: color != null ? FontWeight.w700 : FontWeight.w500)),
      ],
    );
  }

  Widget _buildEmptyState() {
    final isFiltering = _selectedStage != 'ALL' || _followUpFilter != 'ALL' || _searchCtrl.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(color: AppTheme.primaryLight, shape: BoxShape.circle),
            child: const Icon(Icons.business_center_rounded, color: AppTheme.primary, size: 36),
          ),
          const SizedBox(height: 14),
          Text(
            isFiltering ? 'No Matching Leads Found' : 'Your ABA SBL Pipeline is Ready',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            isFiltering
                ? 'Try clearing your pipeline stage or follow-up filter to see all leads.'
                : 'Start tracking small business clients, site visits, net cash flow, CBC status, and collateral 100% offline.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(minimumSize: const Size(190, 44)),
                onPressed: () => _openFormModal(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('+ Add Your First Lead'),
              ),
              if (!isFiltering)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(190, 44)),
                  onPressed: _insertSampleLead,
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Load Sample (SBL-001)'),
                )
              else
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(150, 44)),
                  onPressed: () {
                    setState(() {
                      _selectedStage = 'ALL';
                      _followUpFilter = 'ALL';
                      _searchCtrl.clear();
                    });
                    _loadLeads();
                  },
                  child: const Text('Reset Filters'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatCurrency(double amount, String currency) {
    if (amount <= 0) return '-';
    final formatted = NumberFormat('#,##0.##').format(amount);
    return currency == 'USD' ? '\$$formatted' : '$formatted ៛';
  }

  Color _stageColor(String stage) {
    switch (stage) {
      case 'New Lead':
        return AppTheme.info;
      case 'Site Visit Scheduled':
        return AppTheme.warning;
      case 'Docs & CBC Check':
      case 'Credit Review':
        return AppTheme.primary;
      case 'Collateral & Disbursement':
        return const Color(0xFF8B5CF6);
      case 'Active & Monitoring':
      case 'Closed - Won':
        return AppTheme.success;
      case 'Closed - Lost':
        return AppTheme.danger;
      default:
        return AppTheme.textSecondary;
    }
  }
}

class _KpiData {
  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  _KpiData({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });
}
