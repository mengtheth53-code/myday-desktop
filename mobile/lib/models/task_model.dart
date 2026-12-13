enum TaskStatusEnum {
  todo,
  inProgress,
  completed,
  cancelled;

  static TaskStatusEnum fromString(String value) {
    switch (value.toUpperCase()) {
      case 'IN_PROGRESS':
        return TaskStatusEnum.inProgress;
      case 'COMPLETED':
        return TaskStatusEnum.completed;
      case 'CANCELLED':
        return TaskStatusEnum.cancelled;
      case 'TODO':
      default:
        return TaskStatusEnum.todo;
    }
  }

  String toServerString() {
    switch (this) {
      case TaskStatusEnum.todo:
        return 'TODO';
      case TaskStatusEnum.inProgress:
        return 'IN_PROGRESS';
      case TaskStatusEnum.completed:
        return 'COMPLETED';
      case TaskStatusEnum.cancelled:
        return 'CANCELLED';
    }
  }

  String get displayName {
    switch (this) {
      case TaskStatusEnum.todo:
        return 'To Do';
      case TaskStatusEnum.inProgress:
        return 'In Progress';
      case TaskStatusEnum.completed:
        return 'Completed';
      case TaskStatusEnum.cancelled:
        return 'Cancelled';
    }
  }
}

enum TaskPriorityEnum {
  low,
  medium,
  high,
  urgent;

  static TaskPriorityEnum fromString(String value) {
    switch (value.toUpperCase()) {
      case 'LOW':
        return TaskPriorityEnum.low;
      case 'HIGH':
        return TaskPriorityEnum.high;
      case 'URGENT':
        return TaskPriorityEnum.urgent;
      case 'MEDIUM':
      default:
        return TaskPriorityEnum.medium;
    }
  }

  String toServerString() {
    return name.toUpperCase();
  }

  String get displayName {
    switch (this) {
      case TaskPriorityEnum.low:
        return 'Low';
      case TaskPriorityEnum.medium:
        return 'Medium';
      case TaskPriorityEnum.high:
        return 'High';
      case TaskPriorityEnum.urgent:
        return 'Urgent';
    }
  }
}

class TaskModel {
  final int id;
  final String title;
  final String? description;
  final TaskStatusEnum status;
  final TaskPriorityEnum priority;
  final String? dueDate;
  final String? dueTime;
  final String? category;
  final int? goalId;
  final String? goalTitle;
  final int? estimatedMinutes;
  final String? completedAt;

  TaskModel({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.dueTime,
    this.category,
    this.goalId,
    this.goalTitle,
    this.estimatedMinutes,
    this.completedAt,
  });

  bool get isCompleted => status == TaskStatusEnum.completed;

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      status: TaskStatusEnum.fromString(json['status'] as String? ?? 'TODO'),
      priority: TaskPriorityEnum.fromString(json['priority'] as String? ?? 'MEDIUM'),
      dueDate: json['dueDate'] as String?,
      dueTime: json['dueTime'] as String?,
      category: json['category'] as String?,
      goalId: json['goalId'] as int?,
      goalTitle: json['goalTitle'] as String?,
      estimatedMinutes: json['estimatedMinutes'] as int?,
      completedAt: json['completedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'status': status.toServerString(),
      'priority': priority.toServerString(),
      'dueDate': dueDate,
      'dueTime': dueTime,
      'category': category,
      'goalId': goalId,
      'estimatedMinutes': estimatedMinutes,
    };
  }

  TaskModel copyWith({
    int? id,
    String? title,
    String? description,
    TaskStatusEnum? status,
    TaskPriorityEnum? priority,
    String? dueDate,
    String? dueTime,
    String? category,
    int? goalId,
    String? goalTitle,
    int? estimatedMinutes,
    String? completedAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      category: category ?? this.category,
      goalId: goalId ?? this.goalId,
      goalTitle: goalTitle ?? this.goalTitle,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
