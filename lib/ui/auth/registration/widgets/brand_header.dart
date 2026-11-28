import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../utils/app_colors.dart';
import '../../../../utils/assets_manager.dart';
import '../../../../utils/theme_controller.dart';

/// Shared authentication header with direct language and theme controls.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final iconColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 34,
              height: 34,
              padding: const EdgeInsets.all(6.5),
              decoration: BoxDecoration(
                color: isDark
                    ? AppColors.splashMarkBackground
                    : AppColors.raisedLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: SvgPicture.asset(AssetsManager.studyMateMark),
            ),
            const SizedBox(width: 9),
            Text(
              'StudyMate',
              style: GoogleFonts.fraunces(
                fontSize: 19,
                fontWeight: FontWeight.w600,
                fontStyle: FontStyle.italic,
                color: textColor,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _HeaderIconButton(
              tooltip: 'Change language',
              icon: Icons.language_rounded,
              color: iconColor,
              onTap: () {
                final nextLocale = context.locale.languageCode == 'ar'
                    ? const Locale('en')
                    : const Locale('ar');
                context.setLocale(nextLocale);
              },
            ),
            const SizedBox(width: 4),
            _HeaderIconButton(
              tooltip: isDark ? 'Use light theme' : 'Use dark theme',
              icon: isDark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              color: iconColor,
              onTap: () => ThemeController.instance.setDarkMode(!isDark),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(icon, key: ValueKey(icon), size: 20, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
