import 'dart:typed_data';

import 'package:alpha_todo/core/crypto/note_crypto.dart';
import 'package:alpha_todo/features/notes/domain/note_lock.dart';
import 'package:alpha_todo/features/notes/domain/project_note.dart';
import 'package:alpha_todo/features/search/application/task_search.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ProjectNote note(
    String id, {
    String title = '',
    String text = '',
    String projectId = 'p1',
    bool archived = false,
    bool locked = false,
    DateTime? updated,
  }) => ProjectNote(
    id: id,
    projectId: projectId,
    title: title,
    content: '[{"insert":"$text\\n"}]',
    archived: archived,
    updatedAt: updated,
    lock: locked
        ? NoteLock(
            salt: 's',
            iterations: 1,
            wrappedKey: Sealed(Uint8List(0), Uint8List(0)),
          )
        : null,
  );

  final notes = [
    note(
      'a',
      title: 'Bevásárlás',
      text: 'Tej, kenyér',
      updated: DateTime(2026, 12, 2),
    ),
    note('b', title: 'Régi', text: 'kenyér recept', archived: true),
    note('c', title: 'Titok', text: 'kenyér', locked: true),
    note(
      'd',
      title: 'Kenyér sütés',
      projectId: 'p2',
      updated: DateTime(2026, 12, 1),
    ),
    note('e', title: 'Más', text: 'semmi'),
  ];

  List<String> ids(TaskSearchFilter f) => [
    for (final n in NoteSearch.apply(notes, f)) n.id,
  ];

  test('cím és tartalom, ékezet nélkül; zárolt nem, archivált a végén', () {
    expect(ids(const TaskSearchFilter(query: 'kenyer')), ['a', 'd', 'b']);
  });

  test('üres keresésre és feladat-szűrőre nincs jegyzet találat', () {
    expect(ids(const TaskSearchFilter()), isEmpty);
    for (final f in [
      const TaskSearchFilter(query: 'kenyer', urgentOnly: true),
      const TaskSearchFilter(query: 'kenyer', tags: {'x'}),
      const TaskSearchFilter(query: 'kenyer', types: {TaskType.bug}),
      const TaskSearchFilter(query: 'kenyer', status: TaskStatusFilter.done),
    ]) {
      expect(ids(f), isEmpty);
    }
  });

  test('a projekt szűrő a jegyzetekre is vonatkozik', () {
    expect(ids(const TaskSearchFilter(query: 'kenyer', projectIds: {'p2'})), [
      'd',
    ]);
  });

  test('címkék: VAGY kapcsolat', () {
    const tasks = [
      TodoTask(id: 'a', projectId: 'p1', title: 'A', tags: ['x']),
      TodoTask(id: 'b', projectId: 'p1', title: 'B', tags: ['y']),
      TodoTask(id: 'c', projectId: 'p1', title: 'C', tags: ['x', 'y']),
      TodoTask(id: 'd', projectId: 'p1', title: 'D'),
    ];
    List<String> ids(TaskSearchFilter f) => [
      for (final t in TaskSearch.apply(tasks, f)) t.id,
    ];
    const f = TaskSearchFilter(tags: {'x', 'y'});
    expect(ids(f), ['a', 'b', 'c']);
  });
}
