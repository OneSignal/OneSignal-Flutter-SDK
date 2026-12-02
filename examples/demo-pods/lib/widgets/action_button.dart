import 'package:flutter/material.dart';

import '../theme.dart';

// The default press overlay takes the label color, which turns white-on-red
// buttons pink.
final _pressOverlay = WidgetStateProperty.resolveWith<Color?>(
  (states) =>
      states.contains(WidgetState.pressed)
          ? Colors.black.withValues(alpha: 0.12)
          : null,
);

ButtonStyle _baseStyle({
  required Color background,
  required Color disabledBackground,
  required Color foreground,
  BorderSide? side,
}) {
  return ButtonStyle(
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled)
              ? disabledBackground
              : background,
    ),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled)
              ? AppColors.osGrey500
              : foreground,
    ),
    overlayColor: _pressOverlay,
    side: side == null ? null : WidgetStatePropertyAll(side),
    elevation: const WidgetStatePropertyAll(0),
    textStyle: const WidgetStatePropertyAll(AppText.button),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
    minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
    fixedSize: const WidgetStatePropertyAll(Size.fromHeight(40)),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}

final _primaryStyle = _baseStyle(
  background: AppColors.osPrimary,
  disabledBackground: AppColors.osNeutralBackground,
  foreground: Colors.white,
);

final _secondaryStyle = _baseStyle(
  background: Colors.transparent,
  disabledBackground: Colors.transparent,
  foreground: AppColors.osInk,
  side: const BorderSide(color: AppColors.osControlBorder, width: 1.5),
);

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? semanticsLabel;
  final ButtonStyle style;

  const _ActionButton({
    required this.label,
    required this.onPressed,
    required this.icon,
    required this.semanticsLabel,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    Widget button = SizedBox(
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: style,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: 8),
              ],
              Text(label, maxLines: 1),
            ],
          ),
        ),
      ),
    );
    if (semanticsLabel != null) {
      button = Semantics(
        identifier: semanticsLabel,
        container: true,
        child: button,
      );
    }
    return button;
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final String? semanticsLabel;

  const PrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) => _ActionButton(
    label: label,
    onPressed: onPressed,
    icon: icon,
    semanticsLabel: semanticsLabel,
    style: _primaryStyle,
  );
}

class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final String? semanticsLabel;

  const SecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) => _ActionButton(
    label: label,
    onPressed: onPressed,
    icon: null,
    semanticsLabel: semanticsLabel,
    style: _secondaryStyle,
  );
}

/// Lays out buttons two per row in equal columns; an odd last button spans
/// both. Callers omit hidden buttons from [children] so the rest reflow.
class ButtonGrid extends StatelessWidget {
  final List<Widget> children;

  const ButtonGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpacing.gap,
      children: [
        for (var i = 0; i < children.length; i += 2)
          if (i == children.length - 1)
            children[i]
          else
            Row(
              spacing: AppSpacing.gap,
              children: [
                Expanded(child: children[i]),
                Expanded(child: children[i + 1]),
              ],
            ),
      ],
    );
  }
}
