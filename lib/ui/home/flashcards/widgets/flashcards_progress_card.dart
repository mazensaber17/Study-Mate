import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';
import 'lecture_status_card.dart';

class FlashcardsProgressCard extends StatelessWidget {
  const FlashcardsProgressCard({
    required this.progress,
    this.onCancel,
    super.key,
  });

  final double progress;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tintColor = isDark ? AppColors.raisedDark : AppColors.raisedLight;
    final accentColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final trackColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tintColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'generating_flashcards_progress'.tr(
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
          if (onCancel != null) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: onCancel,
                icon: const Icon(Icons.close, size: 16),
                label: Text('cancel'.tr()),
                style: TextButton.styleFrom(foregroundColor: accentColor),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
