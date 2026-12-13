enum GoalStatusEnum {
  notStarted,
  inProgress,
  completed,
  archived;

  static GoalStatusEnum fromString(String value) {
    switch (value.toUpperCase()) {
      case 'IN_PROGRESS':
        return GoalStatusEnum.inProgress;
      case 'COMPLETED':
        return GoalStatusEnum.completed;
      case 'ARCHIVED':
        return GoalStatusEnum.archived;
      case 'NOT_STARTED':
      default:
        return GoalStatusEnum.notStarted;
    }
  }

  String toServerString() {
    switch (this) {
      case GoalStatusEnum.notStarted:
        return 'NOT_STARTED';
      case GoalStatusEnum.inProgress:
        return 'IN_PROGRESS';
      case GoalStatusEnum.completed:
        return 'COMPLETED';
      case GoalStatusEnum.archived:
        return 'ARCHIVED';
    }
  }

  String get displayName {
    switch (this) {
      case GoalStatusEnum.notStarted:
        return 'Not Started';
      case GoalStatusEnum.inProgress:
        return 'In Progress';
      case GoalStatusEnum.completed:
        return 'Completed';
      case GoalStatusEnum.archived:
        return 'Archived';
    }
  }
}

class GoalModel {
  final int id;
  final String title;
  final String? description;
  final String? category;
  final String? startDate;
  final String? targetDate;
  final GoalStatusEnum status;
  final String? targetMetric;
  final int totalTasks;
  final int completedTasks;
  final int progressPercentage;

  GoalModel({
    required this.id,
    required this.title,
    this.description,
    this.category,
    this.startDate,
    this.targetDate,
    required this.status,
    this.targetMetric,
    required this.totalTasks,
    required this.completedTasks,
    required this.progressPercentage,
  });

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    return GoalModel(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      category: json['category'] as String?,
      startDate: json['startDate'] as String?,
      targetDate: json['targetDate'] as String?,
      status: GoalStatusEnum.fromString(json['status'] as String? ?? 'NOT_STARTED'),
      targetMetric: json['targetMetric'] as String?,
      totalTasks: json['totalTasks'] as int? ?? 0,
      completedTasks: json['completedTasks'] as int? ?? 0,
      progressPercentage: json['progressPercentage'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'startDate': startDate,
      'targetDate': targetDate,
      'status': status.toServerString(),
      'targetMetric': targetMetric,
    };
  }
}
