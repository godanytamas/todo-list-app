/// Egy elküldött értesítés (a szerver írja, minden eszközön látszik).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.taskId,
    this.createdAt,
    this.read = false,
  });

  final String id;
  final String title;
  final String body;
  final String? taskId;
  final DateTime? createdAt;
  final bool read;
}
