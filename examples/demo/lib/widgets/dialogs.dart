import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/tooltip_helper.dart';
import '../theme.dart';
import 'app_text_field.dart';

const _fieldGap = SizedBox(height: 12);

/// Shared dialog chrome per styles.md "Dialogs": top-anchored below the safe
/// area, 20 content padding, compact action row.
class AppDialog extends StatelessWidget {
  final String title;
  final String? titleIdentifier;
  final Widget content;
  final List<Widget> actions;

  const AppDialog({
    super.key,
    required this.title,
    this.titleIdentifier,
    required this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    Widget titleText = Text(title);
    if (titleIdentifier != null) {
      titleText = Semantics(
        identifier: titleIdentifier,
        container: true,
        child: titleText,
      );
    }
    return AlertDialog(
      // Dialog doesn't apply the top safe area, so top-anchored dialogs add it.
      insetPadding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 24,
        16,
        24,
      ),
      scrollable: true,
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      actionsPadding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      title: titleText,
      content: SizedBox(width: double.maxFinite, child: content),
      actions: actions,
    );
  }
}

class DialogAction extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final String? identifier;
  final bool isCancel;

  const DialogAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.identifier,
    this.isCancel = false,
  });

  const DialogAction.cancel({super.key, required this.onPressed})
    : label = 'Cancel',
      identifier = null,
      isCancel = true;

  @override
  Widget build(BuildContext context) {
    Widget button = TextButton(
      onPressed: onPressed,
      style: isCancel
          ? TextButton.styleFrom(foregroundColor: AppColors.osGrey700)
          : null,
      child: Text(label),
    );
    if (identifier != null) {
      button = Semantics(
        identifier: identifier,
        container: true,
        button: true,
        child: button,
      );
    }
    return button;
  }
}

/// A radio or checkbox row per styles.md "Radio and Checkbox Rows": the
/// control sits on the content edge and the whole row is tappable.
class _ChoiceRow extends StatelessWidget {
  final Widget control;
  final String label;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.control,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox.square(dimension: 20, child: control),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: AppText.bodyLarge)),
          ],
        ),
      ),
    );
  }
}

const _compactControl = VisualDensity(
  horizontal: VisualDensity.minimumDensity,
  vertical: VisualDensity.minimumDensity,
);

class _InputField extends StatelessWidget {
  final String identifier;
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final String? hint;
  final String? errorText;
  final int? maxLines;
  final ValueChanged<String>? onChanged;

  const _InputField({
    required this.identifier,
    required this.controller,
    required this.label,
    this.keyboardType,
    this.hint,
    this.errorText,
    this.maxLines = 1,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: identifier,
      container: true,
      child: AppTextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: errorText,
        ),
        keyboardType: keyboardType,
        maxLines: maxLines,
        onChanged: onChanged,
      ),
    );
  }
}

// Single input dialog (login, email, sms)
class SingleInputDialog extends StatefulWidget {
  final String title;
  final String fieldLabel;
  final String confirmLabel;
  final TextInputType keyboardType;
  final String? semanticsLabel;

  const SingleInputDialog({
    super.key,
    required this.title,
    required this.fieldLabel,
    this.confirmLabel = 'Add',
    this.keyboardType = TextInputType.text,
    this.semanticsLabel,
  });

  @override
  State<SingleInputDialog> createState() => _SingleInputDialogState();
}

class _SingleInputDialogState extends State<SingleInputDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      content: _InputField(
        identifier: widget.semanticsLabel ?? '${widget.fieldLabel}_input',
        controller: _controller,
        label: widget.fieldLabel,
        keyboardType: widget.keyboardType,
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: widget.confirmLabel,
          identifier: 'singleinput_confirm_button',
          onPressed: _controller.text.isEmpty
              ? null
              : () => Navigator.pop(context, _controller.text),
        ),
      ],
    );
  }
}

typedef UserJwtInput = ({String externalId, String? token});

// External user id plus JWT (login, update user JWT)
class UserJwtDialog extends StatefulWidget {
  final String title;
  final String confirmLabel;
  final String tokenLabel;
  final bool tokenRequired;
  final String? initialExternalId;
  final String externalIdSemanticsLabel;
  final String tokenSemanticsLabel;
  final String confirmSemanticsLabel;

