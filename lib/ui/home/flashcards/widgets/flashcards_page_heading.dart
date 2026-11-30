import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';

class FlashcardsPageHeading extends StatelessWidget {
  const FlashcardsPageHeading({required this.isCompact, super.key});

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'flashcards_title'.tr(),
            style: AppStyles.bodyText(
              color: textColor,
              fontSize: 22,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            'flashcards_ready_subtitle'.tr(),
            style: AppStyles.subtitle(color: mutedColor, fontSize: 13.5),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'flashcards_title'.tr(),
          style: AppStyles.bodyText(
            color: textColor,
            fontSize: 22,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'flashcards_subtitle'.tr(),
          style: AppStyles.subtitle(color: mutedColor, fontSize: 13.5),
        ),
      ],
    );
  }
}
