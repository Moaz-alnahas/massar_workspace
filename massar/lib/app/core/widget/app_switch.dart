import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:massar/app/core/resource/app_colors.dart';

/// The app's one on/off switch (dark mode, notifications, any setting).
///
/// A rounded track with a thumb that slides and grows a little when on; the
/// track fills with the brand's green ([AppColors.success]) so "on" reads at
/// a glance in light and dark mode alike. "On" is at the end of the line, so
/// it sits on the left in Arabic, like the platform switches.
///
/// Tap or drag it; it is announced as a switch with its state, has a 48 dp
/// touch target, and can be turned with the keyboard (Space / Enter).
class AppSwitch extends StatefulWidget {
  final bool value;

  /// Null disables the switch (drawn faded, not tappable).
  final ValueChanged<bool>? onChanged;

  /// Read by screen readers ("Dark mode, switch, on"). Leave null when the
  /// row around the switch already says what it is.
  final String? semanticLabel;

  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  static const double trackWidth = 52;
  static const double trackHeight = 32;
  static const double _padding = 4;
  static const Duration _duration = Duration(milliseconds: 220);

  @override
  State<AppSwitch> createState() => _AppSwitchState();
}

class _AppSwitchState extends State<AppSwitch> {
  bool _pressed = false;
  bool _focused = false;

  bool get _enabled => widget.onChanged != null;

  void _toggle() {
    if (!_enabled) return;
    HapticFeedback.selectionClick();
    widget.onChanged!(!widget.value);
  }

  void _onDragEnd(DragEndDetails details) {
    if (!_enabled) return;
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < 50) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Towards the end of the line means "on".
    final towardsEnd = rtl ? velocity < 0 : velocity > 0;
    if (towardsEnd != widget.value) _toggle();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final on = widget.value;

    final trackColor = on
        ? colors.success
        : (isDark ? colors.field : colors.muted.withValues(alpha: 0.28));
    final borderColor = on
        ? colors.success
        : (isDark ? colors.muted.withValues(alpha: 0.45) : Colors.transparent);
    final thumbColor = on || !isDark ? Colors.white : colors.muted;

    const thumbOff = AppSwitch.trackHeight - AppSwitch._padding * 2 - 4;
    const thumbOn = AppSwitch.trackHeight - AppSwitch._padding * 2;
    final thumbSize = _pressed ? thumbOn + 2 : (on ? thumbOn : thumbOff);

    final track = AnimatedContainer(
      duration: AppSwitch._duration,
      curve: Curves.easeOutCubic,
      width: AppSwitch.trackWidth,
      height: AppSwitch.trackHeight,
      padding: const EdgeInsets.all(AppSwitch._padding),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(AppSwitch.trackHeight / 2),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: _focused
            ? [
                BoxShadow(
                  color: colors.accent.withValues(alpha: 0.55),
                  spreadRadius: 3,
                ),
              ]
            : null,
      ),
      child: AnimatedAlign(
        duration: AppSwitch._duration,
        curve: Curves.easeOutBack,
        alignment: on
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: AnimatedContainer(
          duration: AppSwitch._duration,
          curve: Curves.easeOutCubic,
          width: thumbSize,
          height: thumbSize,
          decoration: BoxDecoration(
            color: thumbColor,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.18),
                blurRadius: 4,
                offset: const Offset(0, 1.5),
              ),
            ],
          ),
          child: AnimatedOpacity(
            duration: AppSwitch._duration,
            opacity: on ? 1 : 0,
            child: Icon(
              Icons.check_rounded,
              size: thumbSize * 0.62,
              color: colors.success,
            ),
          ),
        ),
      ),
    );

    return Semantics(
      container: true,
      toggled: on,
      enabled: _enabled,
      label: widget.semanticLabel,
      onTap: _enabled ? _toggle : null,
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          enabled: _enabled,
          mouseCursor:
              _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onShowFocusHighlight: (focused) => setState(() => _focused = focused),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _toggle();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _enabled ? _toggle : null,
            onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onHorizontalDragEnd: _enabled ? _onDragEnd : null,
            child: ConstrainedBox(
              // The visible switch is smaller than a finger: keep 48 dp to hit.
              constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: AnimatedOpacity(
                  duration: AppSwitch._duration,
                  opacity: _enabled ? 1 : 0.45,
                  child: track,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
