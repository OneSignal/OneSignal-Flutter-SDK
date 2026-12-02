import 'package:flutter/material.dart';

import '../theme.dart';

const _infoIconSize = 18.0;
const _infoTapWidth = 32.0;

class SectionCard extends StatelessWidget {
  final String title;
  final VoidCallback? onInfoTap;
  final String? sectionKey;
  final Widget child;

  const SectionCard({
    super.key,
    required this.title,
    this.onInfoTap,
    this.sectionKey,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: sectionKey != null ? '${sectionKey}_section' : null,
      container: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.gap),
              child: SizedBox(
                height: 24,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(title, style: AppText.sectionHeader),
                    ),
                    if (onInfoTap != null)
                      Transform.translate(
                        // Aligns the glyph, not the tap area, with the card edge.
                        offset: const Offset(
                          (_infoTapWidth - _infoIconSize) / 2,
                          0,
                        ),
                        child: Semantics(
                          identifier:
                              sectionKey != null
                                  ? '${sectionKey}_info_icon'
                                  : null,
                          container: true,
                          button: true,
                          label: '$title info',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: onInfoTap,
                            child: const SizedBox(
                              width: _infoTapWidth,
                              height: 24,
                              child: Icon(
                                Icons.info_outline,
                                size: _infoIconSize,
                                color: AppColors.osGrey600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
