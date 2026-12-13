import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_theme.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  final _taskService = TaskService();
  DateTime _selectedDate = DateTime.now();
  List<TaskModel> _allTasks = [];
  bool _isLoading = true;

  final List<String> _timeSlots = [
    '07:00', '08:00', '09:00', '10:00', '11:00',
    '12:00', '13:00', '14:00', '15:00', '16:00',
    '17:00', '18:00', '19:00', '20:00', '21:00', '22:00',
  ];

  @override
  void initState() {
    super.initState();
    AppDatabase.instance.dataVersion.addListener(_onDatabaseRestored);
    _loadTasks();
  }

  @override
  void dispose() {
    AppDatabase.instance.dataVersion.removeListener(_onDatabaseRestored);
    super.dispose();
  }

  void _onDatabaseRestored() {
    if (mounted) _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() => _isLoading = true);
    try {
      final tasks = await _taskService.getTasks();
      if (mounted) {
        setState(() {
          _allTasks = tasks;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _shiftDate(int delta) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: delta));
    });
  }

  Future<void> _toggleTaskStatus(TaskModel task) async {
    final newStatus = task.status == TaskStatusEnum.completed
        ? TaskStatusEnum.todo
        : TaskStatusEnum.completed;

    try {
      final updated = await _taskService.updateTaskStatus(task.id, newStatus);
      setState(() {
        final idx = _allTasks.indexWhere((t) => t.id == task.id);
        if (idx != -1) _allTasks[idx] = updated;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update task: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    final isToday = DateFormat('yyyy-MM-dd').format(DateTime.now()) == dateStr;

    final dayTasks = _allTasks.where((t) => t.dueDate == dateStr).toList();
    final completedCount = dayTasks.where((t) => t.status == TaskStatusEnum.completed).length;

    return Scaffold(
      body: Column(
        children: [
          // Date Navigation Header Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: AppTheme.border)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left_rounded),
                          onPressed: () => _shiftDate(-1),
                          tooltip: 'Previous Day',
                        ),
                        TextButton(
                          onPressed: () => setState(() => _selectedDate = DateTime.now()),
                          child: Text(
                            isToday ? 'Today' : DateFormat('MMM d').format(_selectedDate),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isToday ? AppTheme.primary : AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right_rounded),
                          onPressed: () => _shiftDate(1),
                          tooltip: 'Next Day',
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$completedCount/${dayTasks.length} Done',
                        style: const TextStyle(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  DateFormat('EEEE, MMMM d, yyyy').format(_selectedDate),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),

          // Main Time-Blocking Slots
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadTasks,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _timeSlots.length,
                      itemBuilder: (context, index) {
                        final slot = _timeSlots[index];
                        final slotTasks = dayTasks.where((t) {
                          final due = t.dueTime ?? '';
                          return due.startsWith(slot) || due.startsWith(slot.substring(1));
                        }).toList();

                        final isOccupied = slotTasks.isNotEmpty;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isOccupied ? AppTheme.background : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isOccupied ? AppTheme.primary.withValues(alpha: 0.3) : AppTheme.border,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 50,
                                child: Text(
                                  slot,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: isOccupied
                                    ? Column(
                                        children: slotTasks.map((task) {
                                          final isDone = task.status == TaskStatusEnum.completed;
                                          return ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: IconButton(
                                              icon: Icon(
                                                isDone
                                                    ? Icons.check_circle_rounded
                                                    : Icons.circle_outlined,
                                                color: isDone ? AppTheme.secondary : AppTheme.textSecondary,
                                              ),
                                              onPressed: () => _toggleTaskStatus(task),
                                            ),
                                            title: Text(
                                              task.title,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                decoration: isDone ? TextDecoration.lineThrough : null,
                                                color: isDone ? AppTheme.textSecondary : AppTheme.textPrimary,
                                              ),
                                            ),
                                            subtitle: Text(
                                              '${task.category} • ${task.estimatedMinutes ?? 30} mins',
                                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                            ),
                                          );
                                        }).toList(),
                                      )
                                    : Text(
                                        'Open block — tap to plan',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontStyle: FontStyle.italic,
                                          color: Colors.grey.shade400,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
