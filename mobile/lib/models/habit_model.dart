class HabitModel {
  final int id;
  final String name;
  final String? description;
  final String? category;
  final String frequency;
  final String? target;
  final bool active;
  final int currentStreak;
  final int longestStreak;
  final bool completedToday;
  final Map<String, bool> completionHistory;

  HabitModel({
    required this.id,
    required this.name,
    this.description,
    this.category,
    required this.frequency,
    this.target,
    required this.active,
    required this.currentStreak,
    required this.longestStreak,
    required this.completedToday,
    required this.completionHistory,
  });

  factory HabitModel.fromJson(Map<String, dynamic> json) {
    Map<String, bool> history = {};
    if (json['completionHistory'] is Map) {
      (json['completionHistory'] as Map).forEach((k, v) {
        history[k.toString()] = v == true;
      });
    }

    return HabitModel(
      id: json['id'] as int? ?? 0,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      category: json['category'] as String?,
      frequency: json['frequency'] as String? ?? 'DAILY',
      target: json['target'] as String?,
      active: json['active'] as bool? ?? true,
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      completedToday: json['completedToday'] as bool? ?? false,
      completionHistory: history,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'category': category,
      'frequency': frequency,
      'target': target,
      'active': active,
    };
  }

  HabitModel copyWith({
    int? id,
    String? name,
    String? description,
    String? category,
    String? frequency,
    String? target,
    bool? active,
    int? currentStreak,
    int? longestStreak,
    bool? completedToday,
    Map<String, bool>? completionHistory,
  }) {
    return HabitModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      frequency: frequency ?? this.frequency,
      target: target ?? this.target,
      active: active ?? this.active,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      completedToday: completedToday ?? this.completedToday,
      completionHistory: completionHistory ?? this.completionHistory,
    );
  }
}
