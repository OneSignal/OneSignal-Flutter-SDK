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
    Widget text = _ShrinkToFitText(
      isSet ? current : '—',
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

/// Shrinks down to [_minScale] so a full ID fits on one line, then ellipsizes.
class _ShrinkToFitText extends StatelessWidget {
  static const _minScale = 0.75;

  final String text;
  final TextStyle style;

  const _ShrinkToFitText(this.text, {required this.style});

  @override
  Widget build(BuildContext context) {
    final measureStyle = DefaultTextStyle.of(context).style.merge(style);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: measureStyle),
          textDirection: textDirection,
          textScaler: textScaler,
          maxLines: 1,
        )..layout();
        final fullWidth = painter.width;
        painter.dispose();

        var fontSize = measureStyle.fontSize!;
        if (fullWidth > constraints.maxWidth) {
          final scale = (constraints.maxWidth / fullWidth).clamp(
            _minScale,
            1.0,
          );
          // Floored so glyph rounding can't push it back over the edge.
          fontSize = (fontSize * scale * 10).floorToDouble() / 10;
        }
        return Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.end,
          style: style.copyWith(fontSize: fontSize),
        );
      },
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
