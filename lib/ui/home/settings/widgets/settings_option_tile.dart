import 'package:flutter/material.dart';

import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';

class SettingsOptionTile extends StatefulWidget {
  const SettingsOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.value,
    this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool? value;
  final ValueChanged<bool>? onChanged;

  @override
  State<SettingsOptionTile> createState() => _SettingsOptionTileState();
}

class _SettingsOptionTileState extends State<SettingsOptionTile> {
  late bool _displayValue;

  @override
  void initState() {
    super.initState();
    _displayValue = widget.value ?? false;
  }

  @override
  void didUpdateWidget(covariant SettingsOptionTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newValue = widget.value;
    if (newValue != null && newValue != _displayValue) {
      _displayValue = newValue;
    }
  }

  Future<void> _handleChange(bool nextValue) async {
    if (widget.onChanged == null || nextValue == _displayValue) return;

    // Let the Material switch finish moving before a theme/locale rebuild.
    setState(() => _displayValue = nextValue);
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (mounted) widget.onChanged!(nextValue);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final secondaryColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.cardLight,
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(widget.icon, color: secondaryColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: AppStyles.bodyText(
                    color: textColor,
                    fontSize: 14,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  widget.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppStyles.bodyText(color: secondaryColor, fontSize: 11),
                ),
              ],
            ),
          ),
          if (widget.value != null)
            RepaintBoundary(
              child: Switch(
                value: _displayValue,
                onChanged: _handleChange,
                activeThumbColor: Colors.white,
                activeTrackColor: isDark
                    ? AppColors.primaryDark
                    : AppColors.primaryLight,
              ),
            ),
        ],
      ),
    );
  }
}
