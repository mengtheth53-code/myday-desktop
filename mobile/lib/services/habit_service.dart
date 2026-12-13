import 'dart:math';
import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../models/habit_model.dart';

/// Offline-first SQLite repository for Habits with a local SQLite/Dart Streak Engine.
class HabitService {
  final AppDatabase _db = AppDatabase.instance;

  /// Fetch list of habits with locally computed streaks & 7-day completion history.
  Future<List<HabitModel>> getHabits({bool? activeOnly}) async {
    final db = await _db.database;
    final rows = await db.query(
      'habits',
      where: activeOnly == true ? 'active = 1' : null,
      orderBy: 'id DESC',
    );

    final List<HabitModel> habits = [];
    for (final row in rows) {
      habits.add(await _hydrateHabit(row));
    }
    return habits;
  }

  /// Create a new habit in SQLite.
  Future<HabitModel> createHabit(HabitModel habit) async {
    final db = await _db.database;
    final now = DateTime.now().toIso8601String();
    final id = await db.insert('habits', {
      'name': habit.name,
      'description': habit.description,
      'category': habit.category ?? 'Health',
      'frequency': habit.frequency,
      'target': habit.target,
      'active': habit.active ? 1 : 0,
      'current_streak': 0,
      'longest_streak': 0,
      'created_at': now,
      'updated_at': now,
    });

    final rows = await db.query('habits', where: 'id = ?', whereArgs: [id]);
    return _hydrateHabit(rows.first);
  }

  /// Toggle habit completion for today and recalculate streaks completely offline.
  Future<HabitModel> toggleHabitCompletion(int habitId, bool currentlyCompleted) async {
    final db = await _db.database;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (currentlyCompleted) {
      await db.delete(
        'habit_completions',
        where: 'habit_id = ? AND completed_date = ?',
        whereArgs: [habitId, today],
      );
    } else {
      await db.rawInsert(
        'INSERT OR IGNORE INTO habit_completions (habit_id, completed_date, created_at) VALUES (?, ?, ?)',
        [habitId, today, DateTime.now().toIso8601String()],
      );
    }

    await _recalculateAndPersistStreak(habitId);
    final rows = await db.query('habits', where: 'id = ?', whereArgs: [habitId]);
    return _hydrateHabit(rows.first);
  }

  /// Delete a habit and its completions.
  Future<void> deleteHabit(int habitId) async {
    final db = await _db.database;
    await db.delete('habits', where: 'id = ?', whereArgs: [habitId]);
  }

  /// Local Habit Streak Engine:
  /// - Checks consecutive completed days ending today (or yesterday if today isn't done yet).
  /// - Safely rolls back streak if undone on the same day.
  Future<void> _recalculateAndPersistStreak(int habitId) async {
    final db = await _db.database;
    final completionRows = await db.query(
      'habit_completions',
      columns: ['completed_date'],
      where: 'habit_id = ?',
      whereArgs: [habitId],
    );

    final completedDates = completionRows
        .map((r) => r['completed_date'] as String)
        .toSet();

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final todayStr = DateFormat('yyyy-MM-dd').format(todayDate);
    final yesterdayDate = todayDate.subtract(const Duration(days: 1));
    final yesterdayStr = DateFormat('yyyy-MM-dd').format(yesterdayDate);

    int currentStreak = 0;
    DateTime? cursor;
    if (completedDates.contains(todayStr)) {
      cursor = todayDate;
    } else if (completedDates.contains(yesterdayStr)) {
      cursor = yesterdayDate;
    }

    while (cursor != null &&
        completedDates.contains(DateFormat('yyyy-MM-dd').format(cursor))) {
      currentStreak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final existingRows = await db.query('habits', where: 'id = ?', whereArgs: [habitId]);
    final prevLongest = existingRows.isNotEmpty ? (existingRows.first['longest_streak'] as int? ?? 0) : 0;
    final nextLongest = max(prevLongest, currentStreak);

    await db.update(
      'habits',
      {
        'current_streak': currentStreak,
        'longest_streak': nextLongest,
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [habitId],
    );
  }

  Future<HabitModel> _hydrateHabit(Map<String, dynamic> row) async {
    final db = await _db.database;
    final habitId = row['id'] as int;
    final completionRows = await db.query(
      'habit_completions',
      columns: ['completed_date'],
      where: 'habit_id = ?',
      whereArgs: [habitId],
    );

    final completedSet = completionRows
        .map((r) => r['completed_date'] as String)
        .toSet();

    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final todayStr = DateFormat('yyyy-MM-dd').format(todayDate);

    // Build last 7 days history map for visual UI badges
    final Map<String, bool> history = {};
    for (int i = 6; i >= 0; i--) {
      final dStr = DateFormat('yyyy-MM-dd').format(todayDate.subtract(Duration(days: i)));
      history[dStr] = completedSet.contains(dStr);
    }

    return HabitModel(
      id: habitId,
      name: row['name'] as String? ?? '',
      description: row['description'] as String?,
      category: row['category'] as String?,
      frequency: row['frequency'] as String? ?? 'DAILY',
      target: row['target'] as String?,
      active: (row['active'] as int? ?? 1) == 1,
      currentStreak: row['current_streak'] as int? ?? 0,
      longestStreak: row['longest_streak'] as int? ?? 0,
      completedToday: completedSet.contains(todayStr),
      completionHistory: history,
    );
  }
}
