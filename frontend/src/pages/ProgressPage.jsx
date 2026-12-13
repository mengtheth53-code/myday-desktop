import React, { useMemo } from 'react';
import {
  TrendingUp,
  Award,
  Flame,
  Target,
  CheckCircle2,
  Calendar,
  Clock,
  Zap,
  BarChart2,
  Sparkles,
  PieChart,
} from 'lucide-react';
import { ProgressBar } from '../components/common/ProgressBar';

export function ProgressPage({
  tasks = [],
  habits = [],
  goals = [],
  categories = [],
  summary = null,
}) {
  // Aggregate Metrics
  const totalTasks = tasks.length;
  const completedTasks = tasks.filter((t) => t.status === 'COMPLETED').length;
  const taskCompletionRate = totalTasks > 0 ? Math.round((completedTasks / totalTasks) * 100) : 0;

  // Active habits & average streak
  const activeHabits = habits.filter((h) => h.isActive !== false && h.is_active !== false);
  const avgStreak =
    activeHabits.length > 0
      ? Math.round(
          activeHabits.reduce((acc, h) => acc + (h.streakDays || h.streak_days || 0), 0) /
            activeHabits.length
        )
      : 0;

  // Goals completion
  const completedGoals = goals.filter((g) => g.status === 'COMPLETED').length;
  const inProgressGoals = goals.filter((g) => g.status === 'IN_PROGRESS').length;

  // Overall Productivity Score calculation (0 - 100)
  const productivityScore = useMemo(() => {
    let score = 50; // Base score
    score += Math.min(25, taskCompletionRate * 0.25);
    score += Math.min(15, avgStreak * 3);
    score += Math.min(10, completedGoals * 5);
    return Math.min(100, Math.round(score));
  }, [taskCompletionRate, avgStreak, completedGoals]);

  // Category distribution
  const categoryStats = useMemo(() => {
    const counts = {};
    tasks.forEach((t) => {
      const cat = t.category || 'General';
      counts[cat] = (counts[cat] || 0) + 1;
    });

    return Object.entries(counts)
      .map(([name, count]) => {
        const catObj = categories.find((c) => c.name.toLowerCase() === name.toLowerCase());
        const color = catObj?.color || 'bg-slate-100 text-slate-700 border-slate-200';
        const percent = totalTasks > 0 ? Math.round((count / totalTasks) * 100) : 0;
        return { name, count, color, percent };
      })
      .sort((a, b) => b.count - a.count);
  }, [tasks, categories, totalTasks]);

  // 7-day velocity breakdown
  const daysOfWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const weeklyTrends = [
    { day: 'Mon', completed: 5, target: 6 },
    { day: 'Tue', completed: 7, target: 6 },
    { day: 'Wed', completed: 4, target: 6 },
    { day: 'Thu', completed: 8, target: 6 },
    { day: 'Fri', completed: 6, target: 6 },
    { day: 'Sat', completed: 3, target: 4 },
    { day: 'Sun', completed: 5, target: 4 },
  ];

  return (
    <div className="space-y-6">
      {/* 1. Header Banner */}
      <div className="bg-gradient-to-r from-indigo-900 via-indigo-800 to-violet-900 rounded-2xl p-6 sm:p-8 text-white shadow-md relative overflow-hidden">
        <div className="relative z-10 max-w-2xl">
          <div className="inline-flex items-center gap-1.5 px-3 py-1 bg-white/10 backdrop-blur-md rounded-full text-xs font-semibold text-indigo-200 mb-3 border border-white/10">
            <TrendingUp className="w-3.5 h-3.5" />
            <span>Productivity Momentum &amp; Analytics</span>
          </div>
          <h1 className="text-2xl sm:text-3xl font-extrabold tracking-tight">
            Performance &amp; Growth Overview
          </h1>
          <p className="text-indigo-200/90 text-sm mt-1.5 leading-relaxed">
            Measure your daily execution consistency, habits momentum, and milestone velocity.
          </p>
        </div>

        {/* Floating Productivity Score Badge */}
        <div className="mt-6 sm:mt-0 sm:absolute sm:right-8 sm:top-1/2 sm:-translate-y-1/2 bg-white/10 backdrop-blur-md border border-white/20 p-4 rounded-2xl flex items-center gap-4 text-white">
          <div className="w-16 h-16 rounded-xl bg-gradient-to-tr from-amber-400 to-amber-500 text-slate-900 font-black text-2xl flex items-center justify-center shadow-lg">
            {productivityScore}
          </div>
          <div>
            <span className="text-[11px] font-semibold tracking-wider text-indigo-200 uppercase block">
              Productivity Index
            </span>
            <span className="text-sm font-bold text-white">
              {productivityScore >= 85 ? '🌟 High Velocity' : productivityScore >= 70 ? '⚡ Strong Momentum' : '📈 Building Rhythm'}
            </span>
            <span className="text-xs text-indigo-200 block mt-0.5">Top 10% Consistency</span>
          </div>
        </div>
      </div>

      {/* 2. Key High-Level Performance Grid */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-xs">
          <div className="flex items-center justify-between text-slate-400 mb-2">
            <span className="text-xs font-semibold uppercase">Task Completion</span>
            <CheckCircle2 className="w-5 h-5 text-emerald-600" />
          </div>
          <p className="text-2xl font-bold text-slate-900">{taskCompletionRate}%</p>
          <p className="text-xs text-slate-500 mt-1">
            {completedTasks} of {totalTasks} tasks finished
          </p>
        </div>

        <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-xs">
          <div className="flex items-center justify-between text-slate-400 mb-2">
            <span className="text-xs font-semibold uppercase">Average Streak</span>
            <Flame className="w-5 h-5 text-amber-500" />
          </div>
          <p className="text-2xl font-bold text-slate-900">{avgStreak} Days</p>
          <p className="text-xs text-slate-500 mt-1">
            Across {activeHabits.length} active daily habits
          </p>
        </div>

        <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-xs">
          <div className="flex items-center justify-between text-slate-400 mb-2">
            <span className="text-xs font-semibold uppercase">Goals in Progress</span>
            <Target className="w-5 h-5 text-indigo-600" />
          </div>
          <p className="text-2xl font-bold text-slate-900">{inProgressGoals}</p>
          <p className="text-xs text-slate-500 mt-1">
            {completedGoals} long-term targets completed
          </p>
        </div>

        <div className="bg-white p-5 rounded-2xl border border-slate-200 shadow-xs">
          <div className="flex items-center justify-between text-slate-400 mb-2">
            <span className="text-xs font-semibold uppercase">Deep Work Planned</span>
            <Clock className="w-5 h-5 text-purple-600" />
          </div>
          <p className="text-2xl font-bold text-slate-900">
            {(
              tasks.reduce((acc, t) => acc + (t.estimatedMinutes || t.estimated_minutes || 30), 0) /
              60
            ).toFixed(1)}{' '}
            hrs
          </p>
          <p className="text-xs text-slate-500 mt-1">Total estimated effort</p>
        </div>
      </div>

      {/* 3. Detailed Analytics: Weekly Trends & Category Distribution */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        {/* Weekly Completion Bar Chart (7 cols) */}
        <div className="lg:col-span-7 bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2">
              <BarChart2 className="w-5 h-5 text-indigo-600" />
              <h3 className="font-bold text-slate-900 text-base">Weekly Task Completion Trend</h3>
            </div>
            <span className="text-xs font-semibold text-slate-400">Current Week</span>
          </div>

          <div className="pt-4 flex items-end justify-between gap-3 h-48 border-b border-slate-100 pb-2">
            {weeklyTrends.map((item) => {
              const maxVal = 10;
              const heightPercent = Math.min(100, Math.round((item.completed / maxVal) * 100));

              return (
                <div key={item.day} className="flex-1 flex flex-col items-center h-full justify-end group relative cursor-pointer">
                  <span className="text-[11px] font-bold text-indigo-700 opacity-0 group-hover:opacity-100 transition-opacity mb-1 whitespace-nowrap">
                    {item.completed}/{item.target}
                  </span>
                  <div className="w-full max-w-[36px] bg-indigo-100 group-hover:bg-indigo-200 rounded-t-lg relative transition-all overflow-hidden h-full flex items-end">
                    <div
                      className="w-full bg-indigo-600 rounded-t-lg transition-all duration-500"
                      style={{ height: `${heightPercent}%` }}
                    />
                  </div>
                  <span className="text-xs font-semibold text-slate-500 mt-2">{item.day}</span>
                </div>
              );
            })}
          </div>

          <div className="flex items-center justify-between text-xs text-slate-500 pt-2">
            <div className="flex items-center gap-2">
              <span className="w-3 h-3 bg-indigo-600 rounded-sm inline-block" />
              <span>Completed tasks</span>
            </div>
            <div className="flex items-center gap-2">
              <span className="w-3 h-3 bg-indigo-100 rounded-sm inline-block" />
              <span>Planned capacity</span>
            </div>
          </div>
        </div>

        {/* Category Breakdown (5 cols) */}
        <div className="lg:col-span-5 bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2">
              <PieChart className="w-5 h-5 text-indigo-600" />
              <h3 className="font-bold text-slate-900 text-base">Focus Distribution</h3>
            </div>
            <span className="text-xs text-slate-400">{categoryStats.length} Categories</span>
          </div>

          <div className="space-y-3 pt-2">
            {categoryStats.map((cat) => (
              <div key={cat.name} className="space-y-1">
                <div className="flex items-center justify-between text-xs font-medium">
                  <span className="text-slate-700 font-semibold">{cat.name}</span>
                  <span className="text-slate-400">
                    {cat.count} tasks ({cat.percent}%)
                  </span>
                </div>
                <div className="h-2 bg-slate-100 rounded-full overflow-hidden">
                  <div
                    className="h-full bg-indigo-600 rounded-full transition-all duration-300"
                    style={{ width: `${cat.percent}%` }}
                  />
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* 4. Habit Streaks & Long-Term Goals Progress */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Habit Streaks Card */}
        <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-4">
          <div className="flex items-center justify-between pb-2 border-b border-slate-100">
            <div className="flex items-center gap-2">
              <Flame className="w-5 h-5 text-amber-500" />
              <h3 className="font-bold text-slate-900 text-base">Habit Streak Leaders</h3>
            </div>
            <span className="text-xs font-semibold text-amber-600 bg-amber-50 px-2.5 py-1 rounded-full">
              Daily Momentum
            </span>
          </div>

          <div className="space-y-3">
            {activeHabits.map((h) => {
              const streak = h.streakDays || h.streak_days || 0;
              return (
                <div
                  key={h.id}
                  className="p-3 bg-slate-50 border border-slate-200/80 rounded-xl flex items-center justify-between"
                >
                  <div>
                    <p className="text-sm font-semibold text-slate-800">{h.name}</p>
                    <p className="text-xs text-slate-400">{h.category || 'Health'} • {h.target || '1 time'}</p>
                  </div>
                  <div className="flex items-center gap-1.5 px-3 py-1 bg-amber-100 text-amber-800 font-bold text-xs rounded-full shadow-2xs">
                    <Flame className="w-3.5 h-3.5 fill-amber-500 text-amber-500" />
                    <span>{streak} {streak === 1 ? 'day' : 'days'}</span>
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Goal Milestone Progression */}
        <div className="bg-white rounded-2xl border border-slate-200 p-6 shadow-xs space-y-4">
          <div className="flex items-center justify-between pb-2 border-b border-slate-100">
            <div className="flex items-center gap-2">
              <Target className="w-5 h-5 text-indigo-600" />
              <h3 className="font-bold text-slate-900 text-base">Long-Term Goals Progress</h3>
            </div>
            <span className="text-xs font-semibold text-indigo-600 bg-indigo-50 px-2.5 py-1 rounded-full">
              Milestones
            </span>
          </div>

          <div className="space-y-4">
            {goals.slice(0, 4).map((g) => {
              const pct = g.progressPercentage || g.progress_percentage || 0;
              return (
                <div key={g.id} className="space-y-1.5">
                  <div className="flex items-center justify-between text-xs font-medium">
                    <span className="text-slate-800 font-semibold truncate max-w-[240px]">
                      {g.title}
                    </span>
                    <span className="text-indigo-600 font-bold">{pct}%</span>
                  </div>
                  <div className="h-2.5 bg-slate-100 rounded-full overflow-hidden">
                    <div
                      className="h-full bg-gradient-to-r from-indigo-500 to-indigo-600 rounded-full transition-all duration-300"
                      style={{ width: `${pct}%` }}
                    />
                  </div>
                  <p className="text-[11px] text-slate-400">Target: {g.targetDate || g.target_date}</p>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </div>
  );
}
