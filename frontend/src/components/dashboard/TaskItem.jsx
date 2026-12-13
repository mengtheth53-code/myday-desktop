import React from 'react';
import { Check, Clock, Target, Trash2, Edit3, Bell } from 'lucide-react';
import { PriorityBadge, CategoryBadge } from '../common/Badge';

export function TaskItem({ task, onToggleStatus, onEditTask, onDeleteTask }) {
  const isCompleted = task.status === 'COMPLETED';

  return (
    <div
      className={`group relative bg-white border rounded-xl p-4 transition-all duration-200 hover:shadow-sm ${
        isCompleted
          ? 'border-slate-200/80 bg-slate-50/50 opacity-75'
          : 'border-slate-200 hover:border-indigo-200'
      }`}
    >
      <div className="flex items-start gap-3 sm:gap-4">
        {/* Interactive Checkbox */}
        <button
          type="button"
          onClick={() => onToggleStatus(task.id)}
          className={`mt-0.5 w-5 h-5 rounded-md border flex items-center justify-center shrink-0 transition-colors focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 ${
            isCompleted
              ? 'bg-emerald-500 border-emerald-500 text-white'
              : 'border-slate-300 hover:border-indigo-500 bg-white'
          }`}
          aria-label={isCompleted ? 'Mark as incomplete' : 'Mark as complete'}
        >
          {isCompleted && <Check className="w-3.5 h-3.5 stroke-[3]" />}
        </button>

        {/* Task Details - clickable to edit */}
        <div
          className="flex-1 min-w-0 cursor-pointer"
          onClick={() => onEditTask && onEditTask(task)}
        >
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-1 mb-1">
            <h4
              className={`text-sm font-semibold tracking-tight transition-all truncate ${
                isCompleted
                  ? 'line-through text-slate-400'
                  : 'text-slate-800 group-hover:text-indigo-950'
              }`}
            >
              {task.title}
            </h4>

            {/* Badges container */}
            <div className="flex items-center gap-1.5 shrink-0">
              {task.category && <CategoryBadge category={task.category} />}
              {task.priority && <PriorityBadge priority={task.priority} />}
            </div>
          </div>

          {task.description && (
            <p className="text-xs text-slate-500 line-clamp-2 mb-2 font-normal">
              {task.description}
            </p>
          )}

          {/* Metadata Row: time, duration, goal */}
          <div className="flex flex-wrap items-center gap-x-4 gap-y-1 text-xs text-slate-400 pt-1">
            {task.dueTime && (
              <span className="inline-flex items-center gap-1 text-slate-500 font-medium">
                <Clock className="w-3 h-3 text-slate-400" />
                {task.dueTime}
              </span>
            )}

            {task.estimatedMinutes && (
              <span className="text-slate-400">
                {task.estimatedMinutes} mins
              </span>
            )}

            {task.goalTitle && (
              <span className="inline-flex items-center gap-1 text-indigo-600 bg-indigo-50/80 px-2 py-0.5 rounded text-[11px] font-medium border border-indigo-100">
                <Target className="w-3 h-3" />
                {task.goalTitle}
              </span>
            )}

            {task.reminderEnabled && (
              <span
                className="inline-flex items-center gap-1 text-sky-700 bg-sky-50 px-2 py-0.5 rounded text-[11px] font-semibold border border-sky-200"
                title="Telegram reminder active"
              >
                <Bell className="w-3 h-3 text-sky-600" />
                <span>Telegram Alert</span>
              </span>
            )}
          </div>
        </div>

        {/* Action buttons (Edit & Delete) */}
        <div className="flex items-center gap-1 opacity-0 group-hover:opacity-100 transition-opacity shrink-0">
          <button
            type="button"
            onClick={() => onEditTask && onEditTask(task)}
            className="p-1.5 text-slate-400 hover:text-indigo-600 rounded-lg hover:bg-indigo-50"
            title="Edit task details"
            aria-label="Edit task"
          >
            <Edit3 className="w-4 h-4" />
          </button>
          <button
            type="button"
            onClick={() => onDeleteTask(task.id)}
            className="p-1.5 text-slate-400 hover:text-rose-600 rounded-lg hover:bg-rose-50"
            title="Delete task"
            aria-label="Delete task"
          >
            <Trash2 className="w-4 h-4" />
          </button>
        </div>
      </div>
    </div>
  );
}
