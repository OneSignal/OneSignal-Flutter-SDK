import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/notification_type.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../action_button.dart';
import '../dialogs.dart';
import '../section_card.dart';

class SendPushSection extends StatelessWidget {
  final VoidCallback? onInfoTap;

  const SendPushSection({super.key, this.onInfoTap});

  @override
  Widget build(BuildContext context) {
    final vm = context.read<AppViewModel>();

    return SectionCard(
      title: 'Send Push Notification',
      sectionKey: 'send_push',
      onInfoTap: onInfoTap,
      child: Column(
        children: [
          ButtonGrid(
            children: [
              PrimaryButton(
                label: 'Simple',
                semanticsLabel: 'send_simple_button',
                onPressed: () => vm.sendNotification(NotificationType.simple),
              ),
              PrimaryButton(
                label: 'With Image',
                semanticsLabel: 'send_image_button',
                onPressed: () =>
                    vm.sendNotification(NotificationType.withImage),
              ),
              SecondaryButton(
                label: 'With Sound',
                semanticsLabel: 'send_sound_button',
                onPressed: () =>
                    vm.sendNotification(NotificationType.withSound),
              ),
              SecondaryButton(
                label: 'Custom',
                semanticsLabel: 'send_custom_button',
                onPressed: () async {
                  final result = await showDialog<Map<String, String>>(
                    context: context,
                    builder: (_) => const CustomNotificationDialog(),
                  );
                  if (result != null) {
                    vm.sendCustomNotification(
                      result['title']!,
                      result['body']!,
                    );
                  }
                },
              ),
              SecondaryButton(
                label: 'Clear All',
                semanticsLabel: 'clear_all_button',
                onPressed: vm.clearAllNotifications,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
