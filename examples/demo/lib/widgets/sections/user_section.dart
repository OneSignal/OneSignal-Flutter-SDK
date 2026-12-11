import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../action_button.dart';
import '../card_kv_row.dart';
import '../dialogs.dart';
import '../section_card.dart';

const _languageOptions = [
  ('Device Default', ''),
  ('English', 'en'),
  ('Arabic', 'ar'),
  ('Azerbaijani', 'az'),
  ('Bosnian', 'bs'),
  ('Catalan', 'ca'),
  ('Chinese (Simplified)', 'zh-Hans'),
  ('Chinese (Traditional)', 'zh-Hant'),
  ('Croatian', 'hr'),
  ('Czech', 'cs'),
  ('Danish', 'da'),
  ('Dutch', 'nl'),
  ('Estonian', 'et'),
  ('Finnish', 'fi'),
  ('French', 'fr'),
  ('Georgian', 'ka'),
  ('Bulgarian', 'bg'),
  ('German', 'de'),
  ('Greek', 'el'),
  ('Hindi', 'hi'),
  ('Hebrew', 'he'),
  ('Hungarian', 'hu'),
  ('Indonesian', 'id'),
  ('Italian', 'it'),
  ('Japanese', 'ja'),
  ('Korean', 'ko'),
  ('Latvian', 'lv'),
  ('Lithuanian', 'lt'),
  ('Malay', 'ms'),
  ('Norwegian', 'nb'),
  ('Persian', 'fa'),
  ('Polish', 'pl'),
  ('Portuguese', 'pt'),
  ('Punjabi', 'pa'),
  ('Romanian', 'ro'),
  ('Russian', 'ru'),
  ('Serbian', 'sr'),
  ('Slovak', 'sk'),
  ('Spanish', 'es'),
  ('Swedish', 'sv'),
  ('Thai', 'th'),
  ('Turkish', 'tr'),
  ('Ukrainian', 'uk'),
  ('Vietnamese', 'vi'),
];

class UserSection extends StatelessWidget {
  final VoidCallback? onInfoTap;

  const UserSection({super.key, this.onInfoTap});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AppViewModel>();

    return SectionCard(
      title: 'User',
      sectionKey: 'user',
      onInfoTap: onInfoTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                children: [
                  CardKvRow(
                    label: 'External ID',
                    value: vm.isLoggedIn ? vm.externalUserId : null,
                    valueSemanticsLabel: 'user_external_id_value',
                    copyable: true,
                  ),
                  const Divider(),
                  CardRow(
                    label: 'Language',
                    trailing: Semantics(
                      identifier: 'user_language_dropdown',
                      container: true,
                      child: DropdownButton<String>(
                        value: _languageOptions.any((o) => o.$2 == vm.language)
                            ? vm.language
                            : '',
                        isDense: true,
                        menuMaxHeight: 320,
                        alignment: AlignmentDirectional.centerEnd,
                        underline: const SizedBox.shrink(),
                        iconEnabledColor: AppColors.osGrey600,
                        style: AppText.bodySmall.copyWith(
                          color: AppColors.osGrey700,
                        ),
                        items: [
                          for (final (name, code) in _languageOptions)
                            DropdownMenuItem(value: code, child: Text(name)),
                        ],
                        onChanged: (code) {
                          if (code != null) vm.setLanguage(code);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AppSpacing.gapBox,
          ButtonGrid(
            children: [
              PrimaryButton(
                label: vm.isLoggedIn ? 'Switch User' : 'Login User',
                semanticsLabel: 'login_user_button',
                onPressed: () async {
                  final result = await showDialog<UserJwtInput>(
                    context: context,
                    builder: (_) => const UserJwtDialog(
                      title: 'Login User',
                      confirmLabel: 'Login',
                      tokenLabel: 'JWT Token (optional)',
                      tokenRequired: false,
                      externalIdSemanticsLabel: 'login_user_id_input',
                      tokenSemanticsLabel: 'login_user_jwt_input',
                      confirmSemanticsLabel: 'singleinput_confirm_button',
                    ),
                  );
                  if (result != null && context.mounted) {
                    await vm.loginUser(result.externalId, result.token);
                  }
                },
              ),
              if (vm.isLoggedIn)
                SecondaryButton(
                  label: 'Update User JWT',
                  semanticsLabel: 'update_user_jwt_button',
                  onPressed: () async {
                    final result = await showDialog<UserJwtInput>(
                      context: context,
                      builder: (_) => UserJwtDialog(
                        title: 'Update User JWT',
                        confirmLabel: 'Update',
                        tokenLabel: 'JWT Token',
                        tokenRequired: true,
                        initialExternalId: vm.externalUserId,
                        externalIdSemanticsLabel:
                            'update_jwt_external_id_input',
                        tokenSemanticsLabel: 'update_jwt_token_input',
                        confirmSemanticsLabel: 'update_jwt_confirm_button',
                      ),
                    );
                    final token = result?.token;
                    if (result != null && token != null && context.mounted) {
                      await vm.updateUserJwt(result.externalId, token);
                    }
                  },
                ),
              if (vm.isLoggedIn)
                SecondaryButton(
                  label: 'Logout User',
                  semanticsLabel: 'logout_user_button',
                  onPressed: vm.logoutUser,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
