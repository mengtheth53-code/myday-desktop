import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/database/app_database.dart';
import '../core/theme/app_snackbar.dart';
import '../core/theme/app_theme.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  final _taskService = TaskService();

  List<TaskModel> _tasks = [];
  bool _isLoading = true;
  String _selectedFilter = 'ALL'; // ALL, TODO, IN_PROGRESS, COMPLETED
  final String _searchQuery = '';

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
      final statusParam = _selectedFilter == 'ALL' ? null : _selectedFilter;
      final results = await _taskService.getTasks(
        status: statusParam,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
      );
      if (mounted) {
        setState(() {
          _tasks = results;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppSnackBar.showError(
          context,
          'Error loading tasks: $e',
          onRetry: _loadTasks,
        );
      }
    }
  }

  Future<void> _toggleTaskStatus(TaskModel task) async {
    final newStatus = task.isCompleted ? TaskStatusEnum.todo : TaskStatusEnum.completed;
    try {
      final updated = await _taskService.updateTaskStatus(task.id, newStatus);
      setState(() {
        final idx = _tasks.indexWhere((t) => t.id == task.id);
        if (idx != -1) _tasks[idx] = updated;
      });
      if (mounted) {
        AppSnackBar.showSuccess(
          context,
          newStatus == TaskStatusEnum.completed ? 'Task completed! 🎯' : 'Task moved to To Do',
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to update task: $e');
      }
    }
  }

  Future<void> _deleteTask(int taskId) async {
    try {
      await _taskService.deleteTask(taskId);
      setState(() {
        _tasks.removeWhere((t) => t.id == taskId);
      });
      if (mounted) {
        AppSnackBar.showInfo(context, 'Task deleted successfully');
      }
    } catch (e) {
      if (mounted) {
        AppSnackBar.showError(context, 'Failed to delete task: $e');
      }
    }
  }

  void _showCreateTaskDialog() {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final categoryController = TextEditingController(text: 'Personal');
    TaskPriorityEnum selectedPriority = TaskPriorityEnum.medium;
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Create New Task', style: TextStyle(fontWeight: FontWeight.w700)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'Task Title *', hintText: 'What needs to be done?'),
                  onSubmitted: (_) async {
                    if (titleController.text.trim().isEmpty) return;
                    final task = TaskModel(
                      id: 0,
                      title: titleController.text.trim(),
                      description: descController.text.trim().isNotEmpty ? descController.text.trim() : null,
                      category: categoryController.text.trim().isNotEmpty ? categoryController.text.trim() : 'Personal',
                      priority: selectedPriority,
                      status: TaskStatusEnum.todo,
                      dueDate: DateFormat('yyyy-MM-dd').format(selectedDate),
                    );
                    Navigator.pop(ctx);
                    try {
                      await _taskService.createTask(task);
                      if (mounted) {
                        AppSnackBar.showSuccess(context, 'Task created! 🎯');
                      }
                      _loadTasks();
                    } catch (e) {
                      if (mounted) {
                        AppSnackBar.showError(context, 'Failed to create task: $e');
                      }
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description (optional)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: categoryController,
                  decoration: const InputDecoration(labelText: 'Category', hintText: 'Work, Study, Personal...'),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Priority:', style: TextStyle(fontWeight: FontWeight.w600)),
                    DropdownButton<TaskPriorityEnum>(
                      value: selectedPriority,
                      underline: const SizedBox(),
                      items: TaskPriorityEnum.values.map((p) => DropdownMenuItem(value: p, child: Text(p.displayName))).toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => selectedPriority = val);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Due Date:', style: TextStyle(fontWeight: FontWeight.w600)),
                    TextButton.icon(
                      icon: const Icon(Icons.calendar_today_rounded, size: 16),
                      label: Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: selectedDate,
                          firstDate: DateTime(2025),
                          lastDate: DateTime(2030),
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) return;
                final task = TaskModel(
                  id: 0,
                  title: titleController.text.trim(),
                  description: descController.text.trim().isNotEmpty ? descController.text.trim() : null,
                  category: categoryController.text.trim().isNotEmpty ? categoryController.text.trim() : 'Personal',
                  priority: selectedPriority,
                  status: TaskStatusEnum.todo,
                  dueDate: DateFormat('yyyy-MM-dd').format(selectedDate),
                );
                Navigator.pop(ctx);
                try {
                  await _taskService.createTask(task);
                  if (mounted) {
                    AppSnackBar.showSuccess(context, 'Task created! 🎯');
                  }
                  _loadTasks();
                } catch (e) {
                  if (mounted) {
                    AppSnackBar.showError(context, 'Failed to create task: $e');
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Filter Chips Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppTheme.surface,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', 'ALL'),
                  const SizedBox(width: 8),
                  _buildFilterChip('To Do', 'TODO'),
                  const SizedBox(width: 8),
                  _buildFilterChip('In Progress', 'IN_PROGRESS'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Completed', 'COMPLETED'),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: AppTheme.border),

          // Task List View
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadTasks,
              color: AppTheme.primary,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _tasks.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.primaryLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.task_alt_rounded, color: AppTheme.primary, size: 36),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'No tasks found',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Keep your day organized. Tap below to add a new task with smart defaults.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                                ),
                                const SizedBox(height: 20),
                                ElevatedButton.icon(
                                  onPressed: _showCreateTaskDialog,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('+ Add Your First Task'),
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
                          itemCount: _tasks.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 10),
                          itemBuilder: (ctx, i) => _buildTaskCard(_tasks[i]),
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: _showCreateTaskDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Task'),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppTheme.primaryLight,
      labelStyle: TextStyle(
        color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
      side: BorderSide(color: isSelected ? AppTheme.primary : AppTheme.border),
      onSelected: (_) {
        setState(() => _selectedFilter = value);
        _loadTasks();
      },
    );
  }

  Widget _buildTaskCard(TaskModel task) {
    final priorityColor = _getPriorityColor(task.priority);

    return Dismissible(
      key: Key('task_${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppTheme.danger,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => _deleteTask(task.id),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: task.isCompleted,
                    activeColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                    onChanged: (_) => _toggleTaskStatus(task),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                            color: task.isCompleted ? AppTheme.textMuted : AppTheme.textPrimary,
                          ),
                        ),
                        if (task.description != null && task.description!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description!,
                            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      task.priority.displayName,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: priorityColor),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.only(left: 48),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    if (task.dueDate != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.event_outlined, size: 14, color: AppTheme.textMuted),
                          const SizedBox(width: 4),
                          Text(task.dueDate!, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        ],
                      ),
                    if (task.category != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.folder_outlined, size: 14, color: AppTheme.textMuted),
                          const SizedBox(width: 4),
                          Text(task.category!, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                        ],
                      ),
                    if (task.goalTitle != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.flag_outlined, size: 14, color: AppTheme.primary),
                          const SizedBox(width: 4),
                          Text(task.goalTitle!, style: const TextStyle(fontSize: 12, color: AppTheme.primary, fontWeight: FontWeight.w500)),
                        ],
                      ),
                  ],
                ),
              ),
            ],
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
}
