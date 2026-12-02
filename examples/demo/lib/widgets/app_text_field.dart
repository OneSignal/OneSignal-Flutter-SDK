import 'package:flutter/material.dart';

import '../theme.dart';

class AppTextField extends TextField {
  const AppTextField({
    super.key,
    super.controller,
    super.decoration,
    super.keyboardType,
    super.onChanged,
    super.textAlign,
    super.style = AppText.bodyMedium,
    super.maxLines,
    super.minLines,
    super.autocorrect = false,
    super.enableSuggestions = false,
    super.smartQuotesType = SmartQuotesType.disabled,
    super.smartDashesType = SmartDashesType.disabled,
  });
}
