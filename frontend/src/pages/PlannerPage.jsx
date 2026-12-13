import React, { useState, useMemo } from 'react';
import {
  Calendar as CalendarIcon,
  ChevronLeft,
  ChevronRight,
  Clock,
  Plus,
  CheckCircle2,
  Circle,
  AlertCircle,
  Sparkles,
  CalendarDays,
  ListTodo,
  Layers,
  ArrowRight,
  Edit2,
  Trash2,
} from 'lucide-react';
import { PriorityBadge } from '../components/common/Badge';

export function PlannerPage({
  tasks = [],
  categories = [],
  goals = [],
  onToggleTaskStatus,
  onEditTask,
  onDeleteTask,
  onOpenAddTask,
}) {
  // Current selected planning date (defaults to today in YYYY-MM-DD)
  const todayStr = useMemo(() => new Date().toISOString().split('T')[0], []);
  const [selectedDate, setSelectedDate] = useState(todayStr);
  const [viewMode, setViewMode] = useState('timeline'); // 'timeline' | 'compact'

  // Time slots for time-blocking from 07:00 to 22:00
  const timeSlots = [
    '07:00', '08:00', '09:00', '10:00', '11:00',
    '12:00', '13:00', '14:00', '15:00', '16:00',
    '17:00', '18:00', '19:00', '20:00', '21:00', '22:00',
  ];

  // Helper: Shift selected date by delta days
  const shiftDate = (delta) => {
    const current = new Date(selectedDate);
    current.setDate(current.getDate() + delta);
    setSelectedDate(current.toISOString().split('T')[0]);
  };

  // Helper: Format readable date
  const formattedSelectedDate = useMemo(() => {
    const [year, month, day] = selectedDate.split('-').map(Number);
    const dateObj = new Date(year, month - 1, day);
    return dateObj.toLocaleDateString('en-US', {
      weekday: 'long',
      month: 'long',
      day: 'numeric',
      year: 'numeric',
    });
  }, [selectedDate]);

  const isToday = selectedDate === todayStr;

  // Filter tasks for the selected date
  const dayTasks = useMemo(() => {
    return tasks.filter((t) => t.dueDate === selectedDate || t.due_date === selectedDate);
  }, [tasks, selectedDate]);

  // Backlog / Unscheduled tasks (either no due date or not scheduled for today)
  const unscheduledTasks = useMemo(() => {
    return tasks.filter((t) => (!t.dueDate && !t.due_date) && t.status !== 'COMPLETED');
  }, [tasks]);

  // Daily statistics
  const dayStats = useMemo(() => {
    const total = dayTasks.length;
    const completed = dayTasks.filter((t) => t.status === 'COMPLETED').length;
    const totalMinutes = dayTasks.reduce(
      (acc, t) => acc + (t.estimatedMinutes || t.estimated_minutes || 30),
      0
    );
    const completedPercentage = total > 0 ? Math.round((completed / total) * 100) : 0;
    return { total, completed, totalMinutes, completedPercentage };
  }, [dayTasks]);

  // 7-day mini strip around selected date
  const weekStrip = useMemo(() => {
    const [year, month, day] = selectedDate.split('-').map(Number);
    const base = new Date(year, month - 1, day);
    const dayOfWeek = base.getDay(); // 0 is Sunday
    // Start on Monday (or Sunday if preferred)
    const monday = new Date(base);
    monday.setDate(base.getDate() - (dayOfWeek === 0 ? 6 : dayOfWeek - 1));

    return Array.from({ length: 7 }, (_, i) => {
      const d = new Date(monday);
      d.setDate(monday.getDate() + i);
      const iso = d.toISOString().split('T')[0];
      const count = tasks.filter((t) => (t.dueDate === iso || t.due_date === iso)).length;
      return {
        iso,
        dayName: d.toLocaleDateString('en-US', { weekday: 'short' }),
        dayNum: d.getDate(),
        isCurrent: iso === selectedDate,
        isRealToday: iso === todayStr,
        taskCount: count,
      };
    });
  }, [selectedDate, tasks, todayStr]);

  // Map tasks to nearest time slot
  const tasksBySlot = useMemo(() => {
    const map = {};
    timeSlots.forEach((slot) => {
      map[slot] = [];
    });
    const unslotted = [];

    dayTasks.forEach((t) => {
      const dueTime = t.dueTime || t.due_time || '';
      // Match hour format like "09:00", "9:30 AM", "14:00"
      let slotKey = null;
      if (dueTime) {
        const hourMatch = dueTime.match(/(\d{1,2})/);
        if (hourMatch) {
          let hr = parseInt(hourMatch[1], 10);
          if (dueTime.toLowerCase().includes('pm') && hr < 12) hr += 12;
          if (dueTime.toLowerCase().includes('am') && hr === 12) hr = 0;
          const formattedHr = String(hr).padStart(2, '0') + ':00';
          if (map[formattedHr]) {
            slotKey = formattedHr;
          }
        }
      }

      if (slotKey) {
        map[slotKey].push(t);
      } else {
        unslotted.push(t);
      }
    });

    return { slotted: map, unslotted };
  }, [dayTasks, timeSlots]);

  return (
    <div className="space-y-6">
      {/* 1. Header & Date Navigator */}
      <div className="bg-white rounded-2xl border border-slate-200 p-5 sm:p-6 shadow-xs">
        <div className="flex flex-col md:flex-row md:items-center justify-between gap-4">
          <div>
            <div className="flex items-center gap-2 text-indigo-600 font-semibold text-sm mb-1">
              <CalendarDays className="w-4 h-4" />
              <span>Interactive Time Planner</span>
              {isToday && (
                <span className="px-2 py-0.5 bg-indigo-100 text-indigo-700 text-xs rounded-full font-bold">
                  Today
                </span>
              )}
            </div>
            <h1 className="text-2xl font-bold text-slate-900 tracking-tight">
              {formattedSelectedDate}
            </h1>
            <p className="text-xs sm:text-sm text-slate-500 mt-0.5">
              Time-block your day, prevent decision fatigue, and accomplish high-leverage goals.
            </p>
          </div>

          {/* Controls: Prev / Next / Today / Add */}
          <div className="flex flex-wrap items-center gap-2">
            <div className="flex items-center bg-slate-100 p-1 rounded-xl border border-slate-200">
              <button
                type="button"
                onClick={() => shiftDate(-1)}
                className="p-1.5 text-slate-600 hover:text-slate-900 hover:bg-white rounded-lg transition-colors"
                title="Previous Day"
              >
                <ChevronLeft className="w-4 h-4" />
              </button>
              <button
                type="button"
                onClick={() => setSelectedDate(todayStr)}
                className={`px-3 py-1 text-xs font-semibold rounded-lg transition-colors ${
                  isToday ? 'bg-white text-indigo-700 shadow-xs' : 'text-slate-600 hover:bg-white'
                }`}
              >
                Today
              </button>
              <button
                type="button"
                onClick={() => shiftDate(1)}
                className="p-1.5 text-slate-600 hover:text-slate-900 hover:bg-white rounded-lg transition-colors"
                title="Next Day"
              >
                <ChevronRight className="w-4 h-4" />
              </button>
            </div>

            <input
              type="date"
              value={selectedDate}
              onChange={(e) => e.target.value && setSelectedDate(e.target.value)}
              className="px-3 py-1.5 bg-white border border-slate-200 rounded-xl text-xs font-medium text-slate-700 focus:outline-hidden focus:ring-2 focus:ring-indigo-500"
            />

            <button
              type="button"
              onClick={() => onOpenAddTask({ dueDate: selectedDate })}
              className="flex items-center gap-1.5 px-3.5 py-2 bg-indigo-600 hover:bg-indigo-700 text-white rounded-xl text-xs font-semibold shadow-xs transition-colors"
            >
              <Plus className="w-4 h-4" />
              <span>Schedule Task</span>
            </button>
          </div>
        </div>

        {/* 2. Week Strip Day Picker */}
        <div className="grid grid-cols-7 gap-2 mt-5 pt-5 border-t border-slate-100">
          {weekStrip.map((item) => (
            <button
              key={item.iso}
              type="button"
              onClick={() => setSelectedDate(item.iso)}
              className={`flex flex-col items-center py-2.5 px-1 rounded-xl transition-all ${
                item.isCurrent
                  ? 'bg-indigo-600 text-white font-bold shadow-md shadow-indigo-200 scale-102'
                  : item.isRealToday
                  ? 'bg-indigo-50 border border-indigo-200 text-indigo-700'
                  : 'bg-slate-50 hover:bg-slate-100 text-slate-700 border border-slate-100'
              }`}
            >
              <span className={`text-[11px] uppercase tracking-wider ${item.isCurrent ? 'text-indigo-100' : 'text-slate-400'}`}>
                {item.dayName}
              </span>
              <span className="text-base font-bold my-0.5">{item.dayNum}</span>
              <div className="flex items-center gap-1 mt-1">
                {item.taskCount > 0 ? (
                  <span
                    className={`inline-block w-2 h-2 rounded-full ${
                      item.isCurrent ? 'bg-amber-300' : 'bg-indigo-500'
                    }`}
                  />
                ) : (
                  <span className="inline-block w-2 h-2 opacity-0" />
                )}
              </div>
            </button>
          ))}
        </div>
      </div>

      {/* 3. Daily Stats Bar */}
      <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 sm:gap-4">
        <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-xs">
          <p className="text-xs text-slate-400 font-semibold uppercase">Scheduled Tasks</p>
          <p className="text-2xl font-bold text-slate-800 mt-1">{dayStats.total}</p>
        </div>
        <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-xs">
          <p className="text-xs text-slate-400 font-semibold uppercase">Completed</p>
          <p className="text-2xl font-bold text-emerald-600 mt-1">{dayStats.completed}</p>
        </div>
        <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-xs">
          <p className="text-xs text-slate-400 font-semibold uppercase">Time Budget</p>
          <p className="text-2xl font-bold text-indigo-600 mt-1">
            {(dayStats.totalMinutes / 60).toFixed(1)}{' '}
            <span className="text-xs font-normal text-slate-400">hours</span>
          </p>
        </div>
        <div className="bg-white p-4 rounded-xl border border-slate-200 shadow-xs">
          <p className="text-xs text-slate-400 font-semibold uppercase">Progress</p>
          <div className="flex items-center gap-2 mt-1">
            <p className="text-2xl font-bold text-slate-800">{dayStats.completedPercentage}%</p>
            <div className="grow bg-slate-100 h-2 rounded-full overflow-hidden">
              <div
                className="bg-indigo-600 h-full rounded-full transition-all duration-300"
                style={{ width: `${dayStats.completedPercentage}%` }}
              />
            </div>
          </div>
        </div>
      </div>

      {/* 4. Main Planning Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        {/* Left Column: Hourly Time Blocking Timeline (8 cols) */}
        <div className="lg:col-span-8 bg-white rounded-2xl border border-slate-200 p-5 shadow-xs space-y-4">
          <div className="flex items-center justify-between pb-3 border-b border-slate-100">
            <div className="flex items-center gap-2">
              <Clock className="w-5 h-5 text-indigo-600" />
              <h3 className="font-bold text-slate-800 text-base">Hourly Time Blocks</h3>
            </div>
            <span className="text-xs text-slate-400">Click any hour slot to schedule</span>
          </div>

          <div className="space-y-2">
            {timeSlots.map((slot) => {
              const slottedTasks = tasksBySlot.slotted[slot] || [];
              const isOccupied = slottedTasks.length > 0;

              return (
                <div
                  key={slot}
                  className={`flex items-start gap-4 p-3 rounded-xl border transition-all ${
                    isOccupied
                      ? 'bg-slate-50/70 border-slate-200'
                      : 'bg-white hover:bg-slate-50/50 border-slate-100 hover:border-slate-200'
                  }`}
                >
                  {/* Slot Label */}
                  <div className="w-16 shrink-0 text-xs font-bold text-slate-500 pt-1 tracking-tight">
                    {slot}
                  </div>

                  {/* Slot Content */}
                  <div className="grow min-w-0">
                    {isOccupied ? (
                      <div className="space-y-2">
                        {slottedTasks.map((task) => {
                          const isDone = task.status === 'COMPLETED';

                          return (
                            <div
                              key={task.id}
                              className={`p-3 rounded-lg border flex items-center justify-between gap-3 transition-colors ${
                                isDone
                                  ? 'bg-emerald-50/50 border-emerald-200/60'
                                  : 'bg-white border-slate-200 shadow-xs'
                              }`}
                            >
                              <div className="flex items-center gap-3 min-w-0">
                                <button
                                  type="button"
                                  onClick={() => onToggleTaskStatus(task.id)}
                                  className={`p-1 rounded-full shrink-0 transition-colors ${
                                    isDone
                                      ? 'text-emerald-600 hover:text-emerald-700'
                                      : 'text-slate-300 hover:text-indigo-600'
                                  }`}
                                  title={isDone ? 'Mark incomplete' : 'Mark completed'}
                                >
                                  {isDone ? (
                                    <CheckCircle2 className="w-5 h-5 fill-emerald-100 text-emerald-600" />
                                  ) : (
                                    <Circle className="w-5 h-5" />
                                  )}
                                </button>
                                <div className="min-w-0">
                                  <p
                                    className={`text-sm font-semibold truncate ${
                                      isDone ? 'line-through text-slate-400' : 'text-slate-800'
                                    }`}
                                  >
                                    {task.title}
                                  </p>
                                  <div className="flex items-center gap-2 mt-0.5">
                                    <span className="text-[11px] text-slate-400">
                                      {task.dueTime || task.due_time || slot}
                                    </span>
                                    <span className="text-[11px] text-slate-300">•</span>
                                    <span className="text-[11px] text-slate-500">
                                      {task.estimatedMinutes || task.estimated_minutes || 30} mins
                                    </span>
                                    {task.goalTitle && (
                                      <>
                                        <span className="text-[11px] text-slate-300">•</span>
                                        <span className="text-[11px] text-indigo-600 truncate max-w-[120px]">
                                          🎯 {task.goalTitle}
                                        </span>
                                      </>
                                    )}
                                  </div>
                                </div>
                              </div>

                              {/* Actions */}
                              <div className="flex items-center gap-1 shrink-0">
                                <PriorityBadge priority={task.priority} />
                                <button
                                  type="button"
                                  onClick={() => onEditTask(task)}
                                  className="p-1.5 text-slate-400 hover:text-indigo-600 rounded-md hover:bg-slate-100 transition-colors"
                                  title="Edit Task"
                                >
                                  <Edit2 className="w-3.5 h-3.5" />
                                </button>
                                <button
                                  type="button"
                                  onClick={() => onDeleteTask(task.id)}
                                  className="p-1.5 text-slate-400 hover:text-rose-600 rounded-md hover:bg-slate-100 transition-colors"
                                  title="Delete Task"
                                >
                                  <Trash2 className="w-3.5 h-3.5" />
                                </button>
                              </div>
                            </div>
                          );
                        })}
                      </div>
                    ) : (
                      <button
                        type="button"
                        onClick={() =>
                          onOpenAddTask({
                            dueDate: selectedDate,
                            dueTime: slot,
                          })
                        }
                        className="w-full py-1.5 text-left text-xs text-slate-400 hover:text-indigo-600 flex items-center gap-1.5 group transition-colors"
                      >
                        <Plus className="w-3.5 h-3.5 group-hover:scale-110 transition-transform" />
                        <span>Empty block — Click to plan {slot}</span>
                      </button>
                    )}
                  </div>
                </div>
              );
            })}
          </div>

          {/* Unslotted tasks for the day */}
          {tasksBySlot.unslotted.length > 0 && (
            <div className="pt-4 border-t border-slate-100">
              <h4 className="text-xs font-bold text-slate-600 uppercase tracking-wider mb-2 flex items-center gap-1.5">
                <ListTodo className="w-4 h-4 text-amber-500" />
                <span>Other Tasks for {formattedSelectedDate} (No Specific Hour)</span>
              </h4>
              <div className="space-y-2">
                {tasksBySlot.unslotted.map((task) => (
                  <div
                    key={task.id}
                    className="p-3 bg-slate-50 border border-slate-200 rounded-lg flex items-center justify-between"
                  >
                    <div className="flex items-center gap-2">
                      <button
                        type="button"
                        onClick={() => onToggleTaskStatus(task.id)}
                        className="text-slate-400 hover:text-indigo-600"
                      >
                        {task.status === 'COMPLETED' ? (
                          <CheckCircle2 className="w-5 h-5 text-emerald-600" />
                        ) : (
                          <Circle className="w-5 h-5" />
                        )}
                      </button>
                      <span className={`text-sm ${task.status === 'COMPLETED' ? 'line-through text-slate-400' : 'text-slate-800'}`}>
                        {task.title}
                      </span>
                    </div>
                    <div className="flex items-center gap-2">
                      <PriorityBadge priority={task.priority} />
                      <button
                        type="button"
                        onClick={() => onEditTask(task)}
                        className="p-1 text-slate-400 hover:text-indigo-600"
                      >
                        <Edit2 className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          )}
        </div>

        {/* Right Column: Unscheduled Backlog & Day Advice (4 cols) */}
        <div className="lg:col-span-4 space-y-6">
          {/* Quick Backlog Drawer */}
          <div className="bg-white rounded-2xl border border-slate-200 p-5 shadow-xs">
            <div className="flex items-center justify-between pb-3 border-b border-slate-100 mb-3">
              <div className="flex items-center gap-2">
                <Layers className="w-5 h-5 text-indigo-600" />
                <h3 className="font-bold text-slate-800 text-sm">Task Backlog</h3>
              </div>
              <span className="text-xs px-2 py-0.5 bg-slate-100 text-slate-600 rounded-full font-bold">
                {unscheduledTasks.length}
              </span>
            </div>
            <p className="text-xs text-slate-500 mb-4 leading-relaxed">
              Unscheduled or backlog tasks. Click the arrow to assign one to {isToday ? 'Today' : formattedSelectedDate}.
            </p>

            {unscheduledTasks.length === 0 ? (
              <div className="p-4 bg-slate-50 border border-dashed border-slate-200 rounded-xl text-center text-xs text-slate-400">
                All caught up! No floating backlog tasks.
              </div>
            ) : (
              <div className="space-y-2 max-h-80 overflow-y-auto pr-1">
                {unscheduledTasks.map((t) => (
                  <div
                    key={t.id}
                    className="p-2.5 bg-slate-50 hover:bg-slate-100/70 border border-slate-200 rounded-xl flex items-center justify-between gap-2 transition-colors"
                  >
                    <div className="min-w-0">
                      <p className="text-xs font-semibold text-slate-800 truncate">{t.title}</p>
                      <span className="text-[10px] text-slate-400">{t.category || 'General'}</span>
                    </div>
                    <button
                      type="button"
                      onClick={() =>
                        onEditTask({
                          ...t,
                          dueDate: selectedDate,
                          dueTime: '09:00',
                        })
                      }
                      className="p-1.5 bg-indigo-50 hover:bg-indigo-600 text-indigo-600 hover:text-white rounded-lg transition-colors shrink-0"
                      title="Schedule to selected date"
                    >
                      <ArrowRight className="w-3.5 h-3.5" />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* Time Management Best Practices */}
          <div className="bg-gradient-to-br from-indigo-50 to-violet-50 rounded-2xl border border-indigo-100 p-5">
            <div className="flex items-center gap-2 text-indigo-700 font-bold text-sm mb-2">
              <Sparkles className="w-4 h-4 text-indigo-600" />
              <span>Time-Blocking Best Practice</span>
            </div>
            <p className="text-xs text-indigo-900/80 leading-relaxed space-y-1">
              Deep work blocks of <strong>60 to 90 minutes</strong> followed by a 15-minute rest
              maximize cognitive stamina. Avoid booking more than 5 hours of intensive deep work per day.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}
