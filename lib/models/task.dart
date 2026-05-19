class Task {
  String? id; // 🔥 required for Firebase
  String title;
  String description;
  bool isCompleted;
  DateTime dateTime;

  Task({
    this.id,
    required this.title,
    required this.description,
    this.isCompleted = false,
    DateTime? dateTime,
  }) : dateTime = dateTime ?? DateTime.now();
}