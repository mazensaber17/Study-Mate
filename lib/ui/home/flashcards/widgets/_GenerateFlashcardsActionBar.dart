import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';

class GenerateFlashcardsActionBar extends StatelessWidget {
  const GenerateFlashcardsActionBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? AppColors.surfaceDark
        : AppColors.cardLight;
    final accentColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final onAccentColor = isDark ? AppColors.textLight : Colors.white;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Material(
        color: accentColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 46,
            child: Center(
              child: Text(
                'generate_flashcards'.tr(),
                style: AppStyles.button(color: onAccentColor, fontSize: 14.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}