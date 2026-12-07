import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/in_app_message_type.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../action_button.dart';
import '../section_card.dart';

class SendIamSection extends StatelessWidget {
  final VoidCallback? onInfoTap;

  const SendIamSection({super.key, this.onInfoTap});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<AppViewModel>();

    return SectionCard(
      title: 'Send In-App Message',
      sectionKey: 'send_iam',
      onInfoTap: onInfoTap,
      child: ButtonGrid(
        children: [
          for (final type in InAppMessageType.values)
            type.isPrimary
                ? PrimaryButton(
                    label: type.label,
                    semanticsLabel: 'send_iam_${type.triggerValue}_button',
                    onPressed: () => vm.sendInAppMessage(type),
                  )
                : SecondaryButton(
                    label: type.label,
                    semanticsLabel: 'send_iam_${type.triggerValue}_button',
                    onPressed: () => vm.sendInAppMessage(type),
                  ),
        ],
      ),
    );
  }
}
