import React, { useState, useEffect } from 'react';
import { X, Save, Trash2 } from 'lucide-react';
import { PLATFORMS, PLATFORM_IDS } from '../../services/socialHubService';

const inputCls =
  'w-full px-3 py-2 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500';
const labelCls = 'block text-xs font-bold text-slate-600 mb-1';

export function ChannelModal({ isOpen, initialChannel, defaultPlatform, onClose, onSave, onDelete }) {
  const [form, setForm] = useState({});

  useEffect(() => {
    if (!isOpen) return;
    setForm({
      id: initialChannel?.id,
      platform: initialChannel?.platform || defaultPlatform || 'youtube',
      name: initialChannel?.name || '',
      handle: initialChannel?.handle || '',
      url: initialChannel?.url || '',
      followers: initialChannel?.followers ?? '',
      total_views: initialChannel?.total_views ?? '',
      posts_count: initialChannel?.posts_count ?? '',
      engagement_rate: initialChannel?.engagement_rate ?? '',
      notes: initialChannel?.notes || '',
      history: initialChannel?.history,
    });
  }, [isOpen, initialChannel, defaultPlatform]);

  if (!isOpen) return null;

  const set = (key, val) => setForm((prev) => ({ ...prev, [key]: val }));

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!form.name?.trim()) return;
    onSave({ ...form, name: form.name.trim() });
    onClose();
  };

  const numberField = (key, label, step = '1') => (
    <div>
      <label className={labelCls}>{label}</label>
      <input
        type="number"
        min="0"
        step={step}
        value={form[key] ?? ''}
        onChange={(e) => set(key, e.target.value)}
        className={inputCls}
      />
    </div>
  );

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/50 backdrop-blur-xs p-4">
      <div className="bg-white rounded-2xl border border-slate-200 shadow-2xl w-full max-w-xl max-h-[90vh] flex flex-col overflow-hidden">
        <div className="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
          <div>
            <h3 className="text-lg font-bold text-slate-900">
              {initialChannel ? 'Update Channel Stats' : 'Add Channel / Page'}
            </h3>
            <p className="text-xs text-slate-500">Copy numbers from your platform Studio; each save adds a growth snapshot.</p>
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

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <div>
                <label className={labelCls}>Channel / Page Name *</label>
                <input required value={form.name || ''} onChange={(e) => set('name', e.target.value)} className={inputCls} />
              </div>
              <div>
                <label className={labelCls}>Handle</label>
                <input value={form.handle || ''} onChange={(e) => set('handle', e.target.value)} placeholder="@name" className={inputCls} />
              </div>
            </div>

            <div>
              <label className={labelCls}>Profile URL</label>
              <input value={form.url || ''} onChange={(e) => set('url', e.target.value)} placeholder="https://..." className={inputCls} />
            </div>

            <div className="grid grid-cols-2 gap-4">
              {numberField('followers', 'Followers / Subscribers')}
              {numberField('total_views', 'Total Views')}
              {numberField('posts_count', 'Total Posts / Videos')}
              {numberField('engagement_rate', 'Engagement Rate (%)', 'any')}
            </div>

            <div>
              <label className={labelCls}>Notes</label>
              <textarea rows={2} value={form.notes || ''} onChange={(e) => set('notes', e.target.value)} className={inputCls} />
            </div>
          </div>

          <div className="px-6 py-4 border-t border-slate-100 bg-white shrink-0 flex items-center justify-between gap-3">
            {initialChannel && onDelete ? (
              <button
                type="button"
                onClick={() => {
                  if (window.confirm(`Remove channel "${initialChannel.name}"?`)) {
                    onDelete(initialChannel.id);
                    onClose();
                  }
                }}
                className="flex items-center gap-1.5 px-3 py-2 text-xs font-bold text-rose-600 hover:bg-rose-50 rounded-xl"
              >
                <Trash2 className="w-4 h-4" />
                Remove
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
                Save
              </button>
            </div>
          </div>
        </form>
      </div>
    </div>
  );
}
