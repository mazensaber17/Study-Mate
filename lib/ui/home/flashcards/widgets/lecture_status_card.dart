import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';

enum LectureCardMode {
  empty,
  processing,
  sectionsReady,
  flashcardsReady,
  uploadFailed,
}

class LectureStatusCard extends StatelessWidget {
  const LectureStatusCard({
    required this.mode,
    this.fileName,
    this.progress = 0,
    this.count = 0,
    this.errorMessage,
    this.onPrimaryAction,
    super.key,
  });

  final LectureCardMode mode;
  final String? fileName;
  final double progress;
  final int count;
  final String? errorMessage;
  final VoidCallback? onPrimaryAction;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.cardLight;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;
    final accentColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final tintColor = isDark ? AppColors.raisedDark : AppColors.raisedLight;
    final trackColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final onAccentColor = isDark ? AppColors.textLight : Colors.white;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: switch (mode) {
        LectureCardMode.flashcardsReady => Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fileName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppStyles.bodyText(
                      color: textColor,
                      fontSize: 14.5,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'ready_flashcards'.tr(namedArgs: {'count': '$count'}),
                    style: AppStyles.bodyText(
                      color: accentColor,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _CardButton(
              label: 'replace'.tr(),
              backgroundColor: tintColor,
              foregroundColor: accentColor,
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              fontWeight: FontWeight.w500,
              onTap: onPrimaryAction,
            ),
          ],
        ),
        LectureCardMode.processing => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              fileName ?? '',
              style: AppStyles.bodyText(
                color: textColor,
                fontSize: 14.5,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'processing_progress'.tr(
                namedArgs: {'percent': '${(progress * 100).round()}'},
              ),
              style: AppStyles.bodyText(color: accentColor, fontSize: 13),
            ),
            const SizedBox(height: 10),
            AnimatedProgressBar(
              progress: progress,
              trackColor: trackColor,
              fillColor: accentColor,
            ),
            const SizedBox(height: 10),
            Text(
              'finding_sections'.tr(),
              style: AppStyles.subtitle(color: mutedColor, fontSize: 13),
            ),
          ],
        ),
        LectureCardMode.sectionsReady => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              fileName ?? '',
              style: AppStyles.bodyText(
                color: textColor,
                fontSize: 14.5,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'ready_sections'.tr(namedArgs: {'count': '$count'}),
              style: AppStyles.bodyText(color: accentColor, fontSize: 13),
            ),
            const SizedBox(height: 12),
            _CardButton(
              label: 'replace_lecture'.tr(),
              backgroundColor: tintColor,
              foregroundColor: accentColor,
              height: 40,
              onTap: onPrimaryAction,
            ),
          ],
        ),
        LectureCardMode.uploadFailed => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              fileName ?? '',
              style: AppStyles.bodyText(
                color: textColor,
                fontSize: 14.5,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              errorMessage ?? 'upload_failed'.tr(),
              style: AppStyles.bodyText(color: AppColors.error, fontSize: 13),
            ),
            const SizedBox(height: 12),
            _CardButton(
              label: 'upload_lecture'.tr(),
              backgroundColor: accentColor,
              foregroundColor: onAccentColor,
              height: 44,
              onTap: onPrimaryAction,
            ),
          ],
        ),
        LectureCardMode.empty => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'new_lecture'.tr(),
              style: AppStyles.bodyText(
                color: textColor,
                fontSize: 14.5,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'no_file_uploaded'.tr(),
              style: AppStyles.subtitle(color: mutedColor, fontSize: 13),
            ),
            const SizedBox(height: 12),
            _CardButton(
              label: 'upload_lecture'.tr(),
              backgroundColor: accentColor,
              foregroundColor: onAccentColor,
              height: 44,
              onTap: onPrimaryAction,
            ),
          ],
        ),
      },
    );
  }
}

class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
    super.key,
  });

  final double progress;
  final Color trackColor;
  final Color fillColor;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 4,
        width: double.infinity,
        color: trackColor,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value,
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CardButton extends StatelessWidget {
  const _CardButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.height,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.fontWeight = FontWeight.w600,
    this.onTap,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final double height;
  final EdgeInsets padding;
  final FontWeight fontWeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          height: height,
          padding: padding,
          alignment: Alignment.center,
          child: Text(
            label,
            style: AppStyles.button(
              color: foregroundColor,
              fontSize: 13.5,
            ).copyWith(fontWeight: fontWeight),
          ),
        ),
      ),
    );
  }
}
