import React, { useState, useEffect } from 'react';
import { X, ExternalLink, RefreshCw, Unlink, Eye, EyeOff, PlayCircle } from 'lucide-react';

const inputCls =
  'w-full px-3 py-2 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-red-500';

export function YouTubeConnectModal({ isOpen, initialConfig, isSyncing, onClose, onConnectAndSync, onDisconnect }) {
  const [apiKey, setApiKey] = useState('');
  const [channelInput, setChannelInput] = useState('');
  const [autoSync, setAutoSync] = useState(true);
  const [showKey, setShowKey] = useState(false);

  useEffect(() => {
    if (!isOpen) return;
    setApiKey(initialConfig?.apiKey || '');
    setChannelInput(initialConfig?.channelInput || '');
    setAutoSync(initialConfig?.autoSync !== false);
    setShowKey(false);
  }, [isOpen, initialConfig]);

  if (!isOpen) return null;

  const isConnected = Boolean(initialConfig?.apiKey && initialConfig?.channelInput);

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!apiKey.trim() || !channelInput.trim()) return;
    onConnectAndSync({
      apiKey: apiKey.trim(),
      channelInput: channelInput.trim(),
      autoSync,
    });
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/50 backdrop-blur-xs p-4">
      <div className="bg-white rounded-2xl border border-slate-200 shadow-2xl w-full max-w-lg overflow-hidden">
        <div className="px-6 py-4 border-b border-slate-100 flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <div className="p-2 bg-red-50 text-red-600 rounded-xl">
              <PlayCircle className="w-5 h-5" />
            </div>
            <div>
              <h3 className="text-base font-bold text-slate-900">Connect YouTube Auto-Sync</h3>
              <p className="text-xs text-slate-500">Pulls real subscribers, total views &amp; latest 15 videos automatically.</p>
            </div>
          </div>
          <button type="button" onClick={onClose} className="p-2 text-slate-400 hover:text-slate-600 rounded-lg hover:bg-slate-100">
            <X className="w-5 h-5" />
          </button>
        </div>

        <form onSubmit={handleSubmit} className="p-6 space-y-4">
          <a
            href="https://console.cloud.google.com/apis/library/youtube.googleapis.com"
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1.5 px-3 py-2 bg-slate-100 hover:bg-slate-200 text-slate-700 rounded-xl text-xs font-bold"
          >
            Get Free YouTube Data API v3 Key (Google Cloud)
            <ExternalLink className="w-3.5 h-3.5" />
          </a>

          <div>
            <label className="block text-xs font-bold text-slate-600 mb-1">YouTube Data API v3 Key *</label>
            <div className="relative">
              <input
                required
                type={showKey ? 'text' : 'password'}
                value={apiKey}
                onChange={(e) => setApiKey(e.target.value)}
                placeholder="AIzaSy..."
                className={`${inputCls} pr-10`}
              />
              <button
                type="button"
                onClick={() => setShowKey((v) => !v)}
                className="absolute right-2.5 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600"
              >
                {showKey ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
              </button>
            </div>
          </div>

          <div>
            <label className="block text-xs font-bold text-slate-600 mb-1">Channel @handle, URL, or Channel ID *</label>
            <input
              required
              value={channelInput}
              onChange={(e) => setChannelInput(e.target.value)}
              placeholder="@yourchannel or https://youtube.com/@yourchannel or UC..."
              className={inputCls}
            />
          </div>

          <label className="flex items-center gap-2.5 text-xs font-semibold text-slate-700 cursor-pointer">
            <input
              type="checkbox"
              checked={autoSync}
              onChange={(e) => setAutoSync(e.target.checked)}
              className="rounded border-slate-300 text-red-600 focus:ring-red-500"
            />
            Auto-sync automatically when opening Social Hub
          </label>

          <p className="text-[11px] text-slate-400">
            Saved locally on your device only (never uploaded to GitHub).
          </p>

          <div className="pt-3 border-t border-slate-100 flex items-center justify-between gap-2">
            {isConnected ? (
              <button
                type="button"
                onClick={() => {
                  onDisconnect();
                  onClose();
                }}
                className="inline-flex items-center gap-1.5 px-3 py-2 text-xs font-bold text-rose-600 hover:bg-rose-50 rounded-xl"
              >
                <Unlink className="w-4 h-4" />
                Disconnect
              </button>
            ) : (
              <div />
            )}
            <div className="flex items-center gap-2">
              <button type="button" onClick={onClose} className="px-4 py-2 text-xs font-bold text-slate-600 hover:bg-slate-100 rounded-xl">
                Cancel
              </button>
              <button
                type="submit"
                disabled={isSyncing}
                className="inline-flex items-center gap-1.5 px-4 py-2.5 bg-red-600 hover:bg-red-700 text-white text-xs font-bold rounded-xl shadow-xs disabled:opacity-60"
              >
                <RefreshCw className={`w-4 h-4 ${isSyncing ? 'animate-spin' : ''}`} />
                {isSyncing ? 'Syncing...' : 'Connect & Sync Now'}
              </button>
            </div>
          </div>
        </form>
      </div>
    </div>
  );
}
