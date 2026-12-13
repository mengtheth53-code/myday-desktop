import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/database/app_database.dart';
import '../models/social_models.dart';
import 'social_service.dart';

class YouTubeSyncConfig {
  final String apiKey;
  final String channelInput; // @handle, full URL, or UC... channel ID
  final bool autoSync;
  final String? lastSyncIso;

  const YouTubeSyncConfig({
    this.apiKey = '',
    this.channelInput = '',
    this.autoSync = true,
    this.lastSyncIso,
  });

  bool get isConfigured => channelInput.trim().isNotEmpty;
  bool get hasApiKey => apiKey.trim().isNotEmpty;
}

class YouTubeSyncResult {
  final SocialChannelModel channel;
  final int videosSynced;

  const YouTubeSyncResult({
    required this.channel,
    required this.videosSynced,
  });
}

/// Real YouTube Data API v3 auto-sync service.
///
/// Pulls live subscriber count, total views, video count, and recent videos
/// (views/likes/comments/publish date) directly into local SQLite so no manual
/// stat entry is required. API credentials stay strictly in local `app_settings`.
class YouTubeSyncService {
  static const String _keyApiKey = 'youtube_api_key';
  static const String _keyChannel = 'youtube_channel_input';
  static const String _keyAutoSync = 'youtube_auto_sync';
  static const String _keyLastSync = 'youtube_last_sync';

  final AppDatabase _db;
  final SocialService _social;
  final http.Client _client;

  YouTubeSyncService({
    AppDatabase? db,
    SocialService? social,
    http.Client? client,
  })  : _db = db ?? AppDatabase.instance,
        _social = social ?? SocialService(),
        _client = client ?? http.Client();

  /// Extracts either `{id: 'UC...'}` or `{forHandle: 'handle'}` from user input.
  static Map<String, String> parseChannelQuery(String rawInput) {
    final input = rawInput.trim();
    if (input.isEmpty) {
      throw Exception('Please enter your YouTube @handle, Channel URL, or Channel ID.');
    }

    // Match full channel ID URL: youtube.com/channel/UC...
    final channelIdUrl = RegExp(r'youtube\.com/channel/(UC[\w-]+)', caseSensitive: false).firstMatch(input);
    if (channelIdUrl != null) {
      return {'id': channelIdUrl.group(1)!};
    }

    // Match handle URL: youtube.com/@handle
    final handleUrl = RegExp(r'youtube\.com/@([^/?#]+)', caseSensitive: false).firstMatch(input);
    if (handleUrl != null) {
      return {'forHandle': handleUrl.group(1)!};
    }

    // Raw UC... Channel ID
    if (RegExp(r'^UC[\w-]{10,}$').hasMatch(input)) {
      return {'id': input};
    }

    // Raw @handle or plain handle
    final cleaned = input.startsWith('@') ? input.substring(1) : input;
    return {'forHandle': cleaned};
  }

