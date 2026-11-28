import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';

class FlashcardsPageHeading extends StatelessWidget {
  const FlashcardsPageHeading({
    required this.isCompact,
    required this.onAddLecture,
    super.key,
  });

  final bool isCompact;
  final VoidCallback onAddLecture;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;
    final tintColor = isDark ? AppColors.raisedDark : AppColors.raisedLight;
    final accentColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'flashcards_title'.tr(),
                  style: AppStyles.bodyText(
                    color: textColor,
                    fontSize: 22,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              _TintedActionButton(
                label: '＋ ${'add_lecture'.tr()}',
                backgroundColor: tintColor,
                foregroundColor: accentColor,
                height: 36,
                borderRadius: 10,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                fontSize: 12.5,
                onTap: onAddLecture,
              ),
            ],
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
        const SizedBox(height: 14),
        _TintedActionButton(
          label: '＋  ${'add_lecture'.tr()}',
          backgroundColor: tintColor,
          foregroundColor: accentColor,
          height: 44,
          borderRadius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          fontSize: 14,
          onTap: onAddLecture,
        ),
      ],
    );
  }
}

class _TintedActionButton extends StatelessWidget {
  const _TintedActionButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.height,
    required this.borderRadius,
    required this.padding,
    required this.fontSize,
    required this.onTap,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final double height;
  final double borderRadius;
  final EdgeInsets padding;
  final double fontSize;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        child: Container(
          height: height,
          padding: padding,
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppStyles.button(
              color: foregroundColor,
              fontSize: fontSize,
            ),
          ),
        ),
      ),
    );
  }
}
