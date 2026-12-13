import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myday_mobile/core/database/app_database.dart';
import 'package:myday_mobile/services/social_service.dart';
import 'package:myday_mobile/services/youtube_sync_service.dart';

void main() {
  setUpAll(() {
    AppDatabase.instance.configureForTesting();
  });

  test('parseChannelQuery handles @handle, handle URL, channel ID, and channel URL', () {
    expect(YouTubeSyncService.parseChannelQuery('@mengtheth'), equals({'forHandle': 'mengtheth'}));
    expect(
      YouTubeSyncService.parseChannelQuery('https://www.youtube.com/@mengtheth/videos'),
      equals({'forHandle': 'mengtheth'}),
    );
    expect(
      YouTubeSyncService.parseChannelQuery('UC1234567890abcdef'),
      equals({'id': 'UC1234567890abcdef'}),
    );
    expect(
      YouTubeSyncService.parseChannelQuery('https://youtube.com/channel/UC1234567890abcdef'),
      equals({'id': 'UC1234567890abcdef'}),
    );
  });

  test('YouTubeSyncService syncs channel stats & videos into SQLite without duplicates', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/channels')) {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'UC_TEST_123456',
                'snippet': {'title': 'Meng Theth Tech', 'customUrl': '@mengtheth'},
                'statistics': {'subscriberCount': '2450', 'viewCount': '88400', 'videoCount': '32'},
                'contentDetails': {
                  'relatedPlaylists': {'uploads': 'UU_TEST_123456'},
                },
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/playlistItems')) {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'contentDetails': {'videoId': 'vid001'},
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/videos')) {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'vid001',
                'snippet': {
                  'title': 'MyDay App Demo',
                  'description': 'Full walkthrough of MyDay',
                  'publishedAt': '2026-12-13T10:00:00Z',
                  'tags': ['flutter', 'myday'],
                },
                'statistics': {'viewCount': '1000', 'likeCount': '80', 'commentCount': '20'},
              },
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final service = YouTubeSyncService(client: mockClient);
    final cfg = const YouTubeSyncConfig(apiKey: 'AIzaTestKey', channelInput: '@mengtheth');

    final res1 = await service.syncNow(overrideConfig: cfg);
    expect(res1.channel.name, equals('Meng Theth Tech'));
    expect(res1.channel.followers, equals(2450));
    expect(res1.channel.totalViews, equals(88400));
    expect(res1.channel.engagementRate, closeTo(10.0, 0.01));
    expect(res1.videosSynced, equals(1));

    // Syncing a second time should update in place, never duplicate videos
    final res2 = await service.syncNow(overrideConfig: cfg);
    expect(res2.videosSynced, equals(1));

    final social = SocialService();
    final posts = await social.getPosts();
    final matching = posts.where((p) => p.videoUrl == 'https://www.youtube.com/watch?v=vid001').toList();
    expect(matching.length, equals(1));
    expect(matching.first.views, equals(1000));

    // Cleanup
    await service.disconnect();
    await social.deletePost(matching.first.id);
    await social.deleteChannel(res2.channel.id);
  });

  test('YouTubeSyncService falls back to Free Public Channel + RSS when API returns 403', () async {
    final mockClient = MockClient((request) async {
      if (request.url.host == 'www.googleapis.com') {
        return http.Response('{"error":{"code":403,"message":"Permission denied on the service."}}', 403);
      }
      if (request.url.toString().contains('youtube.com/@kaimorgan.evolve')) {
        return http.Response(
          '<meta property="og:title" content="Kai Morgan - Evolve Together">'
          '"externalId":"UCNharr2YT82_Cx2D36LUvOw"'
          '"content":"120 subscribers""content":"149 views"',
          200,
        );
      }
      if (request.url.toString().contains('feeds/videos.xml')) {
        return http.Response(
          '<feed xmlns="http://www.w3.org/2005/Atom" xmlns:yt="http://www.youtube.com/xml/schemas/2015" xmlns:media="http://search.yahoo.com/mrss/">'
          '<entry><yt:videoId>rss001</yt:videoId><title>First RSS Video</title><published>2026-12-13T08:00:00+00:00</published>'
          '<media:group><media:community><media:starRating count="15"/><media:statistics views="200"/></media:community></media:group></entry>'
          '</feed>',
          200,
        );
      }
      return http.Response('', 404);
    });

    final service = YouTubeSyncService(client: mockClient);
    final res = await service.syncNow(
      overrideConfig: const YouTubeSyncConfig(
        apiKey: 'AIzaBlockedKey',
        channelInput: 'https://www.youtube.com/@kaimorgan.evolve',
      ),
    );

    expect(res.channel.name, equals('Kai Morgan - Evolve Together'));
    expect(res.channel.followers, equals(120));
    expect(res.channel.totalViews, equals(200));
    expect(res.videosSynced, equals(1));

    final social = SocialService();
    final posts = await social.getPosts();
    final match = posts.where((p) => p.videoUrl == 'https://www.youtube.com/watch?v=rss001').toList();
    expect(match.length, equals(1));

    await service.disconnect();
    await social.deletePost(match.first.id);
    await social.deleteChannel(res.channel.id);
  });
}
