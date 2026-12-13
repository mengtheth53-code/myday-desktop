import React, { useState, useEffect, useCallback, useMemo } from 'react';
import { Shell } from './components/layout/Shell';
import { TodayDashboard } from './pages/TodayDashboard';
import { PlannerPage } from './pages/PlannerPage';
import { AllTasksPage } from './pages/AllTasksPage';
import { HabitsPage } from './pages/HabitsPage';
import { GoalsPage } from './pages/GoalsPage';
import { ProgressPage } from './pages/ProgressPage';
import { SettingsPage } from './pages/SettingsPage';
import { MyJobPage } from './pages/MyJobPage';
import { SocialHubPage } from './pages/SocialHubPage';
import { TaskModal } from './components/dashboard/TaskModal';
import { AuthModal } from './components/auth/AuthModal';
import { taskService } from './services/taskService';
import { categoryService } from './services/categoryService';
import { habitService } from './services/habitService';
import { goalService } from './services/goalService';
import { jobLeadService } from './services/jobLeadService';
import { authService, DEFAULT_USER } from './services/authService';
import { storageService } from './services/storageService';
import { INITIAL_CATEGORIES } from './data/mockData';
import { Toast } from './components/common/Toast';
import { Construction, Loader2 } from 'lucide-react';

export default function App() {
  const [activeTab, setActiveTab] = useState('today');
  const [currentUser, setCurrentUser] = useState(() => authService.getUser() || DEFAULT_USER);
  const [tasks, setTasks] = useState([]);
  const [habits, setHabits] = useState(() => storageService.getHabits());
  const [goals, setGoals] = useState([]);
  const [jobLeads, setJobLeads] = useState(() => jobLeadService.getAll());
  const [categories, setCategories] = useState(INITIAL_CATEGORIES);
  const [dashboardSummary, setDashboardSummary] = useState(null);
  const [isLoadingTasks, setIsLoadingTasks] = useState(true);
  const [isBackendConnected, setIsBackendConnected] = useState(false);
  const [toast, setToast] = useState(null);

  const showToast = useCallback((message, type = 'success', action = null) => {
    setToast({ message, type, action });
  }, []);

  // Modal State
  const [isTaskModalOpen, setIsTaskModalOpen] = useState(false);
  const [isAuthModalOpen, setIsAuthModalOpen] = useState(false);
  const [editingTask, setEditingTask] = useState(null);

  // Load tasks, categories, habits, goals and summary on mount
  const loadInitialData = useCallback(async () => {
    setIsLoadingTasks(true);

    // 1. Fetch tasks
    const { isLive, data: loadedTasks } = await taskService.getAll();
    setIsBackendConnected(isLive);
    setTasks(loadedTasks);

    // 2. Fetch categories
    const catRes = await categoryService.getAll();
    if (catRes.data && catRes.data.length > 0) {
      setCategories(catRes.data);
    }

    // 3. Fetch habits from backend
    const habitRes = await habitService.getAll();
    if (habitRes.data && habitRes.data.length > 0) {
      setHabits(habitRes.data);
    }

    // 4. Fetch goals from backend
    const goalRes = await goalService.getAll();
    if (goalRes.data && goalRes.data.length > 0) {
      setGoals(goalRes.data);
    }

    // 5. Fetch summary if backend is live
    if (isLive) {
      const summaryRes = await taskService.getDashboardSummary();
      if (summaryRes.isLive && summaryRes.data) {
        setDashboardSummary(summaryRes.data);
      }
    }

    setIsLoadingTasks(false);
  }, []);

  useEffect(() => {
    authService.autoLoginDefaultUser().finally(() => {
      setCurrentUser(authService.getUser() || DEFAULT_USER);
      loadInitialData();
    });
  }, [loadInitialData]);

  // Sync habits locally
  useEffect(() => {
    storageService.saveHabits(habits);
  }, [habits]);

  // Refresh summary and goals after mutations
  const refreshSummary = async () => {
    if (isBackendConnected) {
      const summaryRes = await taskService.getDashboardSummary();
      if (summaryRes.isLive && summaryRes.data) {
        setDashboardSummary(summaryRes.data);
      }
      const goalRes = await goalService.getAll();
      if (goalRes.data && goalRes.data.length > 0) {
        setGoals(goalRes.data);
      }
    }
  };

  // Handle toggling task status (TODO <-> COMPLETED)
  const handleToggleTaskStatus = async (taskId) => {
    const targetTask = tasks.find((t) => t.id === taskId);
    if (!targetTask) return;

    const nextStatus = targetTask.status === 'COMPLETED' ? 'TODO' : 'COMPLETED';

    // Optimistic UI update
    setTasks((prev) =>
      prev.map((t) => {
        if (t.id === taskId) {
          return {
            ...t,
            status: nextStatus,
            completedAt: nextStatus === 'COMPLETED' ? new Date().toISOString() : null,
          };
        }
        return t;
      })
    );

    showToast(
      nextStatus === 'COMPLETED' ? 'Task marked as completed! 🎯' : 'Task moved to To Do.',
      'success'
    );

    // Network call
    const res = await taskService.updateStatus(taskId, nextStatus);
    if (res.isLive && res.data) {
      setTasks((prev) => prev.map((t) => (t.id === taskId ? res.data : t)));
    } else {
      storageService.saveTasks(
        tasks.map((t) => (t.id === taskId ? { ...t, status: nextStatus } : t))
      );
    }
    await refreshSummary();
  };

  // Open modal in Create mode
  const handleOpenCreateModal = () => {
    setEditingTask(null);
    setIsTaskModalOpen(true);
  };

  // Open modal in Edit mode
  const handleOpenEditModal = (task) => {
    setEditingTask(task);
    setIsTaskModalOpen(true);
  };

  // 1-Step Fast Quick Add with Smart Defaults
  const handleQuickAddTask = async (title) => {
    const payload = {
      id: `task-${Date.now()}`,
      title: title.trim(),
      description: '',
      category: 'Personal',
      priority: 'MEDIUM',
      status: 'TODO',
      dueDate: new Date().toISOString().split('T')[0],
      dueTime: '11:00 AM',
      estimatedMinutes: 45,
      goalId: null,
      goalTitle: null,
    };
    await handleSaveTask(payload);
  };

  // Save Task (Handles both Create and Edit)
  const handleSaveTask = async (taskPayload) => {
    if (editingTask) {
      // Edit existing task
      setTasks((prev) =>
        prev.map((t) => (t.id === taskPayload.id ? taskPayload : t))
      );

      const res = await taskService.update(taskPayload.id, taskPayload);
      if (res.isLive && res.data) {
        setTasks((prev) =>
          prev.map((t) => (t.id === taskPayload.id ? res.data : t))
        );
      }
      showToast('Task updated successfully! ✨', 'success');
    } else {
      // Create new task
      const res = await taskService.create(taskPayload);
      if (res.isLive && res.data) {
        setTasks((prev) => [res.data, ...prev]);
      } else {
        const offlineTask = { ...taskPayload, id: `task-${Date.now()}` };
        setTasks((prev) => [offlineTask, ...prev]);
        storageService.saveTasks([offlineTask, ...tasks]);
      }
      showToast('Task created successfully! ✅', 'success');
    }
    await refreshSummary();
  };

  // Delete Task
  const handleDeleteTask = async (taskId) => {
    setTasks((prev) => prev.filter((t) => t.id !== taskId));
    await taskService.delete(taskId);
    showToast('Task deleted.', 'info');
    await refreshSummary();
  };

  // Toggle habit completion (Synchronized with Spring Boot backend)
  const handleToggleHabit = async (habitId) => {
    const targetHabit = habits.find((h) => h.id === habitId);
    if (!targetHabit) return;

    const isDone = Boolean(targetHabit.completedToday || targetHabit.completed);
    const currentStreak = targetHabit.currentStreak ?? targetHabit.streak ?? 0;
    const longestStreak = targetHabit.longestStreak ?? currentStreak;

    // Optimistic UI update
    setHabits((prevHabits) =>
      prevHabits.map((h) => {
        if (h.id === habitId) {
          const nextDone = !isDone;
          const nextStreak = nextDone ? currentStreak + 1 : Math.max(0, currentStreak - 1);
          return {
            ...h,
            completedToday: nextDone,
            completed: nextDone,
            currentStreak: nextStreak,
            longestStreak: Math.max(longestStreak, nextStreak),
          };
        }
        return h;
      })
    );

    showToast(
      !isDone ? 'Habit completed! Streak increased 🔥' : 'Habit check-in undone.',
      'success'
    );

    // Call backend API
    const res = await habitService.toggleToday(habitId, isDone);
    if (res.isLive && res.data) {
      setHabits((prevHabits) =>
        prevHabits.map((h) => (h.id === habitId ? res.data : h))
      );
    } else {
      storageService.saveHabits(
        habits.map((h) =>
          h.id === habitId
            ? { ...h, completedToday: !isDone, completed: !isDone }
            : h
        )
      );
    }
  };

  // Create habit
  const handleCreateHabit = async (habitPayload) => {
    const res = await habitService.create(habitPayload);
    if (res.isLive && res.data) {
      setHabits((prev) => [res.data, ...prev]);
    } else {
      const offlineHabit = {
        ...habitPayload,
        id: Date.now(),
        currentStreak: 0,
        longestStreak: 0,
        completedToday: false,
        completionDates: [],
      };
      setHabits((prev) => [offlineHabit, ...prev]);
      storageService.saveHabits([offlineHabit, ...habits]);
    }
    showToast("Habit created! Let's build the streak 🚀", 'success');
  };

  // Delete habit
  const handleDeleteHabit = async (habitId) => {
    setHabits((prev) => prev.filter((h) => h.id !== habitId));
    await habitService.delete(habitId);
    storageService.saveHabits(habits.filter((h) => h.id !== habitId));
    showToast('Habit deleted.', 'info');
  };

  // Goal handlers
  const handleCreateGoal = async (goalPayload) => {
    const res = await goalService.create(goalPayload);
    if (res.isLive && res.data) {
      setGoals((prev) => [res.data, ...prev]);
    } else {
      const offlineGoal = {
        ...goalPayload,
        id: Date.now(),
        totalTasks: 0,
        completedTasks: 0,
        progressPercentage: 0,
      };
      setGoals((prev) => [offlineGoal, ...prev]);
    }
    showToast('Goal created! Reach for the stars ⭐', 'success');
  };

  const handleUpdateGoal = async (goalId, goalPayload) => {
    const res = await goalService.update(goalId, goalPayload);
    if (res.isLive && res.data) {
      setGoals((prev) => prev.map((g) => (g.id === goalId ? res.data : g)));
    } else {
      setGoals((prev) =>
        prev.map((g) => (g.id === goalId ? { ...g, ...goalPayload } : g))
      );
    }
    showToast('Goal updated successfully! 🚀', 'success');
  };

  const handleUpdateGoalStatus = async (goalId, newStatus) => {
    // Optimistic UI update
    setGoals((prev) =>
      prev.map((g) => {
        if (g.id === goalId) {
          return {
            ...g,
            status: newStatus,
            progressPercentage: newStatus === 'COMPLETED' ? 100 : g.progressPercentage,
          };
        }
        return g;
      })
    );

    showToast(
      newStatus === 'COMPLETED' ? 'Goal achieved! Congratulations! 🏆' : 'Goal status updated.',
      'success'
    );

    const res = await goalService.updateStatus(goalId, newStatus);
    if (res.isLive && res.data) {
      setGoals((prev) => prev.map((g) => (g.id === goalId ? res.data : g)));
    }
  };

  const handleDeleteGoal = async (goalId) => {
    setGoals((prev) => prev.filter((g) => g.id !== goalId));
    await goalService.delete(goalId);
    showToast('Goal deleted.', 'info');
  };

  // My Job (ABA SBL Pipeline) handlers
  const handleCreateJobLead = (payload) => {
    const created = jobLeadService.create(payload);
    setJobLeads(jobLeadService.getAll());
    showToast(`Lead ${created.lead_code} saved!`, 'success');
  };

  const handleUpdateJobLead = (id, payload) => {
    const updated = jobLeadService.update(id, payload);
    setJobLeads(jobLeadService.getAll());
    showToast(`Lead ${updated?.lead_code || ''} updated!`, 'success');
  };

  const handleDeleteJobLead = (id) => {
    jobLeadService.delete(id);
    setJobLeads(jobLeadService.getAll());
    showToast('Lead removed.', 'info');
  };

  const handleCreateSampleJobLead = () => {
    const sample = jobLeadService.createSampleLead();
    setJobLeads(jobLeadService.getAll());
    showToast(`Sample ABA lead ${sample.lead_code} loaded!`, 'success');
  };

  const completedCount = tasks.filter((t) => t.status === 'COMPLETED').length;

  // Calculate real weekly statistics dynamically from current user's live tasks
  const dynamicWeeklyStats = useMemo(() => {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const today = new Date();
    const currentDayIdx = (today.getDay() + 6) % 7; // 0 for Mon, 6 for Sun

    return days.map((day, idx) => {
      const diff = idx - currentDayIdx;
      const d = new Date(today);
      d.setDate(today.getDate() + diff);
      const dateStr = d.toISOString().split('T')[0];

      const dayTasks = tasks.filter((t) => {
        const dueDate = t.dueDate || t.due_date;
        return dueDate && String(dueDate).startsWith(dateStr);
      });

      const total = dayTasks.length;
      const completed = dayTasks.filter((t) => ['COMPLETED', 'DONE'].includes(String(t.status).toUpperCase())).length;
      const pct = total > 0 ? Math.round((completed / total) * 100) : 0;

      return {
        day,
        total,
        completed,
        pct,
        isToday: idx === currentDayIdx,
      };
    });
  }, [tasks]);

  return (
    <Shell
      activeTab={activeTab}
      onSelectTab={setActiveTab}
      onOpenAddTask={handleOpenCreateModal}
      onOpenAuth={() => setIsAuthModalOpen(true)}
      currentUser={currentUser}
      completedCount={completedCount}
      totalCount={tasks.length}
      habitsCount={habits.length}
      goalsCount={goals.length}
      jobLeadsCount={jobLeads.length}
      isBackendConnected={isBackendConnected}
    >
      {isLoadingTasks ? (
        <div className="flex flex-col items-center justify-center min-h-[50vh] gap-3">
          <Loader2 className="w-8 h-8 text-indigo-600 animate-spin" />
          <p className="text-sm font-medium text-slate-500">
            Connecting to MyDay API...
          </p>
        </div>
      ) : (
        <>
          {/* 1. Today Dashboard View */}
          {activeTab === 'today' && (
            <TodayDashboard
              user={currentUser}
              tasks={tasks}
              habits={habits}
              weeklyStats={dynamicWeeklyStats}
              summary={dashboardSummary}
              onToggleTaskStatus={handleToggleTaskStatus}
              onEditTask={handleOpenEditModal}
              onDeleteTask={handleDeleteTask}
              onToggleHabit={handleToggleHabit}
              onOpenAddTask={handleOpenCreateModal}
              onQuickAddTask={handleQuickAddTask}
              onOpenHabitsTab={() => setActiveTab('habits')}
            />
          )}

          {/* 2. Planner Page View (Interactive Time Blocking & Daily Schedule) */}
          {activeTab === 'planner' && (
            <PlannerPage
              tasks={tasks}
              categories={categories}
              goals={goals}
              onToggleTaskStatus={handleToggleTaskStatus}
              onEditTask={handleOpenEditModal}
              onDeleteTask={handleDeleteTask}
              onOpenAddTask={handleOpenCreateModal}
            />
          )}

          {/* 3. All Tasks Page View (Multi-filter, Search, Sort & Pagination) */}
          {activeTab === 'tasks' && (
            <AllTasksPage
              tasks={tasks}
              categories={categories}
              onToggleTaskStatus={handleToggleTaskStatus}
              onEditTask={handleOpenEditModal}
              onDeleteTask={handleDeleteTask}
              onOpenAddTask={handleOpenCreateModal}
            />
          )}

          {/* 4. Habits Page View (Streak tracking, daily check-in, 7-day visual history) */}
          {activeTab === 'habits' && (
            <HabitsPage
              habits={habits}
              categories={categories}
              onToggleHabit={handleToggleHabit}
              onCreateHabit={handleCreateHabit}
              onDeleteHabit={handleDeleteHabit}
            />
          )}

          {/* 5. Goals Page View (Long-term objectives, task linking & progress metrics) */}
          {activeTab === 'goals' && (
            <GoalsPage
              goals={goals}
              categories={categories}
              tasks={tasks}
              onCreateGoal={handleCreateGoal}
              onUpdateGoal={handleUpdateGoal}
              onUpdateGoalStatus={handleUpdateGoalStatus}
              onDeleteGoal={handleDeleteGoal}
            />
          )}

          {/* 6. My Job — ABA Small Business Loan Officer Pipeline */}
          {activeTab === 'my-job' && (
            <MyJobPage
              leads={jobLeads}
              onCreateLead={handleCreateJobLead}
              onUpdateLead={handleUpdateJobLead}
              onDeleteLead={handleDeleteJobLead}
              onCreateSample={handleCreateSampleJobLead}
            />
          )}

          {/* 7. Social Hub — YouTube / Facebook / TikTok content management */}
          {activeTab === 'social' && <SocialHubPage showToast={showToast} />}

          {/* 7. Progress & Productivity Analytics View */}
          {activeTab === 'progress' && (
            <ProgressPage
              tasks={tasks}
              habits={habits}
              goals={goals}
              categories={categories}
              summary={dashboardSummary}
            />
          )}

          {/* 7. Settings & Configuration View */}
          {activeTab === 'settings' && (
            <SettingsPage
              user={currentUser}
              onUpdateUser={(updatedUser) => {
                setCurrentUser(updatedUser);
                authService.saveUser(updatedUser);
              }}
              tasks={tasks}
              habits={habits}
              goals={goals}
              jobLeads={jobLeads}
              onRestoreJobLeads={(leads) => {
                jobLeadService.saveAll(leads);
                setJobLeads(jobLeadService.getAll());
              }}
              onOpenAuth={() => setIsAuthModalOpen(true)}
              onResetData={loadInitialData}
            />
          )}
        </>
      )}

      {/* Unified Create & Edit Task Modal */}
      <TaskModal
        isOpen={isTaskModalOpen}
        initialTask={editingTask}
        categories={categories}
        goals={goals}
        onClose={() => {
          setIsTaskModalOpen(false);
          setEditingTask(null);
        }}
        onSave={handleSaveTask}
        onDelete={handleDeleteTask}
      />

      {/* User Authentication & Account Management Modal */}
      <AuthModal
        isOpen={isAuthModalOpen}
        onClose={() => setIsAuthModalOpen(false)}
        onAuthSuccess={(userData) => {
          setCurrentUser(userData);
          loadInitialData();
        }}
      />

      {/* Instant Action Feedback Toast */}
      <Toast toast={toast} onClose={() => setToast(null)} />
    </Shell>
  );
}
