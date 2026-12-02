import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../card_kv_row.dart';
import '../section_card.dart';
import '../toggle_row.dart';

class AppSection extends StatelessWidget {
  final VoidCallback? onInfoTap;

  const AppSection({super.key, this.onInfoTap});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AppViewModel>();

    return SectionCard(
      title: 'App',
      sectionKey: 'app',
      onInfoTap: onInfoTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (vm.usesDefaultAppId) ...[
            const _GuidanceBanner(),
            AppSpacing.gapBox,
          ],
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                children: [
                  CardKvRow(
                    label: 'App ID',
                    value: vm.appId,
                    valueSemanticsLabel: 'app_id_value',
                    copyable: true,
                  ),
                  const Divider(),
                  ToggleRow(
                    label: 'Consent Required',
                    description: 'Require consent before SDK processes data',
                    semanticsLabel: 'consent_required_toggle',
                    value: vm.consentRequired,
                    onChanged: vm.setConsentRequired,
                  ),
                  if (vm.consentRequired) ...[
                    const Divider(),
                    ToggleRow(
                      label: 'Privacy Consent',
                      description: 'Consent given for data collection',
                      semanticsLabel: 'privacy_consent_toggle',
                      value: vm.privacyConsentGiven,
                      onChanged: vm.setPrivacyConsent,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuidanceBanner extends StatelessWidget {
  const _GuidanceBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.osWarningBackground,
        border: Border.all(color: AppColors.osWarningBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 16,
            color: AppColors.osWarningIcon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Set your App ID and rebuild to test all features',
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.osWarningText,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap:
                      () => launchUrl(
                        Uri.parse('https://onesignal.com'),
                        mode: LaunchMode.externalApplication,
                      ),
                  child: Text(
                    'Create an app at onesignal.com',
                    style: AppText.bodySmall.copyWith(
                      color: AppColors.osPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
