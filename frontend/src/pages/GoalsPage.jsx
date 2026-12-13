import React, { useState } from 'react';
import {
  Target,
  Plus,
  CheckCircle2,
  Calendar,
  Clock,
  Trash2,
  Edit2,
  X,
  ChevronDown,
  ChevronUp,
  ListTodo,
  Check,
  TrendingUp,
  Archive,
} from 'lucide-react';
import { CategoryBadge } from '../components/common/Badge';

export function GoalsPage({
  goals = [],
  categories = [],
  tasks = [],
  onCreateGoal,
  onUpdateGoal,
  onUpdateGoalStatus,
  onDeleteGoal,
}) {
  const [filterStatus, setFilterStatus] = useState('ALL');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingGoal, setEditingGoal] = useState(null);
  const [expandedGoalId, setExpandedGoalId] = useState(null);

  // Form states
  const [title, setTitle] = useState('');
  const [description, setDescription] = useState('');
  const [category, setCategory] = useState('Personal');
  const [startDate, setStartDate] = useState(new Date().toISOString().split('T')[0]);
  const [targetDate, setTargetDate] = useState('');
  const [status, setStatus] = useState('IN_PROGRESS');
  const [targetMetric, setTargetMetric] = useState('');
  const [formError, setFormError] = useState('');

  const handleOpenCreateModal = () => {
    setEditingGoal(null);
    setTitle('');
    setDescription('');
    setCategory(categories[0]?.name || 'Personal');
    setStartDate(new Date().toISOString().split('T')[0]);
    // Default target date to 3 months from now
    const d = new Date();
    d.setMonth(d.getMonth() + 3);
    setTargetDate(d.toISOString().split('T')[0]);
    setStatus('IN_PROGRESS');
    setTargetMetric('');
    setFormError('');
    setIsModalOpen(true);
  };

  const handleOpenEditModal = (goal) => {
    setEditingGoal(goal);
    setTitle(goal.title);
    setDescription(goal.description || '');
    setCategory(goal.category || 'Personal');
    setStartDate(goal.startDate || new Date().toISOString().split('T')[0]);
    setTargetDate(goal.targetDate || '');
    setStatus(goal.status || 'IN_PROGRESS');
    setTargetMetric(goal.targetMetric || '');
    setFormError('');
    setIsModalOpen(true);
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!title.trim()) {
      setFormError('Goal title is required.');
      return;
    }
    if (!targetDate) {
      setFormError('Target date is required.');
      return;
    }
    if (new Date(targetDate) < new Date(startDate)) {
      setFormError('Target date cannot be earlier than start date.');
      return;
    }

    const payload = {
      title: title.trim(),
      description: description.trim() || null,
      category,
      startDate,
      targetDate,
      status,
      targetMetric: targetMetric.trim() || null,
    };

    if (editingGoal) {
      onUpdateGoal(editingGoal.id, payload);
    } else {
      onCreateGoal(payload);
    }

    setIsModalOpen(false);
  };

  // Filtered goals
  const filteredGoals = goals.filter((g) => {
    if (filterStatus === 'ALL') return true;
    return g.status === filterStatus;
  });

  const totalGoals = goals.length;
  const completedGoals = goals.filter((g) => g.status === 'COMPLETED').length;
  const inProgressGoals = goals.filter((g) => g.status === 'IN_PROGRESS').length;
  const avgProgress =
    totalGoals > 0
      ? Math.round(goals.reduce((acc, g) => acc + (g.progressPercentage || 0), 0) / totalGoals)
      : 0;

  const calculateDaysLeft = (targetDateStr) => {
    if (!targetDateStr) return null;
    const target = new Date(targetDateStr);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const diffTime = target - today;
    const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24));
    return diffDays;
  };

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 bg-white p-6 rounded-2xl border border-slate-200 shadow-xs">
        <div>
          <h2 className="text-xl sm:text-2xl font-bold text-slate-900 tracking-tight flex items-center gap-2">
            <span>Personal Goals &amp; Milestones</span>
            <span className="text-xs px-2.5 py-0.5 rounded-full bg-indigo-50 text-indigo-700 font-semibold border border-indigo-200">
              {completedGoals} of {totalGoals} Completed
            </span>
          </h2>
          <p className="text-xs sm:text-sm text-slate-500 mt-0.5">
            Set long-term objectives, align your daily tasks, and measure empirical completion rates
          </p>
        </div>

        <button
          onClick={handleOpenCreateModal}
          className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold shadow-sm transition-all active:scale-98 shrink-0 self-start sm:self-auto"
        >
          <Plus className="w-4 h-4 stroke-[2.5]" />
          <span>New Goal</span>
        </button>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="bg-white p-5 rounded-xl border border-slate-200 shadow-xs flex items-center gap-4">
          <div className="p-3 rounded-xl bg-indigo-50 text-indigo-600">
            <Target className="w-6 h-6" />
          </div>
          <div>
            <span className="text-xs font-semibold text-slate-500 uppercase tracking-wider block">
              In Progress Goals
            </span>
            <span className="text-2xl font-bold text-slate-900">{inProgressGoals}</span>
          </div>
        </div>

        <div className="bg-white p-5 rounded-xl border border-slate-200 shadow-xs flex items-center gap-4">
          <div className="p-3 rounded-xl bg-emerald-50 text-emerald-600">
            <CheckCircle2 className="w-6 h-6" />
          </div>
          <div>
            <span className="text-xs font-semibold text-slate-500 uppercase tracking-wider block">
              Completed Goals
            </span>
            <span className="text-2xl font-bold text-slate-900">{completedGoals}</span>
          </div>
        </div>

        <div className="bg-white p-5 rounded-xl border border-slate-200 shadow-xs flex items-center gap-4">
          <div className="p-3 rounded-xl bg-violet-50 text-violet-600">
            <TrendingUp className="w-6 h-6" />
          </div>
          <div>
            <span className="text-xs font-semibold text-slate-500 uppercase tracking-wider block">
              Overall Progress
            </span>
            <span className="text-2xl font-bold text-slate-900">{avgProgress}%</span>
          </div>
        </div>
      </div>

      {/* Filter Tabs */}
      <div className="flex items-center gap-2 border-b border-slate-200 pb-2 overflow-x-auto">
        {[
          { id: 'ALL', label: 'All Goals' },
          { id: 'IN_PROGRESS', label: 'In Progress' },
          { id: 'COMPLETED', label: 'Completed' },
          { id: 'ARCHIVED', label: 'Archived' },
        ].map((tab) => (
          <button
            key={tab.id}
            onClick={() => setFilterStatus(tab.id)}
            className={`px-3 py-1.5 rounded-lg text-xs font-semibold transition-colors shrink-0 ${
              filterStatus === tab.id
                ? 'bg-indigo-600 text-white'
                : 'text-slate-600 hover:bg-slate-100'
            }`}
          >
            {tab.label}
          </button>
        ))}
      </div>

      {/* Goals List */}
      <div className="space-y-4">
        {filteredGoals.length === 0 ? (
          <div className="bg-white rounded-2xl border border-dashed border-slate-200 p-12 text-center shadow-xs">
            <div className="w-12 h-12 rounded-xl bg-indigo-50 text-indigo-600 flex items-center justify-center mx-auto mb-3 shadow-xs">
              <Target className="w-6 h-6" />
            </div>
            <h3 className="text-base font-bold text-slate-800 mb-1">
              {goals.length === 0 ? 'No goals defined yet' : 'No goals match this filter'}
            </h3>
            <p className="text-xs text-slate-500 max-w-sm mx-auto mb-4">
              {goals.length === 0
                ? 'Define ambitious targets, link daily tasks to them, and watch your milestones progress automatically!'
                : 'Try switching the status filter above to see other goals.'}
            </p>
            <button
              type="button"
              onClick={handleOpenCreateModal}
              className="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-indigo-600 hover:bg-indigo-700 text-white text-xs font-semibold shadow-xs transition-all active:scale-98 cursor-pointer"
            >
              <Plus className="w-4 h-4 stroke-[2.5]" />
              <span>+ Set Your First Goal</span>
            </button>
          </div>
        ) : (
          filteredGoals.map((goal) => {
            const isCompleted = goal.status === 'COMPLETED';
            const isArchived = goal.status === 'ARCHIVED';
            const progress = goal.progressPercentage ?? 0;
            const daysLeft = calculateDaysLeft(goal.targetDate);
            const isExpanded = expandedGoalId === goal.id;

            // Tasks linked to this goal
            const linkedTasks = tasks.filter(
              (t) =>
                t.goalId === goal.id ||
                (t.goalTitle && t.goalTitle.toLowerCase() === goal.title.toLowerCase())
            );

            return (
              <div
                key={goal.id}
                className={`bg-white rounded-2xl border transition-all shadow-xs ${
                  isCompleted
                    ? 'border-emerald-200 bg-emerald-50/10'
                    : isArchived
                    ? 'border-slate-200 opacity-60'
                    : 'border-slate-200 hover:border-slate-300'
                }`}
              >
                <div className="p-5 sm:p-6">
                  {/* Top Bar: Title, Category, Status & Actions */}
                  <div className="flex flex-col sm:flex-row sm:items-start justify-between gap-3">
                    <div className="space-y-1.5 flex-1 min-w-0">
                      <div className="flex items-center gap-2 flex-wrap">
                        <h3
                          className={`text-base sm:text-lg font-bold tracking-tight ${
                            isCompleted ? 'text-slate-600 line-through' : 'text-slate-900'
                          }`}
                        >
                          {goal.title}
                        </h3>
                        {goal.category && <CategoryBadge category={goal.category} />}
                        <span
                          className={`text-[10px] font-bold px-2 py-0.5 rounded-full uppercase tracking-wider ${
                            isCompleted
                              ? 'bg-emerald-100 text-emerald-800'
                              : isArchived
                              ? 'bg-slate-100 text-slate-600'
                              : 'bg-indigo-50 text-indigo-700'
                          }`}
                        >
                          {goal.status?.replace('_', ' ')}
                        </span>
                      </div>

                      {goal.description && (
                        <p className="text-xs sm:text-sm text-slate-500">{goal.description}</p>
                      )}
                    </div>

                    {/* Action buttons */}
                    <div className="flex items-center gap-1.5 shrink-0 self-end sm:self-start">
                      <button
                        type="button"
                        onClick={() =>
                          onUpdateGoalStatus(
                            goal.id,
                            isCompleted ? 'IN_PROGRESS' : 'COMPLETED'
                          )
                        }
                        title={isCompleted ? 'Reopen Goal' : 'Mark Goal Complete'}
                        className={`p-2 rounded-lg border text-xs font-semibold flex items-center gap-1 transition-colors ${
                          isCompleted
                            ? 'bg-emerald-500 text-white border-emerald-500'
                            : 'border-slate-200 hover:border-emerald-500 hover:text-emerald-600 bg-white'
                        }`}
                      >
                        <Check className="w-3.5 h-3.5 stroke-[2.5]" />
                        <span className="hidden sm:inline">
                          {isCompleted ? 'Completed' : 'Done'}
                        </span>
                      </button>

                      <button
                        type="button"
                        onClick={() => handleOpenEditModal(goal)}
                        className="p-2 text-slate-400 hover:text-indigo-600 rounded-lg hover:bg-slate-100 transition-colors"
                        title="Edit Goal"
                      >
                        <Edit2 className="w-4 h-4" />
                      </button>

                      <button
                        type="button"
                        onClick={() => onDeleteGoal(goal.id)}
                        className="p-2 text-slate-400 hover:text-rose-600 rounded-lg hover:bg-rose-50 transition-colors"
                        title="Delete Goal"
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>
                  </div>

                  {/* Progress Bar & Details */}
                  <div className="mt-5 space-y-2">
                    <div className="flex items-center justify-between text-xs">
                      <span className="font-semibold text-slate-700 flex items-center gap-1.5">
                        <TrendingUp className="w-3.5 h-3.5 text-indigo-600" />
                        <span>Calculated Progress</span>
                        <span className="text-slate-400 font-normal">
                          ({goal.completedTasks || 0} of {goal.totalTasks || 0} tasks done)
                        </span>
                      </span>
                      <span className="font-bold text-slate-900">{progress}%</span>
                    </div>

                    <div className="w-full h-2.5 bg-slate-100 rounded-full overflow-hidden">
                      <div
                        className={`h-full transition-all duration-500 rounded-full ${
                          progress === 100
                            ? 'bg-emerald-500'
                            : progress >= 50
                            ? 'bg-indigo-600'
                            : 'bg-amber-500'
                        }`}
                        style={{ width: `${progress}%` }}
                      />
                    </div>
                  </div>

                  {/* Metadata Bar */}
                  <div className="mt-4 pt-4 border-t border-slate-100 flex flex-wrap items-center justify-between gap-3 text-xs text-slate-500">
                    <div className="flex items-center gap-4 flex-wrap">
                      <div className="flex items-center gap-1.5" title="Target Date">
                        <Calendar className="w-3.5 h-3.5 text-slate-400" />
                        <span>Target: {goal.targetDate}</span>
                      </div>

                      {daysLeft !== null && (
                        <div
                          className={`flex items-center gap-1.5 font-medium ${
                            daysLeft < 0
                              ? 'text-rose-600'
                              : daysLeft <= 14
                              ? 'text-amber-600'
                              : 'text-slate-600'
                          }`}
                        >
                          <Clock className="w-3.5 h-3.5" />
                          <span>
                            {daysLeft < 0
                              ? `${Math.abs(daysLeft)}d overdue`
                              : `${daysLeft} days remaining`}
                          </span>
                        </div>
                      )}

                      {goal.targetMetric && (
                        <div className="flex items-center gap-1.5 bg-slate-50 px-2.5 py-1 rounded-md border border-slate-200 text-slate-700 font-medium">
                          <span>🎯 {goal.targetMetric}</span>
                        </div>
                      )}
                    </div>

                    {/* Toggle Linked Tasks */}
                    <button
                      type="button"
                      onClick={() => setExpandedGoalId(isExpanded ? null : goal.id)}
                      className="inline-flex items-center gap-1 text-indigo-600 hover:text-indigo-700 font-semibold text-xs"
                    >
                      <ListTodo className="w-3.5 h-3.5" />
                      <span>
                        {linkedTasks.length} Linked {linkedTasks.length === 1 ? 'Task' : 'Tasks'}
                      </span>
                      {isExpanded ? (
                        <ChevronUp className="w-3.5 h-3.5" />
                      ) : (
                        <ChevronDown className="w-3.5 h-3.5" />
                      )}
                    </button>
                  </div>
                </div>

                {/* Collapsible Linked Tasks Drawer */}
                {isExpanded && (
                  <div className="bg-slate-50/80 border-t border-slate-100 p-4 sm:p-5 rounded-b-2xl space-y-2">
                    <h4 className="text-xs font-bold text-slate-700 uppercase tracking-wider mb-2">
                      Tasks Connected to this Goal
                    </h4>
                    {linkedTasks.length === 0 ? (
                      <p className="text-xs text-slate-400 italic">
                        No tasks currently linked. Edit or create a task and select this goal to connect them.
                      </p>
                    ) : (
                      <div className="space-y-2">
                        {linkedTasks.map((task) => (
                          <div
                            key={task.id}
                            className="flex items-center justify-between p-2.5 bg-white rounded-xl border border-slate-200 text-xs shadow-2xs"
                          >
                            <div className="flex items-center gap-2 min-w-0">
                              <span
                                className={`w-2 h-2 rounded-full shrink-0 ${
                                  task.status === 'COMPLETED' ? 'bg-emerald-500' : 'bg-amber-400'
                                }`}
                              />
                              <span
                                className={`truncate font-medium ${
                                  task.status === 'COMPLETED'
                                    ? 'line-through text-slate-400'
                                    : 'text-slate-800'
                                }`}
                              >
                                {task.title}
                              </span>
                            </div>
                            <span
                              className={`text-[10px] font-semibold px-2 py-0.5 rounded-md ${
                                task.status === 'COMPLETED'
                                  ? 'bg-emerald-50 text-emerald-700'
                                  : 'bg-slate-100 text-slate-600'
                              }`}
                            >
                              {task.status}
                            </span>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>
                )}
              </div>
            );
          })
        )}
      </div>

      {/* Create / Edit Goal Modal */}
      {isModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-900/40 backdrop-blur-xs">
          <div className="bg-white rounded-2xl max-w-lg w-full p-6 shadow-2xl border border-slate-200 animate-in fade-in zoom-in-95 duration-150">
            <div className="flex items-center justify-between pb-3 border-b border-slate-100 mb-4">
              <div className="flex items-center gap-2">
                <div className="p-2 rounded-xl bg-indigo-50 text-indigo-600">
                  <Target className="w-5 h-5" />
                </div>
                <h3 className="text-base font-bold text-slate-900">
                  {editingGoal ? 'Edit Goal' : 'Create New Goal'}
                </h3>
              </div>
              <button
                onClick={() => setIsModalOpen(false)}
                className="text-slate-400 hover:text-slate-600 p-1.5 rounded-lg hover:bg-slate-100"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="space-y-4">
              {formError && (
                <div className="text-xs text-rose-600 bg-rose-50 border border-rose-200 p-2.5 rounded-lg">
                  {formError}
                </div>
              )}

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Goal Title <span className="text-rose-500">*</span>
                </label>
                <input
                  type="text"
                  value={title}
                  onChange={(e) => {
                    setTitle(e.target.value);
                    if (formError) setFormError('');
                  }}
                  placeholder="e.g. Master Java 21 & Spring Boot 3"
                  className="w-full px-3.5 py-2 text-sm rounded-lg border border-slate-300 focus:outline-hidden focus:ring-2 focus:ring-indigo-500/20 focus:border-indigo-500"
                  autoFocus
                />
              </div>

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Description
                </label>
                <textarea
                  rows={2}
                  value={description}
                  onChange={(e) => setDescription(e.target.value)}
                  placeholder="Why this goal matters and what success looks like..."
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
                    Status
                  </label>
                  <select
                    value={status}
                    onChange={(e) => setStatus(e.target.value)}
                    className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300 bg-white"
                  >
                    <option value="NOT_STARTED">Not Started</option>
                    <option value="IN_PROGRESS">In Progress</option>
                    <option value="COMPLETED">Completed</option>
                    <option value="ARCHIVED">Archived</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Start Date
                  </label>
                  <input
                    type="date"
                    value={startDate}
                    onChange={(e) => setStartDate(e.target.value)}
                    className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300"
                  />
                </div>

                <div>
                  <label className="block text-xs font-semibold text-slate-700 mb-1">
                    Target Date <span className="text-rose-500">*</span>
                  </label>
                  <input
                    type="date"
                    value={targetDate}
                    onChange={(e) => setTargetDate(e.target.value)}
                    className="w-full px-3 py-2 text-sm rounded-lg border border-slate-300"
                  />
                </div>
              </div>

              <div>
                <label className="block text-xs font-semibold text-slate-700 mb-1">
                  Target Metric (Optional)
                </label>
                <input
                  type="text"
                  value={targetMetric}
                  onChange={(e) => setTargetMetric(e.target.value)}
                  placeholder="e.g. Complete 5 full-stack apps"
                  className="w-full px-3.5 py-2 text-sm rounded-lg border border-slate-300"
                />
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
                  {editingGoal ? 'Save Changes' : 'Create Goal'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
