import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../models/social_models.dart';

/// Offline SQLite repository for the **Social Hub**
/// (YouTube / Facebook / TikTok channels + content pipeline).
class SocialService {
  final AppDatabase _db = AppDatabase.instance;
  static final DateFormat _fmt = DateFormat('yyyy-MM-dd');

  static String dateStr(DateTime d) => _fmt.format(d);

  /// Posting streak = consecutive days (ending today, or yesterday if nothing
  /// is published yet today) that have at least one `Published` post.
  static int computePostingStreak(
    List<SocialPostModel> posts, {
    String? platform,
    DateTime? today,
  }) {
    final days = posts
        .where((p) =>
            p.stage == 'Published' &&
            p.publishDate != null &&
            (platform == null || p.platform == platform))
        .map((p) => p.publishDate!)
        .toSet();

    final now = today ?? DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!days.contains(dateStr(cursor))) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    var streak = 0;
    while (days.contains(dateStr(cursor))) {
      streak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return streak;
  }

  // ---------------- Channels ----------------

  Future<List<SocialChannelModel>> getChannels() async {
    final db = await _db.database;
    final rows = await db.query('social_channels', orderBy: 'id ASC');
    return rows.map(SocialChannelModel.fromMap).toList();
  }

  /// Inserts (id == 0) or updates a channel and records today's growth snapshot.
  Future<SocialChannelModel> saveChannel(SocialChannelModel channel) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    var id = channel.id;

    if (id == 0) {
      final map = channel.toDbMap()
        ..['created_at'] = now
        ..['updated_at'] = now;
      id = await db.insert('social_channels', map);
    } else {
      final map = channel.toDbMap()..['updated_at'] = now;
      await db.update('social_channels', map, where: 'id = ?', whereArgs: [id]);
    }

    await db.rawInsert(
      'INSERT OR REPLACE INTO social_channel_stats (channel_id, stat_date, followers, total_views) VALUES (?, ?, ?, ?)',
      [id, dateStr(DateTime.now()), channel.followers, channel.totalViews],
    );

    final rows = await db.query('social_channels', where: 'id = ?', whereArgs: [id]);
    return SocialChannelModel.fromMap(rows.first);
  }

  /// Follower counts over time (oldest first, max 90 snapshots).
  Future<List<int>> getFollowerHistory(int channelId) async {
    final db = await _db.database;
    final rows = await db.query(
      'social_channel_stats',
      columns: ['followers'],
      where: 'channel_id = ?',
      whereArgs: [channelId],
      orderBy: 'stat_date ASC',
    );
    final all = rows.map((r) => (r['followers'] as num?)?.toInt() ?? 0).toList();
    return all.length > 90 ? all.sublist(all.length - 90) : all;
  }

  Future<void> deleteChannel(int id) async {
    final db = await _db.database;
    await db.delete('social_channels', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Posts ----------------

  Future<List<SocialPostModel>> getPosts() async {
    final db = await _db.database;
    final rows = await db.query('social_posts', orderBy: 'id DESC');
    return rows.map(SocialPostModel.fromMap).toList();
  }

  Future<SocialPostModel> savePost(SocialPostModel post) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    var id = post.id;

    if (id == 0) {
      final map = post.toDbMap()
        ..['created_at'] = now
        ..['updated_at'] = now;
      id = await db.insert('social_posts', map);
    } else {
      final map = post.toDbMap()..['updated_at'] = now;
      await db.update('social_posts', map, where: 'id = ?', whereArgs: [id]);
    }

    final rows = await db.query('social_posts', where: 'id = ?', whereArgs: [id]);
    return SocialPostModel.fromMap(rows.first);
  }

  /// Moves a post to [stage]. Publishing without a date stamps today so the streak counts it.
  Future<void> moveStage(int id, String stage) async {
    final db = await _db.database;
    final rows = await db.query('social_posts', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return;

    final values = <String, Object?>{
      'stage': stage,
      'updated_at': DateTime.now().toIso8601String(),
    };
    final existingDate = rows.first['publish_date'] as String?;
    if (stage == 'Published' && (existingDate == null || existingDate.isEmpty)) {
      values['publish_date'] = dateStr(DateTime.now());
    }
    await db.update('social_posts', values, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deletePost(int id) async {
    final db = await _db.database;
    await db.delete('social_posts', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Samples ----------------

  Future<void> createSamples() async {
    final channels = await getChannels();
    if (channels.isEmpty) {
      await saveChannel(const SocialChannelModel(
        platform: SocialPlatform.youtube,
        name: 'My YouTube Channel',
        handle: '@mychannel',
        url: 'https://www.youtube.com/@mychannel',
        followers: 1200,
        totalViews: 48000,
        postsCount: 24,
        engagementRate: 6.2,
        notes: 'Weekly vlog + tutorials',
      ));
      await saveChannel(const SocialChannelModel(
        platform: SocialPlatform.facebook,
        name: 'My Facebook Page',
        handle: 'mypage',
        url: 'https://www.facebook.com/mypage',
        followers: 3400,
        totalViews: 91000,
        postsCount: 60,
        engagementRate: 3.8,
        notes: 'Daily posts',
      ));
      await saveChannel(const SocialChannelModel(
        platform: SocialPlatform.tiktok,
        name: 'My TikTok',
        handle: '@mytiktok',
        url: 'https://www.tiktok.com/@mytiktok',
        followers: 5200,
        totalViews: 210000,
        postsCount: 88,
        engagementRate: 9.1,
        notes: 'Short clips',
      ));
    }

    final posts = await getPosts();
    if (posts.isEmpty) {
      final now = DateTime.now();
      String day(int offset) => dateStr(DateTime(now.year, now.month, now.day + offset));

      await savePost(SocialPostModel(
        platform: SocialPlatform.youtube,
        title: 'How I plan my day (vlog)',
        stage: 'Scripting',
        publishDate: day(5),
        hashtags: '#productivity #planner',
        caption: 'My full daily planning routine.',
      ));
      await savePost(SocialPostModel(
        platform: SocialPlatform.tiktok,
        title: '15s desk setup tour',
        stage: 'Editing',
        publishDate: day(2),
        hashtags: '#desksetup #fyp',
        caption: 'Quick tour of my workspace.',
      ));
      await savePost(SocialPostModel(
        platform: SocialPlatform.facebook,
        title: 'Weekly tips post',
        stage: 'Scheduled',
        publishDate: day(1),
        hashtags: '#tips',
        caption: 'Top 3 tips this week.',
      ));
      await savePost(SocialPostModel(
        platform: SocialPlatform.tiktok,
        title: 'Morning routine',
        stage: 'Published',
        publishDate: day(0),
        hashtags: '#morning',
        caption: 'Start the day right.',
        views: 5400,
        likes: 480,
        comments: 32,
        shares: 41,
      ));
      await savePost(SocialPostModel(
        platform: SocialPlatform.youtube,
        title: 'Channel update',
        stage: 'Published',
        publishDate: day(-1),
        hashtags: '#update',
        caption: 'What is coming next.',
        views: 1800,
        likes: 120,
        comments: 18,
        shares: 9,
      ));
      await savePost(const SocialPostModel(
        platform: SocialPlatform.facebook,
        title: 'Behind the scenes',
      ));
    }
  }
}
