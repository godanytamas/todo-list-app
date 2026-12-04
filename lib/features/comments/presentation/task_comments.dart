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
/// tagjai közül lehet választani; az említettek értesítést kapnak. A
/// megjegyzésekre válaszolni lehet: a válaszok behúzva, a megjegyzés alatt
/// jelennek meg.
class TaskComments extends ConsumerStatefulWidget {
  const TaskComments({super.key, required this.task});

  final TodoTask task;

  @override
  ConsumerState<TaskComments> createState() => _TaskCommentsState();
}

class _TaskCommentsState extends ConsumerState<TaskComments> {
  /// Amelyik megjegyzésre éppen válaszolunk (alatta nyílik a mező).
  String? _replyTo;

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
    final ids = {for (final c in comments) c.id};
    // Válasz, ha a szülője még megvan (törölt szülő válasza önálló lesz).
    bool isReply(TaskComment c) => c.isReply && ids.contains(c.parentId);
    final now = DateTime.now();
    // A kitűzöttek felül, egyébként a legfrissebb elöl (a szerkesztő alatt).
    final roots =
        [
          for (final c in comments)
            if (!isReply(c)) c,
        ]..sort((a, b) {
          if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
          return (b.createdAt ?? now).compareTo(a.createdAt ?? now);
        });
    // A válaszok időrendben (a beszélgetés sorrendjében).
    final replies = <String, List<TaskComment>>{};
    for (final c in comments) {
      if (isReply(c)) (replies[c.parentId!] ??= []).add(c);
    }
    for (final l in replies.values) {
      l.sort((a, b) => (a.createdAt ?? now).compareTo(b.createdAt ?? now));
    }

    Widget tile(TaskComment c, {required String root}) => _CommentTile(
      key: Key('comment-${c.id}'),
      comment: c,
      project: project,
      me: me,
      members: members,
      onReply: () => setState(() => _replyTo = root),
      onDelete: c.authorId == me
          ? () => unawaited(
              ref.read(commentsRepositoryProvider).delete(widget.task.id, c.id),
            )
          : null,
      // Kitűzni csak a fő megjegyzést lehet.
      onTogglePin: c.id == root
          ? () => unawaited(
              ref
                  .read(commentsRepositoryProvider)
                  .setPinned(widget.task.id, c.id, !c.pinned),
            )
          : null,
    );

    return Column(
      key: const Key('taskComments'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CommentComposer(
          key: const Key('commentComposer'),
          task: widget.task,
          members: members,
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
        for (final c in roots) ...[
          tile(c, root: c.id),
          // Válaszok és a válasz mező: behúzva, bal oldali vonallal.
          if ((replies[c.id] ?? const []).isNotEmpty || _replyTo == c.id)
            Container(
              key: Key('commentReplies-${c.id}'),
              margin: const EdgeInsetsDirectional.only(start: 20, bottom: 10),
              padding: const EdgeInsetsDirectional.only(start: 12),
              decoration: BoxDecoration(
                border: BorderDirectional(
                  start: BorderSide(color: scheme.outlineVariant, width: 2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final r in replies[c.id] ?? const <TaskComment>[])
                    tile(r, root: c.id),
                  if (_replyTo == c.id)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _CommentComposer(
                        key: Key('replyComposer-${c.id}'),
                        task: widget.task,
                        members: members,
                        parentId: c.id,
                        autofocus: true,
                        onDone: () => setState(() => _replyTo = null),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// Új megjegyzés vagy válasz írása: formázható szerkesztő, `@` említés,
/// küldés gombbal vagy Ctrl/Cmd+Enterrel.
class _CommentComposer extends ConsumerStatefulWidget {
  const _CommentComposer({
    super.key,
    required this.task,
    required this.members,
    this.parentId,
    this.autofocus = false,
    this.onDone,
  });

  final TodoTask task;
  final List<ProjectMember> members;

  /// Válasznál a megjegyzés, amelyre válaszolunk.
  final String? parentId;
  final bool autofocus;

  /// Válasz elküldése vagy elvetése után (bezárja a mezőt).
  final VoidCallback? onDone;

  @override
  ConsumerState<_CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends ConsumerState<_CommentComposer> {
  final _editor = NotesController();
  final _focus = FocusNode();
  bool _sending = false;

  static final _mentionQuery = RegExp(r'@([^\s@]*)$');

  quill.QuillController get _quill => _editor.quillController;

  bool get _isReply => widget.parentId != null;

  @override
  void initState() {
    super.initState();
    _quill.addListener(_changed);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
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

  Future<void> _send() async {
    final text = _editor.plainText;
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final mentions = [
      for (final m in widget.members)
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
            parentId: widget.parentId,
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
      widget.onDone?.call();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final members = widget.members;
    final query = _query?.toLowerCase();
    final suggestions = query == null
        ? const <ProjectMember>[]
        : [
            for (final m in members)
              if (m.label.isNotEmpty && m.label.toLowerCase().contains(query))
                m,
          ];
    final empty = _editor.plainText.isEmpty;
    final keyPrefix = _isReply ? 'reply' : 'taskComment';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              key: Key(
                _isReply ? 'replyMentionSuggestions' : 'mentionSuggestions',
              ),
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
        // Ctrl+Enter (macOS-en Cmd+Enter): küldés, mint a gombbal; Esc: a
        // válasz elvetése.
        CallbackShortcuts(
          bindings: {
            for (final a in const [
              SingleActivator(LogicalKeyboardKey.enter, control: true),
              SingleActivator(LogicalKeyboardKey.enter, meta: true),
              SingleActivator(LogicalKeyboardKey.numpadEnter, control: true),
              SingleActivator(LogicalKeyboardKey.numpadEnter, meta: true),
            ])
              a: () {
                if (!empty && !_sending) unawaited(_send());
              },
            if (_isReply)
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  widget.onDone?.call(),
          },
          child: NotesEditor(
            controller: _editor,
            focusNode: _focus,
            minLines: _isReply ? 1 : 2,
            toolbarKey: Key('${keyPrefix}Toolbar'),
            editorKey: Key('${keyPrefix}Field'),
            placeholder: _isReply
                ? l10n.commentReplyHint
                : members.isEmpty
                ? l10n.commentsHint
                : l10n.commentsHintMention,
            footer: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_isReply && !_sending)
                    TextButton(
                      key: const Key('replyCancel'),
                      onPressed: widget.onDone,
                      child: Text(l10n.commonCancel),
                    ),
                  if (_sending)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.primary,
                        ),
                      ),
                    )
                  else
                    IconButton(
                      key: Key('${keyPrefix}Send'),
                      tooltip: l10n.commentsSend,
                      color: scheme.primary,
                      icon: const Icon(Icons.send_outlined),
                      onPressed: empty ? null : () => unawaited(_send()),
                    ),
                ],
              ),
            ),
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
    required this.onReply,
  });

  final TaskComment comment;
  final Project? project;
  final String? me;
  final List<ProjectMember> members;
  final VoidCallback? onDelete;

  /// Null: nem kitűzhető (válasz).
  final VoidCallback? onTogglePin;
  final VoidCallback onReply;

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
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 4),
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
                // Válasz: a megjegyzés alatt nyílik a mező.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: Key('commentReply-${comment.id}'),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onReply,
                    icon: const Icon(Icons.reply, size: 16),
                    label: Text(l10n.commentReply),
                  ),
                ),
              ],
            ),
          ),
          if (onTogglePin != null)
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
