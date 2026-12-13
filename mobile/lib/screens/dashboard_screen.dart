import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_snackbar.dart';
import '../core/theme/app_theme.dart';
import '../models/dashboard_stats_model.dart';
import '../models/habit_model.dart';
import '../models/task_model.dart';
import '../services/auth_service.dart';
import '../services/habit_service.dart';
import '../services/task_service.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToTasks;
  final VoidCallback onNavigateToHabits;

  const DashboardScreen({
    super.key,
    required this.onNavigateToTasks,
    required this.onNavigateToHabits,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _taskService = TaskService();
  final _habitService = HabitService();
  final _authService = AuthService();

  DashboardStatsModel _stats = DashboardStatsModel.empty();
  List<TaskModel> _todayTasks = [];
  List<HabitModel> _habits = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.dataVersion.addListener(_onDatabaseRestored);
    _loadDashboardData();
  }

  @override
  void dispose() {
    AppDatabase.instance.dataVersion.removeListener(_onDatabaseRestored);
    super.dispose();
  }

  void _onDatabaseRestored() {
    if (mounted) _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        _taskService.getDashboardSummary(),
        _taskService.getTasks(),
        _habitService.getHabits(activeOnly: true),
      ]);

      if (mounted) {
        setState(() {
          _stats = results[0] as DashboardStatsModel;
          final allTasks = results[1] as List<TaskModel>;
          // Filter tasks due today or pending
          final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
          _todayTasks = allTasks.where((t) => t.dueDate == todayStr || t.status != TaskStatusEnum.completed).take(5).toList();
          _habits = results[2] as List<HabitModel>;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppSnackBar.showError(
          context,
          'Failed to load dashboard: $e',
          onRetry: _loadDashboardData,
        );
      }
    }
  }

  Future<void> _toggleTaskStatus(TaskModel task) async {
    final newStatus = task.isCompleted ? TaskStatusEnum.todo : TaskStatusEnum.completed;
    try {
      final updated = await _taskService.updateTaskStatus(task.id, newStatus);
      setState(() {
        final index = _todayTasks.indexWhere((t) => t.id == task.id);
        if (index != -1) _todayTasks[index] = updated;
      });
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          updated.isCompleted ? 'Task completed! 🎯' : 'Task moved to To Do',
        );
      }
      // Refresh stats
      final updatedStats = await _taskService.getDashboardSummary();
      setState(() => _stats = updatedStats);
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error updating task: $e');
      }
    }
  }

  Future<void> _toggleHabit(HabitModel habit) async {
    try {
      final updated = await _habitService.toggleHabitCompletion(habit.id, habit.completedToday);
      setState(() {
        final index = _habits.indexWhere((h) => h.id == habit.id);
        if (index != -1) _habits[index] = updated;
      });
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          updated.completedToday ? 'Habit completed! Streak increased 🔥' : 'Habit check-in undone',
        );
      }
      final updatedStats = await _taskService.getDashboardSummary();
      setState(() => _stats = updatedStats);
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Error updating habit: $e');
      }
    }
  }

  void _showQuickAddTaskDialog() {
    final titleController = TextEditingController();
    TaskPriorityEnum selectedPriority = TaskPriorityEnum.medium;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Quick Add Task', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Task title',
                  hintText: 'e.g. Read Spring Boot guide',
                ),
                onSubmitted: (_) async {
                  if (titleController.text.trim().isEmpty) return;
                  final newTask = TaskModel(
                    id: 0,
                    title: titleController.text.trim(),
                    category: 'Personal',
                    status: TaskStatusEnum.todo,
                    priority: selectedPriority,
                    dueDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
                  );
                  Navigator.pop(ctx);
                  try {
                    await _taskService.createTask(newTask);
                    if (mounted) {
                      AppSnackBar.showSuccess(context, 'Task created! 🎯');
                    }
                    _loadDashboardData();
                  } catch (e) {
                    if (mounted) {
                      AppSnackBar.showError(context, 'Failed to create task: $e');
                    }
                  }
                },
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text('Priority: ', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                  DropdownButton<TaskPriorityEnum>(
                    value: selectedPriority,
                    underline: const SizedBox(),
                    items: TaskPriorityEnum.values.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Text(p.displayName),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setModalState(() => selectedPriority = val);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  if (titleController.text.trim().isEmpty) return;
                  final newTask = TaskModel(
                    id: 0,
                    title: titleController.text.trim(),
                    category: 'Personal',
                    status: TaskStatusEnum.todo,
                    priority: selectedPriority,
                    dueDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
                  );
                  Navigator.pop(ctx);
                  try {
                    await _taskService.createTask(newTask);
                    if (mounted) {
                      AppSnackBar.showSuccess(context, 'Task created! 🎯');
                    }
                    _loadDashboardData();
                  } catch (e) {
                    if (mounted) {
                      AppSnackBar.showError(context, 'Failed to create task: $e');
                    }
                  }
                },
                child: const Text('Add Task (1-Step)'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final now = DateTime.now();
    final formattedDate = DateFormat('EEEE, MMMM d, yyyy').format(now);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        color: AppTheme.primary,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                children: [
                  // Greeting Banner
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hello, ${user?.fullName ?? user?.username ?? "Friend"} 👋',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            formattedDate,
                            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                      IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.primaryLight,
                          foregroundColor: AppTheme.primary,
                        ),
                        onPressed: _showQuickAddTaskDialog,
                        icon: const Icon(Icons.add_rounded),
                        tooltip: 'Quick Add Task',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Progress Overview Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Today's Progress",
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${_stats.completionPercentage}%',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: _stats.completionPercentage / 100.0,
                              minHeight: 10,
                              backgroundColor: AppTheme.primaryLight,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_stats.completedTasks} of ${_stats.totalTasks} tasks completed',
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4 Grid Metric Cards
                  Row(
                    children: [
                      Expanded(child: _buildMetricTile('Total', '${_stats.totalTasks}', Icons.list_alt_rounded, AppTheme.info)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricTile('Completed', '${_stats.completedTasks}', Icons.check_circle_outline_rounded, AppTheme.success)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _buildMetricTile('Pending', '${_stats.pendingTasks}', Icons.schedule_rounded, AppTheme.warning)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricTile('Overdue', '${_stats.overdueTasks}', Icons.warning_amber_rounded, AppTheme.danger)),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Today's Tasks Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Today's Tasks",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      TextButton(
                        onPressed: widget.onNavigateToTasks,
                        child: const Text('View All', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (_todayTasks.isEmpty)
                    _buildEmptyCard(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'No tasks for today',
                      message: 'Start planning your day with 1-click smart defaults.',
                      actionLabel: '+ Add Your First Task',
                      onAction: _showQuickAddTaskDialog,
                    )
                  else
                    ..._todayTasks.map((task) => _buildTaskTile(task)),

                  const SizedBox(height: 24),

                  // Daily Habits Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daily Habits',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      TextButton(
                        onPressed: widget.onNavigateToHabits,
                        child: const Text('View All', style: TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (_habits.isEmpty)
                    _buildEmptyCard(
                      icon: Icons.local_fire_department_rounded,
                      title: 'No active habits yet',
                      message: 'Build positive routines and track your daily streaks!',
                      actionLabel: '+ Start Your First Habit',
                      onAction: widget.onNavigateToHabits,
                    )
                  else
                    ..._habits.take(4).map((habit) => _buildHabitTile(habit)),

                  const SizedBox(height: 20),
                ],
              ),
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary)),
                Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskTile(TaskModel task) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: Checkbox(
          value: task.isCompleted,
          activeColor: AppTheme.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          onChanged: (_) => _toggleTaskStatus(task),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            color: task.isCompleted ? AppTheme.textMuted : AppTheme.textPrimary,
          ),
        ),
        subtitle: task.category != null
            ? Text(task.category!, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary))
            : null,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: _getPriorityColor(task.priority).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            task.priority.displayName,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _getPriorityColor(task.priority),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHabitTile(HabitModel habit) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        leading: IconButton(
          icon: Icon(
            habit.completedToday ? Icons.check_circle_rounded : Icons.circle_outlined,
            color: habit.completedToday ? AppTheme.success : AppTheme.textMuted,
            size: 26,
          ),
          onPressed: () => _toggleHabit(habit),
        ),
        title: Text(
          habit.name,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            decoration: habit.completedToday ? TextDecoration.lineThrough : null,
            color: habit.completedToday ? AppTheme.textMuted : AppTheme.textPrimary,
          ),
        ),
        subtitle: habit.target != null
            ? Text(habit.target!, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary))
            : null,
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppTheme.warning.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '🔥 ${habit.currentStreak}d',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.warning),
          ),
        ),
      ),
    );
  }

  Color _getPriorityColor(TaskPriorityEnum priority) {
    switch (priority) {
      case TaskPriorityEnum.urgent:
        return AppTheme.danger;
      case TaskPriorityEnum.high:
        return AppTheme.warning;
      case TaskPriorityEnum.medium:
        return AppTheme.info;
      case TaskPriorityEnum.low:
        return AppTheme.textSecondary;
    }
  }

  Widget _buildEmptyCard({
    required IconData icon,
    required String title,
    required String message,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppTheme.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppTheme.primary, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(actionLabel),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
