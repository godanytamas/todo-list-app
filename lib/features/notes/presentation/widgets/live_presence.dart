import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/live/note_live_session.dart';

/// Kezdőbetű(k) a névből.
String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  if (parts.isEmpty) return '?';
  return parts.take(2).map((p) => p.characters.first.toUpperCase()).join();
}

/// Kis, színes jelvény egy szerkesztő kezdőbetűivel.
class CollaboratorAvatar extends StatelessWidget {
  const CollaboratorAvatar({
    super.key,
    required this.uid,
    required this.name,
    this.size = 24,
  });

  final String uid;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: name,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.collaborator(uid),
          shape: BoxShape.circle,
          border: Border.all(
            color: Theme.of(context).colorScheme.surface,
            width: 1.5,
          ),
        ),
        child: Text(
          _initials(name),
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.w600,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// A szerkesztő fölötti sáv: kik vannak most a jegyzetben.
class LivePresenceBar extends StatelessWidget {
  const LivePresenceBar({
    super.key,
    required this.people,
    required this.padding,
  });

  final List<LivePresence> people;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final names = people.map((p) => p.name).join(', ');
    const shown = 4;
    return Padding(
      key: const Key('livePresenceBar'),
      padding: padding,
      child: Row(
        children: [
          SizedBox(
            height: 24,
            width: 24 + (math.min(people.length, shown) - 1) * 16.0,
            child: Stack(
              children: [
                for (var i = 0; i < math.min(people.length, shown); i++)
                  Positioned(
                    left: i * 16.0,
                    child: CollaboratorAvatar(
                      uid: people[i].uid,
                      name: people[i].name,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.noteLiveEditing(names),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A többi szerkesztő kurzora (színes függőleges vonal és név) a
/// szerkesztő fölött. A szerkesztőt nem takarja el (nem fogad érintést).
class RemoteCursors extends LeafRenderObjectWidget {
  const RemoteCursors({
    super.key,
    required this.editorKey,
    required this.people,
    required this.repaint,
    required this.labelStyle,
  });

  final GlobalKey<quill.EditorState> editorKey;
  final List<LivePresence> people;
  final Listenable repaint;
  final TextStyle labelStyle;

  @override
  RenderObject createRenderObject(BuildContext context) => RemoteCursorsBox(
    editorKey: editorKey,
    people: people,
    repaint: repaint,
    labelStyle: labelStyle,
  );

  @override
  void updateRenderObject(BuildContext context, RemoteCursorsBox renderObject) {
    renderObject
      ..editorKey = editorKey
      ..people = people
      ..repaint = repaint
      ..labelStyle = labelStyle;
  }
}

/// A [RemoteCursors] rajzolója.
class RemoteCursorsBox extends RenderBox {
  RemoteCursorsBox({
    required this.editorKey,
    required List<LivePresence> people,
    required this.labelStyle,
    required Listenable repaint,
  }) : _people = people, // ignore: prefer_initializing_formals
       _repaint = repaint; // ignore: prefer_initializing_formals

  GlobalKey<quill.EditorState> editorKey;
  TextStyle labelStyle;

  List<LivePresence> _people;
  set people(List<LivePresence> v) {
    _people = v;
    markNeedsPaint();
  }

  Listenable _repaint;
  set repaint(Listenable v) {
    if (identical(v, _repaint)) return;
    if (attached) _repaint.removeListener(markNeedsPaint);
    _repaint = v;
    if (attached) _repaint.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _repaint.removeListener(markNeedsPaint);
    super.detach();
  }

  /// A legutóbb rajzolt kurzorok helye (tesztekhez).
  @visibleForTesting
  final debugCaretGlobals = <Offset>[];

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) => false;

  @override
  void paint(PaintingContext context, Offset offset) {
    final editor = editorKey.currentState?.renderEditor;
    if (editor == null || !editor.attached || _people.isEmpty) return;
    debugCaretGlobals.clear();
    final canvas = context.canvas;
    canvas.save();
    canvas.clipRect(offset & size);
    final docLength = editor.document.length;
    for (final p in _people) {
      if (p.end < 0) continue;
      final pos = TextPosition(offset: p.end.clamp(0, docLength - 1));
      // A sor saját koordinátáiból számolunk: a RenderEditor
      // getLocalRectForCaret csak a függőleges eltolást adja hozzá, a
      // vízszintes behúzást (padding) nem, ezért ott balra csúszna.
      final Rect caret;
      final Offset global;
      try {
        final line = editor.childAtPosition(pos);
        caret = line.getLocalRectForCaret(line.globalToLocalPosition(pos));
        global = (line as RenderBox).localToGlobal(caret.topLeft);
      } catch (_) {
        continue;
      }
      if (kDebugMode) debugCaretGlobals.add(global);
      final local = globalToLocal(global) + offset;
      final color = AppColors.collaborator(p.uid);
      final height = math.max(caret.height, 14.0);
      canvas.drawRect(
        Rect.fromLTWH(local.dx - 1, local.dy, 2, height),
        Paint()..color = color,
      );
      final label = TextPainter(
        text: TextSpan(
          text: p.name,
          style: labelStyle.copyWith(color: Colors.white),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 140);
      final box = Rect.fromLTWH(
        local.dx - 1,
        local.dy - label.height - 2,
        label.width + 8,
        label.height + 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          box,
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
          bottomRight: const Radius.circular(4),
        ),
        Paint()..color = color,
      );
      label.paint(canvas, Offset(box.left + 4, box.top + 1));
      label.dispose();
    }
    canvas.restore();
  }
}
