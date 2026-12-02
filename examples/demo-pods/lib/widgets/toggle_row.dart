import 'package:flutter/material.dart';

import '../theme.dart';

class ToggleRow extends StatelessWidget {
  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticsLabel;

  const ToggleRow({
    super.key,
    required this.label,
    this.description,
    required this.value,
    this.onChanged,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    Widget row = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? () => onChanged!(!value) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Opacity(
                    opacity: enabled ? 1 : 0.45,
                    child: Text(label, style: AppText.rowLabel),
                  ),
                  if (description != null) ...[
                    const SizedBox(height: 2),
                    Opacity(
                      opacity: enabled ? 1 : 0.55,
                      child: Text(
                        description!,
                        style: AppText.bodySmall.copyWith(
                          color: AppColors.osGrey600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
    if (semanticsLabel != null) {
      row = Semantics(
        identifier: semanticsLabel,
        container: true,
        toggled: value,
        child: row,
      );
    }
    return row;
  }
}
