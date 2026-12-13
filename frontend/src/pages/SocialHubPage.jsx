import React, { useState, useMemo, useCallback, useEffect } from 'react';
import {
  Share2,
  Plus,
  ExternalLink,
  Users,
  Eye,
  Flame,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Sparkles,
  Pencil,
  Calendar as CalendarIcon,
  LayoutGrid,
  Columns3,
  Radio,
  RefreshCw,
  Link2,
  SlidersHorizontal,
} from 'lucide-react';
import {
  PLATFORMS,
  PLATFORM_IDS,
  STAGES,
  STAGE_STYLES,
  socialHubService,
  computePostingStreak,
  postEngagementRate,
  toLocalDateStr,
} from '../services/socialHubService';
import { youtubeSyncService } from '../services/youtubeSyncService';
import { PostModal } from '../components/social/PostModal';
import { ChannelModal } from '../components/social/ChannelModal';
import { YouTubeConnectModal } from '../components/social/YouTubeConnectModal';

const fmt = (n) => {
  const v = Number(n) || 0;
  if (v >= 1_000_000) return `${(v / 1_000_000).toFixed(1)}M`;
  if (v >= 1_000) return `${(v / 1_000).toFixed(1)}K`;
  return String(v);
};

function PlatformBadge({ platform }) {
  const p = PLATFORMS[platform];
  if (!p) return null;
  return (
    <span className={`inline-flex items-center px-2 py-0.5 rounded-md text-[10px] font-extrabold border ${p.badge}`}>
      {p.short}
    </span>
  );
}

function Sparkline({ history = [], color }) {
  if (history.length < 2) {
    return <div className="text-[10px] text-slate-400 h-8 flex items-center">Update stats on 2+ days to see growth</div>;
  }
  const values = history.map((h) => Number(h.followers) || 0);
  const min = Math.min(...values);
  const max = Math.max(...values);
  const range = max - min || 1;
  const w = 120;
  const h = 32;
  const points = values
    .map((v, i) => `${(i / (values.length - 1)) * w},${h - ((v - min) / range) * (h - 4) - 2}`)
    .join(' ');
  const delta = values[values.length - 1] - values[0];
  return (
    <div className="flex items-center gap-2">
      <svg width={w} height={h} className="shrink-0">
        <polyline fill="none" stroke={color} strokeWidth="2" points={points} />
      </svg>
      <span className={`text-[11px] font-bold ${delta >= 0 ? 'text-emerald-600' : 'text-rose-600'}`}>
        {delta >= 0 ? '+' : ''}
        {fmt(delta)}
      </span>
    </div>
  );
}

