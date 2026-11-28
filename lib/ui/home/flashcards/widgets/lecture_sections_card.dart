import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../model/flashcard_model.dart';
import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';

class LectureSectionsCard extends StatelessWidget {
  const LectureSectionsCard({required this.sections, super.key});

  final List<LectureSectionModel> sections;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.cardLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'lecture_sections'.tr(),
          style: AppStyles.bodyText(
            color: textColor,
            fontSize: 15,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < sections.length; i++) ...[
                Text(
                  '${sections[i].numberLabel} · ${sections[i].title}',
                  style: AppStyles.bodyText(
                    color: textColor,
                    fontSize: 13.5,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  sections[i].description,
                  style: AppStyles.subtitle(color: mutedColor, fontSize: 13),
                ),
                if (i < sections.length - 1) const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class LectureSectionsSummaryPill extends StatelessWidget {
  const LectureSectionsSummaryPill({required this.sections, super.key});

  final List<LectureSectionModel> sections;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tintColor = isDark ? AppColors.raisedDark : AppColors.raisedLight;
    final accentColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    final joinedTitles = sections.map((s) => s.title).join(' & ');
    final summaryText = '${sections.length} · $joinedTitles';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: tintColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        summaryText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppStyles.bodyText(color: accentColor, fontSize: 12.5),
      ),
    );
  }
}
