const CHANNELS_KEY = 'myday_social_channels_v1';
const POSTS_KEY = 'myday_social_posts_v1';

export const PLATFORMS = {
  youtube: {
    id: 'youtube',
    label: 'YouTube',
    short: 'YT',
    studioLabel: 'YouTube Studio',
    studioUrl: 'https://studio.youtube.com',
    badge: 'bg-red-50 text-red-700 border-red-200',
    solid: 'bg-red-600',
    hex: '#DC2626',
  },
  facebook: {
    id: 'facebook',
    label: 'Facebook',
    short: 'FB',
    studioLabel: 'Meta Business Suite',
    studioUrl: 'https://business.facebook.com/latest/home',
    badge: 'bg-blue-50 text-blue-700 border-blue-200',
    solid: 'bg-blue-600',
    hex: '#2563EB',
  },
  tiktok: {
    id: 'tiktok',
    label: 'TikTok',
    short: 'TT',
    studioLabel: 'TikTok Studio',
    studioUrl: 'https://www.tiktok.com/tiktokstudio',
    badge: 'bg-slate-100 text-slate-800 border-slate-300',
    solid: 'bg-slate-900',
    hex: '#0F172A',
  },
};

export const PLATFORM_IDS = Object.keys(PLATFORMS);

export const STAGES = ['Idea', 'Scripting', 'Filming', 'Editing', 'Scheduled', 'Published'];

export const STAGE_STYLES = {
  Idea: 'bg-slate-100 text-slate-700 border-slate-200',
  Scripting: 'bg-sky-50 text-sky-700 border-sky-200',
  Filming: 'bg-amber-50 text-amber-700 border-amber-200',
  Editing: 'bg-violet-50 text-violet-700 border-violet-200',
  Scheduled: 'bg-indigo-50 text-indigo-700 border-indigo-200',
  Published: 'bg-emerald-50 text-emerald-700 border-emerald-200',
};

