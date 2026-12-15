import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/app_progress_bar.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font_sizes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/adaptive_pickers.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../application/releases_providers.dart';
import '../../domain/release.dart';
import '../../../projects/presentation/widgets/project_view.dart';

String releaseStatusLabel(ReleaseStatus s, AppLocalizations l10n) =>
    switch (s) {
      ReleaseStatus.planned => l10n.releaseStatusPlanned,
      ReleaseStatus.inProgress => l10n.releaseStatusInProgress,
      ReleaseStatus.readyToRelease => l10n.releaseStatusReadyToRelease,
      ReleaseStatus.released => l10n.releaseStatusReleased,
    };

Color releaseStatusColor(ReleaseStatus s) => switch (s) {
  ReleaseStatus.planned => AppColors.releasePlanned,
  ReleaseStatus.inProgress => AppColors.releaseInProgress,
  ReleaseStatus.readyToRelease => AppColors.releaseReady,
  ReleaseStatus.released => AppColors.releaseReleased,
};

IconData releaseStatusIcon(ReleaseStatus s) => switch (s) {
  ReleaseStatus.planned => Icons.event_note_outlined,
  ReleaseStatus.inProgress => Icons.autorenew,
  ReleaseStatus.readyToRelease => Icons.rocket_launch_outlined,
  ReleaseStatus.released => Icons.check_circle_outline,
};

/// Céldátum röviden: „2027. jan. 15.” (az idei évben év nélkül).
String formatReleaseDate(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  return d.year == n.year
      ? DateFormat.MMMd().format(d)
      : DateFormat.yMMMd().format(d);
}

/// Kis állapot címke (színes háttérrel).
class ReleaseStatusChip extends StatelessWidget {
  const ReleaseStatusChip({super.key, required this.status});

  final ReleaseStatus status;

  @override
  Widget build(BuildContext context) {
    final color = releaseStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        releaseStatusLabel(status, context.l10n),
        style: TextStyle(
          fontSize: AppFontSizes.releaseStatus,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

/// Céldátum, lejárt release-nél pirosan, figyelmeztető ikonnal.
class ReleaseDateLabel extends StatelessWidget {
  const ReleaseDateLabel({super.key, required this.release});

  final Release release;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final d = release.targetDate;
    final overdue = release.isOverdue(DateTime.now());
    final color = overdue ? AppColors.releaseOverdue : scheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(
          overdue ? Icons.warning_amber_rounded : Icons.event_outlined,
          size: 14,
          color: color,
        ),
        Text(
          d == null
              ? l10n.releaseNoDate
              : overdue
              ? l10n.releaseOverdue(formatReleaseDate(d))
              : formatReleaseDate(d),
          key: overdue ? Key('releaseOverdue-${release.id}') : null,
          style: TextStyle(
            fontSize: AppFontSizes.releaseMeta,
            color: color,
            fontWeight: overdue ? FontWeight.w600 : null,
          ),
        ),
      ],
    );
  }
}

/// A release haladás sávja: ugyanaz, mint az időkimutatásé.
class ReleaseProgressBar extends StatelessWidget {
  const ReleaseProgressBar({super.key, required this.progress});

  final ReleaseProgress progress;

  @override
  Widget build(BuildContext context) => AppProgressBar(value: progress.ratio);
}

/// Ahonnan a release adatlapját megnyitották (null: közvetlen link).
String? releaseReturnTo;

/// A release adatlapja (`/project/:id/release/:releaseId`).
void openRelease(BuildContext context, Release r) {
  final router = GoRouter.of(context);
  final here = router.routerDelegate.currentConfiguration.uri.toString();
  if (!here.contains('/release/')) releaseReturnTo = here;
  router.go(AppRoutes.release(r.projectId, r.id));
}

/// Vissza az adatlapról: oda, ahonnan jöttünk, különben a projektre.
void leaveRelease(BuildContext context, String projectId) {
  final to =
      releaseReturnTo ??
      AppRoutes.projectSection(projectId, ProjectSection.releases);
  releaseReturnTo = null;
  GoRouter.of(context).go(to);
}

/// Új release: név és (opcionális) céldátum. Létrehozás után megnyílik az
/// adatlapja, ha [open] igaz.
Future<void> showNewReleaseSheet(
  BuildContext context, {
  required String projectId,
  bool open = true,
}) async {
  final created = await showAdaptiveForm<Release>(
    context,
    builder: (_) => NewReleaseSheet(projectId: projectId),
  );
  if (created != null && open && context.mounted) {
    openRelease(context, created);
  }
}

class NewReleaseSheet extends ConsumerStatefulWidget {
  const NewReleaseSheet({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<NewReleaseSheet> createState() => _NewReleaseSheetState();
}

class _NewReleaseSheetState extends ConsumerState<NewReleaseSheet> {
  final _name = TextEditingController();
  DateTime? _target;
  bool _nameError = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showAdaptiveDatePicker(
      context,
      initialDate: _target ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null && mounted) setState(() => _target = picked);
  }

  void _create() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = true);
      return;
    }
    final repo = ref.read(releasesRepositoryProvider);
    final r = Release(
      id: repo.newId(),
      projectId: widget.projectId,
      name: name,
      targetDate: _target,
    );
    unawaited(repo.create(r));
    Navigator.pop(context, r);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final errorBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppTheme.controlRadius),
      borderSide: BorderSide(color: scheme.error, width: 1.5),
    );
    return AdaptiveForm(
      key: const Key('newReleaseSheet'),
      title: Text(l10n.releaseNew),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('releaseNameField'),
            controller: _name,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _create(),
            onChanged: (_) {
              if (_nameError) setState(() => _nameError = false);
            },
            decoration: InputDecoration(
              hintText: l10n.releaseNameHint,
              errorText: _nameError ? l10n.releaseNameRequired : null,
              errorBorder: errorBorder,
              focusedErrorBorder: errorBorder,
            ),
            style: AppTheme.taskFieldStyle(context),
          ),
          const SizedBox(height: 16),
          InputChip(
            key: const Key('newReleaseDate'),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            avatar: Icon(
              Icons.flag_outlined,
              size: 18,
              color: AppTheme.chipForeground(context, _target != null),
            ),
            labelStyle: TextStyle(
              color: AppTheme.chipForeground(context, _target != null),
            ),
            deleteIconColor: AppTheme.chipForeground(context, _target != null),
            label: Text(
              _target == null
                  ? l10n.releaseTargetDate
                  : formatReleaseDate(_target!),
            ),
            selected: _target != null,
            showCheckmark: false,
            onPressed: _pickDate,
            onDeleted: _target == null
                ? null
                : () => setState(() => _target = null),
          ),
        ],
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          key: const Key('releaseCreate'),
          onPressed: _create,
          child: Text(l10n.commonCreate),
        ),
      ],
    );
  }
}
