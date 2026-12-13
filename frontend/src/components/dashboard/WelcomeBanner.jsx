import React from 'react';
import { getGreeting, formatCurrentDate } from '../../utils/dateUtils';
import { Sparkles, CheckCircle2 } from 'lucide-react';
import { ProgressBar } from '../common/ProgressBar';

export function WelcomeBanner({ userName = 'Meng Theth', completedCount = 0, totalCount = 0 }) {
  const greeting = getGreeting();
  const dateStr = formatCurrentDate('Asia/Phnom_Penh');
  const pct = totalCount > 0 ? Math.round((completedCount / totalCount) * 100) : 0;

  return (
    <div className="bg-gradient-to-r from-slate-900 via-indigo-950 to-slate-900 rounded-2xl p-6 sm:p-8 text-white shadow-sm relative overflow-hidden">
      {/* Subtle background glow */}
      <div className="absolute -right-10 -bottom-10 w-64 h-64 bg-indigo-500/10 rounded-full blur-3xl pointer-events-none" />

      <div className="relative z-10 flex flex-col md:flex-row md:items-center justify-between gap-6">
        <div>
          <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-white/10 backdrop-blur-md text-indigo-200 text-xs font-medium mb-3">
            <Sparkles className="w-3.5 h-3.5 text-indigo-300" />
            <span>{dateStr}</span>
          </div>

          <h2 className="text-2xl sm:text-3xl font-bold tracking-tight text-white mb-1">
            {greeting}, {userName}!
          </h2>
          <p className="text-sm text-slate-300 max-w-xl">
            Here is your daily plan. Focus on deep work, consistent habits, and steady progress today.
          </p>
        </div>

        {/* Compact Daily Progress Card */}
        <div className="bg-white/10 backdrop-blur-md border border-white/10 rounded-xl p-4 sm:p-5 min-w-[240px] flex flex-col gap-2.5">
          <div className="flex items-center justify-between">
            <span className="text-xs font-medium text-slate-300">Daily Completion</span>
            <span className="text-lg font-bold text-white">{pct}%</span>
          </div>

          <ProgressBar percentage={pct} color="bg-indigo-400" height="h-2.5" />

          <div className="flex items-center justify-between text-xs text-slate-300 pt-1">
            <span className="flex items-center gap-1.5">
              <CheckCircle2 className="w-3.5 h-3.5 text-emerald-400" />
              {completedCount} of {totalCount} completed
            </span>
            <span className="text-slate-400">
              {totalCount - completedCount} left
            </span>
          </div>
        </div>
      </div>
    </div>
  );
}