  const UserJwtDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.tokenLabel,
    required this.tokenRequired,
    this.initialExternalId,
    required this.externalIdSemanticsLabel,
    required this.tokenSemanticsLabel,
    required this.confirmSemanticsLabel,
  });

  @override
  State<UserJwtDialog> createState() => _UserJwtDialogState();
}

class _UserJwtDialogState extends State<UserJwtDialog> {
  late final _externalIdController = TextEditingController(
    text: widget.initialExternalId,
  );
  final _tokenController = TextEditingController();

  @override
  void dispose() {
    _externalIdController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  String get _externalId => _externalIdController.text.trim();
  // A JWT has no whitespace; a pasted token can wrap across lines.
  String get _token => _tokenController.text.replaceAll(RegExp(r'\s'), '');

  bool get _isValid =>
      _externalId.isNotEmpty && (!widget.tokenRequired || _token.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _InputField(
            identifier: widget.externalIdSemanticsLabel,
            controller: _externalIdController,
            label: 'External User Id',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          _InputField(
            identifier: widget.tokenSemanticsLabel,
            controller: _tokenController,
            label: widget.tokenLabel,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: widget.confirmLabel,
          identifier: widget.confirmSemanticsLabel,
          onPressed: _isValid
              ? () => Navigator.pop<UserJwtInput>(context, (
                  externalId: _externalId,
                  token: _token.isEmpty ? null : _token,
                ))
              : null,
        ),
      ],
    );
  }
}

// Key-value pair input dialog (single pair)
class PairInputDialog extends StatefulWidget {
  final String title;
  final String keyLabel;
  final String valueLabel;
  final String? keySemanticsLabel;
  final String? valueSemanticsLabel;

  const PairInputDialog({
    super.key,
    required this.title,
    this.keyLabel = 'Key',
    this.valueLabel = 'Value',
    this.keySemanticsLabel,
    this.valueSemanticsLabel,
  });

  @override
  State<PairInputDialog> createState() => _PairInputDialogState();
}

class _PairInputDialogState extends State<PairInputDialog> {
  final _keyController = TextEditingController();
  final _valueController = TextEditingController();

  @override
  void dispose() {
    _keyController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _keyController.text.isNotEmpty && _valueController.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      content: Row(
        children: [
          Expanded(
            child: _InputField(
              identifier:
                  widget.keySemanticsLabel ?? '${widget.keyLabel}_input',
              controller: _keyController,
              label: widget.keyLabel,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _InputField(
              identifier:
                  widget.valueSemanticsLabel ?? '${widget.valueLabel}_input',
              controller: _valueController,
              label: widget.valueLabel,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: 'Add',
          identifier: 'singlepair_confirm_button',
          onPressed: _isValid
              ? () => Navigator.pop(
                  context,
                  MapEntry(_keyController.text, _valueController.text),
                )
              : null,
        ),
      ],
    );
  }
}

// Multi-pair input dialog (dynamic rows)
class MultiPairInputDialog extends StatefulWidget {
  final String title;
  final String keyLabel;
  final String valueLabel;

  const MultiPairInputDialog({
    super.key,
    required this.title,
    this.keyLabel = 'Key',
    this.valueLabel = 'Value',
  });

  @override
  State<MultiPairInputDialog> createState() => _MultiPairInputDialogState();
}

class _MultiPairInputDialogState extends State<MultiPairInputDialog> {
  final List<TextEditingController> _keyControllers = [];
  final List<TextEditingController> _valueControllers = [];

  @override
  void initState() {
    super.initState();
    _addRow();
  }

  @override
  void dispose() {
    for (final c in [..._keyControllers, ..._valueControllers]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addRow() {
    final keyC = TextEditingController();
    final valC = TextEditingController();
    keyC.addListener(() => setState(() {}));
    valC.addListener(() => setState(() {}));
    _keyControllers.add(keyC);
    _valueControllers.add(valC);
    setState(() {});
  }

  void _removeRow(int index) {
    _keyControllers.removeAt(index).dispose();
    _valueControllers.removeAt(index).dispose();
    setState(() {});
  }

  bool get _allValid {
    for (var i = 0; i < _keyControllers.length; i++) {
      if (_keyControllers[i].text.isEmpty ||
          _valueControllers[i].text.isEmpty) {
        return false;
      }
    }
    return _keyControllers.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < _keyControllers.length; i++) ...[
            if (i > 0) const Divider(height: 25),
            Row(
              children: [
                Expanded(
                  child: _InputField(
                    identifier: 'multipair_key_$i',
                    controller: _keyControllers[i],
                    label: widget.keyLabel,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _InputField(
                    identifier: 'multipair_value_$i',
                    controller: _valueControllers[i],
                    label: widget.valueLabel,
                  ),
                ),
                if (_keyControllers.length > 1)
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 20,
                      color: AppColors.osGrey600,
                    ),
                    tooltip: 'Remove row',
                    onPressed: () => _removeRow(i),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 4),
          Semantics(
            identifier: 'multipair_add_row_button',
            container: true,
            button: true,
            child: TextButton.icon(
              onPressed: _addRow,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Row'),
            ),
          ),
        ],
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: 'Add All',
          identifier: 'multipair_confirm_button',
          onPressed: _allValid
              ? () {
                  final pairs = <String, String>{};
                  for (var i = 0; i < _keyControllers.length; i++) {
                    pairs[_keyControllers[i].text] = _valueControllers[i].text;
                  }
                  Navigator.pop(context, pairs);
                }
              : null,
        ),
      ],
    );
  }
}

// Multi-select remove dialog
class MultiSelectRemoveDialog extends StatefulWidget {
  final String title;
  final List<MapEntry<String, String>> items;

