/// Represents a task item synchronized with the TaskFlow REST API.
class TaskModel {
  const TaskModel({
    this.id,
    required this.userId,
    required this.title,
    this.completed = false,
  });

  final int? id;
  final int userId;
  final String title;
  final bool completed;

  /// Creates a [TaskModel] from a JSON map, safely validating field types.
  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final rawUserId = json['userId'];
    final rawTitle = json['title'];
    final rawCompleted = json['completed'];

    if (rawUserId is! num) {
      throw const FormatException('Invalid or missing "userId" in task JSON.');
    }
    if (rawTitle is! String) {
      throw const FormatException('Invalid or missing "title" in task JSON.');
    }

    return TaskModel(
      id: rawId is num ? rawId.toInt() : null,
      userId: rawUserId.toInt(),
      title: rawTitle,
      completed: rawCompleted is bool ? rawCompleted : false,
    );
  }

  /// Serializes this [TaskModel] into a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'userId': userId,
      'title': title,
      'completed': completed,
    };
  }

  /// Returns a copy of this [TaskModel] with the specified fields replaced.
  TaskModel copyWith({
    int? id,
    int? userId,
    String? title,
    bool? completed,
  }) {
    return TaskModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      completed: completed ?? this.completed,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskModel &&
        other.id == id &&
        other.userId == userId &&
        other.title == title &&
        other.completed == completed;
  }

  @override
  int get hashCode => Object.hash(id, userId, title, completed);

  @override
  String toString() {
    return 'TaskModel(id: $id, userId: $userId, title: $title, completed: $completed)';
  }
}
