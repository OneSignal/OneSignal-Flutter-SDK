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

    return CardRow(
      label: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: text),
          if (copyable && isSet) _CopyButton(label: label, value: current),
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  final String label;
  final String value;

  const _CopyButton({required this.label, required this.value});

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
        // Widens the tap target sideways so the row stays 24 tall.
        child: const SizedBox(
          width: 36,
          height: 24,
          child: Align(
            alignment: Alignment.centerRight,
            child: Icon(
              Icons.content_copy_outlined,
              size: 14,
              color: AppColors.osGrey600,
            ),
          ),
        ),
      ),
    );
  }
}
