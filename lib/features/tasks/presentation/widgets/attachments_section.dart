import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../subscription/presentation/pro_gate.dart';
import '../../domain/task_attachment.dart';
import '../../../../core/theme/app_font_sizes.dart';

/// Feltöltésre váró fájl, akár tallózással, akár ráhúzással érkezett.
class PendingAttachment {
  PendingAttachment(this.name, this.length, this.read);

  /// Ráhúzott fájl. macOS-en a sandboxon kívüli fájl olvasásához a
  /// security-scoped hozzáférést is meg kell nyitni.
  factory PendingAttachment.dropped(DropItem item) {
    Future<T> scoped<T>(Future<T> Function() body) async {
      final bookmark = item.extraAppleBookmark;
      if (bookmark == null || bookmark.isEmpty) return body();
      final started = await DesktopDrop.instance
          .startAccessingSecurityScopedResource(bookmark: bookmark);
      try {
        return await body();
      } finally {
        if (started) {
          await DesktopDrop.instance.stopAccessingSecurityScopedResource(
            bookmark: bookmark,
          );
        }
      }
    }

    return PendingAttachment(
      item.name,
      () => scoped(item.length),
      () => scoped(item.readAsBytes),
    );
  }

  final String name;
  final Future<int> Function() length;
  final Future<Uint8List> Function() read;
}

/// Asztali gépen és weben fájlokat lehet a keretre húzni.
bool get attachmentDropSupported =>
    kIsWeb ||
    switch (defaultTargetPlatform) {
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.linux => true,
      _ => false,
    };

/// A feladat csatolmányai: lista (megnyitás, eltávolítás), alatta keret,
/// amire fájlokat lehet húzni, közepén „Tallózás” gombbal.
class AttachmentsSection extends StatefulWidget {
  const AttachmentsSection({
    super.key,
    required this.attachments,
    required this.uploading,
    required this.onAdd,
    required this.onDrop,
    required this.onOpen,
    required this.onRemove,
    this.error,
    this.allowed = true,
    this.maxFileBytes = 25 * 1024 * 1024,
    this.onLocked,
  });

  /// Csatolhat-e (a projekt tulajdonosának csomagja szerint). Ha nem, a
  /// keretben „Pro funkció” jelzés van, és a gomb [onLocked]-ot hív.
  final bool allowed;

  /// Egy fájl legnagyobb mérete (a tájékoztató szöveghez).
  final int maxFileBytes;
  final VoidCallback? onLocked;

  final List<TaskAttachment> attachments;

  /// Folyamatban lévő feltöltések száma.
  final int uploading;
  final VoidCallback onAdd;
  final ValueChanged<List<PendingAttachment>> onDrop;

  /// Az utolsó hozzáadás hibája, a keret alatt jelenik meg.
  final String? error;
  final ValueChanged<TaskAttachment> onOpen;
  final ValueChanged<TaskAttachment> onRemove;

  static IconData iconFor(TaskAttachment a) {
    final type = a.contentType ?? '';
    if (type.startsWith('image/')) return Icons.image_outlined;
    if (type.startsWith('video/')) return Icons.movie_outlined;
    if (type.startsWith('audio/')) return Icons.audiotrack_outlined;
    if (type == 'application/pdf') return Icons.picture_as_pdf_outlined;
    return Icons.insert_drive_file_outlined;
  }

  @override
  State<AttachmentsSection> createState() => _AttachmentsSectionState();
}

class _AttachmentsSectionState extends State<AttachmentsSection> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final widget = this.widget;
    final attachments = widget.attachments;
    final uploading = widget.uploading;
    final onAdd = widget.onAdd;
    final onOpen = widget.onOpen;
    final onRemove = widget.onRemove;
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final allowed = widget.allowed;
    final full = attachments.length + uploading >= TaskAttachment.maxPerTask;
    final decimal = Localizations.localeOf(context).languageCode == 'hu'
        ? ','
        : '.';
    return Column(
      key: const Key('taskAttachments'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final a in attachments)
          ListTile(
            key: Key('attachment-${a.id}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(AttachmentsSection.iconFor(a), color: scheme.primary),
            title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(formatFileSize(a.size, decimal: decimal)),
            onTap: () => onOpen(a),
            trailing: IconButton(
              key: Key('attachmentRemove-${a.id}'),
              tooltip: l10n.commonRemove,
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => onRemove(a),
            ),
          ),
        for (var i = 0; i < uploading; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            title: Text(l10n.taskAttachUploading),
          ),
        if (attachments.isNotEmpty || uploading > 0) const SizedBox(height: 8),
        DropTarget(
          enable: allowed && !full && attachmentDropSupported,
          onDragEntered: (_) => setState(() => _hover = true),
          onDragExited: (_) => setState(() => _hover = false),
          onDragDone: (details) {
            setState(() => _hover = false);
            widget.onDrop([
              for (final f in details.files) PendingAttachment.dropped(f),
            ]);
          },
          child: AnimatedContainer(
            key: const Key('taskAttachDropZone'),
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: _hover
                  ? scheme.primary.withValues(alpha: 0.08)
                  : scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _hover ? scheme.primary : scheme.outlineVariant,
                width: _hover ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  allowed ? Icons.cloud_upload_outlined : Icons.lock_outline,
                  size: 28,
                  color: _hover ? scheme.primary : scheme.onSurfaceVariant,
                ),
                if (allowed && attachmentDropSupported) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.taskAttachDrop,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: AppFontSizes.taskAttachmentText,
                    ),
                  ),
                  Text(
                    l10n.taskAttachDropOr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: AppFontSizes.taskAttachmentHint,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                if (allowed)
                  FilledButton.icon(
                    key: const Key('taskAttach'),
                    onPressed: full ? null : onAdd,
                    icon: const Icon(Icons.folder_open_outlined, size: 18),
                    label: Text(l10n.taskAttach),
                  )
                else
                  OutlinedButton.icon(
                    key: const Key('taskAttachLocked'),
                    onPressed: widget.onLocked,
                    icon: const ProBadge(),
                    label: Text(l10n.taskAttach),
                  ),
                const SizedBox(height: 8),
                Text(
                  allowed
                      ? l10n.taskAttachHint(
                          (widget.maxFileBytes / (1024 * 1024)).round(),
                        )
                      : l10n.proUploadsShort,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: AppFontSizes.taskAttachmentHint,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.error case final error?) ...[
          const SizedBox(height: 6),
          Text(
            error,
            key: const Key('taskAttachError'),
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: AppFontSizes.taskAttachmentHint,
              color: scheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
