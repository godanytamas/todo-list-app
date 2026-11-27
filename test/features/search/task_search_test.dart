import 'package:alpha_todo/features/search/application/task_search.dart';
import 'package:alpha_todo/features/tasks/domain/priority.dart';
import 'package:alpha_todo/features/tasks/domain/todo_task.dart';
import 'package:flutter_test/flutter_test.dart';

TodoTask _t(
  String id,
  String title, {
  List<String> tags = const [],
  String notes = '',
  bool done = false,
  Priority priority = Priority.none,
}) => TodoTask(
  id: id,
  projectId: '',
  listId: '',
  title: title,
  tags: tags,
  notes: notes,
  isDone: done,
  priority: priority,
);

void main() {
  final tasks = [
    _t('1', 'Fűnyírás', tags: ['kert']),
    _t('2', 'Bevásárlás', tags: ['bolt'], notes: 'tej, kenyér'),
    _t('3', 'Számla befizetése', priority: Priority.critical),
    _t('4', 'Régi', tags: ['bolt'], done: true),
  ];

  List<String> ids(TaskSearchFilter f) =>
      TaskSearch.apply(tasks, f).map((t) => t.id).toList();

  test('cím, címke és leírás, ékezettől és kisbetűtől függetlenül', () {
    expect(ids(const TaskSearchFilter(query: 'FUNY')), ['1']);
    expect(ids(const TaskSearchFilter(query: 'kert')), ['1']);
    expect(ids(const TaskSearchFilter(query: 'kenyer')), ['2']);
    expect(ids(const TaskSearchFilter(query: 'tej bolt')), ['2']);
    expect(ids(const TaskSearchFilter(query: 'tej kert')), isEmpty);
  });

  test('címke, prioritás és állapot szűrő', () {
    expect(ids(const TaskSearchFilter(tags: {'bolt'})), ['2']);
    expect(
      ids(const TaskSearchFilter(tags: {'bolt'}, status: TaskStatusFilter.all)),
      ['2', '4'],
    );
    expect(
      ids(
        const TaskSearchFilter(tags: {'bolt'}, status: TaskStatusFilter.done),
      ),
      ['4'],
    );
    expect(ids(const TaskSearchFilter(priorities: {Priority.critical})), ['3']);
  });

  test('címkék gyakoriság szerint', () {
    final usage = TaskSearch.tagUsage(tasks);
    expect(usage.first, (tag: 'bolt', count: 2));
    expect(usage.map((u) => u.tag), ['bolt', 'kert']);
  });
}
