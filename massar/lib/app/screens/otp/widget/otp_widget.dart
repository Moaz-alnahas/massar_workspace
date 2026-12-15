import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

/// Rebuilds every second with the time left until [expiresAt].
/// The clock is passed in (the bloc's) so it can be faked in tests.
class OtpCountdown extends StatefulWidget {
  final DateTime? expiresAt;
  final DateTime Function() now;
  final Widget Function(BuildContext context, Duration remaining) builder;

  const OtpCountdown({
    super.key,
    required this.expiresAt,
    required this.now,
    required this.builder,
  });

  @override
  State<OtpCountdown> createState() => _OtpCountdownState();
}

class _OtpCountdownState extends State<OtpCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final expiresAt = widget.expiresAt;
    var remaining = expiresAt == null
        ? Duration.zero
        : expiresAt.difference(widget.now());

    if (remaining.isNegative) remaining = Duration.zero;

    return widget.builder(context, remaining);
  }
}

/// "0:42"
String formatRemaining(Duration remaining) {
  final seconds = remaining.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// "+963 981 174 823" for Syrian numbers, "+" and the digits otherwise.
String formatPhone(String digits) {
  if (digits.length == 12 && digits.startsWith('963')) {
    return '+963 ${digits.substring(3, 6)} ${digits.substring(6, 9)} ${digits.substring(9)}';
  }
  return '+$digits';
}

/// The six code boxes. One invisible text field receives the typing (so the
/// keyboard, paste and deleting behave as in any text field) and the boxes
/// show what it holds: a filled box per digit and a highlight where the next
/// digit goes.
class OtpCodeInput extends StatefulWidget {
  static const length = 6;

  final TextEditingController controller;

  /// The keyboard's "done" key.
  final ValueChanged<String> onSubmitted;

  /// Every change to the digits.
  final VoidCallback? onEdited;

  /// All [length] digits are in.
  final ValueChanged<String>? onCompleted;

  /// Draws the boxes red (the last code was refused).
  final bool hasError;

  const OtpCodeInput({
    super.key,
    required this.controller,
    required this.onSubmitted,
    this.onEdited,
    this.onCompleted,
    this.hasError = false,
  });

  @override
  State<OtpCodeInput> createState() => _OtpCodeInputState();
}

class _OtpCodeInputState extends State<OtpCodeInput> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    widget.onEdited?.call();
    if (value.length == OtpCodeInput.length) widget.onCompleted?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final gap = 8.h;

    return Directionality(
      // Digits always run left to right, in Arabic too.
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boxWidth = ((constraints.maxWidth - gap * (OtpCodeInput.length - 1)) /
                  OtpCodeInput.length)
              .clamp(0.0, 56.h)
              .toDouble();
          final boxHeight = 60.h;

          return ListenableBuilder(
            listenable: Listenable.merge([widget.controller, _focusNode]),
            builder: (context, _) {
              final digits = widget.controller.text;
              final focused = _focusNode.hasFocus;

              return SizedBox(
                height: boxHeight,
                child: Stack(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < OtpCodeInput.length; i++) ...[
                          if (i > 0) SizedBox(width: gap),
                          _CodeBox(
                            width: boxWidth,
                            height: boxHeight,
                            digit: i < digits.length ? digits[i] : null,
                            active: focused &&
                                (i == digits.length ||
                                    (i == OtpCodeInput.length - 1 &&
                                        digits.length == OtpCodeInput.length)),
                            hasError: widget.hasError,
                            colors: colors,
                          ),
                        ],
                      ],
                    ),
                    // On top, invisible: a tap anywhere on the boxes types.
                    Positioned.fill(
                      child: TextField(
                        controller: widget.controller,
                        focusNode: _focusNode,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        maxLength: OtpCodeInput.length,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        onChanged: _onChanged,
                        onSubmitted: widget.onSubmitted,
                        showCursor: false,
                        enableInteractiveSelection: false,
                        style: const TextStyle(color: Colors.transparent),
                        cursorColor: Colors.transparent,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _CodeBox extends StatelessWidget {
  final double width;
  final double height;
  final String? digit;
  final bool active;
  final bool hasError;
  final AppColors colors;

  const _CodeBox({
    required this.width,
    required this.height,
    required this.digit,
    required this.active,
    required this.hasError,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? colors.error
        : active
            ? colors.onSheet
            : digit != null
                ? colors.onSheet.withValues(alpha: 0.25)
                : Colors.transparent;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.field,
        borderRadius: BorderRadius.circular(14.h),
        border: Border.all(color: borderColor, width: active || hasError ? 2 : 1.5),
      ),
      child: Text(
        digit ?? '',
        style: TextStyle(
          color: colors.onField,
          fontSize: 26.h,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
