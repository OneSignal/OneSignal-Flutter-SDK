import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../action_button.dart';
import '../card_kv_row.dart';
import '../section_card.dart';
import '../toggle_row.dart';

class PushSection extends StatelessWidget {
  final VoidCallback? onInfoTap;

  const PushSection({super.key, this.onInfoTap});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AppViewModel>();

    return SectionCard(
      title: 'Push',
      sectionKey: 'push',
      onInfoTap: onInfoTap,
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                children: [
                  CardKvRow(
                    label: 'Push ID',
                    value: vm.pushSubscriptionId,
                    valueSemanticsLabel: 'push_id_value',
                    copyable: true,
                  ),
                  const Divider(),
                  CardKvRow(
                    label: 'Status',
                    value: vm.isPushSubscribed ? 'Subscribed' : 'Unsubscribed',
                    valueSemanticsLabel: 'push_subscription_status',
                  ),
                  const Divider(),
                  ToggleRow(
                    label: 'Opted In',
                    value: vm.pushEnabled,
                    semanticsLabel: 'push_enabled_toggle',
                    onChanged: vm.hasNotificationPermission
                        ? vm.togglePush
                        : null,
                  ),
                ],
              ),
            ),
          ),
          if (!vm.hasNotificationPermission) ...[
            AppSpacing.gapBox,
            PrimaryButton(
              label: 'Prompt Push',
              semanticsLabel: 'prompt_push_button',
              onPressed: vm.promptPush,
            ),
          ],
        ],
      ),
    );
  }
}
