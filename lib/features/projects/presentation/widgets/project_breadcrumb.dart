import 'package:material_ui/material_ui.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/breakpoints.dart';
import '../../domain/project.dart';
import 'project_appearance.dart';

/// Fejléc: [vissza] • ikon Projekt / Jegyzet. Megmutatja, hol vagy.
///
/// Ha van [subtitle] (pl. a megnyitott jegyzet címe), a vissza nyíl balról
/// becsúszik, és megjelenik a „/ jegyzet” rész. Telefonon a jegyzet neve a
/// projekt alatt jelenik meg, és az ikon helyet ad neki.
class ProjectBreadcrumb extends StatefulWidget {
  const ProjectBreadcrumb({
    super.key,
    required this.project,
    required this.subtitle,
    required this.onBack,
    this.animateIn = false,
    this.subtitleTrailing,
  });

  final Project project;
  final String? subtitle;

  /// Az alcím után, jobbra (pl. a jegyzet szinkron állapota).
  final Widget? subtitleTrailing;
  final VoidCallback onBack;

  /// Másik oldalról (pl. az összefoglalóból) érkezve is animáljon: az
  /// alcím és a vissza gomb a projekt fejlécéből indulva úszik be.
  final bool animateIn;

  @override
  State<ProjectBreadcrumb> createState() => _ProjectBreadcrumbState();
}

class _ProjectBreadcrumbState extends State<ProjectBreadcrumb>
    with SingleTickerProviderStateMixin {
  /// Az előző (már bezárt) fejléc állapota. A jegyzet külön oldalon nyílik,
  /// így a projekt és a jegyzet fejléce két külön példány: ezekből tudjuk,
  /// hogy jegyzetet nyitottunk vagy zártunk be, és animálni kell.
  static String? _prevProjectId;
  static String? _prevSubtitle;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: _startValue,
  );

  /// Ugyanannál a projektnél a jegyzet megnyitása/bezárása az előző
  /// állapotból indul, és oda animál, ahova kell.
  late final bool _sameProject = _prevProjectId == widget.project.id;
  late final double _startValue = _sameProject
      ? (_prevSubtitle == null ? 0 : 1)
      : (widget.subtitle == null || widget.animateIn ? 0 : 1);
  late final _anim = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  /// Visszalépéskor is látszik az alcím, amíg el nem tűnik.
  late String _lastSubtitle;

  @override
  void initState() {
    super.initState();
    // Az előző állapotot a felülírás előtt olvassuk ki.
    _lastSubtitle =
        widget.subtitle ?? (_sameProject ? _prevSubtitle : null) ?? '';
    // Az eltűnt alcím ne maradjon (láthatatlanul) a fában: se a
    // képernyőolvasó, se a keresés ne találja meg.
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed &&
          widget.subtitle == null &&
          _lastSubtitle.isNotEmpty &&
          mounted) {
        setState(() => _lastSubtitle = '');
      }
    });
    if (widget.subtitle != null) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    _remember();
  }

  void _remember() {
    _prevProjectId = widget.project.id;
    _prevSubtitle = widget.subtitle;
  }

  @override
  void didUpdateWidget(ProjectBreadcrumb old) {
    super.didUpdateWidget(old);
    _remember();
    final name = widget.subtitle;
    if (name != null) {
      _lastSubtitle = name;
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = Breakpoints.isWide(context);
    final p = widget.project;
    final muted = theme.colorScheme.onSurfaceVariant;

    // A vissza gomb: a szélessége nő (ettől csúszik jobbra a többi), és
    // közben balról becsúszik.
    final back = SizeTransition(
      sizeFactor: _anim,
      axis: Axis.horizontal,
      alignment: AlignmentDirectional.centerEnd,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(_anim),
        child: FadeTransition(
          opacity: _anim,
          child: Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              key: const Key('breadcrumbBack'),
              visualDensity: VisualDensity.compact,
              tooltip: context.l10n.commonBack,
              icon: const Icon(Icons.arrow_back),
              onPressed: widget.subtitle == null ? null : widget.onBack,
            ),
          ),
        ),
      ),
    );

    // Az alcím: váltáskor áttűnik.
    final subtitleText = AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      child: Text(
        _lastSubtitle,
        key: ValueKey(_lastSubtitle),
        overflow: TextOverflow.ellipsis,
      ),
    );

    final avatar = ProjectAvatar(
      colorValue: p.colorValue,
      iconKey: p.iconKey,
      size: 32,
    );

    if (wide) {
      return Row(
        children: [
          back,
          avatar,
          const SizedBox(width: 12),
          // A projektnév legfeljebb 240 px; a maradék hely az alcímé
          // (jegyzet / feladat címe), egy sorban, amennyi kifér.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: Text(p.name, overflow: TextOverflow.ellipsis),
          ),
          // „/ jegyzet”: kinyílik a projektnév után.
          Flexible(
            child: SizeTransition(
              sizeFactor: _anim,
              axis: Axis.horizontal,
              alignment: AlignmentDirectional.centerStart,
              child: FadeTransition(
                opacity: _anim,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('  /  ', style: TextStyle(color: muted)),
                    Flexible(child: subtitleText),
                    if (widget.subtitleTrailing case final trailing?) ...[
                      const SizedBox(width: 8),
                      trailing,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    // Telefon: az alcím a projekt alatt, az ikon helyet ad.
    return Row(
      children: [
        back,
        SizeTransition(
          sizeFactor: ReverseAnimation(_anim),
          axis: Axis.horizontal,
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: avatar,
          ),
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, overflow: TextOverflow.ellipsis),
              SizeTransition(
                sizeFactor: _anim,
                alignment: Alignment.topCenter,
                child: FadeTransition(
                  opacity: _anim,
                  child: DefaultTextStyle.merge(
                    style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                    child: Row(
                      children: [
                        const Text('/ '),
                        if (widget.subtitleTrailing case final trailing?) ...[
                          Flexible(child: subtitleText),
                          const SizedBox(width: 6),
                          trailing,
                        ] else
                          Expanded(child: subtitleText),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
