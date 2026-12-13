import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_snackbar.dart';
import '../core/theme/app_theme.dart';
import '../models/habit_model.dart';
import '../services/habit_service.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  final _habitService = HabitService();
  List<HabitModel> _habits = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.dataVersion.addListener(_onDatabaseRestored);
    _loadHabits();
  }

  @override
  void dispose() {
    AppDatabase.instance.dataVersion.removeListener(_onDatabaseRestored);
    super.dispose();
  }

  void _onDatabaseRestored() {
    if (mounted) _loadHabits();
  }

  Future<void> _loadHabits() async {
    setState(() => _isLoading = true);
    try {
      final results = await _habitService.getHabits();
      if (mounted) {
        setState(() {
          _habits = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppSnackBar.showError(
          context,
          'Error loading habits: $e',
          onRetry: _loadHabits,
        );
      }
    }
  }

  Future<void> _toggleHabit(HabitModel habit) async {
    try {
      final updated = await _habitService.toggleHabitCompletion(habit.id, habit.completedToday);
      setState(() {
        final idx = _habits.indexWhere((h) => h.id == habit.id);
        if (idx != -1) _habits[idx] = updated;
      });
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          updated.completedToday ? 'Habit completed! Streak increased 🔥' : 'Habit check-in undone',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to update habit: $e');
      }
    }
  }

  void _showCreateHabitDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final targetController = TextEditingController(text: '30 mins');
    final categoryController = TextEditingController(text: 'Health');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Create New Habit', style: TextStyle(fontWeight: FontWeight.w700)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(labelText: 'Habit Name *', hintText: 'e.g. Morning Exercise'),
                onSubmitted: (_) async {
                  if (nameController.text.trim().isEmpty) return;
                  final habit = HabitModel(
                    id: 0,
                    name: nameController.text.trim(),
                    description: descController.text.trim().isNotEmpty ? descController.text.trim() : null,
                    target: targetController.text.trim().isNotEmpty ? targetController.text.trim() : '30 mins',
                    category: categoryController.text.trim().isNotEmpty ? categoryController.text.trim() : 'Health',
                    frequency: 'DAILY',
                    active: true,
                    currentStreak: 0,
                    longestStreak: 0,
                    completedToday: false,
                    completionHistory: {},
                  );
                  Navigator.pop(ctx);
                  try {
                    await _habitService.createHabit(habit);
                    if (mounted) {
                      AppSnackBar.showSuccess(context, 'Habit created! Let\'s build a streak 🚀');
                    }
                    _loadHabits();
                  } catch (e) {
                    if (mounted) {
                      AppSnackBar.showError(context, 'Failed to create habit: $e');
                    }
                  }
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description (optional)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetController,
                decoration: const InputDecoration(labelText: 'Daily Target', hintText: 'e.g. 2 liters, 30 mins'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: categoryController,
                decoration: const InputDecoration(labelText: 'Category', hintText: 'Health, Learning, Routine'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty) return;
              final habit = HabitModel(
                id: 0,
                name: nameController.text.trim(),
                description: descController.text.trim().isNotEmpty ? descController.text.trim() : null,
                target: targetController.text.trim().isNotEmpty ? targetController.text.trim() : null,
                category: categoryController.text.trim().isNotEmpty ? categoryController.text.trim() : null,
                frequency: 'DAILY',
                active: true,
                currentStreak: 0,
                longestStreak: 0,
                completedToday: false,
                completionHistory: {},
              );
              Navigator.pop(ctx);
              try {
                await _habitService.createHabit(habit);
                if (mounted) {
                  AppSnackBar.showSuccess(context, 'Habit created! Let\'s build a streak 🚀');
                }
                _loadHabits();
              } catch (e) {
                if (mounted) {
                  AppSnackBar.showError(context, 'Failed to create habit: $e');
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadHabits,
        color: AppTheme.primary,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _habits.isEmpty
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.warning.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.local_fire_department_rounded, color: AppTheme.warning, size: 36),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'No habits created yet',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Build positive routines and maintain consecutive streaks every day.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            onPressed: _showCreateHabitDialog,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('+ Create Your First Habit'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    itemCount: _habits.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (ctx, i) => _buildHabitCard(_habits[i]),
                  ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: _showCreateHabitDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Habit'),
      ),
    );
  }

  Widget _buildHabitCard(HabitModel habit) {
    // Generate the last 7 days for the mini habit dots
    final now = DateTime.now();
    final last7Days = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: habit.completedToday ? AppTheme.success : AppTheme.background,
                    foregroundColor: habit.completedToday ? Colors.white : AppTheme.textMuted,
                  ),
                  icon: Icon(habit.completedToday ? Icons.check_rounded : Icons.radio_button_unchecked_rounded),
                  onPressed: () => _toggleHabit(habit),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                      ),
                      if (habit.target != null || habit.category != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          [habit.category, habit.target].where((x) => x != null).join(' • '),
                          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.warning.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '🔥 ${habit.currentStreak} days',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.warning),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Best: ${habit.longestStreak}d',
                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppTheme.border),
            const SizedBox(height: 12),

            // 7-Day Mini Calendar Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: last7Days.map((date) {
                final dateStr = DateFormat('yyyy-MM-dd').format(date);
                final isDone = habit.completionHistory[dateStr] == true;
                final isToday = DateFormat('yyyy-MM-dd').format(now) == dateStr;
                final dayName = DateFormat('E').format(date).substring(0, 1);

                return Column(
                  children: [
                    Text(
                      dayName,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                        color: isToday ? AppTheme.primary : AppTheme.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isDone ? AppTheme.success : AppTheme.background,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isToday ? AppTheme.primary : (isDone ? AppTheme.success : AppTheme.border),
                          width: isToday ? 1.5 : 1,
                        ),
                      ),
                      child: isDone
                          ? const Icon(Icons.check, size: 16, color: Colors.white)
                          : null,
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
