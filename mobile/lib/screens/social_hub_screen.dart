import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_snackbar.dart';
import '../core/theme/app_theme.dart';
import '../models/social_models.dart';
import '../services/social_service.dart';
import '../services/youtube_sync_service.dart';

/// **Social Hub** — manage YouTube, Facebook & TikTok content and channels offline.
///
/// - Overview: per-platform stats, growth trend, up-next & top performing
/// - Pipeline: Idea → Scripting → Filming → Editing → Scheduled → Published
/// - Calendar: monthly publishing calendar
/// - Channels: channel / page stats tracker
/// - Quick Studio Launcher: YouTube Studio, Meta Business Suite, TikTok Studio
class SocialHubScreen extends StatefulWidget {
  const SocialHubScreen({super.key});

  @override
  State<SocialHubScreen> createState() => _SocialHubScreenState();
}

class _SocialHubScreenState extends State<SocialHubScreen> {
  final _service = SocialService();
  final _ytSync = YouTubeSyncService();

  List<SocialChannelModel> _channels = [];
  List<SocialPostModel> _posts = [];
  Map<int, List<int>> _history = {};
  YouTubeSyncConfig _ytConfig = const YouTubeSyncConfig();
  bool _isSyncingYouTube = false;
  bool _hasAutoSynced = false;
  bool _isLoading = true;

  int _tab = 0; // 0 overview, 1 pipeline, 2 calendar, 3 channels
  String _platformFilter = 'ALL';
  late DateTime _month;

  static const List<String> _tabLabels = ['Overview', 'Pipeline', 'Calendar', 'Channels'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    AppDatabase.instance.dataVersion.addListener(_onDataChanged);
    _load();
  }

  @override
  void dispose() {
    AppDatabase.instance.dataVersion.removeListener(_onDataChanged);
    super.dispose();
  }

  void _onDataChanged() {
    if (mounted) _load();
  }

  Future<void> _load() async {
    try {
      final channels = await _service.getChannels();
      final posts = await _service.getPosts();
      final ytCfg = await _ytSync.loadConfig();
      final history = <int, List<int>>{};
      for (final c in channels) {
        history[c.id] = await _service.getFollowerHistory(c.id);
      }
      if (!mounted) return;
      setState(() {
        _channels = channels;
        _posts = posts;
        _history = history;
        _ytConfig = ytCfg;
        _isLoading = false;
      });
      _maybeAutoSyncYouTube(ytCfg);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppSnackBar.showError(context, 'Failed to load Social Hub: $e', onRetry: _load);
    }
  }

  // ---------------- actions ----------------

  void _maybeAutoSyncYouTube(YouTubeSyncConfig cfg) {
    if (_hasAutoSynced || !cfg.isConfigured || !cfg.autoSync) return;
    _hasAutoSynced = true;
    final last = cfg.lastSyncIso != null ? DateTime.tryParse(cfg.lastSyncIso!) : null;
    if (last != null && DateTime.now().difference(last).inMinutes < 15) return;
    _syncYouTube(silent: true);
  }

  Future<void> _syncYouTube({bool silent = false}) async {
    if (_isSyncingYouTube) return;
    setState(() => _isSyncingYouTube = true);
    try {
      final result = await _ytSync.syncNow();
      if (mounted && !silent) {
        AppSnackBar.showSuccess(
          context,
          'YouTube synced! ${_compact(result.channel.followers)} subscribers • ${result.videosSynced} videos',
        );
      }
      await _load();
    } catch (e) {
      if (mounted && !silent) {
        AppSnackBar.showError(context, 'YouTube sync failed: $e');
      }
    } finally {
      if (mounted) setState(() => _isSyncingYouTube = false);
    }
  }

