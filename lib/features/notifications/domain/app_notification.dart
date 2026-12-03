/// Az értesítés típusa.
enum NotificationKind {
  /// Egyszeri, határidőhöz ütemezett emlékeztető.
  scheduled,

  /// Ismétlődő feladat visszatérő emlékeztetője.
  recurring,

  /// Kézzel kiküldött rendszerüzenet (nem tartozik feladathoz).
  system,

  /// Meghívás egy megosztott projektbe.
  invite,

  /// Megemlítettek egy feladat megjegyzésében.
  mention,

  /// Rám bíztak egy feladatot.
  assigned;

  /// A tárolt `kind` mezőből; régi bejegyzésnél a feladat alapján.
  static NotificationKind parse(Object? value, {String? taskId}) =>
      switch (value) {
        'scheduled' => scheduled,
        'recurring' => recurring,
        'system' => system,
        'invite' => invite,
        'mention' => mention,
        'assigned' => assigned,
        _ => taskId == null ? system : scheduled,
      };
}

/// Egy elküldött értesítés (a szerver írja, minden eszközön látszik).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    this.taskId,
    this.createdAt,
    this.read = false,
    this.kind = NotificationKind.scheduled,
    this.inviteId,
    this.projectId,
  });

  final String id;
  final String title;
  final String body;
  final String? taskId;
  final DateTime? createdAt;
  final bool read;
  final NotificationKind kind;

  /// Meghívónál a meghívó azonosítója.
  final String? inviteId;

  /// A projekt, amelyről az értesítés szól (meghívó, válasz).
  final String? projectId;
}
