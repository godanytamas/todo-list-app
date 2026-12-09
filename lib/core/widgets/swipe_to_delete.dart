import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/app_theme.dart';
import 'blob_decoration.dart';
import 'breakpoints.dart';
import '../theme/app_font_sizes.dart';

/// Egy rejtett művelet, ami balra húzáskor előjön.
class SwipeAction {
  const SwipeAction({
    required this.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final Key key;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

/// Telefonon az elemet jobbról balra húzva előjönnek a rejtett műveletek
/// ([actions], pl. Archiválás) és a Törlés. Ha tovább húzod (a szélesség
/// több mint felén túl), elengedéskor rögtön töröl. Széles képernyőn
/// (egér) nincs húzás, ott a gombok és menük működnek.
///
/// Törlés után az elem azonnal eltűnik (nem várja meg a szinkront), és az
/// [onDelete] fut.
class SwipeToDelete extends StatefulWidget {
  const SwipeToDelete({
    super.key,
    required this.itemKey,
    required this.onDelete,
    required this.child,
    this.actions = const [],
  });

  /// Az elem egyedi kulcsa (pl. az azonosítója).
  final String itemKey;
  final VoidCallback onDelete;
  final List<SwipeAction> actions;
  final Widget child;

  /// Egy gomb szélessége a felfedett sávban.
  static const actionWidth = 84.0;

  @override
  State<SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<SwipeToDelete>
    with TickerProviderStateMixin {
  /// Az éppen nyitott (vagy húzott) elem: egyszerre csak egy lehet nyitva,
  /// egy másik elem húzásakor az előző magától bezárul.
  static final _active = ValueNotifier<_SwipeToDeleteState?>(null);

  late final _anim = AnimationController.unbounded(vsync: this)
    ..addListener(_syncTakeover);

  /// Hosszú húzásnál a Törlés gomb animálva tölti ki a teljes sávot
  /// (0: minden gomb látszik, 1: csak a Törlés).
  late final _takeover = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  bool _gone = false;
  double _width = 0;

  double get _offset => _anim.value; // negatív: balra húzva
  double get _reveal => SwipeToDelete.actionWidth * (widget.actions.length + 1);
  bool get _pastDelete => -_offset > math.max(_reveal + 24, _width * 0.55);

  @override
  void initState() {
    super.initState();
    _active.addListener(_onActiveChanged);
  }

  void _syncTakeover() {
    final forward =
        _takeover.status == AnimationStatus.forward ||
        _takeover.status == AnimationStatus.completed;
    if (_pastDelete && !forward) {
      unawaited(_takeover.forward());
    } else if (!_pastDelete && forward) {
      unawaited(_takeover.reverse());
    }
  }

  void _onActiveChanged() {
    if (_active.value != this && _offset != 0 && !_gone) {
      unawaited(_animateTo(0));
    }
  }

  @override
  void didUpdateWidget(SwipeToDelete old) {
    super.didUpdateWidget(old);
    if (old.itemKey != widget.itemKey) {
      _gone = false;
      _anim.value = 0;
      _takeover.value = 0;
    }
  }

  @override
  void dispose() {
    _active.removeListener(_onActiveChanged);
    if (_active.value == this) _active.value = null;
    _anim.dispose();
    _takeover.dispose();
    super.dispose();
  }

  Future<void> _animateTo(double target) => _anim.animateTo(
    target,
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOutCubic,
  );

  void _onDragStart(DragStartDetails d) => _active.value = this;

  void _onDragUpdate(DragUpdateDetails d) {
    _anim.value = (_offset + d.delta.dx).clamp(-_width, 0.0);
  }

  void _onDragEnd(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (_pastDelete) {
      unawaited(_delete());
    } else if (-_offset > _reveal / 2 || v < -800) {
      unawaited(_animateTo(-_reveal));
    } else {
      unawaited(_animateTo(0));
    }
  }

  Future<void> _delete() async {
    await _animateTo(-_width);
    if (!mounted) return;
    setState(() => _gone = true);
    widget.onDelete();
  }

  void _run(VoidCallback action) {
    unawaited(_animateTo(0));
    action();
  }

  @override
  Widget build(BuildContext context) {
    if (_gone) return const SizedBox.shrink();
    if (Breakpoints.isWide(context)) return widget.child;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final delete = SwipeAction(
      key: Key('swipeDelete-${widget.itemKey}'),
      icon: Icons.delete_outline,
      label: l10n.commonDelete,
      color: scheme.error,
      onTap: () => unawaited(_delete()),
    );
    final all = [...widget.actions, delete];
    const radius = AppTheme.cardRadius;
    final cardColor = Theme.of(context).cardTheme.color ?? scheme.surface;
    return LayoutBuilder(
      builder: (context, c) {
        _width = c.maxWidth;
        return GestureDetector(
          onHorizontalDragStart: _onDragStart,
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: _onDragEnd,
          child: AnimatedBuilder(
            animation: Listenable.merge([_anim, _takeover]),
            builder: (context, child) {
              final shown = -_offset;
              final t = Curves.easeOutCubic.transform(_takeover.value);
              // A többi gomb t arányban összezsugorodik, a helyét a Törlés
              // tölti ki.
              final each = shown / all.length;
              return Stack(
                children: [
                  // A gombsáv és a kártya érintkező sarkai szögletesek: a sáv
                  // csak a külső (jobb) oldalon kerekített, és a kártya alá
                  // is benyúlik egy sarokrádiusznyit.
                  if (shown > 0)
                    Positioned(
                      top: 0,
                      bottom: 0,
                      right: 0,
                      width: shown + radius,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(AppTheme.cardRadius),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: radius,
                              child: ColoredBox(
                                color: Color.lerp(
                                  all.first.color,
                                  delete.color,
                                  t,
                                )!,
                              ),
                            ),
                            for (final a in all)
                              if (identical(a, delete))
                                Expanded(child: _ActionButton(a, _run))
                              else if (t < 1)
                                SizedBox(
                                  width: each * (1 - t),
                                  child: _ActionButton(a, _run),
                                ),
                          ],
                        ),
                      ),
                    ),
                  Transform.translate(
                    // Kulccsal a tartalom állapota megmarad nyitáskor is.
                    key: const ValueKey('swipeContent'),
                    offset: Offset(_offset, 0),
                    child: Stack(
                      children: [
                        // Nyitott állapotban a kártya jobb oldali sarkai mögé
                        // kártyaszínű folt kerül, így ott szögletesnek látszik.
                        Positioned(
                          top: 0,
                          bottom: 0,
                          right: 0,
                          width: radius,
                          child: ColoredBox(
                            color: shown > 0 ? cardColor : Colors.transparent,
                          ),
                        ),
                        child!,
                      ],
                    ),
                  ),
                  // Nyitott állapotban az elemre koppintva bezárul.
                  if (shown > 0)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: math.max(0, _width - shown),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => unawaited(_animateTo(0)),
                      ),
                    ),
                ],
              );
            },
            child: widget.child,
          ),
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton(this.action, this.run);

  final SwipeAction action;
  final void Function(VoidCallback) run;

  @override
  Widget build(BuildContext context) {
    // Világos gombon (pl. sötét témában a piros törlés) sötét felirat.
    final fg = onColor(action.color);
    return Material(
      key: action.key,
      color: action.color,
      child: InkWell(
        onTap: () => run(action.onTap),
        child: ClipRect(
          child: OverflowBox(
            maxWidth: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(action.icon, color: fg),
                const SizedBox(height: 4),
                Text(
                  action.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: fg,
                    fontSize: AppFontSizes.swipeActionLabel,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