  const MultiSelectRemoveDialog({
    super.key,
    required this.title,
    required this.items,
  });

  @override
  State<MultiSelectRemoveDialog> createState() =>
      _MultiSelectRemoveDialogState();
}

class _MultiSelectRemoveDialogState extends State<MultiSelectRemoveDialog> {
  final Set<String> _selected = {};

  void _toggle(String key) {
    setState(() {
      if (!_selected.remove(key)) _selected.add(key);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: widget.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in widget.items)
            _ChoiceRow(
              label: item.key,
              onTap: () => _toggle(item.key),
              control: Semantics(
                identifier: 'remove_checkbox_${item.key}',
                container: true,
                child: Checkbox(
                  value: _selected.contains(item.key),
                  onChanged: (_) => _toggle(item.key),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: _compactControl,
                ),
              ),
            ),
        ],
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: 'Remove (${_selected.length})',
          identifier: 'multiselect_confirm_button',
          onPressed: _selected.isEmpty
              ? null
              : () => Navigator.pop(context, _selected.toList()),
        ),
      ],
    );
  }
}

// Outcome dialog
class OutcomeDialog extends StatefulWidget {
  const OutcomeDialog({super.key});

  @override
  State<OutcomeDialog> createState() => _OutcomeDialogState();
}

enum OutcomeType { normal, unique, withValue }

class _OutcomeDialogState extends State<OutcomeDialog> {
  final _nameController = TextEditingController();
  final _valueController = TextEditingController();
  OutcomeType _type = OutcomeType.normal;

  @override
  void dispose() {
    _nameController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  bool get _isValid {
    if (_nameController.text.isEmpty) return false;
    if (_type == OutcomeType.withValue) {
      return double.tryParse(_valueController.text) != null;
    }
    return true;
  }

  Widget _radio(OutcomeType type, String label, String identifier) {
    return Semantics(
      identifier: identifier,
      container: true,
      button: true,
      child: _ChoiceRow(
        label: label,
        onTap: () => setState(() => _type = type),
        control: Radio<OutcomeType>(
          value: type,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: _compactControl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Send Outcome',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioGroup<OutcomeType>(
            groupValue: _type,
            onChanged: (v) => setState(() => _type = v ?? _type),
            child: Column(
              children: [
                _radio(
                  OutcomeType.normal,
                  'Normal Outcome',
                  'outcome_type_normal_radio',
                ),
                _radio(
                  OutcomeType.unique,
                  'Unique Outcome',
                  'outcome_type_unique_radio',
                ),
                _radio(
                  OutcomeType.withValue,
                  'Outcome with Value',
                  'outcome_type_value_radio',
                ),
              ],
            ),
          ),
          _fieldGap,
          _InputField(
            identifier: 'outcome_name_input',
            controller: _nameController,
            label: 'Outcome Name',
            onChanged: (_) => setState(() {}),
          ),
          if (_type == OutcomeType.withValue) ...[
            _fieldGap,
            _InputField(
              identifier: 'outcome_value_input',
              controller: _valueController,
              label: 'Value',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ],
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: 'Send',
          identifier: 'outcome_send_button',
          onPressed: _isValid
              ? () {
                  Navigator.pop(context, {
                    'type': _type,
                    'name': _nameController.text,
                    'value': _type == OutcomeType.withValue
                        ? double.parse(_valueController.text)
                        : null,
                  });
                }
              : null,
        ),
      ],
    );
  }
}

// Track event dialog
class TrackEventDialog extends StatefulWidget {
  const TrackEventDialog({super.key});

