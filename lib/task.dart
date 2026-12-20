/// A to-do item for the household or group (for example "Bijli ka bill bharna").
class Task {
  final String id;
  String title;
  bool done;
  final int createdAt;

  Task({
    required this.id,
    required this.title,
    this.done = false,
    int? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'done': done,
        'createdAt': createdAt,
      };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        done: j['done'] as bool? ?? false,
        createdAt: (j['createdAt'] as num?)?.toInt(),
      );
}
