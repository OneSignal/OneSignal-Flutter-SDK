import 'package:flutter/material.dart';

import '../theme.dart';

// Rows carry no vertical padding, so the card's padding sets the list's top
// and bottom edge. The divider sits below center: the row above ends in
// descender space and the row below starts with ascender space, so equal
// padding reads as closer to the row above.
const _dividerAbove = 5.0;
const _dividerBelow = 1.0;
const _stateSlotHeight = 20.0;
const _removeButtonSize = 28.0;
const _removeIconSize = 16.0;

class _ItemDivider extends StatelessWidget {
  final double below;

  const _ItemDivider({this.below = _dividerBelow});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: _dividerAbove, bottom: below),
    child: const Divider(height: 1),
  );
}

class _RemoveButton extends StatelessWidget {
  final String identifier;
  final String label;
  final VoidCallback onTap;

  const _RemoveButton({
    required this.identifier,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      // Lines the X up with the card's content edge.
      offset: const Offset((_removeButtonSize - _removeIconSize) / 2, 0),
      child: Semantics(
        identifier: identifier,
        container: true,
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: const SizedBox.square(
            dimension: _removeButtonSize,
            child: Icon(
              Icons.close,
              size: _removeIconSize,
              color: AppColors.osGrey600,
            ),
          ),
        ),
      ),
    );
  }
}

class PairItem extends StatelessWidget {
  final String sectionKey;
  final String keyText;
  final String valueText;
  final VoidCallback? onDelete;

  const PairItem({
    super.key,
    required this.sectionKey,
    required this.keyText,
    required this.valueText,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                identifier: '${sectionKey}_pair_key_$keyText',
                container: true,
                child: Text(
                  keyText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.rowLabel,
                ),
              ),
              Semantics(
                identifier: '${sectionKey}_pair_value_$keyText',
                container: true,
                child: Text(
                  valueText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySmall.copyWith(color: AppColors.osGrey600),
                ),
              ),
            ],
          ),
        ),
        if (onDelete != null)
          _RemoveButton(
            identifier: '${sectionKey}_remove_$keyText',
            label: 'Remove $keyText',
            onTap: onDelete!,
          ),
      ],
    );
  }
}

class SingleItem extends StatelessWidget {
  final String sectionKey;
  final String text;
  final VoidCallback onDelete;

  const SingleItem({
    super.key,
    required this.sectionKey,
    required this.text,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            identifier: '${sectionKey}_value_$text',
            container: true,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.bodyMedium,
            ),
          ),
        ),
        _RemoveButton(
          identifier: '${sectionKey}_remove_$text',
          label: 'Remove $text',
          onTap: onDelete,
        ),
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  final String text;
  final String? sectionKey;

  const EmptyState({super.key, required this.text, this.sectionKey});

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: AppText.bodySmall.copyWith(color: AppColors.osGrey500),
    );
    return SizedBox(
      height: _stateSlotHeight,
      child: Center(
        child:
            sectionKey == null
                ? label
                : Semantics(
                  identifier: '${sectionKey}_empty',
                  container: true,
                  child: label,
                ),
      ),
    );
  }
}

class LoadingState extends StatelessWidget {
  final String? sectionKey;

  const LoadingState({super.key, this.sectionKey});

  @override
  Widget build(BuildContext context) {
    const indicator = SizedBox.square(
      dimension: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: AppColors.osPrimary,
      ),
    );
    return SizedBox(
      height: _stateSlotHeight,
      child: Center(
        child:
            sectionKey == null
                ? indicator
                : Semantics(
                  identifier: '${sectionKey}_loading',
                  container: true,
                  child: indicator,
                ),
      ),
    );
  }
}

class PairList extends StatelessWidget {
  final String sectionKey;
  final List<MapEntry<String, String>> items;
  final String emptyText;
  final bool loading;
  final void Function(String key)? onDelete;

  const PairList({
    super.key,
    required this.sectionKey,
    required this.items,
    required this.emptyText,
    this.loading = false,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return loading
          ? LoadingState(sectionKey: sectionKey)
          : EmptyState(text: emptyText, sectionKey: sectionKey);
    }

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          PairItem(
            key: ValueKey('${items[i].key}_${items[i].value}'),
            sectionKey: sectionKey,
            keyText: items[i].key,
            valueText: items[i].value,
            onDelete: onDelete != null ? () => onDelete!(items[i].key) : null,
          ),
          if (i < items.length - 1) const _ItemDivider(),
        ],
      ],
    );
  }
}

class CollapsibleList extends StatefulWidget {
  final String sectionKey;
  final List<String> items;
  final String emptyText;
  final void Function(String item) onDelete;
  final int maxVisible;
  final bool loading;

  const CollapsibleList({
    super.key,
    required this.sectionKey,
    required this.items,
    required this.emptyText,
    required this.onDelete,
    this.maxVisible = 5,
    this.loading = false,
  });

  @override
  State<CollapsibleList> createState() => _CollapsibleListState();
}

class _CollapsibleListState extends State<CollapsibleList> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return widget.loading
          ? LoadingState(sectionKey: widget.sectionKey)
          : EmptyState(text: widget.emptyText, sectionKey: widget.sectionKey);
    }

    final collapsible = widget.items.length > widget.maxVisible;
    final visibleItems =
        collapsible && !_expanded
            ? widget.items.take(widget.maxVisible).toList()
            : widget.items;
    final hidden = widget.items.length - widget.maxVisible;
    final linkStyle = AppText.bodyMedium.copyWith(
      color: AppColors.osPrimary,
      fontWeight: FontWeight.w500,
    );

    return Column(
      children: [
        for (var i = 0; i < visibleItems.length; i++) ...[
          SingleItem(
            key: ValueKey(visibleItems[i]),
            sectionKey: widget.sectionKey,
            text: visibleItems[i],
            onDelete: () => widget.onDelete(visibleItems[i]),
          ),
          if (i < visibleItems.length - 1) const _ItemDivider(),
        ],
        if (collapsible) ...[
          const _ItemDivider(below: 0),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_expanded ? 'Show less' : '$hidden more', style: linkStyle),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                    color: AppColors.osPrimary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
