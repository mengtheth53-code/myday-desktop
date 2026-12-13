import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_snackbar.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _authService = AuthService();
  Map<String, dynamic>? _dbStats;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.dataVersion.addListener(_loadStats);
    _loadStats();
  }

  @override
  void dispose() {
    AppDatabase.instance.dataVersion.removeListener(_loadStats);
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await AppDatabase.instance.getDatabaseStats();
      if (mounted) setState(() => _dbStats = stats);
    } catch (_) {
      // Ignore if test environment
    }
  }

  Future<void> _handleBackupDatabase() async {
    if (kIsWeb) {
      AppSnackBar.showInfo(context, 'File backup is supported on Windows Desktop & Mobile builds.');
      return;
    }

    setState(() => _isBusy = true);
    try {
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final dbBytes = await AppDatabase.instance.readDatabaseBytes();
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'Save Database Backup (Google Drive / USB / Folder)',
        fileName: 'my_personal_app_backup_$today.db',
        bytes: dbBytes,
      );

      if (savedUri == null) {
        setState(() => _isBusy = false);
        return;
      }

      if (mounted) {
        final displayPath = savedUri.scheme == 'file' ? savedUri.toFilePath() : savedUri.toString();
        AppSnackBar.showSuccess(context, 'Backup saved to: $displayPath');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Backup failed: $e');
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleRestoreDatabase() async {
    if (kIsWeb) {
      AppSnackBar.showInfo(context, 'File restore is supported on Windows Desktop & Mobile builds.');
      return;
    }

    try {
      final pickedFile = await FilePicker.pickFile(
        dialogTitle: 'Select MyDay SQLite Backup (.db)',
        type: FileType.custom,
        allowedExtensions: ['db'],
      );

      if (pickedFile == null || pickedFile.path == null) {
        return;
      }
      final pickedPath = pickedFile.path!;

      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Restore Database Backup?', style: TextStyle(fontWeight: FontWeight.w800)),
          content: Text(
            'This will replace your current local SQLite data with:\n$pickedPath\n\nA safety copy (.bak) will be kept automatically.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Restore Now'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      setState(() => _isBusy = true);
      await AppDatabase.instance.restoreDatabaseFrom(pickedPath);
      await _authService.loadLocalProfile();
      await _loadStats();

      if (mounted) {
        AppSnackBar.showSuccess(context, 'Database restored & all tabs refreshed!');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Restore failed: $e');
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showEditProfileDialog() {
    final user = _authService.currentUser;
    final nameCtrl = TextEditingController(text: user?.fullName ?? 'Meng Theth');
    final roleCtrl = TextEditingController(text: user?.role ?? 'Small Business Loan Officer • ABA Bank');
    final emailCtrl = TextEditingController(text: user?.email ?? 'mengtheth@ababank.com');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Edit Offline Profile', style: TextStyle(fontWeight: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
            const SizedBox(height: 12),
            TextField(controller: roleCtrl, decoration: const InputDecoration(labelText: 'Role / Position')),
            const SizedBox(height: 12),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
            onPressed: () async {
              await _authService.updateLocalProfile(
                fullName: nameCtrl.text,
                role: roleCtrl.text,
                email: emailCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                setState(() {});
                AppSnackBar.showSuccess(context, 'Local profile updated!');
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 KB';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final dbPath = _dbStats?['path'] as String? ?? 'AppData/${AppDatabase.dbFileName}';
    final dbSize = _formatBytes(_dbStats?['sizeBytes'] as int? ?? 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings, Backup & Storage'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. User Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.primaryLight,
                    child: Text(
                      (user?.fullName?.isNotEmpty == true)
                          ? user!.fullName![0].toUpperCase()
                          : (user?.username.isNotEmpty == true ? user!.username[0].toUpperCase() : 'M'),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primary),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.fullName ?? user?.username ?? 'Meng Theth',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          user?.role ?? 'Small Business Loan Officer • ABA Bank',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.primary),
                        ),
                        Text(
                          user?.email ?? 'mengtheth@ababank.com',
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit Local Profile',
                    onPressed: _showEditProfileDialog,
                    icon: const Icon(Icons.edit_outlined, color: AppTheme.primary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 2. Offline SQLite Backup & Restore Card (Important for Desktop Offline Safety!)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.backup_rounded, color: AppTheme.success, size: 22),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Backup & Restore Data (SQLite .db)',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.success.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '100% Offline',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.success),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Copy your local database file (my_personal_app.db) to Google Drive Sync, OneDrive, or a USB drive to keep your leads, tasks, habits, and goals 100% safe.',
                    style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                  ),
                  const Divider(height: 24),
                  _buildSettingRow('Database Engine', 'SQLite (sqflite_common_ffi)'),
                  _buildSettingRow('Safe Folder', dbPath),
                  _buildSettingRow('Database Size', dbSize),
                  _buildSettingRow(
                    'Stored Records',
                    '${_dbStats?['jobLeads'] ?? 0} Job Leads • ${_dbStats?['socialChannels'] ?? 0} Channels • ${_dbStats?['socialPosts'] ?? 0} Posts • ${_dbStats?['tasks'] ?? 0} Tasks • ${_dbStats?['habits'] ?? 0} Habits • ${_dbStats?['goals'] ?? 0} Goals',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isBusy ? null : _handleBackupDatabase,
                          icon: _isBusy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.save_alt_rounded, size: 18),
                          label: const Text('Backup Data (.db)'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            side: const BorderSide(color: AppTheme.primary),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isBusy ? null : _handleRestoreDatabase,
                          icon: const Icon(Icons.restore_page_rounded, size: 18),
                          label: const Text('Restore Data (.db)'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 3. Architecture & Course Info Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.computer_rounded, color: AppTheme.secondary, size: 20),
                      SizedBox(width: 8),
                      Text('Desktop & Mobile Architecture', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildSettingRow('Runtime Target', 'Flutter 3.47 Desktop & Mobile'),
                  _buildSettingRow('Storage Location', 'AppData / User Safe Dir (path_provider)'),
                  _buildSettingRow('My Job Module', 'ABA Bank Small Business Loan CRM'),
                  _buildSettingRow('Owner', 'Meng Theth (mengtheth)'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Optional Sign Out / Switch Account
          OutlinedButton.icon(
            onPressed: () {
              _authService.logout();
              Navigator.of(context).pop();
            },
            icon: const Icon(Icons.switch_account_rounded, color: AppTheme.textSecondary),
            label: const Text('Open Login / Server Sync Screen', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppTheme.border),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
