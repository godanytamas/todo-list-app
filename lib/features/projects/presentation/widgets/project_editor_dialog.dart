import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/color_picker.dart';
import '../../../../core/widgets/dialogs.dart';
import '../../../subscription/application/subscription_providers.dart';
import '../../../subscription/domain/tier.dart';
import '../../../subscription/presentation/pro_gate.dart';
import '../../../team/application/team_providers.dart';
import '../../application/projects_providers.dart';
import '../../domain/project.dart';
import 'project_appearance.dart';

/// A projekt szerkesztő eredménye.
typedef ProjectDraft = ({
  String name,
  int colorValue,
  String iconKey,
  bool teamProject,
});

/// Új projekt létrehozása vagy meglévő szerkesztése (név, szín, ikon).
Future<ProjectDraft?> showProjectEditor(
  BuildContext context, {
  Project? initial,
  String? teamName,
}) => showAdaptiveForm<ProjectDraft>(
  context,
  builder: (_) => _ProjectEditorDialog(initial: initial, teamName: teamName),
);

/// Új projekt létrehozása párbeszédablakkal; az új projekt azonosítója,
/// vagy null, ha megszakították.
///
/// Free csomagban legfeljebb a csomag korlátjának megfelelő saját projekt
/// lehet; e fölött „Pro funkció” üzenet jelenik meg.
Future<String?> createProjectFlow(BuildContext context, WidgetRef ref) async {
  final l10n = context.l10n;
  // Csapat nézetben csapatprojekt (ha a csapat előfizetése érvényes),
  // személyes nézetben személyes projekt a saját csomag korlátjával.
  final team = ref.read(scopedTeamProvider);
  if (team != null && team.effective != Tier.team) {
    await showMessageDialog(
      context,
      title: team.name,
      message: l10n.teamProjectsInactive,
    );
    return null;
  }
  Future<bool> personalAllowed() async {
    final max = ref.read(ownLimitsProvider).maxOwnedProjects;
    if (max != null && ref.read(ownedProjectCountProvider) >= max) {
      await showProRequired(context, l10n.proProjectLimit(max));
      return false;
    }
    return true;
  }

  if (team == null && !await personalAllowed()) return null;
  if (!context.mounted) return null;
  final draft = await showProjectEditor(context, teamName: team?.name);
  if (draft == null || !context.mounted) return null;
  final asTeam = team != null && draft.teamProject;
  if (team != null && !asTeam && !await personalAllowed()) return null;
  return ref
      .read(projectsRepositoryProvider)
      .create(
        name: draft.name,
        colorValue: draft.colorValue,
        iconKey: draft.iconKey,
        teamId: asTeam ? team.id : null,
      );
}

class _ProjectEditorDialog extends StatefulWidget {
  const _ProjectEditorDialog({this.initial, this.teamName});

  final Project? initial;

  /// A csapatom neve: új projektnél választható, hogy csapatprojekt legyen.
  final String? teamName;

  @override
  State<_ProjectEditorDialog> createState() => _ProjectEditorDialogState();
}

