import React, { useState } from 'react';
import { Flame, Plus, Check, Trophy, Calendar, Sparkles, X, Trash2 } from 'lucide-react';
import { CategoryBadge } from '../components/common/Badge';

export function HabitsPage({
  habits = [],
  categories = [],
  onToggleHabit,
  onCreateHabit,
  onDeleteHabit,
}) {
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [name, setName] = useState('');
  const [description, setDescription] = useState('');
  const [category, setCategory] = useState('Study');
  const [frequency, setFrequency] = useState('DAILY');
  const [target, setTarget] = useState('30 mins');
  const [error, setError] = useState('');

  // Generate the last 7 calendar dates (ascending) for history rendering
  const last7Days = Array.from({ length: 7 }, (_, i) => {
    const d = new Date();
    d.setDate(d.getDate() - (6 - i));
    return d.toISOString().split('T')[0];
  });

  const getDayLabel = (dateStr) => {
    const d = new Date(dateStr);
    return d.toLocaleDateString('en-US', { weekday: 'narrow' });
  };

  const handleCreateSubmit = (e) => {
    e.preventDefault();
    if (!name.trim()) {
      setError('Habit name is required.');
      return;
    }

    onCreateHabit({
      name: name.trim(),
      description: description.trim() || null,
      category,
      frequency,
      target: target.trim() || '1 time',
      active: true,
    });

    setName('');
    setDescription('');
    setError('');
    setIsModalOpen(false);
  };

  const totalHabits = habits.length;
  const completedTodayCount = habits.filter((h) => h.completedToday || h.completed).length;
  const bestOverallStreak = habits.reduce((max, h) => Math.max(max, h.longestStreak || h.currentStreak || 0), 0);

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 bg-white p-6 rounded-2xl border border-slate-200 shadow-xs">
        <div>
          <h2 className="text-xl sm:text-2xl font-bold text-slate-900 tracking-tight flex items-center gap-2">
            <span>Habits &amp; Daily Rituals</span>
            <span className="text-xs px-2.5 py-0.5 rounded-full bg-amber-50 text-amber-700 font-semibold border border-amber-200">
              {completedTodayCount} of {totalHabits} Completed Today
            </span>
          </h2>
          <p className="text-xs sm:text-sm text-slate-500 mt-0.5">
            Track consecutive day streaks, maintain momentum, and build positive lifestyle habits
          </p>
        </div>
        <button
          onClick={() => setIsModalOpen(true)}
          className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold shadow-sm transition-all active:scale-98 shrink-0 self-start sm:self-auto"
        >
          <Plus className="w-4 h-4 stroke-[2.5]" />
          <span>New Habit</span>
        </button>
      </div>

      {/* Top Habit Stats Grid */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="bg-white p-5 rounded-xl border border-slate-200 shadow-xs flex items-center gap-4">
          <div className="p-3 rounded-xl bg-amber-50 text-amber-600">
            <Flame className="w-6 h-6 fill-amber-500" />
          </div>
          <div>
            <span className="text-xs font-semibold text-slate-500 uppercase tracking-wider block">
              Active Habits
            </span>
            <span className="text-2xl font-bold text-slate-900">{totalHabits}</span>
          </div>
        </div>

        <div className="bg-white p-5 rounded-xl border border-slate-200 shadow-xs flex items-center gap-4">
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-600">
            <Check className="w-6 h-6 stroke-[2.5]" />
          </div>
          <div>
            <span className="text-xs font-semibold text-slate-500 uppercase tracking-wider block">
              Today's Completion
            </span>
            <span className="text-2xl font-bold text-slate-900">
              {totalHabits > 0 ? Math.round((completedTodayCount / totalHabits) * 100) : 0}%
            </span>
          </div>
        </div>

        <div className="bg-white p-5 rounded-xl border border-slate-200 shadow-xs flex items-center gap-4">
          <div className="p-3 rounded-xl bg-indigo-50 text-indigo-600">
            <Trophy className="w-6 h-6" />
          </div>
          <div>
            <span className="text-xs font-semibold text-slate-500 uppercase tracking-wider block">
              Best Active Streak
            </span>
            <span className="text-2xl font-bold text-slate-900">{bestOverallStreak} Days</span>
          </div>
        </div>
      </div>

      {/* Habit Cards Grid */}
      <div className="space-y-3.5">
        {habits.length > 0 ? (
          habits.map((habit) => {
            const isDone = Boolean(habit.completedToday || habit.completed);
            const currentStreak = habit.currentStreak ?? habit.streak ?? 0;
            const longestStreak = habit.longestStreak ?? currentStreak;
            const completedDates = new Set(habit.completionDates || []);

            return (
              <div
                key={habit.id}
                className={`bg-white rounded-2xl border p-5 transition-all shadow-xs ${
                  isDone ? 'border-emerald-200 bg-emerald-50/20' : 'border-slate-200 hover:border-slate-300'
                }`}
              >
                <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
                  {/* Left: Checkbox + Name + Details */}
                  <div className="flex items-start gap-3.5 min-w-0 flex-1">
                    <button
                      type="button"
                      onClick={() => onToggleHabit(habit.id)}
                      className={`mt-1 w-6 h-6 rounded-lg border flex items-center justify-center shrink-0 transition-all cursor-pointer ${
                        isDone
                          ? 'bg-emerald-500 border-emerald-500 text-white shadow-xs'
                          : 'border-slate-300 hover:border-emerald-500 bg-white'
                      }`}
                      aria-label={`Toggle habit ${habit.name}`}
                    >
                      {isDone && <Check className="w-4 h-4 stroke-[3]" />}
                    </button>

                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-2 flex-wrap mb-1">
                        <h4
                          className={`text-base font-bold tracking-tight truncate ${
                            isDone ? 'text-slate-600 line-through' : 'text-slate-900'
                          }`}
                        >
                          {habit.name}
                        </h4>
                        {habit.category && <CategoryBadge category={habit.category} />}
                      </div>

                      {habit.description && (
                        <p className="text-xs text-slate-500 mb-2">{habit.description}</p>
                      )}

                      <div className="flex items-center gap-4 text-xs text-slate-400">
                        <span>Target: <strong className="text-slate-600">{habit.target}</strong></span>
                        <span>Frequency: <strong className="text-slate-600">{habit.frequency}</strong></span>
                      </div>
                    </div>
                  </div>

                  {/* Right: Streaks + Last 7 Days Circles + Delete */}
                  <div className="flex items-center justify-between md:justify-end gap-6 pt-3 md:pt-0 border-t md:border-t-0 border-slate-100">
                    {/* Streak Pills */}
                    <div className="flex items-center gap-3 shrink-0">
                      <div
                        className={`flex items-center gap-1.5 px-3 py-1.5 rounded-xl border text-xs font-bold ${
                          currentStreak > 0
                            ? 'bg-amber-50 text-amber-700 border-amber-200'
                            : 'bg-slate-50 text-slate-400 border-slate-200'
                        }`}
                        title="Current consecutive streak"
                      >
                        <Flame className={`w-4 h-4 ${currentStreak > 0 ? 'fill-amber-500 text-amber-500' : 'text-slate-300'}`} />
                        <span>{currentStreak}d Streak</span>
                      </div>

                      <div
                        className="hidden sm:flex items-center gap-1 px-2.5 py-1.5 rounded-xl bg-slate-50 text-slate-600 border border-slate-200 text-xs font-medium"
                        title="Longest streak on record"
                      >
                        <Trophy className="w-3.5 h-3.5 text-amber-600" />
                        <span>Best: {longestStreak}d</span>
                      </div>
                    </div>

                    {/* 7-Day History Circles */}
                    <div className="flex items-center gap-1.5">
                      {last7Days.map((dateStr, idx) => {
                        const isCompletedOnDay = completedDates.has(dateStr);
                        const isToday = idx === 6;

                        return (
                          <div
                            key={dateStr}
                            className="flex flex-col items-center gap-1"
                            title={`${dateStr}: ${isCompletedOnDay ? 'Completed' : 'Missed'}`}
                          >
                            <span className={`text-[10px] font-bold ${isToday ? 'text-indigo-600' : 'text-slate-400'}`}>
                              {getDayLabel(dateStr)}
                            </span>
                            <div
                              className={`w-6 h-6 rounded-full flex items-center justify-center text-[10px] transition-colors ${
                                isCompletedOnDay
                                  ? 'bg-emerald-500 text-white font-bold'
                                  : isToday
                                  ? 'border-2 border-dashed border-indigo-400 text-slate-300'
                                  : 'bg-slate-100 text-slate-300'
                              }`}
                            >
                              {isCompletedOnDay ? '✓' : ''}
                            </div>
                          </div>
                        );
                      })}
                    </div>

                    {/* Delete button */}
                    <button
                      type="button"
                      onClick={() => onDeleteHabit(habit.id)}
                      className="p-2 text-slate-400 hover:text-rose-600 rounded-lg hover:bg-rose-50 transition-colors cursor-pointer"
                      title="Delete habit"
                    >
                      <Trash2 className="w-4 h-4" />
                    </button>
                  </div>
                </div>
              </div>
            );
          })
        ) : (
          /* Empty State with 1-Click CTA */
          <div className="bg-white rounded-2xl border border-dashed border-slate-200 p-12 text-center shadow-xs">
            <div className="w-12 h-12 rounded-full bg-amber-50 text-amber-500 flex items-center justify-center mx-auto mb-3 shadow-xs">
              <Flame className="w-6 h-6 fill-amber-500" />
            </div>
            <h3 className="text-base font-bold text-slate-800 mb-1">
              No habits created yet
            </h3>
            <p className="text-xs text-slate-500 max-w-sm mx-auto mb-4">
              Build positive habits that stick! Track consecutive day streaks and watch your momentum grow.
            </p>
            <button
              type="button"
              onClick={() => setIsModalOpen(true)}
              className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-indigo-600 hover:bg-indigo-700 text-white text-xs font-semibold shadow-xs transition-all active:scale-98 cursor-pointer"
            >
              <Plus className="w-4 h-4 stroke-[2.5]" />
              <span>+ Create Your First Habit</span>
            </button>
          </div>
        )}
      </div>

      {/* Create Habit Modal */}
      {isModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/40 backdrop-blur-xs">
          <div className="bg-white rounded-2xl max-w-md w-full p-6 shadow-2xl border border-slate-200 animate-in fade-in zoom-in-95 duration-150">
            <div className="flex items-center justify-between pb-3 border-b border-slate-100 mb-4">
              <div className="flex items-center gap-2">
                <div className="p-2 rounded-xl bg-amber-50 text-amber-600">
                  <Flame className="w-4 h-4 fill-amber-500" />
                </div>
                <h3 className="text-base font-bold text-slate-900">Create New Habit</h3>
              </div>
              <button
                onClick={() => setIsModalOpen(false)}
                className="text-slate-400 hover:text-slate-600 p-1.5 rounded-lg hover:bg-slate-100"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleCreateSubmit} className="space-y-4">
              {error && (
                <div className="text-xs text-rose-600 bg-rose-50 border border-rose-200 p-2.5 rounded-lg">
                  {error}
                </div>
              )}

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Habit Name <span className="text-rose-500">*</span>
                </label>
                <input
                  type="text"
                  value={name}
                  onChange={(e) => {
                    setName(e.target.value);
                    if (error) setError('');
                  }}
                  placeholder="e.g. Read physics for 45 minutes"
                  className="w-full px-3.5 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
                  autoFocus
                />
              </div>

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Description (Optional)
                </label>
                <textarea
                  rows={2}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  placeholder="Why this habit matters to your long-term goals..."
                  className="w-full px-3.5 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Category
                  </label>
                  <select
                    value={category}
                    onChange={(e) => setCategory(e.target.value)}
                    className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 bg-white"
                  >
                    {categories.map((c) => (
                      <option key={c.id || c.name} value={c.name}>
                        {c.name}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Target Goal
                  </label>
                  <input
                    type="text"
                    value={target}
                    onChange={(e) => setTarget(e.target.value)}
                    placeholder="30 mins"
                    className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300"
                  />
                </div>
              </div>

              <div className="flex items-center justify-end gap-2 pt-3 border-t border-slate-100">
                <button
                  type="button"
                  onClick={() => setIsModalOpen(false)}
                  className="px-4 py-2 text-sm font-medium text-slate-600 hover:bg-slate-100 rounded-lg"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="px-4 py-2 text-sm font-semibold text-white bg-indigo-600 hover:bg-indigo-700 rounded-lg shadow-xs"
                >
                  Create Habit
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