  Future<void> _openYouTubeConnectDialog() async {
    final result = await showDialog<Object>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _YouTubeConnectDialog(
        initialConfig: _ytConfig,
        onOpenGoogleCloud: () => _openUrl('https://console.cloud.google.com/apis/library/youtube.googleapis.com'),
      ),
    );
    if (result == null || !mounted) return;
    if (result == 'DISCONNECT') {
      await _ytSync.disconnect();
      if (mounted) AppSnackBar.showInfo(context, 'YouTube auto-sync disconnected.');
      await _load();
    } else if (result is YouTubeSyncConfig) {
      await _ytSync.saveConfig(result);
      await _load();
      await _syncYouTube(silent: false);
    }
  }

  Future<void> _openUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return;
    final uri = Uri.tryParse(trimmed.startsWith('http') ? trimmed : 'https://$trimmed');
    var ok = false;
    if (uri != null) {
      try {
        ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        ok = false;
      }
    }
    if (!ok && mounted) {
      AppSnackBar.showError(context, 'Could not open $trimmed');
    }
  }

  Future<void> _editPost({SocialPostModel? post, String? date, String? platform}) async {
    final result = await showDialog<Object>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PostDialog(initial: post, defaultDate: date, defaultPlatform: platform),
    );
    if (result == null || !mounted) return;
    try {
      if (result is SocialPostModel) {
        await _service.savePost(result);
        if (mounted) {
          AppSnackBar.showSuccess(context, post == null ? 'Content added to pipeline!' : 'Content updated!');
        }
      } else if (result is int) {
        await _service.deletePost(result);
        if (mounted) AppSnackBar.showInfo(context, 'Content removed.');
      }
      await _load();
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Could not save content: $e');
    }
  }

  Future<void> _editChannel({SocialChannelModel? channel, String? platform}) async {
    final result = await showDialog<Object>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ChannelDialog(initial: channel, defaultPlatform: platform),
    );
    if (result == null || !mounted) return;
    try {
      if (result is SocialChannelModel) {
        await _service.saveChannel(result);
        if (mounted) {
          AppSnackBar.showSuccess(context, channel == null ? 'Channel added!' : 'Channel stats updated!');
        }
      } else if (result is int) {
        await _service.deleteChannel(result);
        if (mounted) AppSnackBar.showInfo(context, 'Channel removed.');
      }
      await _load();
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Could not save channel: $e');
    }
  }

  Future<void> _movePost(SocialPostModel post, int dir) async {
    final idx = SocialStages.all.indexOf(post.stage);
    final nextIdx = idx + dir;
    if (idx < 0 || nextIdx < 0 || nextIdx >= SocialStages.all.length) return;
    final next = SocialStages.all[nextIdx];
    await _service.moveStage(post.id, next);
    if (mounted) {
      AppSnackBar.showSuccess(context, '"${post.title}" moved to $next');
    }
    await _load();
  }

  Future<void> _loadSamples() async {
    try {
      await _service.createSamples();
      if (mounted) AppSnackBar.showSuccess(context, 'Sample channels & content loaded!');
      await _load();
    } catch (e) {
      if (mounted) AppSnackBar.showError(context, 'Could not load samples: $e');
    }
  }

  Future<void> _showDayDialog(String date) async {
    final dayPosts = _filteredPosts.where((p) => p.publishDate == date).toList();
    final action = await showDialog<Object>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          DateFormat('EEEE, MMM d').format(DateTime.parse(date)),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 420,
          child: dayPosts.isEmpty
              ? const Text('No content planned for this day.')
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: dayPosts.map((p) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: _platformBadge(p.platform),
                      title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(p.stage),
                      onTap: () => Navigator.pop(ctx, p),
                    );
                  }).toList(),
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(minimumSize: const Size(140, 42)),
            onPressed: () => Navigator.pop(ctx, date),
            child: const Text('Add content'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action is SocialPostModel) {
      await _editPost(post: action);
    } else if (action is String) {
      await _editPost(
        date: action,
        platform: _platformFilter == 'ALL' ? null : _platformFilter,
      );
    }
  }

  // ---------------- derived data ----------------

  List<SocialPostModel> get _filteredPosts =>
      _platformFilter == 'ALL' ? _posts : _posts.where((p) => p.platform == _platformFilter).toList();

  String get _todayStr => SocialService.dateStr(DateTime.now());

  // ---------------- UI helpers ----------------

  String _compact(num n) => NumberFormat.compact().format(n);

  Widget _platformBadge(String platform) {
    final color = SocialPlatform.color(platform);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        SocialPlatform.shortLabel(platform),
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: color),
      ),
    );
  }

  Widget _stageChip(String stage) {
    final color = SocialStages.color(stage);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        stage,
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  // ---------------- build ----------------

  @override
  Widget build(BuildContext context) {
    final monthKey = _todayStr.substring(0, 7);
    final followers = _channels.fold<int>(0, (a, c) => a + c.followers);
    final views = _channels.fold<int>(0, (a, c) => a + c.totalViews);
    final publishedThisMonth = _posts
        .where((p) => p.stage == 'Published' && (p.publishDate ?? '').startsWith(monthKey))
        .length;
    final streak = SocialService.computePostingStreak(_posts);
    final isEmpty = _channels.isEmpty && _posts.isEmpty;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'social_hub_fab',
        onPressed: () => _editPost(),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Content', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  _buildBanner(),
                  const SizedBox(height: 16),
                  _buildKpis(followers, views, publishedThisMonth, streak),
                  const SizedBox(height: 16),
                  if (isEmpty)
                    _buildEmptyState()
                  else ...[
                    _buildTabBar(),
                    const SizedBox(height: 16),
                    if (_tab == 0) _buildOverview(),
                    if (_tab == 1) _buildPipeline(),
                    if (_tab == 2) _buildCalendar(),
                    if (_tab == 3) _buildChannelsTab(),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFA21CAF), Color(0xFF4338CA), Color(0xFF0369A1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.share_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Social Hub',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'YouTube, Facebook & TikTok content, channels and schedule in one place.',
                      style: TextStyle(color: Color(0xFFE0E7FF), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'QUICK STUDIO LAUNCHER',
            style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: _isSyncingYouTube
                    ? null
                    : (_ytConfig.isConfigured ? () => _syncYouTube() : _openYouTubeConnectDialog),
                icon: _isSyncingYouTube
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Icon(_ytConfig.isConfigured ? Icons.sync_rounded : Icons.link_rounded, size: 16),
                label: Text(
                  _isSyncingYouTube
                      ? 'Syncing YouTube...'
                      : (_ytConfig.isConfigured ? 'Sync YouTube Now' : 'Connect YouTube Auto-Sync'),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              if (_ytConfig.isConfigured)
                OutlinedButton.icon(
                  onPressed: _openYouTubeConnectDialog,
                  icon: const Icon(Icons.tune_rounded, size: 15, color: Colors.white),
                  label: const Text('YouTube API', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ...SocialPlatform.all.map((id) {
                return OutlinedButton.icon(
                  onPressed: () => _openUrl(SocialPlatform.studioUrl(id)),
                  icon: const Icon(Icons.open_in_new_rounded, size: 15, color: Colors.white),
                  label: Text(
                    SocialPlatform.studioLabel(id),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.35)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKpis(int followers, int views, int publishedThisMonth, int streak) {
    final items = [
      ('Total Followers', _compact(followers), Icons.groups_rounded, AppTheme.primary),
      ('Total Views', _compact(views), Icons.visibility_rounded, AppTheme.info),
      ('Published This Month', '$publishedThisMonth', Icons.check_circle_rounded, AppTheme.success),
      ('Posting Streak', '$streak day${streak == 1 ? '' : 's'}', Icons.local_fire_department_rounded, AppTheme.warning),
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
            mainAxisExtent: 76,
          ),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final item = items[i];
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: item.$4.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.$3, color: item.$4, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                        ),
                        Text(
                          item.$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                        ),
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

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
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
            child: const Icon(Icons.share_rounded, color: AppTheme.primary, size: 34),
          ),
          const SizedBox(height: 14),
          const Text(
            'Set up your Social Hub',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 6),
          const Text(
            'Add your YouTube, Facebook and TikTok channels, then plan every video from idea to published.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(minimumSize: const Size(200, 44)),
                onPressed: () => _editChannel(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('+ Add Your First Channel'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(190, 44)),
                onPressed: () => _editPost(),
                icon: const Icon(Icons.lightbulb_outline_rounded),
                label: const Text('Add First Idea'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(190, 44)),
                onPressed: _loadSamples,
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('Load Sample Data'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final showFilter = _tab == 1 || _tab == 2;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(_tabLabels.length, (i) {
                final selected = _tab == i;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_tabLabels[i]),
                    selected: selected,
                    onSelected: (_) => setState(() => _tab = i),
                    selectedColor: AppTheme.primaryLight,
                    labelStyle: TextStyle(
                      color: selected ? AppTheme.primary : AppTheme.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                );
              }),
            ),
          ),
          if (showFilter) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['ALL', ...SocialPlatform.all].map((id) {
                  final selected = _platformFilter == id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(id == 'ALL' ? 'All platforms' : SocialPlatform.label(id)),
                      selected: selected,
                      onSelected: (_) => setState(() => _platformFilter = id),
                      labelStyle: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------- Overview ----------------

  Widget _buildOverview() {
    final today = _todayStr;
    final upNext = _posts
        .where((p) => p.stage != 'Published' && p.publishDate != null && p.publishDate!.compareTo(today) >= 0)
        .toList()
      ..sort((a, b) => a.publishDate!.compareTo(b.publishDate!));
    final overdue = _posts
        .where((p) => p.stage != 'Published' && p.publishDate != null && p.publishDate!.compareTo(today) < 0)
        .length;
    final top = _posts.where((p) => p.stage == 'Published' && p.views > 0).toList()
      ..sort((a, b) => b.views.compareTo(a.views));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final cardWidth = wide ? (constraints.maxWidth - 24) / 3 : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: SocialPlatform.all
                  .map((id) => SizedBox(width: cardWidth, child: _buildPlatformCard(id)))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 16),
        _listCard(
          title: 'Up Next',
          trailing: overdue > 0
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.danger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$overdue overdue',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.danger),
                  ),
                )
              : null,
          emptyText: 'Nothing scheduled. Add content with a publish date.',
          children: upNext.take(6).map((p) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: _platformBadge(p.platform),
              title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(p.publishDate == today ? '${p.publishDate} (Today)' : p.publishDate ?? ''),
              trailing: _stageChip(p.stage),
              onTap: () => _editPost(post: p),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _listCard(
          title: 'Top Performing',
          emptyText: 'Publish content and add its views to see your best performers.',
          children: top.take(5).map((p) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: _platformBadge(p.platform),
              title: Text(p.title, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('${_compact(p.views)} views · ${p.engagementRate.toStringAsFixed(1)}% engagement'),
              onTap: () => _editPost(post: p),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _listCard({
    required String title,
    required String emptyText,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 6),
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(emptyText, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
            )
          else
            ...children,
        ],
      ),
    );
  }

  Widget _buildPlatformCard(String platform) {
    final color = SocialPlatform.color(platform);
    SocialChannelModel? channel;
    for (final c in _channels) {
      if (c.platform == platform) {
        channel = c;
        break;
      }
    }
    final streak = SocialService.computePostingStreak(_posts, platform: platform);
    final history = channel == null ? <int>[] : (_history[channel.id] ?? <int>[]);
    final delta = history.length >= 2 ? history.last - history.first : null;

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
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
                child: Text(
                  SocialPlatform.shortLabel(platform),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel?.name ?? SocialPlatform.label(platform),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      (channel?.handle.isNotEmpty ?? false) ? channel!.handle : 'Not connected',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Open ${SocialPlatform.studioLabel(platform)}',
                onPressed: () => _openUrl(SocialPlatform.studioUrl(platform)),
                icon: const Icon(Icons.open_in_new_rounded, size: 18, color: AppTheme.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (channel == null)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              onPressed: () => _editChannel(platform: platform),
              child: Text('+ Add ${SocialPlatform.label(platform)} channel'),
            )
          else ...[
            Row(
              children: [
                _miniStat(_compact(channel.followers), 'Followers'),
                const SizedBox(width: 8),
                _miniStat(_compact(channel.totalViews), 'Views'),
                const SizedBox(width: 8),
                _miniStat('${channel.engagementRate.toStringAsFixed(1)}%', 'Engagement'),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.local_fire_department_rounded, size: 15, color: AppTheme.warning),
                const SizedBox(width: 4),
                Text('$streak-day streak', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                const SizedBox(width: 10),
                if (delta != null)
                  Text(
                    '${delta >= 0 ? '+' : ''}${_compact(delta)} followers',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: delta >= 0 ? AppTheme.success : AppTheme.danger,
                    ),
                  ),
                const Spacer(),
                TextButton(
                  onPressed: () => _editChannel(channel: channel),
                  child: const Text('Update stats'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _miniStat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
          ],
        ),
      ),
    );
  }

  // ---------------- Pipeline ----------------

  Widget _buildPipeline() {
    final today = _todayStr;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: SocialStages.all.map((stage) {
          final items = _filteredPosts.where((p) => p.stage == stage).toList();
          final stageColor = SocialStages.color(stage);
          return Container(
            width: 248,
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.border.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: stageColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(stage, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                      child: Text('${items.length}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...items.map((p) {
                  final idx = SocialStages.all.indexOf(p.stage);
                  final isLate = p.stage != 'Published' && p.publishDate != null && p.publishDate!.compareTo(today) < 0;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _platformBadge(p.platform),
                              const Spacer(),
                              InkWell(
                                onTap: () => _editPost(post: p),
                                child: const Padding(
                                  padding: EdgeInsets.all(2),
                                  child: Icon(Icons.edit_outlined, size: 16, color: AppTheme.textSecondary),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(p.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                          if (p.publishDate != null)
                            Text(
                              p.publishDate!,
                              style: TextStyle(
                                fontSize: 11,
                                color: isLate ? AppTheme.danger : AppTheme.textSecondary,
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Move back',
                                onPressed: idx == 0 ? null : () => _movePost(p, -1),
                                icon: const Icon(Icons.chevron_left_rounded),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Move forward',
                                onPressed: idx == SocialStages.all.length - 1 ? null : () => _movePost(p, 1),
                                icon: const Icon(Icons.chevron_right_rounded, color: AppTheme.primary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                if (stage == 'Idea')
                  OutlinedButton(
                    onPressed: () => _editPost(platform: _platformFilter == 'ALL' ? null : _platformFilter),
                    child: const Text('+ Add idea'),
                  ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ---------------- Calendar ----------------

  Widget _buildCalendar() {
    final first = DateTime(_month.year, _month.month, 1);
    final startOffset = first.weekday - 1; // Monday-first
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final today = _todayStr;

    final cells = <String?>[];
    for (var i = 0; i < startOffset; i++) {
      cells.add(null);
    }
    for (var d = 1; d <= daysInMonth; d++) {
      cells.add(SocialService.dateStr(DateTime(_month.year, _month.month, d)));
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          return Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text(
                    DateFormat('MMMM yyyy').format(_month),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              Row(
                children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.textMuted),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: wide ? 1.3 : 0.85,
                children: cells.map((date) {
                  if (date == null) return const SizedBox.shrink();
                  final dayPosts = _filteredPosts.where((p) => p.publishDate == date).toList();
                  final isToday = date == today;
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _showDayDialog(date),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: isToday ? AppTheme.primaryLight : null,
                        border: Border.all(color: isToday ? AppTheme.primary : AppTheme.border),
                      ),
                      child: ClipRect(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${int.parse(date.substring(8))}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isToday ? AppTheme.primary : AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            if (wide)
                              ...dayPosts.take(2).map(
                                    (p) => Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(bottom: 2),
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: SocialPlatform.color(p.platform).withValues(
                                          alpha: p.stage == 'Published' ? 0.55 : 1.0,
                                        ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        p.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  )
                            else
                              Wrap(
                                spacing: 2,
                                runSpacing: 2,
                                children: dayPosts.take(4).map((p) {
                                  return Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: SocialPlatform.color(p.platform),
                                      shape: BoxShape.circle,
                                    ),
                                  );
                                }).toList(),
                              ),
                            if (wide && dayPosts.length > 2)
                              Text(
                                '+${dayPosts.length - 2} more',
                                style: const TextStyle(fontSize: 9, color: AppTheme.textSecondary),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------- Channels ----------------

  Widget _buildChannelsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(minimumSize: const Size(160, 42)),
            onPressed: () => _editChannel(),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Channel'),
          ),
        ),
        const SizedBox(height: 12),
        if (_channels.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No channels yet. Add your first one.')),
          )
        else
          ..._channels.map((c) {
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _platformBadge(c.platform),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                          ),
                        ),
                        if (c.url.isNotEmpty)
                          IconButton(
                            tooltip: 'Open profile',
                            onPressed: () => _openUrl(c.url),
                            icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          ),
                        IconButton(
                          tooltip: 'Update stats',
                          onPressed: () => _editChannel(channel: c),
                          icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.primary),
                        ),
                      ],
                    ),
                    if (c.handle.isNotEmpty)
                      Text(c.handle, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text('${_compact(c.followers)} followers', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        Text('${_compact(c.totalViews)} views', style: const TextStyle(fontSize: 12)),
                        Text('${c.postsCount} posts', style: const TextStyle(fontSize: 12)),
                        Text('${c.engagementRate.toStringAsFixed(1)}% engagement', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

// =====================================================================
// Dialogs
// =====================================================================

int _parseInt(TextEditingController c) => int.tryParse(c.text.replaceAll(',', '').trim()) ?? 0;

class _PostDialog extends StatefulWidget {
  final SocialPostModel? initial;
  final String? defaultDate;
  final String? defaultPlatform;

  const _PostDialog({this.initial, this.defaultDate, this.defaultPlatform});

  @override
  State<_PostDialog> createState() => _PostDialogState();
}

class _PostDialogState extends State<_PostDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _platform;
  late String _stage;
  late final TextEditingController _title;
  late final TextEditingController _caption;
  late final TextEditingController _hashtags;
  late final TextEditingController _url;
  late final TextEditingController _date;
  late final TextEditingController _views;
  late final TextEditingController _likes;
  late final TextEditingController _comments;
  late final TextEditingController _shares;

  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    _platform = p?.platform ?? widget.defaultPlatform ?? SocialPlatform.youtube;
    _stage = p?.stage ?? 'Idea';
    _title = TextEditingController(text: p?.title ?? '');
    _caption = TextEditingController(text: p?.caption ?? '');
    _hashtags = TextEditingController(text: p?.hashtags ?? '');
    _url = TextEditingController(text: p?.videoUrl ?? '');
    _date = TextEditingController(
      text: p != null ? (p.publishDate ?? '') : (widget.defaultDate ?? SocialService.dateStr(DateTime.now())),
    );
    _views = TextEditingController(text: (p?.views ?? 0) > 0 ? '${p!.views}' : '');
    _likes = TextEditingController(text: (p?.likes ?? 0) > 0 ? '${p!.likes}' : '');
    _comments = TextEditingController(text: (p?.comments ?? 0) > 0 ? '${p!.comments}' : '');
    _shares = TextEditingController(text: (p?.shares ?? 0) > 0 ? '${p!.shares}' : '');
  }

  @override
  void dispose() {
    _title.dispose();
    _caption.dispose();
    _hashtags.dispose();
    _url.dispose();
    _date.dispose();
    _views.dispose();
    _likes.dispose();
    _comments.dispose();
    _shares.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_date.text.trim()) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null && mounted) {
      setState(() => _date.text = SocialService.dateStr(picked));
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      SocialPostModel(
        id: widget.initial?.id ?? 0,
        platform: _platform,
        title: _title.text.trim(),
        caption: _caption.text.trim(),
        hashtags: _hashtags.text.trim(),
        videoUrl: _url.text.trim(),
        stage: _stage,
        publishDate: _date.text.trim().isEmpty ? null : _date.text.trim(),
        views: _parseInt(_views),
        likes: _parseInt(_likes),
        comments: _parseInt(_comments),
        shares: _parseInt(_shares),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(editing ? 'Edit Content' : 'New Content', style: const TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _platform,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Platform'),
                  items: SocialPlatform.all
                      .map((id) => DropdownMenuItem(value: id, child: Text(SocialPlatform.label(id))))
                      .toList(),
                  onChanged: (v) => setState(() => _platform = v ?? _platform),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _title,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Title *', hintText: 'e.g. 15s desk setup tour'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Title is required' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _stage,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Stage'),
                  items: SocialStages.all.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setState(() => _stage = v ?? _stage),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _date,
                  readOnly: true,
                  onTap: _pickDate,
                  decoration: InputDecoration(
                    labelText: 'Publish / Schedule Date',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.calendar_month_rounded, size: 18),
                      onPressed: _pickDate,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _caption,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Caption'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hashtags,
                  decoration: const InputDecoration(labelText: 'Hashtags', hintText: '#fyp #tips'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _url,
                  decoration: const InputDecoration(labelText: 'Video / Post URL', hintText: 'https://...'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _numField(_views, 'Views')),
                    const SizedBox(width: 8),
                    Expanded(child: _numField(_likes, 'Likes')),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _numField(_comments, 'Comments')),
                    const SizedBox(width: 8),
                    Expanded(child: _numField(_shares, 'Shares')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (editing)
          TextButton(
            onPressed: () => Navigator.of(context).pop(widget.initial!.id),
            child: const Text('Delete', style: TextStyle(color: AppTheme.danger)),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(120, 42)),
          onPressed: _submit,
          child: Text(editing ? 'Save Changes' : 'Save Content'),
        ),
      ],
    );
  }

  Widget _numField(TextEditingController c, String label) {
    return TextFormField(
      controller: c,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label),
    );
  }
}

class _ChannelDialog extends StatefulWidget {
  final SocialChannelModel? initial;
  final String? defaultPlatform;

  const _ChannelDialog({this.initial, this.defaultPlatform});

  @override
  State<_ChannelDialog> createState() => _ChannelDialogState();
}

class _ChannelDialogState extends State<_ChannelDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _platform;
  late final TextEditingController _name;
  late final TextEditingController _handle;
  late final TextEditingController _url;
  late final TextEditingController _followers;
  late final TextEditingController _views;
  late final TextEditingController _posts;
  late final TextEditingController _engagement;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final c = widget.initial;
    _platform = c?.platform ?? widget.defaultPlatform ?? SocialPlatform.youtube;
    _name = TextEditingController(text: c?.name ?? '');
    _handle = TextEditingController(text: c?.handle ?? '');
    _url = TextEditingController(text: c?.url ?? '');
    _followers = TextEditingController(text: (c?.followers ?? 0) > 0 ? '${c!.followers}' : '');
    _views = TextEditingController(text: (c?.totalViews ?? 0) > 0 ? '${c!.totalViews}' : '');
    _posts = TextEditingController(text: (c?.postsCount ?? 0) > 0 ? '${c!.postsCount}' : '');
    _engagement = TextEditingController(
      text: (c?.engagementRate ?? 0) > 0 ? c!.engagementRate.toStringAsFixed(1) : '',
    );
    _notes = TextEditingController(text: c?.notes ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _handle.dispose();
    _url.dispose();
    _followers.dispose();
    _views.dispose();
    _posts.dispose();
    _engagement.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      SocialChannelModel(
        id: widget.initial?.id ?? 0,
        platform: _platform,
        name: _name.text.trim(),
        handle: _handle.text.trim(),
        url: _url.text.trim(),
        followers: _parseInt(_followers),
        totalViews: _parseInt(_views),
        postsCount: _parseInt(_posts),
        engagementRate: double.tryParse(_engagement.text.trim()) ?? 0,
        notes: _notes.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.initial != null;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        editing ? 'Update Channel Stats' : 'Add Channel / Page',
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _platform,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Platform'),
                  items: SocialPlatform.all
                      .map((id) => DropdownMenuItem(value: id, child: Text(SocialPlatform.label(id))))
                      .toList(),
                  onChanged: (v) => setState(() => _platform = v ?? _platform),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: 'Channel / Page Name *'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _handle,
                  decoration: const InputDecoration(labelText: 'Handle', hintText: '@name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _url,
                  decoration: const InputDecoration(labelText: 'Profile URL', hintText: 'https://...'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _numField(_followers, 'Followers')),
                    const SizedBox(width: 8),
                    Expanded(child: _numField(_views, 'Total Views')),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _numField(_posts, 'Total Posts')),
                    const SizedBox(width: 8),
                    Expanded(child: _numField(_engagement, 'Engagement %')),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notes,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (editing)
          TextButton(
            onPressed: () => Navigator.of(context).pop(widget.initial!.id),
            child: const Text('Remove', style: TextStyle(color: AppTheme.danger)),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(minimumSize: const Size(100, 42)),
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _numField(TextEditingController c, String label) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
    );
  }
}

class _YouTubeConnectDialog extends StatefulWidget {
  final YouTubeSyncConfig initialConfig;
  final VoidCallback onOpenGoogleCloud;

  const _YouTubeConnectDialog({
    required this.initialConfig,
    required this.onOpenGoogleCloud,
  });

  @override
  State<_YouTubeConnectDialog> createState() => _YouTubeConnectDialogState();
}

class _YouTubeConnectDialogState extends State<_YouTubeConnectDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _apiKeyCtrl;
  late final TextEditingController _channelCtrl;
  late bool _autoSync;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl = TextEditingController(text: widget.initialConfig.apiKey);
    _channelCtrl = TextEditingController(text: widget.initialConfig.channelInput);
    _autoSync = widget.initialConfig.autoSync;
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _channelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.play_circle_filled_rounded, color: Color(0xFFDC2626)),
          SizedBox(width: 8),
          Expanded(
            child: Text('Connect YouTube Auto-Sync', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Automatically pulls real subscribers, total views, and your latest 15 videos (views, likes, comments & publish dates) directly into local SQLite.',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: widget.onOpenGoogleCloud,
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Get Free YouTube Data API v3 Key (Google Cloud)'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _apiKeyCtrl,
                  obscureText: _obscureKey,
                  decoration: InputDecoration(
                    labelText: 'YouTube Data API v3 Key *',
                    hintText: 'AIzaSy...',
                    suffixIcon: IconButton(
                      icon: Icon(_obscureKey ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscureKey = !_obscureKey),
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'API Key is required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _channelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Channel @handle, URL, or Channel ID *',
                    hintText: '@yourchannel or UC...',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Channel @handle or ID is required' : null,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _autoSync,
                  onChanged: (v) => setState(() => _autoSync = v),
                  title: const Text('Auto-sync when opening Social Hub', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ),
                const Text(
                  'Stored locally on your PC only (never uploaded to GitHub).',
                  style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (widget.initialConfig.isConfigured)
          TextButton(
            onPressed: () => Navigator.of(context).pop('DISCONNECT'),
            child: const Text('Disconnect', style: TextStyle(color: AppTheme.danger)),
          ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(160, 42),
            backgroundColor: const Color(0xFFDC2626),
          ),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.of(context).pop(
              YouTubeSyncConfig(
                apiKey: _apiKeyCtrl.text.trim(),
                channelInput: _channelCtrl.text.trim(),
                autoSync: _autoSync,
                lastSyncIso: widget.initialConfig.lastSyncIso,
              ),
            );
          },
          child: const Text('Connect & Sync Now'),
        ),
      ],
    );
  }
}
