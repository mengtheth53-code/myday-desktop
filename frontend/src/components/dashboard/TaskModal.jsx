import React, { useState, useEffect } from 'react';
import { X, Plus, Edit3, Trash2, Bell, Send } from 'lucide-react';
import { INITIAL_CATEGORIES } from '../../data/mockData';

export function TaskModal({
  isOpen,
  onClose,
  onSave,
  onDelete,
  initialTask = null,
  categories = INITIAL_CATEGORIES,
  goals = [],
}) {
  const isEditMode = Boolean(initialTask);

  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [category, setCategory] = useState('Study');
  const [priority, setPriority] = useState('MEDIUM');
  const [status, setStatus] = useState('TODO');
  const [dueDate, setDueDate] = useState('');
  const [dueTime, setDueTime] = useState('');
  const [estimatedMinutes, setEstimatedMinutes] = useState('45');
  const [goalId, setGoalId] = useState(null);
  const [goalTitle, setGoalTitle] = useState('');
  const [reminderEnabled, setReminderEnabled] = useState(false);
  const [reminderPreset, setReminderPreset] = useState('AT_DEADLINE');
  const [reminderCustomTime, setReminderCustomTime] = useState('');
  const [error, setError] = useState('');
  const [showDeleteConfirm, setShowDeleteConfirm] = useState(false);

  // Sync state whenever modal opens or initialTask changes
  useEffect(() => {
    if (initialTask) {
      setTitle(initialTask.title || '');
      setDescription(initialTask.description || '');
      setCategory(initialTask.category || 'Study');
      setPriority(initialTask.priority || 'MEDIUM');
      setStatus(initialTask.status || 'TODO');
      setDueDate(initialTask.dueDate || new Date().toISOString().split('T')[0]);
      setDueTime(initialTask.dueTime || '');
      setEstimatedMinutes(initialTask.estimatedMinutes ? String(initialTask.estimatedMinutes) : '');
      setGoalId(initialTask.goalId || null);
      setGoalTitle(initialTask.goalTitle || '');
      setReminderEnabled(Boolean(initialTask.reminderEnabled || initialTask.reminder_enabled));
      setReminderPreset(initialTask.reminderPreset || initialTask.reminder_preset || 'AT_DEADLINE');
      setReminderCustomTime(initialTask.reminderTime ? initialTask.reminderTime.slice(0, 16) : '');
    } else {
      // Default new task values with smart defaults (Personal, Today, Medium)
      setTitle('');
      setDescription('');
      setCategory('Personal');
      setPriority('MEDIUM');
      setStatus('TODO');
      setDueDate(new Date().toISOString().split('T')[0]);
      setDueTime('11:00 AM');
      setEstimatedMinutes('45');
      setGoalId(null);
      setGoalTitle('');
      setReminderEnabled(false);
      setReminderPreset('AT_DEADLINE');
      setReminderCustomTime('');
    }
    setError('');
    setShowDeleteConfirm(false);
  }, [initialTask, isOpen, categories]);

  if (!isOpen) return null;

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!title.trim()) {
      setError('Task title is required.');
      return;
    }

    const taskPayload = {
      ...(initialTask || {}),
      id: initialTask?.id || `task-${Date.now()}`,
      title: title.trim(),
      description: description.trim(),
      category,
      priority,
      status,
      dueDate: dueDate || new Date().toISOString().split('T')[0],
      dueTime: dueTime.trim() || null,
      estimatedMinutes: estimatedMinutes ? parseInt(estimatedMinutes, 10) : null,
      goalId: goalId || null,
      goalTitle: goalTitle.trim() || null,
      reminderEnabled,
      reminderPreset,
      reminderTime: reminderPreset === 'CUSTOM' ? reminderCustomTime : null,
      completedAt: status === 'COMPLETED' ? (initialTask?.completedAt || new Date().toISOString()) : null,
      updatedAt: new Date().toISOString(),
      createdAt: initialTask?.createdAt || new Date().toISOString(),
    };

    onSave(taskPayload);
    onClose();
  };

  const handleDelete = () => {
    if (initialTask && onDelete) {
      onDelete(initialTask.id);
      onClose();
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/40 backdrop-blur-xs">
      <div className="bg-white rounded-2xl max-w-lg w-full p-6 shadow-2xl border border-slate-200 animate-in fade-in zoom-in-95 duration-150 max-h-[90vh] overflow-y-auto">
        {/* Header */}
        <div className="flex items-center justify-between pb-3 border-b border-slate-100 mb-4">
          <div className="flex items-center gap-2.5">
            <div className={`p-2 rounded-xl ${isEditMode ? 'bg-amber-50 text-amber-600' : 'bg-indigo-50 text-indigo-600'}`}>
              {isEditMode ? <Edit3 className="w-4 h-4" /> : <Plus className="w-4 h-4 stroke-[2.5]" />}
            </div>
            <div>
              <h3 className="text-base font-bold text-slate-900">
                {isEditMode ? 'Edit Task Details' : 'Create New Task'}
              </h3>
              <p className="text-xs text-slate-500">
                {isEditMode ? 'Modify plan attributes, timeline, and priorities' : 'Add a new action item to your productivity schedule'}
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="text-slate-400 hover:text-slate-600 p-1.5 rounded-lg hover:bg-slate-100 transition-colors"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Delete Confirmation Alert if active */}
        {showDeleteConfirm ? (
          <div className="p-4 rounded-xl bg-rose-50 border border-rose-200 mb-4 space-y-3">
            <p className="text-sm font-semibold text-rose-900">
              Are you sure you want to permanently delete this task?
            </p>
            <p className="text-xs text-rose-700">
              "{title}" will be permanently removed from your schedule.
            </p>
            <div className="flex items-center justify-end gap-2 pt-1">
              <button
                type="button"
                onClick={() => setShowDeleteConfirm(false)}
                className="px-3 py-1.5 text-xs font-semibold text-slate-600 hover:bg-slate-200/60 rounded-lg"
              >
                Cancel
              </button>
              <button
                type="button"
                onClick={handleDelete}
                className="px-3 py-1.5 text-xs font-semibold bg-rose-600 hover:bg-rose-700 text-white rounded-lg shadow-xs"
              >
                Yes, Delete Task
              </button>
            </div>
          </div>
        ) : null}

        <form onSubmit={handleSubmit} className="space-y-4">
          {error && (
            <div className="text-xs text-rose-600 bg-rose-50 border border-rose-200 p-2.5 rounded-lg">
              {error}
            </div>
          )}

          {/* Title */}
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Task Title <span className="text-rose-500">*</span>
            </label>
            <input
              type="text"
              value={title}
              onChange={(e) => {
                setTitle(e.target.value);
                if (error) setError('');
              }}
              placeholder="e.g. Study Java 21 & Spring Boot 3 fundamentals"
              className="w-full px-3.5 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
              autoFocus
            />
          </div>

          {/* Description */}
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Description (Optional)
            </label>
            <textarea
              rows={2}
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              placeholder="Key notes, learning concepts, or steps to accomplish..."
              className="w-full px-3.5 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
            />
          </div>

          {/* Category & Priority Grid */}
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Category
              </label>
              <select
                value={category}
                onChange={(e) => setCategory(e.target.value)}
                className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
              >
                {categories.map((cat) => (
                  <option key={cat.id || cat.name} value={cat.name}>
                    {cat.name}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Priority
              </label>
              <select
                value={priority}
                onChange={(e) => setPriority(e.target.value)}
                className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
              >
                <option value="LOW">Low</option>
                <option value="MEDIUM">Medium</option>
                <option value="HIGH">High</option>
                <option value="URGENT">Urgent</option>
              </select>
            </div>
          </div>

          {/* Status & Due Date */}
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Status
              </label>
              <select
                value={status}
                onChange={(e) => setStatus(e.target.value)}
                className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
              >
                <option value="TODO">To Do</option>
                <option value="IN_PROGRESS">In Progress</option>
                <option value="COMPLETED">Completed</option>
                <option value="CANCELLED">Cancelled</option>
              </select>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Due Date
              </label>
              <input
                type="date"
                value={dueDate}
                onChange={(e) => setDueDate(e.target.value)}
                className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
              />
            </div>
          </div>

          {/* Due Time & Duration */}
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Due Time
              </label>
              <input
                type="text"
                value={dueTime}
                onChange={(e) => setDueTime(e.target.value)}
                placeholder="e.g. 02:30 PM"
                className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 mb-1">
                Est. Duration (mins)
              </label>
              <input
                type="number"
                min="5"
                step="5"
                value={estimatedMinutes}
                onChange={(e) => setEstimatedMinutes(e.target.value)}
                placeholder="45"
                className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
              />
            </div>
          </div>

          {/* Associated Goal */}
          <div>
            <label className="block text-xs font-semibold text-slate-700 mb-1">
              Associated Goal (Optional)
            </label>
            <select
              value={goalId ? String(goalId) : ''}
              onChange={(e) => {
                const selectedId = e.target.value ? Number(e.target.value) : null;
                setGoalId(selectedId);
                const matchingGoal = goals.find((g) => g.id === selectedId);
                setGoalTitle(matchingGoal ? matchingGoal.title : '');
              }}
              className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 bg-white focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
            >
              <option value="">-- No Goal Associated --</option>
              {goals.map((g) => (
                <option key={g.id} value={g.id}>
                  {g.title} ({g.category || 'General'})
                </option>
              ))}
            </select>
          </div>

          {/* Telegram Reminder Section */}
          <div className="p-3.5 bg-slate-50 border border-slate-200 rounded-xl space-y-3">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2">
                <div className="p-1.5 bg-sky-100 text-sky-700 rounded-lg">
                  <Bell className="w-4 h-4" />
                </div>
                <div>
                  <span className="text-xs font-bold text-slate-800 block">Telegram Reminder</span>
                  <span className="text-[11px] text-slate-500">Receive an automatic alert when this task is due</span>
                </div>
              </div>

              <label className="relative inline-flex items-center cursor-pointer">
                <input
                  type="checkbox"
                  checked={reminderEnabled}
                  onChange={(e) => setReminderEnabled(e.target.checked)}
                  className="sr-only peer"
                />
                <div className="w-9 h-5 bg-slate-200 peer-focus:outline-hidden rounded-full peer peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:left-[2px] after:bg-white after:border-slate-300 after:border after:rounded-full after:h-4 after:w-4 after:transition-all peer-checked:bg-indigo-600"></div>
              </label>
            </div>

            {reminderEnabled && (
              <div className="pt-2 border-t border-slate-200/60 space-y-2.5 animate-in fade-in duration-150">
                <div>
                  <label className="block text-[11px] font-semibold text-slate-600 mb-1">
                    When to remind me:
                  </label>
                  <select
                    value={reminderPreset}
                    onChange={(e) => setReminderPreset(e.target.value)}
                    className="w-full px-3 py-1.5 text-xs rounded-lg border border-slate-300 bg-white font-medium text-slate-700"
                  >
                    <option value="AT_DEADLINE">At task deadline</option>
                    <option value="15_MIN_BEFORE">15 minutes before deadline</option>
                    <option value="30_MIN_BEFORE">30 minutes before deadline</option>
                    <option value="60_MIN_BEFORE">1 hour before deadline</option>
                    <option value="CUSTOM">Custom date &amp; time</option>
                  </select>
                </div>

                {reminderPreset === 'CUSTOM' && (
                  <div>
                    <label className="block text-[11px] font-semibold text-slate-600 mb-1">
                      Custom Reminder Time
                    </label>
                    <input
                      type="datetime-local"
                      value={reminderCustomTime}
                      onChange={(e) => setReminderCustomTime(e.target.value)}
                      className="w-full px-3 py-1.5 text-xs rounded-lg border border-slate-300 bg-white text-slate-700 font-medium"
                    />
                  </div>
                )}

                <div className="flex items-center gap-1.5 text-[11px] text-sky-700 bg-sky-50 px-2.5 py-1.5 rounded-lg border border-sky-100">
                  <Send className="w-3 h-3 shrink-0" />
                  <span>Reminder will be delivered to your linked Telegram chat.</span>
                </div>
              </div>
            )}
          </div>

          {/* Action Buttons */}
          <div className="flex items-center justify-between pt-4 border-t border-slate-100">
            {isEditMode ? (
              <button
                type="button"
                onClick={() => setShowDeleteConfirm(true)}
                className="inline-flex items-center gap-1.5 px-3 py-2 text-xs font-semibold text-rose-600 hover:bg-rose-50 rounded-lg transition-colors"
              >
                <Trash2 className="w-3.5 h-3.5" />
                <span>Delete</span>
              </button>
            ) : <div />}

            <div className="flex items-center gap-2">
              <button
                type="button"
                onClick={onClose}
                className="px-4 py-2 text-sm font-medium text-slate-600 hover:text-slate-800 hover:bg-slate-100 rounded-lg transition-colors"
              >
                Cancel
              </button>
              <button
                type="submit"
                className="px-4 py-2 text-sm font-semibold text-white bg-indigo-600 hover:bg-indigo-700 rounded-lg shadow-xs hover:shadow transition-all"
              >
                {isEditMode ? 'Save Changes' : 'Create Task'}
              </button>
            </div>
          </div>
        </form>
      </div>
    </div>
  );
}