  @override
  State<TrackEventDialog> createState() => _TrackEventDialogState();
}

class _TrackEventDialogState extends State<TrackEventDialog> {
  final _nameController = TextEditingController();
  final _propsController = TextEditingController();
  String? _jsonError;

  @override
  void dispose() {
    _nameController.dispose();
    _propsController.dispose();
    super.dispose();
  }

  bool get _isValid {
    if (_nameController.text.isEmpty) return false;
    if (_propsController.text.isNotEmpty && _jsonError != null) return false;
    return true;
  }

  void _validateJson(String text) {
    setState(() {
      if (text.isEmpty) {
        _jsonError = null;
      } else {
        try {
          jsonDecode(text);
          _jsonError = null;
        } catch (_) {
          _jsonError = 'Invalid JSON format';
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Custom Event',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _InputField(
            identifier: 'event_name_input',
            controller: _nameController,
            label: 'Event Name',
            onChanged: (_) => setState(() {}),
          ),
          _fieldGap,
          _InputField(
            identifier: 'event_properties_input',
            controller: _propsController,
            label: 'Properties (optional, JSON)',
            hint: '{"key": "value"}',
            errorText: _jsonError,
            maxLines: 3,
            onChanged: _validateJson,
          ),
        ],
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: 'Track',
          identifier: 'event_track_button',
          onPressed: _isValid
              ? () {
                  Map<String, dynamic>? props;
                  if (_propsController.text.isNotEmpty) {
                    props =
                        jsonDecode(_propsController.text)
                            as Map<String, dynamic>;
                  }
                  Navigator.pop(context, {
                    'name': _nameController.text,
                    'properties': props,
                  });
                }
              : null,
        ),
      ],
    );
  }
}

// Custom notification dialog
class CustomNotificationDialog extends StatefulWidget {
  const CustomNotificationDialog({super.key});

  @override
  State<CustomNotificationDialog> createState() =>
      _CustomNotificationDialogState();
}

class _CustomNotificationDialogState extends State<CustomNotificationDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _titleController.text.isNotEmpty && _bodyController.text.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return AppDialog(
      title: 'Custom Notification',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _InputField(
            identifier: 'custom_notification_title_input',
            controller: _titleController,
            label: 'Title',
            onChanged: (_) => setState(() {}),
          ),
          _fieldGap,
          _InputField(
            identifier: 'custom_notification_body_input',
            controller: _bodyController,
            label: 'Body',
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        DialogAction.cancel(onPressed: () => Navigator.pop(context)),
        DialogAction(
          label: 'Send',
          onPressed: _isValid
              ? () => Navigator.pop(context, {
                  'title': _titleController.text,
                  'body': _bodyController.text,
                })
              : null,
        ),
      ],
    );
  }
}

// Tooltip dialog
class TooltipDialog extends StatelessWidget {
  final TooltipData tooltip;

  const TooltipDialog({super.key, required this.tooltip});

  @override
  Widget build(BuildContext context) {
    final options = tooltip.options ?? const [];
    return AppDialog(
      title: tooltip.title,
      titleIdentifier: 'tooltip_title',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            identifier: 'tooltip_description',
            container: true,
            child: Text(tooltip.description, style: AppText.bodyMedium),
          ),
          if (options.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final option in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.name,
                      style: AppText.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      option.description,
                      style: AppText.bodySmall.copyWith(
                        color: AppColors.osGrey600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
      actions: [
        DialogAction(
          label: 'OK',
          identifier: 'tooltip_ok_button',
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
