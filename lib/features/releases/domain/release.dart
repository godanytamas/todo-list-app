import '../../tasks/domain/task_attachment.dart';
import '../../tasks/domain/todo_task.dart';

/// Egy release állapota.
enum ReleaseStatus {
  planned,
  /// Kiadásra kész (zöld). A választóban a „folyamatban” előtt (a
  /// felhasználó kérése szerint).
  readyToRelease,
  inProgress,
  released;

  static ReleaseStatus parse(Object? v) =>
      values.where((s) => s.name == v).firstOrNull ?? planned;
}

/// Egy projekt kiadása (pl. „v1.2”): név, céldátum, állapot, szín,
/// leírás (release notes) és csatolt dokumentumok. A feladatok a
/// `releaseId` mezőjükkel tartoznak hozzá (egy feladat legfeljebb egy
/// release-ben). Release-ek csak projekten belül léteznek.
///
/// Tárolás: a közös `releases` kollekcióban, `access` = a projekt tagjai
/// (mint a feladatoknál). Pro funkció: írni csak akkor lehet, ha a projekt
/// tulajdonosának (csapatprojektnél a csapatnak) fizetős csomagja van.
class Release {
  const Release({
    required this.id,
    required this.projectId,
    required this.name,
    this.status = ReleaseStatus.planned,
    this.startDate,
    this.targetDate,
    this.colorValue,
    this.notes = '',
    this.notesDelta,
    this.attachments = const [],
    this.releasedAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Egy release-hez legfeljebb ennyi dokumentum csatolható.
  static const maxAttachments = TaskAttachment.maxPerTask;

  final String id;
  final String projectId;
  final String name;
  final ReleaseStatus status;

  /// A munka kezdete (opcionális): ha van, a roadmapen sáv, ha nincs,
  /// mérföldkő (◆) a céldátumnál.
  final DateTime? startDate;

  /// Céldátum (napra pontos), vagy null (nincs ütemezve).
  final DateTime? targetDate;

  /// Saját szín (ARGB); null esetén a projekt színe.
  final int? colorValue;

  /// Leírás / release notes egyszerű szövegként (kereséshez).
  final String notes;

  /// A leírás formázva (Quill Delta JSON).
  final String? notesDelta;

  /// Csatolt dokumentumok (a fájlok a Storage-ban, a projekt
  /// tulajdonosának kvótájába számítanak).
  final List<TaskAttachment> attachments;

  /// Mikor lett kiadva (az állapot „kiadva”-ra váltásakor).
  final DateTime? releasedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isReleased => status == ReleaseStatus.released;

  /// A megjelenítendő szín: saját, vagy a projekté.
  /// A megjelenítés színe: mindig a projekt színe (a régi, release-enkénti
  /// szín nem használt).
  int colorOr(int projectColor) => projectColor;

  /// Lejárt: a céldátum elmúlt, de még nincs kiadva.
  bool isOverdue(DateTime now) {
    final d = targetDate;
    if (isReleased || d == null) return false;
    return DateTime(
      d.year,
      d.month,
      d.day,
    ).isBefore(DateTime(now.year, now.month, now.day));
  }

  Release copyWith({
    String? name,
    ReleaseStatus? status,
    DateTime? Function()? startDate,
    DateTime? Function()? targetDate,
    int? Function()? colorValue,
    String? notes,
    String? Function()? notesDelta,
    List<TaskAttachment>? attachments,
  }) => Release(
    id: id,
    projectId: projectId,
    name: name ?? this.name,
    status: status ?? this.status,
    startDate: startDate != null ? startDate() : this.startDate,
    targetDate: targetDate != null ? targetDate() : this.targetDate,
    colorValue: colorValue != null ? colorValue() : this.colorValue,
    notes: notes ?? this.notes,
    notesDelta: notesDelta != null ? notesDelta() : this.notesDelta,
    attachments: attachments ?? this.attachments,
    releasedAt: releasedAt,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  /// Rendezés: céldátum szerint (dátum nélküliek a végén), majd név.
  static int compare(Release a, Release b) {
    final da = a.targetDate, db = b.targetDate;
    if (da != null && db != null && da != db) return da.compareTo(db);
    if (da == null && db != null) return 1;
    if (da != null && db == null) return -1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}

/// Egy release haladása a feladatai alapján.
class ReleaseProgress {
  const ReleaseProgress({
    required this.done,
    required this.total,
    required this.minutes,
  });

  static const empty = ReleaseProgress(done: 0, total: 0, minutes: 0);

  /// Az elkészült vagy lezárt feladatok száma.
  final int done;

  /// Az összes feladat.
  final int total;

  /// A feladatokra rögzített idő összesen (perc).
  final int minutes;

  /// 0.0–1.0; feladat nélkül 0.
  double get ratio => total == 0 ? 0 : done / total;

  /// Kész / összes, és a logolt idő a release [releaseId] feladataiból.
  static ReleaseProgress of(String releaseId, Iterable<TodoTask> tasks) {
    var done = 0, total = 0, minutes = 0;
    for (final t in tasks) {
      if (t.releaseId != releaseId) continue;
      total++;
      if (t.isDone) done++;
      minutes += t.totalMinutes;
    }
    return ReleaseProgress(done: done, total: total, minutes: minutes);
  }
}