class _ProjectEditorDialogState extends State<_ProjectEditorDialog> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late int _color =
      widget.initial?.colorValue ?? ProjectAppearance.colors.first;
  late String _icon = widget.initial?.iconKey ?? 'folder';
  late bool _team = widget.teamName != null;

  /// A saját színválasztó nyitva.
  bool _customColor = false;

  /// Feltöltött (vagy a projekt meglévő) saját ikonja.
  late String? _uploaded = ProjectAppearance.isCustom(_icon) ? _icon : null;
  String? _iconError;

  Future<void> _uploadIcon() async {
    final l10n = context.l10n;
    final PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        dialogTitle: l10n.projectIconUpload,
        type: FileType.custom,
        allowedExtensions: const ['png', 'svg'],
      );
    } catch (e) {
      if (mounted) setState(() => _iconError = l10n.taskAttachPickFailed('$e'));
      return;
    }
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.length > ProjectAppearance.maxCustomIconBytes) {
      setState(() => _iconError = l10n.projectIconTooLarge(48));
      return;
    }
    final key = ProjectAppearance.customKey(file.name, bytes);
    setState(() {
      if (key == null) {
        _iconError = l10n.projectIconWrongType;
      } else {
        _iconError = null;
        _uploaded = key;
        _icon = key;
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.pop<ProjectDraft>(context, (
      name: name,
      colorValue: _color,
      iconKey: _icon,
      teamProject: widget.initial == null && widget.teamName != null && _team,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return AdaptiveForm(
      title: Text(
        widget.initial == null ? l10n.projectEditorNew : l10n.projectEditorEdit,
      ),
      content: SizedBox(
        width: AdaptiveForm.standardWidth,
        child: SingleChildScrollView(
          key: const Key('projectEditorForm'),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProjectAvatar(colorValue: _color, iconKey: _icon, size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _name,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: l10n.projectNameHint,
                      ),
                      onSubmitted: (_) => _save(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(l10n.projectColor, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in ProjectAppearance.colors)
                    _ColorDot(
                      color: Color(c),
                      selected: c == _color,
                      onTap: () => setState(() => _color = c),
                    ),
                  // Saját szín: a palettán kívüli, kiválasztott szín pöttye,
                  // és a színválasztó nyitógombja.
                  if (!ProjectAppearance.colors.contains(_color))
                    _ColorDot(
                      key: const Key('projectColorCustomDot'),
                      color: Color(_color),
                      selected: true,
                      onTap: () => setState(() => _customColor = !_customColor),
                    ),
                  Tooltip(
                    message: l10n.projectColorCustom,
                    child: InkWell(
                      key: const Key('projectColorCustom'),
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _customColor = !_customColor),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            colors: [
                              Color(0xFFFF0000),
                              Color(0xFFFFFF00),
                              Color(0xFF00FF00),
                              Color(0xFF00FFFF),
                              Color(0xFF0000FF),
                              Color(0xFFFF00FF),
                              Color(0xFFFF0000),
                            ],
                          ),
                        ),
                        child: Icon(
                          _customColor ? Icons.close : Icons.colorize,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (_customColor) ...[
                const SizedBox(height: 12),
                HsvColorPicker(
                  color: Color(_color),
                  onChanged: (c) => setState(() => _color = c.toARGB32()),
                ),
              ],
              const SizedBox(height: 20),
              Text(l10n.projectIcon, style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final e in ProjectAppearance.icons.entries)
                    IconButton(
                      tooltip: e.key,
                      isSelected: e.key == _icon,
                      style: IconButton.styleFrom(
                        backgroundColor: e.key == _icon
                            ? Color(_color).withValues(alpha: 0.16)
                            : null,
                      ),
                      color: e.key == _icon
                          ? Color(_color)
                          : theme.colorScheme.onSurfaceVariant,
                      icon: Icon(e.value),
                      onPressed: () => setState(() => _icon = e.key),
                    ),
                  if (_uploaded != null)
                    IconButton(
                      key: const Key('projectIconCustom'),
                      isSelected: _uploaded == _icon,
                      style: IconButton.styleFrom(
                        backgroundColor: _uploaded == _icon
                            ? Color(_color).withValues(alpha: 0.16)
                            : null,
                      ),
                      icon: ProjectCustomIcon(iconKey: _uploaded!),
                      onPressed: () => setState(() => _icon = _uploaded!),
                    ),
                  IconButton(
                    key: const Key('projectIconUpload'),
                    tooltip: l10n.projectIconUpload,
                    color: theme.colorScheme.onSurfaceVariant,
                    icon: const Icon(Icons.upload_rounded),
                    onPressed: _uploadIcon,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _iconError ?? l10n.projectIconUploadHint(48),
                key: const Key('projectIconHint'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _iconError != null
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (widget.initial == null && widget.teamName != null) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  key: const Key('projectTeamSwitch'),
                  contentPadding: EdgeInsets.zero,
                  value: _team,
                  onChanged: (v) => setState(() => _team = v),
                  secondary: const Icon(Icons.groups_outlined),
                  title: Text(l10n.teamProject),
                  subtitle: Text(
                    _team
                        ? l10n.teamProjectHint(widget.teamName!)
                        : l10n.teamPrivacyNote,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.commonSave)),
      ],
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    customBorder: const CircleBorder(),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected
              ? Theme.of(context).colorScheme.onSurface
              : Colors.transparent,
          width: 2.5,
        ),
      ),
      child: selected
          ? const Icon(Icons.check, size: 18, color: Colors.white)
          : null,
    ),
  );
}
