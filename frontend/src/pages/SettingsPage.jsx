import React, { useState, useEffect } from 'react';
import {
  User,
  Settings as SettingsIcon,
  Server,
  Database,
  Download,
  RotateCcw,
  CheckCircle2,
  AlertCircle,
  Clock,
  Globe,
  Shield,
  Sparkles,
  GraduationCap,
  Bell,
  Sliders,
  Check,
  Send,
  Copy,
  ExternalLink,
  RefreshCw,
  Unlink,
  Loader2,
} from 'lucide-react';
import { authService } from '../services/authService';
import { telegramService } from '../services/telegramService';
import { socialHubService } from '../services/socialHubService';

export function SettingsPage({
  user,
  onUpdateUser,
  tasks = [],
  habits = [],
  goals = [],
  jobLeads = [],
  onRestoreJobLeads,
  onOpenAuth,
  onResetData,
}) {
  // Profile state
  const [fullName, setFullName] = useState(user?.fullName || user?.name || 'Meng Theth');
  const [username, setUsername] = useState(user?.username || 'mengtheth');
  const [email, setEmail] = useState(user?.email || 'mengtheth@example.com');
  const [timezone, setTimezone] = useState(user?.timezone || 'Asia/Phnom_Penh');

  // Preferences
  const [startOfWeek, setStartOfWeek] = useState('Monday');
  const [defaultDuration, setDefaultDuration] = useState('30');
  const [timeFormat, setTimeFormat] = useState('12h');
  const [soundEnabled, setSoundEnabled] = useState(true);

  // Connection testing state
  const [backendStatus, setBackendStatus] = useState('checking'); // 'checking' | 'connected' | 'disconnected'
  const [latency, setLatency] = useState(null);
  const [savedFeedback, setSavedFeedback] = useState(false);

  // Telegram Integration State
  const [telegramData, setTelegramData] = useState(null);
  const [isLoadingTelegram, setIsLoadingTelegram] = useState(false);
  const [linkCodeData, setLinkCodeData] = useState(null);
  const [isGeneratingCode, setIsGeneratingCode] = useState(false);
  const [isSendingTest, setIsSendingTest] = useState(false);
  const [testFeedback, setTestFeedback] = useState(null);
  const [copiedCode, setCopiedCode] = useState(false);
  const [manualChatId, setManualChatId] = useState('');
  const [isLinkingManual, setIsLinkingManual] = useState(false);

  // Test backend connection on load
  const testBackendConnection = async () => {
    setBackendStatus('checking');
    const start = performance.now();
    try {
      const res = await fetch('http://127.0.0.1:8080/api/v1/health');
      const end = performance.now();
      if (res.ok) {
        setBackendStatus('connected');
        setLatency(Math.round(end - start));
      } else {
        setBackendStatus('disconnected');
      }
    } catch {
      setBackendStatus('disconnected');
    }
  };

  const fetchTelegramStatus = async () => {
    setIsLoadingTelegram(true);
    const res = await telegramService.getStatus();
    if (res.data) {
      setTelegramData(res.data);
    }
    setIsLoadingTelegram(false);
  };

  useEffect(() => {
    testBackendConnection();
    fetchTelegramStatus();
  }, []);

  const handleGenerateLinkCode = async () => {
    setIsGeneratingCode(true);
    const res = await telegramService.generateLinkCode();
    if (res.success && res.data) {
      setLinkCodeData(res.data);
    }
    setIsGeneratingCode(false);
  };

  const handleSendTestMessage = async () => {
    setIsSendingTest(true);
    setTestFeedback(null);
    const res = await telegramService.sendTestMessage();
    if (res.success) {
      setTestFeedback({ success: true, message: 'Test message delivered! Check your Telegram chat.' });
    } else {
      setTestFeedback({ success: false, message: res.error || 'Failed to send test notification.' });
    }
    setIsSendingTest(false);
  };

  const handleUnlinkTelegram = async () => {
    if (!window.confirm('Disconnect your Telegram account? You will stop receiving task reminders.')) return;
    const res = await telegramService.unlink();
    if (res.success) {
      setLinkCodeData(null);
      setTestFeedback(null);
      fetchTelegramStatus();
    }
  };

  const handleManualVerify = async () => {
    if (!linkCodeData?.code) return;
    setIsLinkingManual(true);
    const res = await telegramService.verifyCode(
      linkCodeData.code,
      manualChatId.trim() || 'local_user_' + Date.now(),
      username
    );
    if (res.success) {
      setLinkCodeData(null);
      fetchTelegramStatus();
    } else {
      alert(res.error || 'Failed to link account');
    }
    setIsLinkingManual(false);
  };

  const handleSaveProfile = (e) => {
    e.preventDefault();
    if (onUpdateUser) {
      onUpdateUser({
        ...user,
        fullName,
        username,
        email,
        timezone,
      });
    }
    setSavedFeedback(true);
    setTimeout(() => setSavedFeedback(false), 3000);
  };

  // Export all application data as downloadable JSON
  const handleExportData = () => {
    const backup = {
      exportedAt: new Date().toISOString(),
      user: { fullName, username, email, timezone },
      tasks,
      habits,
      goals,
      jobLeads,
      ...socialHubService.exportAll(),
    };
    const dataStr = 'data:text/json;charset=utf-8,' + encodeURIComponent(JSON.stringify(backup, null, 2));
    const downloadAnchor = document.createElement('a');
    downloadAnchor.setAttribute('href', dataStr);
    downloadAnchor.setAttribute('download', `myday_backup_${new Date().toISOString().split('T')[0]}.json`);
    document.body.appendChild(downloadAnchor);
    downloadAnchor.click();
    downloadAnchor.remove();
  };

  const handleImportData = (event) => {
    const file = event.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      try {
        const parsed = JSON.parse(String(reader.result || '{}'));
        socialHubService.importAll(parsed);
        if (Array.isArray(parsed.jobLeads) && onRestoreJobLeads) {
          onRestoreJobLeads(parsed.jobLeads);
        }
        alert('Backup restored successfully!');
      } catch {
        alert('Invalid JSON backup file.');
      }
    };
    reader.readAsText(file);
    event.target.value = '';
  };

  return (
    <div className="space-y-6 max-w-4xl mx-auto pb-8">
      {/* 1. Header */}
      <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <div className="flex items-center gap-2 text-indigo-600 font-semibold text-xs mb-1">
            <SettingsIcon className="w-4 h-4" />
            <span>Preferences &amp; System Configuration</span>
          </div>
          <h1 className="text-2xl font-bold text-slate-900 tracking-tight">Application Settings</h1>
          <p className="text-xs sm:text-sm text-slate-500 mt-0.5">
            Manage your personal profile, local preferences, and backend API connectivity.
          </p>
        </div>

        {/* Live Backend Indicator */}
        <div className="flex items-center gap-3 self-start sm:self-auto bg-slate-50 p-2.5 rounded-xl border border-slate-200">
          <div className="flex items-center gap-2">
            <span
              className={`w-2.5 h-2.5 rounded-full ${
                backendStatus === 'connected'
                  ? 'bg-emerald-500 animate-pulse'
                  : backendStatus === 'checking'
                  ? 'bg-amber-400'
                  : 'bg-rose-500'
              }`}
            />
            <span className="text-xs font-semibold text-slate-700">
              {backendStatus === 'connected'
                ? `Laravel API Online (${latency}ms)`
                : backendStatus === 'checking'
                ? 'Testing connection...'
                : 'Offline / Standalone'}
            </span>
          </div>
          <button
            type="button"
            onClick={testBackendConnection}
            className="text-[11px] text-indigo-600 hover:text-indigo-800 font-bold underline ml-1"
          >
            Re-test
          </button>
        </div>
      </div>

      {/* 2. User Profile Card */}
      <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-5">
        <div className="flex items-center justify-between pb-3 border-b border-slate-100">
          <div className="flex items-center gap-2.5">
            <div className="p-2 rounded-xl bg-indigo-50 text-indigo-600">
              <User className="w-5 h-5" />
            </div>
            <div>
              <h3 className="font-bold text-slate-800 text-base">User Profile</h3>
              <p className="text-xs text-slate-500">Your personal details and timezone preference</p>
            </div>
          </div>
          <button
            type="button"
            onClick={onOpenAuth}
            className="text-xs font-semibold text-indigo-600 hover:text-indigo-700 bg-indigo-50 hover:bg-indigo-100 px-3 py-1.5 rounded-lg transition-colors"
          >
            Switch Account
          </button>
        </div>

        <form onSubmit={handleSaveProfile} className="space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-bold text-slate-700 uppercase tracking-wider mb-1.5">
                Full Name
              </label>
              <input
                type="text"
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                className="w-full px-3.5 py-2.5 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500"
              />
            </div>

            <div>
              <label className="block text-xs font-bold text-slate-700 uppercase tracking-wider mb-1.5">
                Username
              </label>
              <input
                type="text"
                value={username}
                onChange={(e) => setUsername(e.target.value)}
                className="w-full px-3.5 py-2.5 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500"
              />
            </div>

            <div>
              <label className="block text-xs font-bold text-slate-700 uppercase tracking-wider mb-1.5">
                Email Address
              </label>
              <input
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                className="w-full px-3.5 py-2.5 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500"
              />
            </div>

            <div>
              <label className="block text-xs font-bold text-slate-700 uppercase tracking-wider mb-1.5">
                Timezone
              </label>
              <select
                value={timezone}
                onChange={(e) => setTimezone(e.target.value)}
                className="w-full px-3.5 py-2.5 bg-slate-50 border border-slate-200 rounded-xl text-sm text-slate-800 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500"
              >
                <option value="Asia/Phnom_Penh">Asia/Phnom Penh (UTC+7)</option>
                <option value="Asia/Bangkok">Asia/Bangkok (UTC+7)</option>
                <option value="Asia/Singapore">Asia/Singapore (UTC+8)</option>
                <option value="Asia/Tokyo">Asia/Tokyo (UTC+9)</option>
                <option value="UTC">UTC (Universal Coordinated Time)</option>
                <option value="America/New_York">America/New York (EST/EDT)</option>
              </select>
            </div>
          </div>

          <div className="flex items-center justify-between pt-2">
            {savedFeedback && (
              <span className="flex items-center gap-1.5 text-xs text-emerald-600 font-semibold animate-fade-in">
                <Check className="w-4 h-4" />
                Profile preferences updated!
              </span>
            )}
            <div className="ml-auto">
              <button
                type="submit"
                className="px-4 py-2 bg-indigo-600 hover:bg-indigo-700 text-white rounded-xl text-xs font-semibold shadow-xs transition-colors"
              >
                Save Profile
              </button>
            </div>
          </div>
        </form>
      </div>

      {/* 2.5. Telegram Bot Reminders & Account Linking */}
      <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-5">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-3 border-b border-slate-100">
          <div className="flex items-center gap-2.5">
            <div className="p-2 rounded-xl bg-sky-50 text-sky-600">
              <Send className="w-5 h-5" />
            </div>
            <div>
              <h3 className="font-bold text-slate-800 text-base">Telegram Bot Reminders</h3>
              <p className="text-xs text-slate-500">
                Receive instant task reminders and scheduled deadline alerts on Telegram
              </p>
            </div>
          </div>

          <div className="flex items-center gap-2">
            <span
              className={`inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-bold ${
                telegramData?.isLinked
                  ? 'bg-emerald-50 text-emerald-700 border border-emerald-200'
                  : 'bg-slate-100 text-slate-600 border border-slate-200'
              }`}
            >
              <span
                className={`w-2 h-2 rounded-full ${
                  telegramData?.isLinked ? 'bg-emerald-500' : 'bg-slate-400'
                }`}
              />
              {telegramData?.isLinked ? 'Connected' : 'Not Connected'}
            </span>

            <button
              type="button"
              onClick={fetchTelegramStatus}
              disabled={isLoadingTelegram}
              className="p-1.5 text-slate-400 hover:text-slate-600 hover:bg-slate-100 rounded-lg transition-colors"
              title="Refresh Telegram status"
            >
              <RefreshCw className={`w-3.5 h-3.5 ${isLoadingTelegram ? 'animate-spin' : ''}`} />
            </button>
          </div>
        </div>

        {telegramData?.isLinked ? (
          <div className="space-y-4">
            <div className="p-4 bg-emerald-50/60 border border-emerald-200/80 rounded-xl flex flex-col sm:flex-row sm:items-center justify-between gap-3">
              <div className="space-y-0.5">
                <p className="text-xs font-bold text-emerald-900">
                  Linked Telegram Profile: {telegramData.telegramUsername ? `@${telegramData.telegramUsername}` : 'Personal Account'}
                </p>
                <p className="text-[11px] text-emerald-700">
                  Chat ID: <span className="font-mono">{telegramData.telegramChatId || 'Active'}</span> •
                  Connected {telegramData.linkedAt ? new Date(telegramData.linkedAt).toLocaleDateString() : 'Active'}
                </p>
              </div>

              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={handleSendTestMessage}
                  disabled={isSendingTest}
                  className="flex items-center gap-1.5 px-3 py-1.5 bg-indigo-600 hover:bg-indigo-700 text-white rounded-lg text-xs font-semibold shadow-xs transition-colors disabled:opacity-50"
                >
                  {isSendingTest ? <Loader2 className="w-3.5 h-3.5 animate-spin" /> : <Send className="w-3.5 h-3.5" />}
                  <span>Send Test Message</span>
                </button>

                <button
                  type="button"
                  onClick={handleUnlinkTelegram}
                  className="flex items-center gap-1 px-3 py-1.5 bg-white border border-rose-200 hover:bg-rose-50 text-rose-600 rounded-lg text-xs font-semibold transition-colors"
                >
                  <Unlink className="w-3.5 h-3.5" />
                  <span>Disconnect</span>
                </button>
              </div>
            </div>

            {testFeedback && (
              <div
                className={`p-3 rounded-xl text-xs font-medium flex items-center gap-2 ${
                  testFeedback.success
                    ? 'bg-emerald-50 text-emerald-800 border border-emerald-200'
                    : 'bg-rose-50 text-rose-800 border border-rose-200'
                }`}
              >
                {testFeedback.success ? <CheckCircle2 className="w-4 h-4 text-emerald-600" /> : <AlertCircle className="w-4 h-4 text-rose-600" />}
                <span>{testFeedback.message}</span>
              </div>
            )}
          </div>
        ) : (
          <div className="space-y-4">
            {!linkCodeData ? (
              <button
                type="button"
                onClick={handleGenerateLinkCode}
                disabled={isGeneratingCode}
                className="flex items-center gap-2 px-4 py-2.5 bg-indigo-600 hover:bg-indigo-700 text-white rounded-xl text-xs font-semibold shadow-xs transition-colors disabled:opacity-50"
              >
                {isGeneratingCode ? <Loader2 className="w-4 h-4 animate-spin" /> : <Send className="w-4 h-4" />}
                <span>Connect Telegram Account</span>
              </button>
            ) : (
              <div className="p-5 bg-indigo-50/50 border border-indigo-200 rounded-2xl space-y-4">
                <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                  <div>
                    <span className="text-[11px] font-bold text-indigo-700 uppercase tracking-wider block mb-1">
                      Your Single-Use Linking Code (Expires in {linkCodeData.lifetimeMinutes}m)
                    </span>
                    <div className="flex items-center gap-2">
                      <span className="px-3.5 py-1.5 bg-white border border-indigo-200 rounded-xl font-mono text-base font-black text-indigo-900 tracking-wider">
                        {linkCodeData.code}
                      </span>
                      <button
                        type="button"
                        onClick={() => {
                          navigator.clipboard.writeText(linkCodeData.code);
                          setCopiedCode(true);
                          setTimeout(() => setCopiedCode(false), 2000);
                        }}
                        className="p-2 bg-white hover:bg-indigo-100 text-indigo-600 border border-indigo-200 rounded-xl transition-colors"
                        title="Copy linking code"
                      >
                        {copiedCode ? <Check className="w-4 h-4 text-emerald-600" /> : <Copy className="w-4 h-4" />}
                      </button>
                    </div>
                  </div>

                  <div className="flex flex-wrap items-center gap-2">
                    <a
                      href={linkCodeData.deepLink}
                      target="_blank"
                      rel="noopener noreferrer"
                      className="inline-flex items-center gap-1.5 px-4 py-2 bg-sky-500 hover:bg-sky-600 text-white rounded-xl text-xs font-bold shadow-xs transition-colors"
                    >
                      <span>Open in Telegram (@{linkCodeData.botUsername})</span>
                      <ExternalLink className="w-3.5 h-3.5" />
                    </a>

                    <button
                      type="button"
                      onClick={fetchTelegramStatus}
                      className="px-3.5 py-2 bg-white border border-slate-200 hover:bg-slate-50 text-slate-700 rounded-xl text-xs font-semibold transition-colors"
                    >
                      Check Status
                    </button>
                  </div>
                </div>

                <div className="pt-2 border-t border-indigo-100 flex flex-col sm:flex-row sm:items-center justify-between text-xs text-indigo-800/80 gap-2">
                  <p>Or send <code>/start {linkCodeData.code}</code> in your Telegram app to the bot.</p>
                  
                  {/* Manual / local testing quick-link */}
                  <div className="flex items-center gap-1.5">
                    <input
                      type="text"
                      placeholder="Optional Chat ID for test"
                      value={manualChatId}
                      onChange={(e) => setManualChatId(e.target.value)}
                      className="px-2 py-1 bg-white border border-indigo-200 rounded-lg text-xs font-mono w-40"
                    />
                    <button
                      type="button"
                      onClick={handleManualVerify}
                      disabled={isLinkingManual}
                      className="px-2.5 py-1 bg-indigo-600 hover:bg-indigo-700 text-white font-semibold rounded-lg text-xs"
                    >
                      {isLinkingManual ? 'Linking...' : 'Simulate Link'}
                    </button>
                  </div>
                </div>
              </div>
            )}
          </div>
        )}
      </div>

      {/* 3. Productivity & UI Preferences */}
      <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-5">
        <div className="flex items-center gap-2.5 pb-3 border-b border-slate-100">
          <div className="p-2 rounded-xl bg-violet-50 text-violet-600">
            <Sliders className="w-5 h-5" />
          </div>
          <div>
            <h3 className="font-bold text-slate-800 text-base">Planner &amp; UI Preferences</h3>
            <p className="text-xs text-slate-500">Configure scheduling defaults and display behavior</p>
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
          <div className="p-4 bg-slate-50 rounded-xl border border-slate-200">
            <label className="block text-xs font-bold text-slate-700 uppercase tracking-wider mb-2">
              Start of Week
            </label>
            <div className="flex rounded-lg overflow-hidden border border-slate-200">
              {['Monday', 'Sunday'].map((day) => (
                <button
                  key={day}
                  type="button"
                  onClick={() => setStartOfWeek(day)}
                  className={`flex-1 py-1.5 text-xs font-semibold transition-colors ${
                    startOfWeek === day
                      ? 'bg-indigo-600 text-white'
                      : 'bg-white text-slate-600 hover:bg-slate-100'
                  }`}
                >
                  {day}
                </button>
              ))}
            </div>
          </div>

          <div className="p-4 bg-slate-50 rounded-xl border border-slate-200">
            <label className="block text-xs font-bold text-slate-700 uppercase tracking-wider mb-2">
              Default Task Duration
            </label>
            <select
              value={defaultDuration}
              onChange={(e) => setDefaultDuration(e.target.value)}
              className="w-full px-3 py-1.5 bg-white border border-slate-200 rounded-lg text-xs font-semibold text-slate-700"
            >
              <option value="15">15 Minutes</option>
              <option value="30">30 Minutes (Recommended)</option>
              <option value="45">45 Minutes</option>
              <option value="60">60 Minutes (Deep Work)</option>
            </select>
          </div>

          <div className="p-4 bg-slate-50 rounded-xl border border-slate-200">
            <label className="block text-xs font-bold text-slate-700 uppercase tracking-wider mb-2">
              Time Format
            </label>
            <div className="flex rounded-lg overflow-hidden border border-slate-200">
              {['12h', '24h'].map((fmt) => (
                <button
                  key={fmt}
                  type="button"
                  onClick={() => setTimeFormat(fmt)}
                  className={`flex-1 py-1.5 text-xs font-semibold transition-colors ${
                    timeFormat === fmt
                      ? 'bg-indigo-600 text-white'
                      : 'bg-white text-slate-600 hover:bg-slate-100'
                  }`}
                >
                  {fmt === '12h' ? '12-Hour (AM/PM)' : '24-Hour'}
                </button>
              ))}
            </div>
          </div>
        </div>
      </div>

      {/* 4. Backend & Infrastructure Architecture */}
      <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-4">
        <div className="flex items-center gap-2.5 pb-3 border-b border-slate-100">
          <div className="p-2 rounded-xl bg-emerald-50 text-emerald-600">
            <Server className="w-5 h-5" />
          </div>
          <div>
            <h3 className="font-bold text-slate-800 text-base">Backend Architecture &amp; API</h3>
            <p className="text-xs text-slate-500">Live service specifications and communication protocols</p>
          </div>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 text-xs">
          <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200 space-y-1">
            <span className="font-bold text-slate-500 uppercase tracking-wider block text-[10px]">
              Active REST API Framework
            </span>
            <p className="font-bold text-slate-800 text-sm">Laravel 13 + PHP 8.4</p>
            <p className="text-slate-500">Sanctum Token Authentication &amp; Eloquent ORM</p>
            <p className="text-indigo-600 font-mono text-[11px] pt-1">Endpoint: http://127.0.0.1:8080/api/v1</p>
          </div>

          <div className="p-3.5 bg-slate-50 rounded-xl border border-slate-200 space-y-1">
            <span className="font-bold text-slate-500 uppercase tracking-wider block text-[10px]">
              Database Persistence Tier
            </span>
            <p className="font-bold text-slate-800 text-sm">PostgreSQL 18.1 Relational DB</p>
            <p className="text-slate-500">Foreign keys, indexes, triggers, and automated seeders</p>
            <p className="text-emerald-600 font-mono text-[11px] pt-1">Host: 127.0.0.1:5432 | DB: myday</p>
          </div>
        </div>
      </div>

      {/* 5. Data Export & Backup */}
      <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs flex flex-col sm:flex-row items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <div className="p-2.5 rounded-xl bg-amber-50 text-amber-600">
            <Download className="w-5 h-5" />
          </div>
          <div>
            <h4 className="font-bold text-slate-800 text-sm">Export Application Data</h4>
            <p className="text-xs text-slate-500">
              Download or restore JSON backup of {jobLeads.length} job leads, {tasks.length} tasks, {habits.length} habits, and {goals.length} goals.
            </p>
          </div>
        </div>
        <div className="flex items-center gap-2 shrink-0">
          <button
            type="button"
            onClick={handleExportData}
            className="flex items-center gap-1.5 px-4 py-2 bg-slate-100 hover:bg-slate-200 text-slate-700 rounded-xl text-xs font-semibold transition-colors"
          >
            <Download className="w-4 h-4" />
            <span>Export JSON</span>
          </button>
          <label className="flex items-center gap-1.5 px-4 py-2 bg-indigo-50 hover:bg-indigo-100 text-indigo-700 rounded-xl text-xs font-semibold transition-colors cursor-pointer">
            <RotateCcw className="w-4 h-4" />
            <span>Restore JSON</span>
            <input type="file" accept="application/json,.json" onChange={handleImportData} className="hidden" />
          </label>
        </div>
      </div>

      {/* 6. Academic Project Acknowledgement Footer */}
      <div className="bg-gradient-to-r from-slate-900 to-indigo-950 rounded-2xl p-6 text-white shadow-xs">
        <div className="flex items-center gap-3 mb-3">
          <div className="p-2 bg-indigo-500/20 rounded-xl border border-indigo-400/30 text-indigo-300">
            <GraduationCap className="w-5 h-5" />
          </div>
          <div>
            <h4 className="font-bold text-sm text-white">MyDay Academic Final Project</h4>
            <p className="text-xs text-indigo-200">National University of Management (NUM)</p>
          </div>
        </div>
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 text-[11px] pt-2 border-t border-white/10 text-indigo-200/80">
          <div>
            <span className="text-slate-400 block">Course</span>
            <span className="font-semibold text-white">Mobile App Dev (MAD)</span>
          </div>
          <div>
            <span className="text-slate-400 block">Year &amp; Term</span>
            <span className="font-semibold text-white">Year 3 Semester Final</span>
          </div>
          <div>
            <span className="text-slate-400 block">Developer</span>
            <span className="font-semibold text-white">Meng Theth</span>
          </div>
          <div>
            <span className="text-slate-400 block">Architecture</span>
            <span className="font-semibold text-white">Laravel + React + Flutter</span>
          </div>
        </div>
      </div>
    </div>
  );
}
