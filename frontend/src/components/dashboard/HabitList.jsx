import React from 'react';
import { Flame, Check, Plus } from 'lucide-react';

export function HabitList({ habits = [], onToggleHabit, onOpenHabitsTab }) {
  const completedCount = habits.filter((h) => h.completedToday || h.completed).length;

  return (
    <div className="bg-white rounded-2xl border border-slate-200 p-5 sm:p-6 shadow-xs">
      <div className="flex items-center justify-between mb-4 pb-3 border-b border-slate-100">
        <div>
          <h3 className="text-base font-bold text-slate-900 tracking-tight flex items-center gap-2">
            <span>Daily Habits</span>
            <span className="text-xs px-2 py-0.5 rounded-full bg-amber-50 text-amber-700 font-semibold border border-amber-200/60">
              {completedCount}/{habits.length} Done
            </span>
          </h3>
          <p className="text-xs text-slate-500">
            Build consistency through small daily rituals
          </p>
        </div>
      </div>

      {habits.length > 0 ? (
        <div className="space-y-2.5">
          {habits.map((habit) => {
            const isDone = Boolean(habit.completedToday || habit.completed);
            const streakCount = habit.currentStreak ?? habit.streak ?? 0;

            return (
              <div
                key={habit.id}
                className={`flex items-center justify-between p-3 rounded-xl border transition-all ${
                  isDone
                    ? 'border-emerald-200/70 bg-emerald-50/30'
                    : 'border-slate-200 hover:border-slate-300 bg-white'
                }`}
              >
                <div className="flex items-center gap-3 min-w-0">
                  <button
                    type="button"
                    onClick={() => onToggleHabit(habit.id)}
                    className={`w-5 h-5 rounded-md border flex items-center justify-center shrink-0 transition-colors cursor-pointer ${
                      isDone
                        ? 'bg-emerald-500 border-emerald-500 text-white'
                        : 'border-slate-300 hover:border-emerald-500 bg-white'
                    }`}
                    aria-label={`Toggle habit ${habit.name}`}
                  >
                    {isDone && <Check className="w-3.5 h-3.5 stroke-[3]" />}
                  </button>

                  <div className="min-w-0">
                    <p
                      className={`text-sm font-semibold truncate ${
                        isDone ? 'text-slate-500 line-through' : 'text-slate-800'
                      }`}
                    >
                      {habit.name}
                    </p>
                    <p className="text-xs text-slate-400">
                      Target: {habit.target}
                    </p>
                  </div>
                </div>

                {/* Streak badge */}
                <div
                  className={`flex items-center gap-1 shrink-0 px-2.5 py-1 rounded-full text-xs font-bold border transition-colors ${
                    streakCount > 0
                      ? 'bg-amber-50 text-amber-700 border-amber-200/60'
                      : 'bg-slate-50 text-slate-400 border-slate-200'
                  }`}
                  title={`Current streak: ${streakCount} days | Best streak: ${habit.longestStreak || streakCount} days`}
                >
                  <Flame className={`w-3.5 h-3.5 ${streakCount > 0 ? 'fill-amber-500 text-amber-500' : 'text-slate-300'}`} />
                  <span>{streakCount}d</span>
                </div>
              </div>
            );
          })}
        </div>
      ) : (
        /* Helpful Empty State Card */
        <div className="text-center py-7 px-4 rounded-xl border border-dashed border-slate-200 bg-slate-50/50">
          <div className="w-10 h-10 rounded-full bg-amber-50 text-amber-500 flex items-center justify-center mx-auto mb-2 shadow-xs">
            <Flame className="w-5 h-5 fill-amber-500" />
          </div>
          <h4 className="text-xs font-bold text-slate-800 mb-0.5">
            No habits tracked yet
          </h4>
          <p className="text-xs text-slate-500 mb-3 max-w-[200px] mx-auto">
            Small daily actions create long-term momentum.
          </p>
          <button
            type="button"
            onClick={onOpenHabitsTab}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-amber-500 hover:bg-amber-600 text-white text-xs font-semibold shadow-xs transition-all active:scale-98 cursor-pointer"
          >
            <Plus className="w-3.5 h-3.5 stroke-[2.5]" />
            <span>+ Start Your First Habit</span>
          </button>
        </div>
      )}
    </div>
  );
}
