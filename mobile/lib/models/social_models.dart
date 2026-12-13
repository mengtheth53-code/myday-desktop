import 'package:flutter/material.dart';

/// Supported social platforms for the Social Hub.
class SocialPlatform {
  static const String youtube = 'youtube';
  static const String facebook = 'facebook';
  static const String tiktok = 'tiktok';

  static const List<String> all = [youtube, facebook, tiktok];

  static String label(String id) {
    switch (id) {
      case youtube:
        return 'YouTube';
      case facebook:
        return 'Facebook';
      case tiktok:
        return 'TikTok';
      default:
        return id;
    }
  }

  static String shortLabel(String id) {
    switch (id) {
      case youtube:
        return 'YT';
      case facebook:
        return 'FB';
      case tiktok:
        return 'TT';
      default:
        return id.toUpperCase();
    }
  }

  static String studioLabel(String id) {
    switch (id) {
      case youtube:
        return 'YouTube Studio';
      case facebook:
        return 'Meta Business Suite';
      case tiktok:
        return 'TikTok Studio';
      default:
        return label(id);
    }
  }

  static String studioUrl(String id) {
    switch (id) {
      case youtube:
        return 'https://studio.youtube.com';
      case facebook:
        return 'https://business.facebook.com/latest/home';
      case tiktok:
        return 'https://www.tiktok.com/tiktokstudio';
      default:
        return '';
    }
  }

  static Color color(String id) {
    switch (id) {
      case youtube:
        return const Color(0xFFDC2626);
      case facebook:
        return const Color(0xFF2563EB);
      case tiktok:
        return const Color(0xFF0F172A);
      default:
        return const Color(0xFF64748B);
    }
  }
}

/// Content pipeline stages: Idea -> ... -> Published.
class SocialStages {
  static const List<String> all = [
    'Idea',
    'Scripting',
    'Filming',
    'Editing',
    'Scheduled',
    'Published',
  ];

  static Color color(String stage) {
    switch (stage) {
      case 'Idea':
        return const Color(0xFF64748B);
      case 'Scripting':
        return const Color(0xFF0284C7);
      case 'Filming':
        return const Color(0xFFD97706);
      case 'Editing':
        return const Color(0xFF7C3AED);
      case 'Scheduled':
        return const Color(0xFF4F46E5);
      case 'Published':
        return const Color(0xFF059669);
      default:
        return const Color(0xFF64748B);
    }
  }
}

int _asInt(Object? v) => (v as num?)?.toInt() ?? 0;
double _asDouble(Object? v) => (v as num?)?.toDouble() ?? 0;

class SocialChannelModel {
  final int id;
  final String platform;
  final String name;
  final String handle;
  final String url;
  final int followers;
  final int totalViews;
  final int postsCount;
  final double engagementRate;
  final String notes;

  const SocialChannelModel({
    this.id = 0,
    required this.platform,
    required this.name,
    this.handle = '',
    this.url = '',
    this.followers = 0,
    this.totalViews = 0,
    this.postsCount = 0,
    this.engagementRate = 0,
    this.notes = '',
  });

  factory SocialChannelModel.fromMap(Map<String, dynamic> m) {
    return SocialChannelModel(
      id: _asInt(m['id']),
      platform: m['platform'] as String? ?? SocialPlatform.youtube,
      name: m['name'] as String? ?? '',
      handle: m['handle'] as String? ?? '',
      url: m['url'] as String? ?? '',
      followers: _asInt(m['followers']),
      totalViews: _asInt(m['total_views']),
      postsCount: _asInt(m['posts_count']),
      engagementRate: _asDouble(m['engagement_rate']),
      notes: m['notes'] as String? ?? '',
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'platform': platform,
      'name': name,
      'handle': handle,
      'url': url,
      'followers': followers,
      'total_views': totalViews,
      'posts_count': postsCount,
      'engagement_rate': engagementRate,
      'notes': notes,
    };
  }
}

class SocialPostModel {
  final int id;
  final String platform;
  final String title;
  final String caption;
  final String hashtags;
  final String videoUrl;
  final String stage;
  final String? publishDate;
  final int views;
  final int likes;
  final int comments;
  final int shares;

  const SocialPostModel({
    this.id = 0,
    required this.platform,
    required this.title,
    this.caption = '',
    this.hashtags = '',
    this.videoUrl = '',
    this.stage = 'Idea',
    this.publishDate,
    this.views = 0,
    this.likes = 0,
    this.comments = 0,
    this.shares = 0,
  });

  /// (likes + comments + shares) / views, as a percentage.
  double get engagementRate {
    if (views <= 0) return 0;
    return (likes + comments + shares) / views * 100;
  }

  factory SocialPostModel.fromMap(Map<String, dynamic> m) {
    final date = m['publish_date'] as String?;
    return SocialPostModel(
      id: _asInt(m['id']),
      platform: m['platform'] as String? ?? SocialPlatform.youtube,
      title: m['title'] as String? ?? '',
      caption: m['caption'] as String? ?? '',
      hashtags: m['hashtags'] as String? ?? '',
      videoUrl: m['video_url'] as String? ?? '',
      stage: m['stage'] as String? ?? 'Idea',
      publishDate: (date == null || date.isEmpty) ? null : date,
      views: _asInt(m['views']),
      likes: _asInt(m['likes']),
      comments: _asInt(m['comments']),
      shares: _asInt(m['shares']),
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'platform': platform,
      'title': title,
      'caption': caption,
      'hashtags': hashtags,
      'video_url': videoUrl,
      'stage': stage,
      'publish_date': publishDate,
      'views': views,
      'likes': likes,
      'comments': comments,
      'shares': shares,
    };
  }
}