/** Local (not UTC) YYYY-MM-DD so dates never shift by timezone. */
export function toLocalDateStr(date = new Date()) {
  const y = date.getFullYear();
  const m = String(date.getMonth() + 1).padStart(2, '0');
  const d = String(date.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

function read(key) {
  try {
    const raw = localStorage.getItem(key);
    const parsed = raw ? JSON.parse(raw) : [];
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

function write(key, value) {
  localStorage.setItem(key, JSON.stringify(value));
  return value;
}

let idCounter = 0;
/** Collision-proof id (several records can be created in the same millisecond). */
function newId(prefix) {
  idCounter += 1;
  return `${prefix}-${Date.now().toString(36)}-${idCounter}-${Math.random().toString(36).slice(2, 7)}`;
}

const num = (v) => Number(v) || 0;

export function postEngagementRate(post) {
  const views = num(post.views);
  if (views <= 0) return 0;
  return ((num(post.likes) + num(post.comments) + num(post.shares)) / views) * 100;
}

/**
 * Posting streak = consecutive days (ending today, or yesterday if nothing
 * is published yet today) that have at least one Published post.
 */
export function computePostingStreak(posts, platform = null) {
  const days = new Set(
    posts
      .filter((p) => p.stage === 'Published' && p.publish_date && (!platform || p.platform === platform))
      .map((p) => p.publish_date)
  );
  const cursor = new Date();
  cursor.setHours(0, 0, 0, 0);
  if (!days.has(toLocalDateStr(cursor))) {
    cursor.setDate(cursor.getDate() - 1);
  }
  let streak = 0;
  while (days.has(toLocalDateStr(cursor))) {
    streak += 1;
    cursor.setDate(cursor.getDate() - 1);
  }
  return streak;
}

export const socialHubService = {
  // ---------- Channels ----------
  getChannels() {
    return read(CHANNELS_KEY);
  },

  saveChannel(payload) {
    const channels = read(CHANNELS_KEY);
    const today = toLocalDateStr();
    const now = new Date().toISOString();
    const stats = {
      followers: num(payload.followers),
      total_views: num(payload.total_views),
      posts_count: num(payload.posts_count),
      engagement_rate: num(payload.engagement_rate),
    };

    const pushSnapshot = (history = []) => {
      const snap = { date: today, followers: stats.followers, total_views: stats.total_views };
      const rest = history.filter((h) => h.date !== today);
      return [...rest, snap].sort((a, b) => a.date.localeCompare(b.date)).slice(-90);
    };

    if (payload.id) {
      const next = channels.map((c) =>
        c.id === payload.id
          ? { ...c, ...payload, ...stats, history: pushSnapshot(c.history), updated_at: now }
          : c
      );
      write(CHANNELS_KEY, next);
      return next.find((c) => c.id === payload.id);
    }

    const record = {
      ...payload,
      ...stats,
      id: newId('ch'),
      history: pushSnapshot([]),
      created_at: now,
      updated_at: now,
    };
    write(CHANNELS_KEY, [...channels, record]);
    return record;
  },

  deleteChannel(id) {
    return write(CHANNELS_KEY, read(CHANNELS_KEY).filter((c) => c.id !== id));
  },

  // ---------- Posts ----------
  getPosts() {
    return read(POSTS_KEY);
  },

  savePost(payload) {
    const posts = read(POSTS_KEY);
    const now = new Date().toISOString();
    const clean = {
      ...payload,
      views: num(payload.views),
      likes: num(payload.likes),
      comments: num(payload.comments),
      shares: num(payload.shares),
    };

    if (payload.id) {
      const next = posts.map((p) => (p.id === payload.id ? { ...p, ...clean, updated_at: now } : p));
      write(POSTS_KEY, next);
      return next.find((p) => p.id === payload.id);
    }
    const record = { ...clean, id: newId('post'), created_at: now, updated_at: now };
    write(POSTS_KEY, [record, ...posts]);
    return record;
  },

  moveStage(id, stage) {
    const posts = read(POSTS_KEY);
    const today = toLocalDateStr();
    const next = posts.map((p) => {
      if (p.id !== id) return p;
      const updated = { ...p, stage, updated_at: new Date().toISOString() };
      // Moving to Published with no date => stamp today so the streak counts it.
      if (stage === 'Published' && !updated.publish_date) updated.publish_date = today;
      return updated;
    });
    return write(POSTS_KEY, next);
  },

  deletePost(id) {
    return write(POSTS_KEY, read(POSTS_KEY).filter((p) => p.id !== id));
  },

  // ---------- Backup ----------
  exportAll() {
    return { socialChannels: read(CHANNELS_KEY), socialPosts: read(POSTS_KEY) };
  },

  importAll(data) {
    if (Array.isArray(data?.socialChannels)) write(CHANNELS_KEY, data.socialChannels);
    if (Array.isArray(data?.socialPosts)) write(POSTS_KEY, data.socialPosts);
  },

  // ---------- Demo ----------
  createSamples() {
    const today = new Date();
    const day = (offset) => {
      const d = new Date(today);
      d.setDate(d.getDate() + offset);
      return toLocalDateStr(d);
    };

    if (read(CHANNELS_KEY).length === 0) {
      this.saveChannel({
        platform: 'youtube', name: 'My YouTube Channel', handle: '@mychannel',
        url: 'https://www.youtube.com/@mychannel', followers: 1200, total_views: 48000,
        posts_count: 24, engagement_rate: 6.2, notes: 'Weekly vlog + tutorials',
      });
      this.saveChannel({
        platform: 'facebook', name: 'My Facebook Page', handle: 'mypage',
        url: 'https://www.facebook.com/mypage', followers: 3400, total_views: 91000,
        posts_count: 60, engagement_rate: 3.8, notes: 'Daily posts',
      });
      this.saveChannel({
        platform: 'tiktok', name: 'My TikTok', handle: '@mytiktok',
        url: 'https://www.tiktok.com/@mytiktok', followers: 5200, total_views: 210000,
        posts_count: 88, engagement_rate: 9.1, notes: 'Short clips',
      });
    }

    if (read(POSTS_KEY).length === 0) {
      const samples = [
        { platform: 'youtube', title: 'How I plan my day (vlog)', stage: 'Scripting', publish_date: day(5), hashtags: '#productivity #planner', caption: 'My full daily planning routine.' },
        { platform: 'tiktok', title: '15s desk setup tour', stage: 'Editing', publish_date: day(2), hashtags: '#desksetup #fyp', caption: 'Quick tour of my workspace.' },
        { platform: 'facebook', title: 'Weekly tips post', stage: 'Scheduled', publish_date: day(1), hashtags: '#tips', caption: 'Top 3 tips this week.' },
        { platform: 'tiktok', title: 'Morning routine', stage: 'Published', publish_date: day(0), hashtags: '#morning', caption: 'Start the day right.', views: 5400, likes: 480, comments: 32, shares: 41 },
        { platform: 'youtube', title: 'Channel update', stage: 'Published', publish_date: day(-1), hashtags: '#update', caption: 'What is coming next.', views: 1800, likes: 120, comments: 18, shares: 9 },
        { platform: 'facebook', title: 'Behind the scenes', stage: 'Idea', publish_date: '', hashtags: '', caption: '' },
      ];
      samples.forEach((s) => this.savePost({ video_url: '', ...s }));
    }
  },
};
