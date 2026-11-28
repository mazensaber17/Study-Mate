import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../utils/app_colors.dart';
import '../../../utils/app_styles.dart';
import '../../../utils/assets_manager.dart';

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    required this.currentIndex,
    this.onTap,
    super.key,
  });

  final int currentIndex;
  final ValueChanged<int>? onTap;

  static const _items = [
    _NavigationItem(icon: Icons.article_outlined, labelKey: 'nav_news'),
    _NavigationItem(icon: Icons.auto_awesome, labelKey: 'nav_study_ai'),
    _NavigationItem(
      svgAsset: AssetsManager.flashcardsIcon,
      labelKey: 'nav_flashcards',
    ),
    _NavigationItem(icon: Icons.settings_outlined, labelKey: 'nav_settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final inactiveColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;
    final activeColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Container(
      decoration: BoxDecoration(
        color: background,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(_items.length, (index) {
              final selected = index == currentIndex;
              final item = _items[index];
              final color = selected ? activeColor : inactiveColor;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap?.call(index),
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 220),
                    style: AppStyles.label(
                      color: color,
                      fontSize: 10,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedScale(
                          scale: selected ? 1.08 : 1,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: item.svgAsset != null
                              ? SvgPicture.asset(
                                  item.svgAsset!,
                                  width: 22,
                                  height: 22,
                                  colorFilter: ColorFilter.mode(
                                    color,
                                    BlendMode.srcIn,
                                  ),
                                )
                              : Icon(
                                  item.icon,
                                  size: 22,
                                  color: color,
                                ),
                        ),
                        const SizedBox(height: 5),
                        Text(item.labelKey.tr()),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem {
  const _NavigationItem({
    this.icon,
    this.svgAsset,
    required this.labelKey,
  });

  final IconData? icon;
  final String? svgAsset;
  final String labelKey;
}
