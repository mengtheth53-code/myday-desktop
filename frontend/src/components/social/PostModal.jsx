import React, { useState, useEffect } from 'react';
import { X, Save, Trash2 } from 'lucide-react';
import { PLATFORMS, PLATFORM_IDS, STAGES, toLocalDateStr } from '../../services/socialHubService';

const inputCls =
  'w-full px-3 py-2 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500';
const labelCls = 'block text-xs font-bold text-slate-600 mb-1';

export function PostModal({ isOpen, initialPost, defaultDate, defaultPlatform, onClose, onSave, onDelete }) {
  const [form, setForm] = useState({});

  useEffect(() => {
    if (!isOpen) return;
    setForm({
      id: initialPost?.id,
      platform: initialPost?.platform || defaultPlatform || 'youtube',
      title: initialPost?.title || '',
      caption: initialPost?.caption || '',
      hashtags: initialPost?.hashtags || '',
      video_url: initialPost?.video_url || '',
      stage: initialPost?.stage || 'Idea',
      publish_date: initialPost ? initialPost.publish_date || '' : defaultDate || toLocalDateStr(),
      views: initialPost?.views ?? '',
      likes: initialPost?.likes ?? '',
      comments: initialPost?.comments ?? '',
      shares: initialPost?.shares ?? '',
    });
  }, [isOpen, initialPost, defaultDate, defaultPlatform]);

  if (!isOpen) return null;

  const set = (key, val) => setForm((prev) => ({ ...prev, [key]: val }));

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!form.title?.trim()) return;
    onSave({ ...form, title: form.title.trim() });
    onClose();
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/50 backdrop-blur-xs p-4">
      <div className="bg-white rounded-2xl border border-slate-200 shadow-2xl w-full max-w-2xl max-h-[90vh] flex flex-col overflow-hidden">
        <div className="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
          <div>
            <h3 className="text-lg font-bold text-slate-900">
              {initialPost ? 'Edit Content' : 'New Content'}
            </h3>
            <p className="text-xs text-slate-500">Idea → Scripting → Filming → Editing → Scheduled → Published</p>
          </div>
          <button type="button" onClick={onClose} className="p-2 text-slate-400 hover:text-slate-600 rounded-lg hover:bg-slate-100">
            <X className="w-5 h-5" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="flex-1 flex flex-col min-h-0">
          <div className="flex-1 overflow-y-auto p-6 space-y-4">
            <div>
              <label className={labelCls}>Platform</label>
              <div className="flex gap-2">
                {PLATFORM_IDS.map((id) => (
                  <button
                    key={id}
                    type="button"
                    onClick={() => set('platform', id)}
                    className={`flex-1 py-2 rounded-xl text-xs font-bold border transition-colors ${
                      form.platform === id
                        ? `${PLATFORMS[id].solid} text-white border-transparent`
                        : 'bg-white text-slate-600 border-slate-200 hover:bg-slate-50'
                    }`}
                  >
                    {PLATFORMS[id].label}
                  </button>
                ))}
              </div>
            </div>

            <div>
              <label className={labelCls}>Title *</label>
              <input
                required
                value={form.title || ''}
                onChange={(e) => set('title', e.target.value)}
                placeholder="e.g. 15s desk setup tour"
                className={inputCls}
              />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className={labelCls}>Stage</label>
                <select value={form.stage || 'Idea'} onChange={(e) => set('stage', e.target.value)} className={inputCls}>
                  {STAGES.map((s) => (
                    <option key={s} value={s}>{s}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className={labelCls}>Publish / Schedule Date</label>
                <input
                  type="date"
                  value={form.publish_date || ''}
                  onChange={(e) => set('publish_date', e.target.value)}
                  className={inputCls}
                />
              </div>
            </div>

            <div>
              <label className={labelCls}>Caption</label>
              <textarea rows={3} value={form.caption || ''} onChange={(e) => set('caption', e.target.value)} className={inputCls} />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className={labelCls}>Hashtags</label>
                <input value={form.hashtags || ''} onChange={(e) => set('hashtags', e.target.value)} placeholder="#fyp #tips" className={inputCls} />
              </div>
              <div>
                <label className={labelCls}>Video / Post URL</label>
                <input value={form.video_url || ''} onChange={(e) => set('video_url', e.target.value)} placeholder="https://..." className={inputCls} />
              </div>
            </div>

            <div>
              <label className={labelCls}>Performance (fill in after publishing)</label>
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
                {[
                  ['views', 'Views'],
                  ['likes', 'Likes'],
                  ['comments', 'Comments'],
                  ['shares', 'Shares'],
                ].map(([key, label]) => (
                  <div key={key}>
                    <input
                      type="number"
                      min="0"
                      value={form[key] ?? ''}
                      onChange={(e) => set(key, e.target.value)}
                      placeholder={label}
                      className={inputCls}
                    />
                  </div>
                ))}
              </div>
            </div>
          </div>

          <div className="px-6 py-4 border-t border-slate-100 bg-white shrink-0 flex items-center justify-between gap-3">
            {initialPost && onDelete ? (
              <button
                type="button"
                onClick={() => {
                  if (window.confirm(`Delete "${initialPost.title}"?`)) {
                    onDelete(initialPost.id);
                    onClose();
                  }
                }}
                className="flex items-center gap-1.5 px-3 py-2 text-xs font-bold text-rose-600 hover:bg-rose-50 rounded-xl"
              >
                <Trash2 className="w-4 h-4" />
                Delete
              </button>
            ) : (
              <div />
            )}
            <div className="flex items-center gap-2">
              <button type="button" onClick={onClose} className="px-4 py-2 text-xs font-bold text-slate-600 hover:bg-slate-100 rounded-xl">
                Cancel
              </button>
              <button type="submit" className="flex items-center gap-1.5 px-5 py-2.5 bg-indigo-600 hover:bg-indigo-700 text-white text-xs font-bold rounded-xl shadow-xs">
                <Save className="w-4 h-4" />
                {initialPost ? 'Save Changes' : 'Save Content'}
              </button>
            </div>
          </div>
        </form>
      </div>
    </div>
  );
}
