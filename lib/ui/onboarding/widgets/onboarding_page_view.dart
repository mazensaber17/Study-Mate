import 'package:flutter/material.dart';

import '../models/onboarding_item.dart';
import 'onboarding_slide.dart';

class OnboardingPageView extends StatelessWidget {
  const OnboardingPageView({
    required this.controller,
    required this.items,
    required this.currentPage,
    required this.onPageChanged,
    super.key,
  });

  final PageController controller;
  final List<OnboardingItem> items;
  final int currentPage;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: controller,
      itemCount: items.length,
      onPageChanged: onPageChanged,
      itemBuilder: (context, index) {
        return OnboardingSlide(
          item: items[index],
          isActive: currentPage == index,
        );
      },
    );
  }
}
