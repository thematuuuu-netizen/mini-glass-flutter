// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

import '../design/tokens.dart';

/// The house pressable (skill 18, `references/pressable.md`): every tap the
/// app makes itself (not the kit's controls, which press as the kit
/// defines) goes through it. The whole box takes the tap (skill 21,
/// gesture-detector-hit-area); a press sinks it a little (scale 0.975 over
/// 90ms, none with reduced motion); a tap clicks (skill 21, haptic-
/// feedback); it is a button to screen readers.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onPressed,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onPressed;

  /// For a pressable with no text of its own (an icon or a photo).
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _set(bool pressed) {
    if (_pressed != pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final VoidCallback? onPressed = widget.onPressed;
    final bool enabled = onPressed != null;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final double scale = _pressed && enabled ? t.pressScale : 1;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: enabled ? () => _set(false) : null,
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onPressed();
              }
            : null,
        child: AnimatedScale(
          scale: scale,
          duration: reduce ? Duration.zero : t.press,
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}
