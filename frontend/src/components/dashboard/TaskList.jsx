import React, { useState } from 'react';
import { TaskItem } from './TaskItem';
import { CheckCircle2, Plus, Sparkles, Zap } from 'lucide-react';

export function TaskList({
  tasks = [],
  onToggleStatus,
  onEditTask,
  onDeleteTask,
  onOpenAddTask,
  onQuickAdd,
}) {
  const [filter, setFilter] = useState('ALL'); // 'ALL' | 'PENDING' | 'COMPLETED'
  const [quickTitle, setQuickTitle] = useState('');

  const filteredTasks = tasks.filter((t) => {
    if (filter === 'PENDING') return t.status !== 'COMPLETED';
    if (filter === 'COMPLETED') return t.status === 'COMPLETED';
    return true;
  });

  const handleQuickSubmit = (e) => {
    e.preventDefault();
    if (!quickTitle.trim()) return;
    if (onQuickAdd) {
      onQuickAdd(quickTitle.trim());
      setQuickTitle('');
    } else if (onOpenAddTask) {
      onOpenAddTask();
    }
  };

  return (
    <div className="bg-white rounded-2xl border border-slate-200 p-5 sm:p-6 shadow-xs">
      {/* Header and Filter Buttons */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-4 pb-4 border-b border-slate-100">
        <div>
          <h3 className="text-base font-bold text-slate-900 tracking-tight flex items-center gap-2">
            <span>Today's Task Plan</span>
            <span className="text-xs px-2 py-0.5 rounded-full bg-slate-100 text-slate-600 font-semibold">
              {filteredTasks.length}
            </span>
          </h3>
          <p className="text-xs text-slate-500">
            Check off items as you finish them throughout your day
          </p>
        </div>

        {/* Filter Pills */}
        <div className="flex items-center gap-1 bg-slate-100 p-1 rounded-lg shrink-0">
          <button
            type="button"
            onClick={() => setFilter('ALL')}
            className={`px-3 py-1 text-xs font-semibold rounded-md transition-colors cursor-pointer ${
              filter === 'ALL'
                ? 'bg-white text-slate-900 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            All ({tasks.length})
          </button>
          <button
            type="button"
            onClick={() => setFilter('PENDING')}
            className={`px-3 py-1 text-xs font-semibold rounded-md transition-colors cursor-pointer ${
              filter === 'PENDING'
                ? 'bg-white text-indigo-700 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            Pending ({tasks.filter((t) => t.status !== 'COMPLETED').length})
          </button>
          <button
            type="button"
            onClick={() => setFilter('COMPLETED')}
            className={`px-3 py-1 text-xs font-semibold rounded-md transition-colors cursor-pointer ${
              filter === 'COMPLETED'
                ? 'bg-white text-emerald-700 shadow-xs'
                : 'text-slate-600 hover:text-slate-900'
            }`}
          >
            Done ({tasks.filter((t) => t.status === 'COMPLETED').length})
          </button>
        </div>
      </div>

      {/* 1-Step Fast Quick Add Bar */}
      <form onSubmit={handleQuickSubmit} className="mb-4 flex items-center gap-2">
        <div className="relative flex-1">
          <Zap className="w-3.5 h-3.5 text-indigo-500 absolute left-3 top-2.5" />
          <input
            type="text"
            value={quickTitle}
            onChange={(e) => setQuickTitle(e.target.value)}
            placeholder="1-step task add (e.g. Review pull request)... Press Enter"
            className="w-full pl-8.5 pr-3 py-1.5 text-xs rounded-xl border border-slate-200 bg-slate-50/70 focus:bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500 transition-all placeholder:text-slate-400"
          />
        </div>
        <button
          type="submit"
          disabled={!quickTitle.trim()}
          className="inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold rounded-xl bg-indigo-600 hover:bg-indigo-700 disabled:opacity-40 text-white shadow-xs transition-colors shrink-0 cursor-pointer active:scale-98"
        >
          <Plus className="w-3.5 h-3.5 stroke-[2.5]" />
          <span>Quick Add</span>
        </button>
      </form>

      {/* Task Rows */}
      {filteredTasks.length > 0 ? (
        <div className="space-y-2.5">
          {filteredTasks.map((task) => (
            <TaskItem
              key={task.id}
              task={task}
              onToggleStatus={onToggleStatus}
              onEditTask={onEditTask}
              onDeleteTask={onDeleteTask}
            />
          ))}
        </div>
      ) : (
        /* Helpful Empty State */
        <div className="text-center py-10 px-4 rounded-xl border border-dashed border-slate-200 bg-slate-50/50">
          <div className="w-12 h-12 rounded-full bg-indigo-50 text-indigo-600 flex items-center justify-center mx-auto mb-3 shadow-xs">
            {tasks.length === 0 ? <Sparkles className="w-6 h-6" /> : <CheckCircle2 className="w-6 h-6" />}
          </div>
          <h4 className="text-sm font-bold text-slate-800 mb-1">
            {tasks.length === 0
              ? 'No tasks planned for today'
              : filter === 'COMPLETED'
              ? 'No completed tasks yet'
              : filter === 'PENDING'
              ? 'All caught up! No pending tasks'
              : 'No tasks scheduled for today'}
          </h4>
          <p className="text-xs text-slate-500 max-w-sm mx-auto mb-4">
            {tasks.length === 0
              ? 'Start your day with clarity! Create your first task with smart defaults.'
              : filter === 'COMPLETED'
              ? 'Complete tasks from your plan to see them listed here.'
              : 'Add study sessions, coding challenges, or routines to stay organized.'}
          </p>
          <button
            type="button"
            onClick={onOpenAddTask}
            className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-indigo-600 hover:bg-indigo-700 text-white text-xs font-semibold shadow-xs transition-all active:scale-98 cursor-pointer"
          >
            <Plus className="w-4 h-4 stroke-[2.5]" />
            <span>+ Add Your First Task</span>
          </button>
        </div>
      )}
    </div>
  );
}
