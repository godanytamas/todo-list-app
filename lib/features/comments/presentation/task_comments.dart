import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/rich_text_editor.dart';
import '../../activity/application/activity_providers.dart';
import '../../activity/domain/activity_entry.dart';
import '../../projects/application/projects_providers.dart';
import '../../projects/domain/project.dart';
import '../../sharing/presentation/member_label.dart';
import '../../tasks/domain/todo_task.dart';
import '../../tasks/presentation/widgets/notes_editor.dart';
import '../application/comments_providers.dart';
import '../domain/task_comment.dart';

/// A feladat megjegyzései és az új megjegyzés mezője. `@` után a projekt
/// tagjai közül lehet választani; az említettek értesítést kapnak.
class TaskComments extends ConsumerStatefulWidget {
  const TaskComments({super.key, required this.task});

  final TodoTask task;

  @override
  ConsumerState<TaskComments> createState() => _TaskCommentsState();
}

class _TaskCommentsState extends ConsumerState<TaskComments> {
  final _editor = NotesController();
  final _focus = FocusNode();
  bool _sending = false;

  static final _mentionQuery = RegExp(r'@([^\s@]*)$');

  quill.QuillController get _quill => _editor.quillController;

  @override
  void initState() {
    super.initState();
    _quill.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _quill.removeListener(_changed);
    _editor.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// A kurzor előtti szöveg.
  String get _beforeCursor {
    final text = _quill.document.toPlainText();
    final sel = _quill.selection;
    final end = sel.isValid ? sel.baseOffset : text.length;
    if (end < 0 || end > text.length) return '';
    return text.substring(0, end);
  }

  /// Az éppen gépelt `@...` (a kurzor előtt), vagy null.
  String? get _query => _mentionQuery.firstMatch(_beforeCursor)?.group(1);

  void _insertMention(ProjectMember m) {
    final before = _beforeCursor;
    final match = _mentionQuery.firstMatch(before);
    if (match == null) return;
    final mention = '@${m.label}';
    _quill.replaceText(
      match.start,
      before.length - match.start,
      '$mention ',
      TextSelection.collapsed(offset: match.start + mention.length + 1),
    );
    // Az említés félkövéren látszik.
    _quill.formatText(match.start, mention.length, quill.Attribute.bold);
    _focus.requestFocus();
  }

  Future<void> _send(List<ProjectMember> members) async {
    final text = _editor.plainText;
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final mentions = [
      for (final m in members)
        if (m.label.isNotEmpty && text.contains('@${m.label}')) m.uid,
    ];
    try {
      await ref
          .read(commentsRepositoryProvider)
          .add(
            widget.task.id,
            text: text,
            content: _editor.deltaJson,
            mentions: mentions,
          );
      ref
          .read(activityRepositoryProvider)
          .log(
            widget.task.projectId,
            ActivityAction.taskCommented,
            taskId: widget.task.id,
            title: widget.task.title,
          );
      _editor.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final me = ref.watch(currentUidProvider);
    final project = ref.watch(projectProvider(widget.task.projectId));
    final comments =
        ref.watch(taskCommentsProvider(widget.task.id)).value ?? const [];
    final members = otherMembers(project, me);
    final query = _query?.toLowerCase();
    final suggestions = query == null
        ? const <ProjectMember>[]
        : [
            for (final m in members)
              if (m.label.isNotEmpty && m.label.toLowerCase().contains(query))
                m,
          ];
    final empty = _editor.plainText.isEmpty;
    // A kitűzöttek felül, egyébként a legfrissebb elöl (a szerkesztő alatt).
    final now = DateTime.now();
    final sorted = [...comments]
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return (b.createdAt ?? now).compareTo(a.createdAt ?? now);
      });

    return Column(
      key: const Key('taskComments'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              key: const Key('mentionSuggestions'),
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in suggestions)
                  ActionChip(
                    key: Key('mention-${m.uid}'),
                    avatar: MemberAvatar(label: m.label, size: 22),
                    label: Text(m.label),
                    onPressed: () => _insertMention(m),
                  ),
              ],
            ),
          ),
        // Ugyanaz a formázható szerkesztő, mint a jegyzeteknél.
        // Ctrl+Enter (macOS-en Cmd+Enter): küldés, mint a gombbal.
        CallbackShortcuts(
          bindings: {
            for (final a in const [
              SingleActivator(LogicalKeyboardKey.enter, control: true),
              SingleActivator(LogicalKeyboardKey.enter, meta: true),
              SingleActivator(LogicalKeyboardKey.numpadEnter, control: true),
              SingleActivator(LogicalKeyboardKey.numpadEnter, meta: true),
            ])
              a: () {
                if (!empty && !_sending) unawaited(_send(members));
              },
          },
          child: NotesEditor(
            controller: _editor,
            focusNode: _focus,
            minLines: 2,
            toolbarKey: const Key('taskCommentToolbar'),
            editorKey: const Key('taskCommentField'),
            placeholder: members.isEmpty
                ? l10n.commentsHint
                : l10n.commentsHintMention,
            footer: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _sending
                    ? Padding(
                        padding: const EdgeInsets.all(12),
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: scheme.primary,
                          ),
                        ),
                      )
                    : IconButton(
                        key: const Key('taskCommentSend'),
                        tooltip: l10n.commentsSend,
                        color: scheme.primary,
                        icon: const Icon(Icons.send_outlined),
                        onPressed: empty
                            ? null
                            : () => unawaited(_send(members)),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (comments.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              l10n.commentsEmpty,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        for (final c in sorted)
          _CommentTile(
            key: Key('comment-${c.id}'),
            comment: c,
            project: project,
            me: me,
            members: members,
            onDelete: c.authorId == me
                ? () => unawaited(
                    ref
                        .read(commentsRepositoryProvider)
                        .delete(widget.task.id, c.id),
                  )
                : null,
            onTogglePin: () => unawaited(
              ref
                  .read(commentsRepositoryProvider)
                  .setPinned(widget.task.id, c.id, !c.pinned),
            ),
          ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    super.key,
    required this.comment,
    required this.project,
    required this.me,
    required this.members,
    required this.onDelete,
    required this.onTogglePin,
  });

  final TaskComment comment;
  final Project? project;
  final String? me;
  final List<ProjectMember> members;
  final VoidCallback? onDelete;
  final VoidCallback onTogglePin;

  /// A szöveg, az említések kiemelve.
  List<TextSpan> _spans(String text, TextStyle highlight) {
    final labels = {
      for (final m in members)
        if (m.label.isNotEmpty) '@${m.label}',
      if (me != null && (project?.memberInfo[me]?.label ?? '').isNotEmpty)
        '@${project!.memberInfo[me]!.label}',
    }.toList()..sort((a, b) => b.length.compareTo(a.length));
    if (labels.isEmpty) return [TextSpan(text: text)];
    final pattern = RegExp(labels.map(RegExp.escape).join('|'));
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in pattern.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start)));
      }
      spans.add(TextSpan(text: m.group(0), style: highlight));
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = memberLabel(l10n, project, comment.authorId, me: me);
    final at = comment.createdAt;
    final when = at == null
        ? ''
        : '${AppDates.friendly(at, l10n)} ${DateFormat.Hm().format(at)}';
    final pinned = comment.pinned;
    // Minden megjegyzés külön kártyán; a kitűzött kiemelt háttérrel.
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: pinned
            ? scheme.primary.withValues(alpha: 0.08)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: pinned
              ? scheme.primary.withValues(alpha: 0.35)
              : scheme.outlineVariant,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MemberAvatar(
            label: project?.memberInfo[comment.authorId]?.label ?? name,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: name, style: theme.textTheme.labelLarge),
                      if (when.isNotEmpty)
                        TextSpan(
                          text: '  $when',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      if (pinned)
                        TextSpan(
                          text: '  · ${l10n.commentPinned}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                if (comment.content != null)
                  _RichComment(content: comment.content!)
                else
                  Text.rich(
                    TextSpan(
                      style: theme.textTheme.bodyMedium,
                      children: _spans(
                        comment.text,
                        TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            key: Key('commentPin-${comment.id}'),
            tooltip: pinned ? l10n.commentUnpin : l10n.commentPin,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              pinned ? Icons.push_pin : Icons.push_pin_outlined,
              size: 18,
              color: pinned ? scheme.primary : scheme.onSurfaceVariant,
            ),
            onPressed: onTogglePin,
          ),
          if (onDelete != null)
            IconButton(
              key: Key('commentDelete-${comment.id}'),
              tooltip: l10n.commonDelete,
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.delete_outline,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}

/// Formázott megjegyzés csak olvasható nézetben.
class _RichComment extends StatefulWidget {
  const _RichComment({required this.content});

  final String content;

  @override
  State<_RichComment> createState() => _RichCommentState();
}

class _RichCommentState extends State<_RichComment> {
  late final _notes = NotesController(deltaJson: widget.content);
  final _focus = FocusNode();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _notes.quillController.readOnly = true;
  }

  @override
  void dispose() {
    _notes.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RichTextEditor(
    controller: _notes.quillController,
    focusNode: _focus,
    scrollController: _scroll,
    placeholder: '',
    scrollable: false,
  );
}
