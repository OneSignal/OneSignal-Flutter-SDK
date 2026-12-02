import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

const _deviceChannel = MethodChannel('com.onesignal.sdkdemo/device');

Future<bool>? _osConfirmsCopyFuture;

/// Android 13+ shows its own clipboard preview, which a snackbar would cover.
Future<bool> _osConfirmsCopy() =>
    _osConfirmsCopyFuture ??= () async {
      if (defaultTargetPlatform != TargetPlatform.android) return false;
      try {
        final sdkInt = await _deviceChannel.invokeMethod<int>('sdkInt');
        return (sdkInt ?? 0) >= 33;
      } catch (_) {
        return false;
      }
    }();

/// Label on the left, [trailing] on the right, per styles.md "Card Rows".
class CardRow extends StatelessWidget {
  final String label;
  final Widget trailing;

  const CardRow({super.key, required this.label, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: Row(
        children: [
          Text(label, style: AppText.rowLabel),
          const SizedBox(width: 12),
          Expanded(
            child: Align(alignment: Alignment.centerRight, child: trailing),
          ),
        ],
      ),
    );
  }
}

/// Read-only value row. Shows "—" when [value] is unset and, with [copyable],
/// a copy button while it is set.
class CardKvRow extends StatelessWidget {
  final String label;
  final String? value;
  final String? valueSemanticsLabel;
  final bool copyable;

  const CardKvRow({
    super.key,
    required this.label,
    required this.value,
    this.valueSemanticsLabel,
    this.copyable = false,
  });

  @override
  Widget build(BuildContext context) {
    final current = value;
    final isSet = current != null && current.isNotEmpty;
    Widget text = Text(
      isSet ? current : '—',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: AppText.bodySmall.copyWith(
        color: isSet ? AppColors.osGrey700 : AppColors.osGrey500,
      ),
    );
    if (valueSemanticsLabel != null) {
      text = Semantics(
        identifier: valueSemanticsLabel,
        container: true,
        child: text,
      );
    }

    final valueRow = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: text),
        if (copyable && isSet) ...[
          const SizedBox(width: _copyGap),
          const Icon(
            Icons.content_copy_outlined,
            size: _copyIconSize,
            color: AppColors.osGrey600,
          ),
        ],
      ],
    );

    return CardRow(
      label: label,
      trailing:
          copyable && isSet
              ? SizedBox(
                height: _copyTargetHeight,
                child: Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    valueRow,
                    Positioned(
                      top: 0,
                      right: 0,
                      bottom: 0,
                      width: _copyTargetWidth,
                      child: _CopyTarget(label: label, value: current),
                    ),
                  ],
                ),
              )
              : valueRow,
    );
  }
}

const _copyIconSize = 14.0;
const _copyGap = 8.0;
const _copyTargetHeight = 24.0;
// Overlaps the end of the value, like a platform-extended touch target, so the
// gap stays tight without shrinking the target to the 14 glyph.
const _copyTargetWidth = 40.0;

class _CopyTarget extends StatelessWidget {
  final String label;
  final String value;

  const _CopyTarget({required this.label, required this.value});

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (await _osConfirmsCopy() || !context.mounted) return;
    context.showSnackBar('Copied $label');
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Copy $label',
      excludeSemantics: true,
      onTap: () => _copy(context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _copy(context),
      ),
    );
  }
}
