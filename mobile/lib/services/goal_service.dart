import '../core/database/app_database.dart';
import '../models/goal_model.dart';
import '../models/task_model.dart';

/// Offline-first SQLite repository for Personal & Career Goals.
class GoalService {
  final AppDatabase _db = AppDatabase.instance;

  /// Fetch list of goals with live task linkage stats computed from SQLite.
  Future<List<GoalModel>> getGoals({GoalStatusEnum? status, String? category}) async {
    final db = await _db.database;
    final List<String> whereParts = [];
    final List<Object?> whereArgs = [];

    if (status != null) {
      whereParts.add('status = ?');
      whereArgs.add(status.toServerString());
    }
    if (category != null && category.isNotEmpty) {
      whereParts.add('category = ?');
      whereArgs.add(category);
    }

    final rows = await db.query(
      'goals',
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'id DESC',
    );

    final List<GoalModel> goals = [];
    for (final row in rows) {
      goals.add(await _hydrateGoal(row));
    }
    return goals;
  }

  /// Create a new goal in SQLite.
  Future<GoalModel> createGoal(GoalModel goal) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    final id = await db.insert('goals', {
      'title': goal.title,
      'description': goal.description,
      'category': goal.category ?? 'Career',
      'start_date': goal.startDate,
      'target_date': goal.targetDate,
      'status': goal.status.toServerString(),
      'target_metric': goal.targetMetric,
      'created_at': now,
      'updated_at': now,
    });

    final rows = await db.query('goals', where: 'id = ?', whereArgs: [id]);
    return _hydrateGoal(rows.first);
  }

  /// Update the status of a goal.
  Future<GoalModel> updateGoalStatus(int goalId, GoalStatusEnum status) async {
    final db = await _db.database;
    await db.update(
      'goals',
      {
        'status': status.toServerString(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [goalId],
    );
    final rows = await db.query('goals', where: 'id = ?', whereArgs: [goalId]);
    return _hydrateGoal(rows.first);
  }

  /// Fetch all tasks linked to a specific goal.
  Future<List<TaskModel>> getGoalTasks(int goalId) async {
    final db = await _db.database;
    final rows = await db.query('tasks', where: 'goal_id = ?', whereArgs: [goalId]);
    return rows
        .map(
          (row) => TaskModel(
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
          ),
        )
        .toList();
  }

  /// Delete a goal.
  Future<void> deleteGoal(int goalId) async {
    final db = await _db.database;
    await db.delete('goals', where: 'id = ?', whereArgs: [goalId]);
  }

  Future<GoalModel> _hydrateGoal(Map<String, dynamic> row) async {
    final db = await _db.database;
    final goalId = row['id'] as int;
    final linkedTasks = await db.query(
      'tasks',
      columns: ['status'],
      where: 'goal_id = ?',
      whereArgs: [goalId],
    );

    final totalTasks = linkedTasks.length;
    final completedTasks = linkedTasks.where((t) => t['status'] == 'COMPLETED').length;
    final status = GoalStatusEnum.fromString(row['status'] as String? ?? 'NOT_STARTED');

    int pct = 0;
    if (status == GoalStatusEnum.completed) {
      pct = 100;
    } else if (totalTasks > 0) {
      pct = ((completedTasks / totalTasks) * 100).round();
    } else if (status == GoalStatusEnum.inProgress) {
      pct = 25;
    }

    return GoalModel(
      id: goalId,
      title: row['title'] as String? ?? '',
      description: row['description'] as String?,
      category: row['category'] as String?,
      startDate: row['start_date'] as String?,
      targetDate: row['target_date'] as String?,
      status: status,
      targetMetric: row['target_metric'] as String?,
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      progressPercentage: pct,
    );
  }
}
