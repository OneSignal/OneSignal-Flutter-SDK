import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme.dart';
import '../../viewmodels/app_viewmodel.dart';
import '../action_button.dart';
import '../dialogs.dart';
import '../list_widgets.dart';
import '../section_card.dart';

class TagsSection extends StatelessWidget {
  final VoidCallback? onInfoTap;

  const TagsSection({super.key, this.onInfoTap});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AppViewModel>();

    return SectionCard(
      title: 'Tags',
      sectionKey: 'tags',
      onInfoTap: onInfoTap,
      child: Column(
        children: [
          Card(
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: PairList(
                sectionKey: 'tags',
                items: vm.tagsList,
                emptyText: 'No tags added',
                loading: vm.isLoading,
                onDelete: vm.removeTag,
              ),
            ),
          ),
          AppSpacing.gapBox,
          ButtonGrid(
            children: [
              PrimaryButton(
                label: 'Add Tag',
                semanticsLabel: 'add_tag_button',
                onPressed: () async {
                  final result = await showDialog<MapEntry<String, String>>(
                    context: context,
                    builder:
                        (_) => const PairInputDialog(
                          title: 'Add Tag',
                          keySemanticsLabel: 'tag_key_input',
                          valueSemanticsLabel: 'tag_value_input',
                        ),
                  );
                  if (result != null) {
                    vm.addTag(result.key, result.value);
                  }
                },
              ),
              SecondaryButton(
                label: 'Add Tags',
                semanticsLabel: 'add_multiple_tags_button',
                onPressed: () async {
                  final result = await showDialog<Map<String, String>>(
                    context: context,
                    builder:
                        (_) =>
                            const MultiPairInputDialog(title: 'Add Multiple Tags'),
                  );
                  if (result != null) {
                    vm.addTags(result);
                  }
                },
              ),
              if (vm.tagsList.isNotEmpty) ...[
                SecondaryButton(
                  label: 'Remove Tags',
                  semanticsLabel: 'remove_tags_button',
                  onPressed: () async {
                    final result = await showDialog<List<String>>(
                      context: context,
                      builder:
                          (_) => MultiSelectRemoveDialog(
                            title: 'Remove Tags',
                            items: vm.tagsList,
                          ),
                    );
                    if (result != null) {
                      vm.removeSelectedTags(result);
                    }
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
