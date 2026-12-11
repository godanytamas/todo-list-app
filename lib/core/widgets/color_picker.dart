import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Egyszerű színválasztó: telítettség/világosság mező, színárnyalat csúszka
/// és hex mező (pl. #3A86FF).
class HsvColorPicker extends StatefulWidget {
  const HsvColorPicker({
    super.key,
    required this.color,
    required this.onChanged,
  });

  final Color color;
  final ValueChanged<Color> onChanged;

  @override
  State<HsvColorPicker> createState() => _HsvColorPickerState();
}

class _HsvColorPickerState extends State<HsvColorPicker> {
  late HSVColor _hsv = HSVColor.fromColor(widget.color);
  late final _hex = TextEditingController(text: _hexOf(widget.color));

  static String _hexOf(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _set(HSVColor hsv, {bool updateHex = true}) {
    setState(() => _hsv = hsv);
    final c = hsv.toColor();
    if (updateHex) _hex.text = _hexOf(c);
    widget.onChanged(c);
  }

  void _onHex(String text) {
    final t = text.trim().replaceFirst('#', '');
    if (t.length != 6) return;
    final v = int.tryParse(t, radix: 16);
    if (v == null) return;
    _set(HSVColor.fromColor(Color(0xFF000000 | v)), updateHex: false);
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.controlRadius);
    final hueColor = HSVColor.fromAHSV(1, _hsv.hue, 1, 1).toColor();
    return Column(
      key: const Key('hsvColorPicker'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Telítettség (vízszintesen) és világosság (függőlegesen).
        SizedBox(
          height: 140,
          child: LayoutBuilder(
            builder: (context, c) {
              void pick(Offset p) => _set(
                _hsv
                    .withSaturation((p.dx / c.maxWidth).clamp(0.0, 1.0))
                    .withValue(1 - (p.dy / c.maxHeight).clamp(0.0, 1.0)),
              );
              return MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  key: const Key('colorPickerArea'),
                  onTapDown: (d) => pick(d.localPosition),
                  onPanUpdate: (d) => pick(d.localPosition),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            gradient: LinearGradient(
                              colors: [Colors.white, hueColor],
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: radius,
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: _hsv.saturation * c.maxWidth - 8,
                        top: (1 - _hsv.value) * c.maxHeight - 8,
                        child: _Thumb(color: _hsv.toColor()),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        // Színárnyalat.
        SizedBox(
          height: 16,
          child: LayoutBuilder(
            builder: (context, c) {
              void pick(Offset p) => _set(
                _hsv.withHue((p.dx / c.maxWidth).clamp(0.0, 1.0) * 359.9),
              );
              return MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  key: const Key('colorPickerHue'),
                  onTapDown: (d) => pick(d.localPosition),
                  onPanUpdate: (d) => pick(d.localPosition),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            gradient: LinearGradient(
                              colors: [
                                for (var h = 0; h <= 360; h += 60)
                                  HSVColor.fromAHSV(1, h % 360, 1, 1).toColor(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: _hsv.hue / 360 * c.maxWidth - 8,
                        top: 0,
                        child: _Thumb(color: hueColor),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _hsv.toColor(),
                borderRadius: radius,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                key: const Key('colorPickerHex'),
                controller: _hex,
                maxLength: 7,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[#0-9a-fA-F]')),
                ],
                decoration: const InputDecoration(
                  counterText: '',
                  hintText: '#RRGGBB',
                ),
                onChanged: _onHex,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: 16,
      height: 16,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
      ),
    ),
  );
}
