import { socialHubService, postEngagementRate } from './socialHubService';

const YT_CONFIG_KEY = 'myday_youtube_sync_config_v1';

export function parseYouTubeChannelQuery(rawInput) {
  const input = String(rawInput || '').trim();
  if (!input) {
    throw new Error('Please enter your YouTube @handle, Channel URL, or Channel ID.');
  }

  const channelIdUrl = input.match(/youtube\.com\/channel\/(UC[\w-]+)/i);
  if (channelIdUrl) return { id: channelIdUrl[1] };

  const handleUrl = input.match(/youtube\.com\/@([^/?#]+)/i);
  if (handleUrl) return { forHandle: handleUrl[1] };

  if (/^UC[\w-]{10,}$/.test(input)) return { id: input };

  return { forHandle: input.startsWith('@') ? input.slice(1) : input };
}

export const youtubeSyncService = {
  getConfig() {
    try {
      const raw = localStorage.getItem(YT_CONFIG_KEY);
      const parsed = raw ? JSON.parse(raw) : {};
      return {
        apiKey: parsed.apiKey || '',
        channelInput: parsed.channelInput || '',
        autoSync: parsed.autoSync !== false,
        lastSyncIso: parsed.lastSyncIso || null,
      };
    } catch {
      return { apiKey: '', channelInput: '', autoSync: true, lastSyncIso: null };
    }
  },

  saveConfig(cfg) {
    const clean = {
      apiKey: String(cfg.apiKey || '').trim(),
      channelInput: String(cfg.channelInput || '').trim(),
      autoSync: cfg.autoSync !== false,
      lastSyncIso: cfg.lastSyncIso || null,
    };
    localStorage.setItem(YT_CONFIG_KEY, JSON.stringify(clean));
    return clean;
  },

  disconnect() {
    localStorage.removeItem(YT_CONFIG_KEY);
  },

  isConfigured(cfg = this.getConfig()) {
    return Boolean(cfg.apiKey?.trim() && cfg.channelInput?.trim());
  },

  async syncNow(overrideConfig = null) {
    const cfg = overrideConfig ? this.saveConfig(overrideConfig) : this.getConfig();
    if (!this.isConfigured(cfg)) {
      throw new Error('YouTube API Key and Channel @handle/ID are required.');
    }

    const query = parseYouTubeChannelQuery(cfg.channelInput);
    const chParams = new URLSearchParams({
      part: 'snippet,statistics,contentDetails',
      ...query,
      key: cfg.apiKey,
    });

    const chRes = await fetch(`https://www.googleapis.com/youtube/v3/channels?${chParams.toString()}`);
    const chJson = await chRes.json();
    if (!chRes.ok) {
      throw new Error(chJson?.error?.message || `YouTube API error (HTTP ${chRes.status})`);
    }
    const items = chJson?.items || [];
    if (items.length === 0) {
      throw new Error(`YouTube channel not found for "${cfg.channelInput}". Check your @handle or Channel ID.`);
    }

    const item = items[0];
    const channelId = item.id || '';
    const snippet = item.snippet || {};
    const stats = item.statistics || {};
    const uploadsPlaylistId = item.contentDetails?.relatedPlaylists?.uploads || '';

    const title = snippet.title || 'YouTube Channel';
    const customUrl = snippet.customUrl || '';
    const handle = customUrl
      ? (customUrl.startsWith('@') ? customUrl : `@${customUrl}`)
      : (cfg.channelInput.startsWith('@') ? cfg.channelInput : '');
    const profileUrl = customUrl
      ? `https://www.youtube.com/${customUrl}`
      : `https://www.youtube.com/channel/${channelId}`;

    const subscribers = Number(stats.subscriberCount) || 0;
    const totalViews = Number(stats.viewCount) || 0;
    const videoCount = Number(stats.videoCount) || 0;

    // Fetch up to 15 latest videos
    const syncedVideos = [];
    if (uploadsPlaylistId) {
      const plParams = new URLSearchParams({
        part: 'contentDetails',
        playlistId: uploadsPlaylistId,
        maxResults: '15',
        key: cfg.apiKey,
      });
      const plRes = await fetch(`https://www.googleapis.com/youtube/v3/playlistItems?${plParams.toString()}`);
      if (plRes.ok) {
        const plJson = await plRes.json();
        const videoIds = (plJson.items || [])
          .map((i) => i.contentDetails?.videoId)
          .filter(Boolean);

        if (videoIds.length > 0) {
          const vidParams = new URLSearchParams({
            part: 'snippet,statistics',
            id: videoIds.join(','),
            key: cfg.apiKey,
          });
          const vidRes = await fetch(`https://www.googleapis.com/youtube/v3/videos?${vidParams.toString()}`);
          if (vidRes.ok) {
            const vidJson = await vidRes.json();
            const existingPosts = socialHubService.getPosts();

            for (const v of vidJson.items || []) {
              if (!v.id) continue;
              const vSnippet = v.snippet || {};
              const vStats = v.statistics || {};
              const videoUrl = `https://www.youtube.com/watch?v=${v.id}`;
              const pubDate = (vSnippet.publishedAt || '').slice(0, 10);
              const desc = String(vSnippet.description || '').trim();
              const shortCaption = desc.length > 220 ? `${desc.slice(0, 220)}...` : desc;
              const hashtags = (vSnippet.tags || []).slice(0, 6).map((t) => `#${t}`).join(' ');
              const existing = existingPosts.find((p) => p.video_url === videoUrl);

              const saved = socialHubService.savePost({
                id: existing?.id,
                platform: 'youtube',
                title: vSnippet.title || 'Untitled Video',
                caption: shortCaption,
                hashtags,
                video_url: videoUrl,
                stage: 'Published',
                publish_date: pubDate,
                views: Number(vStats.viewCount) || 0,
                likes: Number(vStats.likeCount) || 0,
                comments: Number(vStats.commentCount) || 0,
                shares: existing?.shares || 0,
              });
              syncedVideos.push(saved);
            }
          }
        }
      }
    }

    const withViews = syncedVideos.filter((v) => Number(v.views) > 0);
    const avgEngagement =
      withViews.length > 0
        ? Number((withViews.reduce((acc, v) => acc + postEngagementRate(v), 0) / withViews.length).toFixed(2))
        : 0;

    const existingChannels = socialHubService.getChannels();
    const existingYt = existingChannels.find((c) => c.platform === 'youtube');
    const savedChannel = socialHubService.saveChannel({
      id: existingYt?.id,
      platform: 'youtube',
      name: title,
      handle,
      url: profileUrl,
      followers: subscribers,
      total_views: totalViews,
      posts_count: videoCount,
      engagement_rate: avgEngagement,
      notes: 'Auto-synced via YouTube Data API v3',
      history: existingYt?.history,
    });

    this.saveConfig({ ...cfg, lastSyncIso: new Date().toISOString() });
    return { channel: savedChannel, videosSynced: syncedVideos.length };
  },
};
