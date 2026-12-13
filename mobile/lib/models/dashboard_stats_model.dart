class DashboardStatsModel {
  final int totalTasks;
  final int completedTasks;
  final int pendingTasks;
  final int overdueTasks;
  final int completionPercentage;
  final int activeHabitsCount;
  final int habitsCompletedTodayCount;
  final int habitCompletionRate;

  DashboardStatsModel({
    required this.totalTasks,
    required this.completedTasks,
    required this.pendingTasks,
    required this.overdueTasks,
    required this.completionPercentage,
    required this.activeHabitsCount,
    required this.habitsCompletedTodayCount,
    required this.habitCompletionRate,
  });

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      totalTasks: json['totalTasks'] as int? ?? 0,
      completedTasks: json['completedTasks'] as int? ?? 0,
      pendingTasks: json['pendingTasks'] as int? ?? 0,
      overdueTasks: json['overdueTasks'] as int? ?? 0,
      completionPercentage: json['completionPercentage'] as int? ?? 0,
      activeHabitsCount: json['activeHabitsCount'] as int? ?? 0,
      habitsCompletedTodayCount: json['habitsCompletedTodayCount'] as int? ?? 0,
      habitCompletionRate: json['habitCompletionRate'] as int? ?? 0,
    );
  }

  factory DashboardStatsModel.empty() {
    return DashboardStatsModel(
      totalTasks: 0,
      completedTasks: 0,
      pendingTasks: 0,
      overdueTasks: 0,
      completionPercentage: 0,
      activeHabitsCount: 0,
      habitsCompletedTodayCount: 0,
      habitCompletionRate: 0,
    );
  }
}
