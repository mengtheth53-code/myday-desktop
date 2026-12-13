import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../models/dashboard_stats_model.dart';
import '../models/task_model.dart';

/// Offline-first SQLite repository for Tasks & Today Dashboard statistics.
class TaskService {
  final AppDatabase _db = AppDatabase.instance;

  /// Retrieve all tasks optionally filtered by status, category, or search keyword.
  Future<List<TaskModel>> getTasks({String? status, String? category, String? search}) async {
    final db = await _db.database;
    final List<String> whereParts = [];
    final List<Object?> whereArgs = [];

    if (status != null && status.isNotEmpty) {
      whereParts.add('status = ?');
      whereArgs.add(status.toUpperCase());
    }
    if (category != null && category.isNotEmpty) {
      whereParts.add('category = ?');
      whereArgs.add(category);
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = '%${search.trim()}%';
      whereParts.add('(title LIKE ? OR description LIKE ?)');
      whereArgs.addAll([q, q]);
    }

    final rows = await db.query(
      'tasks',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'id DESC',
    );

    return rows.map(_mapToTaskModel).toList();
  }

  /// Compute overall dashboard statistics directly from local SQLite tables.
  Future<DashboardStatsModel> getDashboardSummary() async {
    final db = await _db.database;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final taskRows = await db.query('tasks');
    final totalTasks = taskRows.length;
    final completedTasks = taskRows.where((t) => t['status'] == 'COMPLETED').length;
    final pendingTasks = taskRows.where((t) => t['status'] != 'COMPLETED' && t['status'] != 'CANCELLED').length;
    final overdueTasks = taskRows.where((t) {
      final due = t['due_date'] as String?;
      final status = t['status'] as String?;
      return due != null &&
          due.isNotEmpty &&
          due.compareTo(todayStr) < 0 &&
          status != 'COMPLETED' &&
          status != 'CANCELLED';
    }).length;
    final completionPct = totalTasks > 0 ? ((completedTasks / totalTasks) * 100).round() : 0;

    final activeHabits = await db.query('habits', where: 'active = 1');
    final activeHabitsCount = activeHabits.length;

    final todayCompletions = await db.query(
      'habit_completions',
      where: 'completed_date = ?',
      whereArgs: [todayStr],
    );
    final completedHabitIds = todayCompletions.map((r) => r['habit_id'] as int).toSet();
    final habitsCompletedToday = activeHabits.where((h) => completedHabitIds.contains(h['id'] as int)).length;
    final habitCompletionRate = activeHabitsCount > 0 ? ((habitsCompletedToday / activeHabitsCount) * 100).round() : 0;

    return DashboardStatsModel(
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      pendingTasks: pendingTasks,
      overdueTasks: overdueTasks,
      completionPercentage: completionPct,
      activeHabitsCount: activeHabitsCount,
      habitsCompletedTodayCount: habitsCompletedToday,
      habitCompletionRate: habitCompletionRate,
    );
  }

  /// Create a new task in SQLite.
  Future<TaskModel> createTask(TaskModel task) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    final id = await db.insert('tasks', {
      'title': task.title,
      'description': task.description,
      'status': task.status.toServerString(),
      'priority': task.priority.toServerString(),
      'due_date': task.dueDate,
      'due_time': task.dueTime,
      'category': task.category ?? 'Personal',
      'goal_id': task.goalId,
      'goal_title': task.goalTitle,
      'estimated_minutes': task.estimatedMinutes,
      'completed_at': task.isCompleted ? now : null,
      'created_at': now,
      'updated_at': now,
    });

    final rows = await db.query('tasks', where: 'id = ?', whereArgs: [id]);
    return _mapToTaskModel(rows.first);
  }

  /// Update an existing task in SQLite.
  Future<TaskModel> updateTask(TaskModel task) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'tasks',
      {
        'title': task.title,
        'description': task.description,
        'status': task.status.toServerString(),
        'priority': task.priority.toServerString(),
        'due_date': task.dueDate,
        'due_time': task.dueTime,
        'category': task.category ?? 'Personal',
        'goal_id': task.goalId,
        'goal_title': task.goalTitle,
        'estimated_minutes': task.estimatedMinutes,
        'completed_at': task.isCompleted ? (task.completedAt ?? now) : null,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [task.id],
    );
    final rows = await db.query('tasks', where: 'id = ?', whereArgs: [task.id]);
    return _mapToTaskModel(rows.first);
  }

  /// Update the status of a task (e.g. COMPLETED or TODO).
  Future<TaskModel> updateTaskStatus(int taskId, TaskStatusEnum newStatus) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    await db.update(
      'tasks',
      {
        'status': newStatus.toServerString(),
        'completed_at': newStatus == TaskStatusEnum.completed ? now : null,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [taskId],
    );

    final rows = await db.query('tasks', where: 'id = ?', whereArgs: [taskId]);
    return _mapToTaskModel(rows.first);
  }

  /// Delete a task by ID.
  Future<void> deleteTask(int taskId) async {
    final db = await _db.database;
    await db.delete('tasks', where: 'id = ?', whereArgs: [taskId]);
  }

  TaskModel _mapToTaskModel(Map<String, dynamic> row) {
    return TaskModel(
      id: row['id'] as int,
      title: row['title'] as String? ?? '',
      description: row['description'] as String?,
      status: TaskStatusEnum.fromString(row['status'] as String? ?? 'TODO'),
      priority: TaskPriorityEnum.fromString(row['priority'] as String? ?? 'MEDIUM'),
      dueDate: row['due_date'] as String?,
      dueTime: row['due_time'] as String?,
      category: row['category'] as String?,
      goalId: row['goal_id'] as int?,
      goalTitle: row['goal_title'] as String?,
      estimatedMinutes: row['estimated_minutes'] as int?,
      completedAt: row['completed_at'] as String?,
    );
  }
}