export function SocialHubPage({ showToast }) {
  const [channels, setChannels] = useState(() => socialHubService.getChannels());
  const [posts, setPosts] = useState(() => socialHubService.getPosts());
  const [tab, setTab] = useState('overview');
  const [platformFilter, setPlatformFilter] = useState('ALL');
  const [month, setMonth] = useState(() => {
    const d = new Date();
    return new Date(d.getFullYear(), d.getMonth(), 1);
  });

  const [postModal, setPostModal] = useState({ open: false, post: null, date: '', platform: '' });
  const [channelModal, setChannelModal] = useState({ open: false, channel: null, platform: '' });
  const [ytConfig, setYtConfig] = useState(() => youtubeSyncService.getConfig());
  const [ytModalOpen, setYtModalOpen] = useState(false);
  const [isSyncingYt, setIsSyncingYt] = useState(false);

  const toast = useCallback((msg, type = 'success') => showToast && showToast(msg, type), [showToast]);

  const refresh = () => {
    setChannels(socialHubService.getChannels());
    setPosts(socialHubService.getPosts());
    setYtConfig(youtubeSyncService.getConfig());
  };

  const handleSyncYouTube = useCallback(
    async (overrideCfg = null, silent = false) => {
      setIsSyncingYt(true);
      try {
        const res = await youtubeSyncService.syncNow(overrideCfg);
        refresh();
        setYtModalOpen(false);
        if (!silent) {
          toast(`YouTube synced! ${fmt(res.channel.followers)} subscribers • ${res.videosSynced} videos`);
        }
      } catch (err) {
        if (!silent) {
          toast(`YouTube sync failed: ${err.message}`, 'error');
        }
      } finally {
        setIsSyncingYt(false);
      }
    },
    [toast]
  );

  useEffect(() => {
    const cfg = youtubeSyncService.getConfig();
    if (!youtubeSyncService.isConfigured(cfg) || !cfg.autoSync) return;
    const lastMs = cfg.lastSyncIso ? Date.parse(cfg.lastSyncIso) : 0;
    if (lastMs && Date.now() - lastMs < 15 * 60 * 1000) return;
    handleSyncYouTube(null, true);
  }, [handleSyncYouTube]);

  const todayStr = toLocalDateStr();
  const monthKey = todayStr.slice(0, 7);

  const kpis = useMemo(() => {
    const followers = channels.reduce((a, c) => a + (Number(c.followers) || 0), 0);
    const views = channels.reduce((a, c) => a + (Number(c.total_views) || 0), 0);
    const publishedThisMonth = posts.filter(
      (p) => p.stage === 'Published' && (p.publish_date || '').startsWith(monthKey)
    ).length;
    return { followers, views, publishedThisMonth, streak: computePostingStreak(posts) };
  }, [channels, posts, monthKey]);

  const filteredPosts = useMemo(
    () => (platformFilter === 'ALL' ? posts : posts.filter((p) => p.platform === platformFilter)),
    [posts, platformFilter]
  );

  const upNext = useMemo(
    () =>
      posts
        .filter((p) => p.stage !== 'Published' && p.publish_date && p.publish_date >= todayStr)
        .sort((a, b) => a.publish_date.localeCompare(b.publish_date))
        .slice(0, 6),
    [posts, todayStr]
  );

  const overdue = useMemo(
    () => posts.filter((p) => p.stage !== 'Published' && p.publish_date && p.publish_date < todayStr),
    [posts, todayStr]
  );

  const topPosts = useMemo(
    () =>
      posts
        .filter((p) => p.stage === 'Published' && Number(p.views) > 0)
        .sort((a, b) => Number(b.views) - Number(a.views))
        .slice(0, 5),
    [posts]
  );

  const openNewPost = (date = '', platform = '') => setPostModal({ open: true, post: null, date, platform });
  const openEditPost = (post) => setPostModal({ open: true, post, date: '', platform: '' });
  const openChannel = (channel = null, platform = '') => setChannelModal({ open: true, channel, platform });

  const handleSavePost = (payload) => {
    socialHubService.savePost(payload);
    refresh();
    toast(payload.id ? 'Content updated!' : 'Content added to pipeline!');
  };

  const handleDeletePost = (id) => {
    socialHubService.deletePost(id);
    refresh();
    toast('Content removed.', 'info');
  };

  const handleMove = (post, dir) => {
    const idx = STAGES.indexOf(post.stage);
    const next = STAGES[idx + dir];
    if (!next) return;
    socialHubService.moveStage(post.id, next);
    refresh();
    toast(`"${post.title}" moved to ${next}${next === 'Published' ? ' 🎉' : ''}`);
  };

  const handleSaveChannel = (payload) => {
    socialHubService.saveChannel(payload);
    refresh();
    toast(payload.id ? 'Channel stats updated!' : 'Channel added!');
  };

  const handleDeleteChannel = (id) => {
    socialHubService.deleteChannel(id);
    refresh();
    toast('Channel removed.', 'info');
  };

  const handleSamples = () => {
    socialHubService.createSamples();
    refresh();
    toast('Sample channels & content loaded!');
  };

  const isEmpty = channels.length === 0 && posts.length === 0;

  // ---- Calendar helpers ----
  const calendarCells = useMemo(() => {
    const first = new Date(month.getFullYear(), month.getMonth(), 1);
    const startOffset = (first.getDay() + 6) % 7; // Monday-first
    const daysInMonth = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate();
    const cells = [];
    for (let i = 0; i < startOffset; i += 1) cells.push(null);
    for (let d = 1; d <= daysInMonth; d += 1) {
      cells.push(toLocalDateStr(new Date(month.getFullYear(), month.getMonth(), d)));
    }
    while (cells.length % 7 !== 0) cells.push(null);
    return cells;
  }, [month]);

  const tabs = [
    { id: 'overview', label: 'Overview', icon: LayoutGrid },
    { id: 'pipeline', label: 'Content Pipeline', icon: Columns3 },
    { id: 'calendar', label: 'Calendar', icon: CalendarIcon },
    { id: 'channels', label: 'Channels', icon: Radio },
  ];

  return (
    <div className="space-y-6 pb-10">
      {/* Banner + Studio Launcher */}
      <div className="bg-gradient-to-r from-fuchsia-700 via-indigo-700 to-sky-700 rounded-2xl p-6 text-white shadow-xs space-y-4">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="flex items-center gap-4">
            <div className="p-3 bg-white/15 rounded-2xl">
              <Share2 className="w-7 h-7" />
            </div>
            <div>
              <h1 className="text-xl sm:text-2xl font-extrabold tracking-tight">Social Hub</h1>
              <p className="text-xs sm:text-sm text-white/80 mt-0.5">
                Manage YouTube, Facebook &amp; TikTok content, channels and schedule in one place.
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={() => openNewPost()}
            className="flex items-center gap-1.5 px-4 py-2.5 bg-white text-indigo-800 hover:bg-indigo-50 rounded-xl text-xs font-extrabold shadow-xs self-start sm:self-auto"
          >
            <Plus className="w-4 h-4" />
            New Content
          </button>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <span className="text-[11px] font-bold uppercase tracking-wider text-white/70 mr-1">Quick Studio &amp; Sync</span>
          <button
            type="button"
            disabled={isSyncingYt}
            onClick={() =>
              youtubeSyncService.isConfigured(ytConfig)
                ? handleSyncYouTube(null, false)
                : setYtModalOpen(true)
            }
            className="inline-flex items-center gap-1.5 px-3.5 py-1.5 bg-red-600 hover:bg-red-500 text-white rounded-xl text-xs font-extrabold shadow-xs disabled:opacity-60"
          >
            {youtubeSyncService.isConfigured(ytConfig) ? (
              <RefreshCw className={`w-3.5 h-3.5 ${isSyncingYt ? 'animate-spin' : ''}`} />
            ) : (
              <Link2 className="w-3.5 h-3.5" />
            )}
            {isSyncingYt
              ? 'Syncing YouTube...'
              : youtubeSyncService.isConfigured(ytConfig)
              ? 'Sync YouTube Now'
              : 'Connect YouTube Auto-Sync'}
          </button>
          {youtubeSyncService.isConfigured(ytConfig) && (
            <button
              type="button"
              onClick={() => setYtModalOpen(true)}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-white/10 hover:bg-white/20 border border-white/25 rounded-xl text-xs font-bold"
              title="Configure YouTube API Key & Channel"
            >
              <SlidersHorizontal className="w-3.5 h-3.5" />
              YouTube API
            </button>
          )}
          {PLATFORM_IDS.map((id) => (
            <a
              key={id}
              href={PLATFORMS[id].studioUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="inline-flex items-center gap-1.5 px-3 py-1.5 bg-white/10 hover:bg-white/20 border border-white/25 rounded-xl text-xs font-bold"
            >
              {PLATFORMS[id].studioLabel}
              <ExternalLink className="w-3.5 h-3.5" />
            </a>
          ))}
        </div>
      </div>

      {/* KPI strip */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        {[
          { icon: Users, label: 'Total Followers', value: fmt(kpis.followers), tone: 'bg-indigo-50 text-indigo-600' },
          { icon: Eye, label: 'Total Views', value: fmt(kpis.views), tone: 'bg-sky-50 text-sky-600' },
          { icon: CheckCircle2, label: 'Published This Month', value: kpis.publishedThisMonth, tone: 'bg-emerald-50 text-emerald-600' },
          { icon: Flame, label: 'Posting Streak', value: `${kpis.streak} day${kpis.streak === 1 ? '' : 's'}`, tone: 'bg-amber-50 text-amber-600' },
        ].map((k) => {
          const Icon = k.icon;
          return (
            <div key={k.label} className="bg-white p-4 rounded-2xl border border-slate-200 flex items-center gap-3">
              <div className={`p-2.5 rounded-xl ${k.tone}`}><Icon className="w-5 h-5" /></div>
              <div>
                <div className="text-xl font-extrabold text-slate-900">{k.value}</div>
                <div className="text-xs text-slate-500 font-medium">{k.label}</div>
              </div>
            </div>
          );
        })}
      </div>

      {isEmpty ? (
        <div className="bg-white rounded-2xl border border-slate-200 p-10 text-center space-y-4">
          <div className="w-14 h-14 rounded-2xl bg-indigo-50 text-indigo-600 flex items-center justify-center mx-auto">
            <Share2 className="w-7 h-7" />
          </div>
          <div>
            <h3 className="text-lg font-bold text-slate-900">Set up your Social Hub</h3>
            <p className="text-sm text-slate-500 max-w-md mx-auto mt-1">
              Add your YouTube, Facebook and TikTok channels, then plan every video from idea to published.
            </p>
          </div>
          <div className="flex flex-wrap justify-center gap-3">
            <button type="button" onClick={() => openChannel()} className="inline-flex items-center gap-1.5 px-4 py-2.5 bg-indigo-600 hover:bg-indigo-700 text-white rounded-xl text-xs font-bold">
              <Plus className="w-4 h-4" />
              Add Your First Channel
            </button>
            <button type="button" onClick={() => openNewPost()} className="inline-flex items-center gap-1.5 px-4 py-2.5 bg-slate-100 hover:bg-slate-200 text-slate-700 rounded-xl text-xs font-bold">
              <Plus className="w-4 h-4" />
              Add First Content Idea
            </button>
            <button type="button" onClick={handleSamples} className="inline-flex items-center gap-1.5 px-4 py-2.5 bg-slate-100 hover:bg-slate-200 text-slate-700 rounded-xl text-xs font-bold">
              <Sparkles className="w-4 h-4 text-amber-500" />
              Load Sample Data
            </button>
          </div>
        </div>
      ) : (
        <>
          {/* Tabs + platform filter */}
          <div className="bg-white p-3 rounded-2xl border border-slate-200 flex flex-wrap items-center justify-between gap-3">
            <div className="flex flex-wrap gap-1.5">
              {tabs.map((t) => {
                const Icon = t.icon;
                return (
                  <button
                    key={t.id}
                    type="button"
                    onClick={() => setTab(t.id)}
                    className={`flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-xs font-bold transition-colors ${
                      tab === t.id ? 'bg-indigo-600 text-white' : 'bg-slate-100 text-slate-600 hover:bg-slate-200'
                    }`}
                  >
                    <Icon className="w-4 h-4" />
                    {t.label}
                  </button>
                );
              })}
            </div>
            {(tab === 'pipeline' || tab === 'calendar') && (
              <div className="flex gap-1.5">
                {['ALL', ...PLATFORM_IDS].map((id) => (
                  <button
                    key={id}
                    type="button"
                    onClick={() => setPlatformFilter(id)}
                    className={`px-3 py-1.5 rounded-lg text-xs font-bold border ${
                      platformFilter === id
                        ? 'bg-slate-900 text-white border-slate-900'
                        : 'bg-white text-slate-600 border-slate-200 hover:bg-slate-50'
                    }`}
                  >
                    {id === 'ALL' ? 'All' : PLATFORMS[id].label}
                  </button>
                ))}
              </div>
            )}
          </div>

          {/* OVERVIEW */}
          {tab === 'overview' && (
            <div className="space-y-6">
              <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                {PLATFORM_IDS.map((id) => {
                  const p = PLATFORMS[id];
                  const ch = channels.find((c) => c.platform === id);
                  const platformStreak = computePostingStreak(posts, id);
                  return (
                    <div key={id} className="bg-white rounded-2xl border border-slate-200 p-5 space-y-3">
                      <div className="flex items-center justify-between">
                        <div className="flex items-center gap-2">
                          <span className={`w-8 h-8 rounded-lg ${p.solid} text-white text-[11px] font-extrabold flex items-center justify-center`}>
                            {p.short}
                          </span>
                          <div>
                            <div className="text-sm font-bold text-slate-900">{ch ? ch.name : p.label}</div>
                            <div className="text-[11px] text-slate-500">{ch?.handle || 'Not connected'}</div>
                          </div>
                        </div>
                        <a href={p.studioUrl} target="_blank" rel="noopener noreferrer" className="p-1.5 text-slate-400 hover:text-indigo-600 rounded-lg hover:bg-slate-50" title={`Open ${p.studioLabel}`}>
                          <ExternalLink className="w-4 h-4" />
                        </a>
                      </div>

                      {ch ? (
                        <>
                          <div className="grid grid-cols-3 gap-2 text-center">
                            <div className="bg-slate-50 rounded-xl p-2">
                              <div className="text-base font-extrabold text-slate-900">{fmt(ch.followers)}</div>
                              <div className="text-[10px] text-slate-500">Followers</div>
                            </div>
                            <div className="bg-slate-50 rounded-xl p-2">
                              <div className="text-base font-extrabold text-slate-900">{fmt(ch.total_views)}</div>
                              <div className="text-[10px] text-slate-500">Views</div>
                            </div>
                            <div className="bg-slate-50 rounded-xl p-2">
                              <div className="text-base font-extrabold text-slate-900">{Number(ch.engagement_rate || 0).toFixed(1)}%</div>
                              <div className="text-[10px] text-slate-500">Engagement</div>
                            </div>
                          </div>
                          <Sparkline history={ch.history} color={p.hex} />
                          <div className="flex items-center justify-between text-[11px] text-slate-500">
                            <span className="inline-flex items-center gap-1">
                              <Flame className="w-3.5 h-3.5 text-amber-500" />
                              {platformStreak}-day streak
                            </span>
                            <button type="button" onClick={() => openChannel(ch)} className="font-bold text-indigo-600 hover:underline">
                              Update stats
                            </button>
                          </div>
                        </>
                      ) : (
                        <button
                          type="button"
                          onClick={() => openChannel(null, id)}
                          className="w-full py-3 border-2 border-dashed border-slate-200 rounded-xl text-xs font-bold text-slate-500 hover:border-indigo-300 hover:text-indigo-600"
                        >
                          + Add {p.label} channel
                        </button>
                      )}
                    </div>
                  );
                })}
              </div>

              <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
                <div className="bg-white rounded-2xl border border-slate-200 p-5">
                  <div className="flex items-center justify-between mb-3">
                    <h3 className="text-sm font-bold text-slate-900">Up Next</h3>
                    {overdue.length > 0 && (
                      <span className="text-[11px] font-bold text-rose-600 bg-rose-50 px-2 py-0.5 rounded-full">
                        {overdue.length} overdue
                      </span>
                    )}
                  </div>
                  {upNext.length === 0 ? (
                    <p className="text-xs text-slate-500 py-4">Nothing scheduled. Add content with a publish date.</p>
                  ) : (
                    <ul className="space-y-2">
                      {upNext.map((p) => (
                        <li
                          key={p.id}
                          onClick={() => openEditPost(p)}
                          className="flex items-center gap-3 p-2.5 rounded-xl hover:bg-slate-50 cursor-pointer"
                        >
                          <PlatformBadge platform={p.platform} />
                          <div className="flex-1 min-w-0">
                            <div className="text-sm font-semibold text-slate-800 truncate">{p.title}</div>
                            <div className="text-[11px] text-slate-500">{p.publish_date}{p.publish_date === todayStr ? ' (Today)' : ''}</div>
                          </div>
                          <span className={`text-[10px] font-bold px-2 py-0.5 rounded-full border ${STAGE_STYLES[p.stage]}`}>{p.stage}</span>
                        </li>
                      ))}
                    </ul>
                  )}
                </div>

                <div className="bg-white rounded-2xl border border-slate-200 p-5">
                  <h3 className="text-sm font-bold text-slate-900 mb-3">Top Performing</h3>
                  {topPosts.length === 0 ? (
                    <p className="text-xs text-slate-500 py-4">Publish content and add its views to see your best performers.</p>
                  ) : (
                    <ul className="space-y-2">
                      {topPosts.map((p) => (
                        <li
                          key={p.id}
                          onClick={() => openEditPost(p)}
                          className="flex items-center gap-3 p-2.5 rounded-xl hover:bg-slate-50 cursor-pointer"
                        >
                          <PlatformBadge platform={p.platform} />
                          <div className="flex-1 min-w-0">
                            <div className="text-sm font-semibold text-slate-800 truncate">{p.title}</div>
                            <div className="text-[11px] text-slate-500">
                              {fmt(p.views)} views · {postEngagementRate(p).toFixed(1)}% engagement
                            </div>
                          </div>
                        </li>
                      ))}
                    </ul>
                  )}
                </div>
              </div>
            </div>
          )}

          {/* PIPELINE */}
          {tab === 'pipeline' && (
            <div className="overflow-x-auto pb-2">
              <div className="grid grid-cols-6 gap-3 min-w-[1080px]">
                {STAGES.map((stage) => {
                  const items = filteredPosts.filter((p) => p.stage === stage);
                  return (
                    <div key={stage} className="bg-slate-100/70 rounded-2xl p-3 space-y-2 min-h-[220px]">
                      <div className="flex items-center justify-between px-1">
                        <span className="text-xs font-extrabold text-slate-700">{stage}</span>
                        <span className="text-[11px] font-bold text-slate-500 bg-white px-2 rounded-full">{items.length}</span>
                      </div>
                      {items.map((p) => {
                        const idx = STAGES.indexOf(p.stage);
                        return (
                          <div key={p.id} className="bg-white rounded-xl border border-slate-200 p-3 space-y-2 shadow-xs">
                            <div className="flex items-center justify-between">
                              <PlatformBadge platform={p.platform} />
                              <button type="button" onClick={() => openEditPost(p)} className="p-1 text-slate-400 hover:text-indigo-600" title="Edit">
                                <Pencil className="w-3.5 h-3.5" />
                              </button>
                            </div>
                            <div className="text-sm font-semibold text-slate-800 leading-snug">{p.title}</div>
                            {p.publish_date && (
                              <div className={`text-[11px] font-medium ${p.stage !== 'Published' && p.publish_date < todayStr ? 'text-rose-600' : 'text-slate-500'}`}>
                                {p.publish_date}
                              </div>
                            )}
                            <div className="flex items-center justify-between pt-1">
                              <button
                                type="button"
                                disabled={idx === 0}
                                onClick={() => handleMove(p, -1)}
                                className="p-1 rounded-lg text-slate-500 hover:bg-slate-100 disabled:opacity-30"
                                title="Move back"
                              >
                                <ChevronLeft className="w-4 h-4" />
                              </button>
                              <button
                                type="button"
                                disabled={idx === STAGES.length - 1}
                                onClick={() => handleMove(p, 1)}
                                className="p-1 rounded-lg text-indigo-600 hover:bg-indigo-50 disabled:opacity-30"
                                title="Move forward"
                              >
                                <ChevronRight className="w-4 h-4" />
                              </button>
                            </div>
                          </div>
                        );
                      })}
                      {stage === 'Idea' && (
                        <button
                          type="button"
                          onClick={() => openNewPost('', platformFilter === 'ALL' ? '' : platformFilter)}
                          className="w-full py-2 border-2 border-dashed border-slate-300 rounded-xl text-xs font-bold text-slate-500 hover:border-indigo-300 hover:text-indigo-600"
                        >
                          + Add idea
                        </button>
                      )}
                    </div>
                  );
                })}
              </div>
            </div>
          )}

          {/* CALENDAR */}
          {tab === 'calendar' && (
            <div className="bg-white rounded-2xl border border-slate-200 p-4 space-y-3">
              <div className="flex items-center justify-between">
                <button
                  type="button"
                  onClick={() => setMonth(new Date(month.getFullYear(), month.getMonth() - 1, 1))}
                  className="p-2 rounded-lg hover:bg-slate-100"
                >
                  <ChevronLeft className="w-4 h-4" />
                </button>
                <div className="text-sm font-extrabold text-slate-900">
                  {month.toLocaleDateString('en-US', { month: 'long', year: 'numeric' })}
                </div>
                <button
                  type="button"
                  onClick={() => setMonth(new Date(month.getFullYear(), month.getMonth() + 1, 1))}
                  className="p-2 rounded-lg hover:bg-slate-100"
                >
                  <ChevronRight className="w-4 h-4" />
                </button>
              </div>

              <div className="grid grid-cols-7 gap-1 text-center text-[11px] font-bold text-slate-400 uppercase">
                {['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'].map((d) => (
                  <div key={d}>{d}</div>
                ))}
              </div>

              <div className="grid grid-cols-7 gap-1">
                {calendarCells.map((date, i) => {
                  if (!date) return <div key={`blank-${i}`} className="min-h-[88px] rounded-xl bg-slate-50/50" />;
                  const dayPosts = filteredPosts.filter((p) => p.publish_date === date);
                  const isToday = date === todayStr;
                  return (
                    <div
                      key={date}
                      onClick={() => openNewPost(date, platformFilter === 'ALL' ? '' : platformFilter)}
                      className={`min-h-[88px] rounded-xl border p-1.5 cursor-pointer hover:bg-indigo-50/40 ${
                        isToday ? 'border-indigo-400 bg-indigo-50/40' : 'border-slate-100'
                      }`}
                    >
                      <div className={`text-[11px] font-bold mb-1 ${isToday ? 'text-indigo-700' : 'text-slate-500'}`}>
                        {Number(date.slice(8))}
                      </div>
                      <div className="space-y-1">
                        {dayPosts.slice(0, 3).map((p) => (
                          <div
                            key={p.id}
                            onClick={(e) => {
                              e.stopPropagation();
                              openEditPost(p);
                            }}
                            className={`truncate text-[10px] font-bold px-1.5 py-0.5 rounded-md text-white ${PLATFORMS[p.platform]?.solid || 'bg-slate-600'} ${
                              p.stage === 'Published' ? 'opacity-60' : ''
                            }`}
                            title={`${p.title} (${p.stage})`}
                          >
                            {p.title}
                          </div>
                        ))}
                        {dayPosts.length > 3 && (
                          <div className="text-[10px] text-slate-500 font-bold">+{dayPosts.length - 3} more</div>
                        )}
                      </div>
                    </div>
                  );
                })}
              </div>
            </div>
          )}

          {/* CHANNELS */}
          {tab === 'channels' && (
            <div className="bg-white rounded-2xl border border-slate-200 overflow-hidden">
              <div className="p-4 flex items-center justify-between border-b border-slate-100">
                <h3 className="text-sm font-bold text-slate-900">Your Channels &amp; Pages</h3>
                <button type="button" onClick={() => openChannel()} className="flex items-center gap-1.5 px-3 py-2 bg-indigo-600 hover:bg-indigo-700 text-white rounded-xl text-xs font-bold">
                  <Plus className="w-4 h-4" />
                  Add Channel
                </button>
              </div>
              {channels.length === 0 ? (
                <p className="p-8 text-center text-sm text-slate-500">No channels yet. Add your first one.</p>
              ) : (
                <div className="overflow-x-auto">
                  <table className="w-full text-left text-sm">
                    <thead>
                      <tr className="bg-slate-50 text-[11px] font-bold uppercase tracking-wider text-slate-500">
                        <th className="py-3 px-4">Platform</th>
                        <th className="py-3 px-4">Channel</th>
                        <th className="py-3 px-4">Followers</th>
                        <th className="py-3 px-4">Views</th>
                        <th className="py-3 px-4">Posts</th>
                        <th className="py-3 px-4">Engagement</th>
                        <th className="py-3 px-4 text-right">Actions</th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-slate-100">
                      {channels.map((c) => (
                        <tr key={c.id} className="hover:bg-slate-50/70">
                          <td className="py-3 px-4"><PlatformBadge platform={c.platform} /></td>
                          <td className="py-3 px-4">
                            <div className="font-bold text-slate-900">{c.name}</div>
                            <div className="text-xs text-slate-500">{c.handle}</div>
                          </td>
                          <td className="py-3 px-4 font-semibold">{fmt(c.followers)}</td>
                          <td className="py-3 px-4">{fmt(c.total_views)}</td>
                          <td className="py-3 px-4">{c.posts_count}</td>
                          <td className="py-3 px-4">{Number(c.engagement_rate || 0).toFixed(1)}%</td>
                          <td className="py-3 px-4 text-right whitespace-nowrap">
                            {c.url && (
                              <a href={c.url} target="_blank" rel="noopener noreferrer" className="inline-block p-1.5 text-slate-400 hover:text-indigo-600" title="Open profile">
                                <ExternalLink className="w-4 h-4" />
                              </a>
                            )}
                            <button type="button" onClick={() => openChannel(c)} className="inline-block p-1.5 text-indigo-600 hover:bg-indigo-50 rounded-lg" title="Update stats">
                              <Pencil className="w-4 h-4" />
                            </button>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </div>
          )}
        </>
      )}

      <PostModal
        isOpen={postModal.open}
        initialPost={postModal.post}
        defaultDate={postModal.date}
        defaultPlatform={postModal.platform}
        onClose={() => setPostModal({ open: false, post: null, date: '', platform: '' })}
        onSave={handleSavePost}
        onDelete={handleDeletePost}
      />
      <ChannelModal
        isOpen={channelModal.open}
        initialChannel={channelModal.channel}
        defaultPlatform={channelModal.platform}
        onClose={() => setChannelModal({ open: false, channel: null, platform: '' })}
        onSave={handleSaveChannel}
        onDelete={handleDeleteChannel}
      />
      <YouTubeConnectModal
        isOpen={ytModalOpen}
        initialConfig={ytConfig}
        isSyncing={isSyncingYt}
        onClose={() => setYtModalOpen(false)}
        onConnectAndSync={(cfg) => handleSyncYouTube(cfg, false)}
        onDisconnect={() => {
          youtubeSyncService.disconnect();
          refresh();
          toast('YouTube auto-sync disconnected.', 'info');
        }}
      />
    </div>
  );
}
