import React from 'react';
import { WelcomeBanner } from '../components/dashboard/WelcomeBanner';
import { MetricCards } from '../components/dashboard/MetricCard';
import { TaskList } from '../components/dashboard/TaskList';
import { HabitList } from '../components/dashboard/HabitList';
import { WeeklyOverview } from '../components/dashboard/WeeklyOverview';

export function TodayDashboard({
  user = null,
  tasks = [],
  habits = [],
  weeklyStats = [],
  summary = null,
  onToggleTaskStatus,
  onEditTask,
  onDeleteTask,
  onToggleHabit,
  onOpenAddTask,
  onQuickAddTask,
  onOpenHabitsTab,
}) {
  const displayName = user?.fullName || user?.name || user?.username || 'Meng Theth';

  // Use authoritative backend summary if available, else derive from current tasks state
  const totalTasks = summary ? summary.totalTasks : tasks.length;
  const completedTasks = summary
    ? summary.completedTasks
    : tasks.filter((t) => t.status === 'COMPLETED').length;
  const pendingTasks = summary ? summary.pendingTasks : totalTasks - completedTasks;
  const overdueTasks = summary
    ? summary.overdueTasks
    : tasks.filter((t) => t.priority === 'URGENT' && t.status !== 'COMPLETED').length;

  return (
    <div className="space-y-6">
      {/* 1. Welcome Greeting & Timezone Date Banner */}
      <WelcomeBanner
        userName={displayName}
        completedCount={completedTasks}
        totalCount={totalTasks}
      />

      {/* 2. Key Metrics Summary Grid */}
      <MetricCards
        total={totalTasks}
        completed={completedTasks}
        pending={pendingTasks}
        overdue={overdueTasks}
      />

      {/* 3. Main Dashboard Content Grid */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
        {/* Left Column: Today's Tasks (8 cols on lg) */}
        <div className="lg:col-span-8 space-y-6">
          <TaskList
            tasks={tasks}
            onToggleStatus={onToggleTaskStatus}
            onEditTask={onEditTask}
            onDeleteTask={onDeleteTask}
            onOpenAddTask={onOpenAddTask}
            onQuickAdd={onQuickAddTask}
          />
        </div>

        {/* Right Column: Daily Habits & Weekly Overview (4 cols on lg) */}
        <div className="lg:col-span-4 space-y-6">
          <HabitList
            habits={habits}
            onToggleHabit={onToggleHabit}
            onOpenHabitsTab={onOpenHabitsTab}
          />
          <WeeklyOverview weeklyStats={weeklyStats} />
        </div>
      </div>
    </div>
  );
}