  Future<YouTubeSyncConfig> loadConfig() async {
    final db = await _db.database;
    final rows = await db.query(
      'app_settings',
      where: 'key IN (?, ?, ?, ?)',
      whereArgs: [_keyApiKey, _keyChannel, _keyAutoSync, _keyLastSync],
    );
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};
    return YouTubeSyncConfig(
      apiKey: map[_keyApiKey] ?? '',
      channelInput: map[_keyChannel] ?? '',
      autoSync: (map[_keyAutoSync] ?? 'true') == 'true',
      lastSyncIso: map[_keyLastSync],
    );
  }

  Future<void> saveConfig(YouTubeSyncConfig config) async {
    final db = await _db.database;
    final entries = <String, String>{
      _keyApiKey: config.apiKey.trim(),
      _keyChannel: config.channelInput.trim(),
      _keyAutoSync: config.autoSync ? 'true' : 'false',
    };
    if (config.lastSyncIso != null) {
      entries[_keyLastSync] = config.lastSyncIso!;
    }
    for (final e in entries.entries) {
      await db.rawInsert(
        'INSERT OR REPLACE INTO app_settings (key, value) VALUES (?, ?)',
        [e.key, e.value],
      );
    }
  }

  Future<void> disconnect() async {
    final db = await _db.database;
    await db.delete(
      'app_settings',
      where: 'key IN (?, ?, ?, ?)',
      whereArgs: [_keyApiKey, _keyChannel, _keyAutoSync, _keyLastSync],
    );
  }

  /// Syncs live YouTube channel stats & recent videos into SQLite.
  ///
  /// Uses YouTube Data API v3 when an API key is configured; automatically falls
  /// back to YouTube's official public channel page + Atom RSS feed if no API key
  /// is provided or if Google Cloud returns 403 PERMISSION_DENIED.
  Future<YouTubeSyncResult> syncNow({YouTubeSyncConfig? overrideConfig}) async {
    final cfg = overrideConfig ?? await loadConfig();
    if (!cfg.isConfigured) {
      throw Exception('Please enter your YouTube @handle, Channel URL, or Channel ID.');
    }

    if (cfg.hasApiKey) {
      try {
        return await _syncViaDataApi(cfg);
      } catch (e) {
        final msg = e.toString().toLowerCase();
        // Automatically fall back to free public RSS sync when Google Cloud blocks the key (403)
        if (!msg.contains('403') && !msg.contains('permission') && !msg.contains('access_denied')) {
          rethrow;
        }
      }
    }

    return _syncViaPublicRss(cfg);
  }

  Future<YouTubeSyncResult> _syncViaDataApi(YouTubeSyncConfig cfg) async {

    final channelQuery = parseChannelQuery(cfg.channelInput);
    final channelUri = Uri.https('www.googleapis.com', '/youtube/v3/channels', {
      'part': 'snippet,statistics,contentDetails',
      ...channelQuery,
      'key': cfg.apiKey.trim(),
    });

    final chRes = await _client.get(channelUri);
    final chJson = _decodeOrThrow(chRes, 'YouTube channel lookup');
    final items = chJson['items'] as List? ?? [];
    if (items.isEmpty) {
      throw Exception('YouTube channel not found for "${cfg.channelInput}". Check your @handle or Channel ID.');
    }

    final item = items.first as Map<String, dynamic>;
    final channelId = item['id'] as String? ?? '';
    final snippet = item['snippet'] as Map<String, dynamic>? ?? {};
    final stats = item['statistics'] as Map<String, dynamic>? ?? {};
    final contentDetails = item['contentDetails'] as Map<String, dynamic>? ?? {};
    final relatedPlaylists = contentDetails['relatedPlaylists'] as Map<String, dynamic>? ?? {};
    final uploadsPlaylistId = relatedPlaylists['uploads'] as String? ?? '';

    final title = snippet['title'] as String? ?? 'YouTube Channel';
    final customUrl = snippet['customUrl'] as String? ?? '';
    final handle = customUrl.isNotEmpty
        ? (customUrl.startsWith('@') ? customUrl : '@$customUrl')
        : (cfg.channelInput.startsWith('@') ? cfg.channelInput : '');
    final profileUrl = customUrl.isNotEmpty
        ? 'https://www.youtube.com/$customUrl'
        : 'https://www.youtube.com/channel/$channelId';

    final subscribers = int.tryParse('${stats['subscriberCount'] ?? 0}') ?? 0;
    final totalViews = int.tryParse('${stats['viewCount'] ?? 0}') ?? 0;
    final videoCount = int.tryParse('${stats['videoCount'] ?? 0}') ?? 0;

    // Fetch up to 15 recent videos from the channel's uploads playlist
    final List<SocialPostModel> syncedVideos = [];
    if (uploadsPlaylistId.isNotEmpty) {
      final plUri = Uri.https('www.googleapis.com', '/youtube/v3/playlistItems', {
        'part': 'contentDetails',
        'playlistId': uploadsPlaylistId,
        'maxResults': '15',
        'key': cfg.apiKey.trim(),
      });
      final plRes = await _client.get(plUri);
      if (plRes.statusCode == 200) {
        final plJson = jsonDecode(utf8.decode(plRes.bodyBytes)) as Map<String, dynamic>;
        final plItems = plJson['items'] as List? ?? [];
        final videoIds = plItems
            .map((e) => ((e as Map)['contentDetails'] as Map?)?['videoId'] as String?)
            .whereType<String>()
            .where((id) => id.isNotEmpty)
            .toList();

        if (videoIds.isNotEmpty) {
          final vidUri = Uri.https('www.googleapis.com', '/youtube/v3/videos', {
            'part': 'snippet,statistics',
            'id': videoIds.join(','),
            'key': cfg.apiKey.trim(),
          });
          final vidRes = await _client.get(vidUri);
          if (vidRes.statusCode == 200) {
            final vidJson = jsonDecode(utf8.decode(vidRes.bodyBytes)) as Map<String, dynamic>;
            final vidItems = vidJson['items'] as List? ?? [];
            final existingPosts = await _social.getPosts();

            for (final raw in vidItems) {
              final v = raw as Map<String, dynamic>;
              final vidId = v['id'] as String? ?? '';
              if (vidId.isEmpty) continue;

              final vSnippet = v['snippet'] as Map<String, dynamic>? ?? {};
              final vStats = v['statistics'] as Map<String, dynamic>? ?? {};
              final vUrl = 'https://www.youtube.com/watch?v=$vidId';
              final publishedAt = vSnippet['publishedAt'] as String? ?? '';
              final pubDate = publishedAt.length >= 10 ? publishedAt.substring(0, 10) : null;
              final desc = (vSnippet['description'] as String? ?? '').trim();
              final shortCaption = desc.length > 220 ? '${desc.substring(0, 220)}...' : desc;
              final tags = (vSnippet['tags'] as List?)?.take(6).map((t) => '#$t').join(' ') ?? '';

              int existingId = 0;
              for (final p in existingPosts) {
                if (p.videoUrl == vUrl) {
                  existingId = p.id;
                  break;
                }
              }

              final saved = await _social.savePost(
                SocialPostModel(
                  id: existingId,
                  platform: SocialPlatform.youtube,
                  title: vSnippet['title'] as String? ?? 'Untitled Video',
                  caption: shortCaption,
                  hashtags: tags,
                  videoUrl: vUrl,
                  stage: 'Published',
                  publishDate: pubDate,
                  views: int.tryParse('${vStats['viewCount'] ?? 0}') ?? 0,
                  likes: int.tryParse('${vStats['likeCount'] ?? 0}') ?? 0,
                  comments: int.tryParse('${vStats['commentCount'] ?? 0}') ?? 0,
                ),
              );
              syncedVideos.add(saved);
            }
          }
        }
      }
    }

    // Compute real average engagement rate from synced videos
    double avgEngagement = 0;
    final videosWithViews = syncedVideos.where((v) => v.views > 0).toList();
    if (videosWithViews.isNotEmpty) {
      final sum = videosWithViews.fold<double>(0, (acc, v) => acc + v.engagementRate);
      avgEngagement = double.parse((sum / videosWithViews.length).toStringAsFixed(2));
    }

    // Upsert the YouTube channel record
    final existingChannels = await _social.getChannels();
    int existingChId = 0;
    for (final c in existingChannels) {
      if (c.platform == SocialPlatform.youtube) {
        existingChId = c.id;
        break;
      }
    }

    final savedChannel = await _social.saveChannel(
      SocialChannelModel(
        id: existingChId,
        platform: SocialPlatform.youtube,
        name: title,
        handle: handle,
        url: profileUrl,
        followers: subscribers,
        totalViews: totalViews,
        postsCount: videoCount,
        engagementRate: avgEngagement,
        notes: 'Auto-synced via YouTube Data API v3',
      ),
    );

    await saveConfig(
      YouTubeSyncConfig(
        apiKey: cfg.apiKey,
        channelInput: cfg.channelInput,
        autoSync: cfg.autoSync,
        lastSyncIso: DateTime.now().toIso8601String(),
      ),
    );

    _db.notifyDataChanged();
    return YouTubeSyncResult(channel: savedChannel, videosSynced: syncedVideos.length);
  }

  /// Free fallback using the public YouTube channel page + official Atom RSS feed
  /// (`https://www.youtube.com/feeds/videos.xml?channel_id=...`).
  Future<YouTubeSyncResult> _syncViaPublicRss(YouTubeSyncConfig cfg) async {
    final query = parseChannelQuery(cfg.channelInput);
    final String pageUrl = query.containsKey('id')
        ? 'https://www.youtube.com/channel/${query['id']}'
        : 'https://www.youtube.com/@${query['forHandle']}';

    final pageRes = await _client.get(
      Uri.parse(pageUrl),
      headers: const {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        'Accept-Language': 'en-US,en;q=0.9',
      },
    );
    if (pageRes.statusCode < 200 || pageRes.statusCode >= 300) {
      throw Exception('Could not load YouTube channel "$pageUrl" (HTTP ${pageRes.statusCode}).');
    }

    final html = utf8.decode(pageRes.bodyBytes, allowMalformed: true);
    final channelId = query['id'] ??
        RegExp(r'"externalId":"(UC[\w-]+)"').firstMatch(html)?.group(1) ??
        RegExp(r'channel_id=(UC[\w-]+)').firstMatch(html)?.group(1) ??
        '';
    if (channelId.isEmpty) {
      throw Exception('Could not resolve YouTube Channel ID for "${cfg.channelInput}".');
    }

    final title = _unescapeHtml(
      RegExp(r'<meta property="og:title" content="([^"]+)"').firstMatch(html)?.group(1) ??
          'YouTube Channel',
    );
    final handle = query.containsKey('forHandle') ? '@${query['forHandle']}' : '';
    final profileUrl = handle.isNotEmpty
        ? 'https://www.youtube.com/$handle'
        : 'https://www.youtube.com/channel/$channelId';

    final subMatch = RegExp(r'"content":"([0-9.,]+[KMB]?)\s+subscribers?"', caseSensitive: false).firstMatch(html) ??
        RegExp(r'"subscriberCountText":\{"simpleText":"([0-9.,]+[KMB]?)\s+subscribers?"', caseSensitive: false).firstMatch(html);
    final vidCountMatch = RegExp(r'"content":"([0-9.,]+[KMB]?)\s+videos?"', caseSensitive: false).firstMatch(html);
    final viewsMatch = RegExp(r'"content":"([0-9.,]+[KMB]?)\s+views?"', caseSensitive: false).firstMatch(html);

    final subscribers = _parseCompactCount(subMatch?.group(1));
    int videoCount = _parseCompactCount(vidCountMatch?.group(1));
    int totalViews = _parseCompactCount(viewsMatch?.group(1));

    // Fetch official YouTube Atom RSS feed for up to 15 latest videos
    final List<SocialPostModel> syncedVideos = [];
    final rssRes = await _client.get(
      Uri.parse('https://www.youtube.com/feeds/videos.xml?channel_id=$channelId'),
    );
    if (rssRes.statusCode == 200) {
      final xmlText = utf8.decode(rssRes.bodyBytes, allowMalformed: true);
      final entries = RegExp(r'<entry>([\s\S]*?)</entry>').allMatches(xmlText);
      final existingPosts = await _social.getPosts();

      for (final m in entries) {
        final block = m.group(1) ?? '';
        final vidId = RegExp(r'<yt:videoId>([^<]+)</yt:videoId>').firstMatch(block)?.group(1)?.trim() ?? '';
        if (vidId.isEmpty) continue;

        final vTitle = _unescapeHtml(
          RegExp(r'<title>([^<]+)</title>').firstMatch(block)?.group(1)?.trim() ?? 'Untitled Video',
        );
        final pubRaw = RegExp(r'<published>([^<]+)</published>').firstMatch(block)?.group(1)?.trim() ?? '';
        final pubDate = pubRaw.length >= 10 ? pubRaw.substring(0, 10) : null;
        final views = int.tryParse(
              RegExp(r'<media:statistics[^>]*views="(\d+)"').firstMatch(block)?.group(1) ?? '0',
            ) ??
            0;
        final likes = int.tryParse(
              RegExp(r'<media:starRating[^>]*count="(\d+)"').firstMatch(block)?.group(1) ?? '0',
            ) ??
            0;
        final vUrl = 'https://www.youtube.com/watch?v=$vidId';

        int existingId = 0;
        for (final p in existingPosts) {
          if (p.videoUrl == vUrl) {
            existingId = p.id;
            break;
          }
        }

        final saved = await _social.savePost(
          SocialPostModel(
            id: existingId,
            platform: SocialPlatform.youtube,
            title: vTitle,
            videoUrl: vUrl,
            stage: 'Published',
            publishDate: pubDate,
            views: views,
            likes: likes,
          ),
        );
        syncedVideos.add(saved);
      }

      if (videoCount < syncedVideos.length) {
        videoCount = syncedVideos.length;
      }
      final rssViewsSum = syncedVideos.fold<int>(0, (acc, v) => acc + v.views);
      if (rssViewsSum > totalViews) {
        totalViews = rssViewsSum;
      }
    }

    double avgEngagement = 0;
    final videosWithViews = syncedVideos.where((v) => v.views > 0).toList();
    if (videosWithViews.isNotEmpty) {
      final sum = videosWithViews.fold<double>(0, (acc, v) => acc + v.engagementRate);
      avgEngagement = double.parse((sum / videosWithViews.length).toStringAsFixed(2));
    }

    final existingChannels = await _social.getChannels();
    int existingChId = 0;
    for (final c in existingChannels) {
      if (c.platform == SocialPlatform.youtube) {
        existingChId = c.id;
        break;
      }
    }

    final savedChannel = await _social.saveChannel(
      SocialChannelModel(
        id: existingChId,
        platform: SocialPlatform.youtube,
        name: title,
        handle: handle,
        url: profileUrl,
        followers: subscribers,
        totalViews: totalViews,
        postsCount: videoCount,
        engagementRate: avgEngagement,
        notes: 'Auto-synced via YouTube Public Feed',
      ),
    );

    await saveConfig(
      YouTubeSyncConfig(
        apiKey: cfg.apiKey,
        channelInput: cfg.channelInput,
        autoSync: cfg.autoSync,
        lastSyncIso: DateTime.now().toIso8601String(),
      ),
    );

    _db.notifyDataChanged();
    return YouTubeSyncResult(channel: savedChannel, videosSynced: syncedVideos.length);
  }

  static int _parseCompactCount(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 0;
    final s = raw.trim().replaceAll(',', '').toUpperCase();
    double multiplier = 1;
    String numPart = s;
    if (s.endsWith('K')) {
      multiplier = 1000;
      numPart = s.substring(0, s.length - 1);
    } else if (s.endsWith('M')) {
      multiplier = 1000000;
      numPart = s.substring(0, s.length - 1);
    } else if (s.endsWith('B')) {
      multiplier = 1000000000;
      numPart = s.substring(0, s.length - 1);
    }
    final val = double.tryParse(numPart) ?? 0;
    return (val * multiplier).round();
  }

  static String _unescapeHtml(String s) {
    return s
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  Map<String, dynamic> _decodeOrThrow(http.Response response, String context) {
    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      // ignore non-json
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }
    final errMsg = (body['error'] as Map?)?['message']?.toString() ??
        'HTTP ${response.statusCode} during $context';
    throw Exception(errMsg);
  }
}
