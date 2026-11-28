import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../model/flashcard_model.dart';
import '../../../../utils/app_colors.dart';
import '../../../../utils/app_styles.dart';

/// A 3D-flipping flashcard that reveals the answer on tap.
///
/// Rotates 180° around the vertical center axis over 450 ms with
/// [Curves.easeInOut] (cubic Bézier 0.42, 0, 0.58, 1) and perspective 600.
class FlashcardFlipCard extends StatefulWidget {
  const FlashcardFlipCard({
    required this.card,
    this.entranceDelay = Duration.zero,
    super.key,
  });

  final FlashcardModel card;
  final Duration entranceDelay;

  @override
  State<FlashcardFlipCard> createState() => _FlashcardFlipCardState();
}

class _FlashcardFlipCardState extends State<FlashcardFlipCard>
    with TickerProviderStateMixin {
  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;
  late final AnimationController _entranceController;
  Timer? _entranceTimer;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _flipAnimation = CurvedAnimation(
      parent: _flipController,
      curve: Curves.easeInOut,
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    if (widget.entranceDelay == Duration.zero) {
      _entranceController.forward();
    } else {
      _entranceTimer = Timer(widget.entranceDelay, () {
        if (mounted) _entranceController.forward();
      });
    }
  }

  @override
  void dispose() {
    _entranceTimer?.cancel();
    _entranceController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    setState(() {
      _isFlipped = !_isFlipped;
      if (_isFlipped) {
        _flipController.forward();
      } else {
        _flipController.reverse();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final edgeColor = isDark ? AppColors.raisedDark : AppColors.raisedLight;

    final entranceCurve = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    return FadeTransition(
      opacity: entranceCurve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(entranceCurve),
        child: GestureDetector(
          onTap: _toggleFlip,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            height: 158,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 6,
                  right: 6,
                  top: 7,
                  bottom: -3,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: edgeColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: _flipAnimation,
                  builder: (context, _) {
                    final angle = _flipAnimation.value * math.pi;
                    final showFront = angle <= math.pi / 2;

                    final transform = Matrix4.identity()
                      ..setEntry(3, 2, 1 / 600)
                      ..rotateY(showFront ? angle : angle - math.pi);

                    return Transform(
                      alignment: Alignment.center,
                      transform: transform,
                      child: showFront
                          ? _FlashcardFace(
                              label: 'question_label'.tr(
                                namedArgs: {'number': widget.card.numberLabel},
                              ),
                              body: widget.card.question,
                              sectionTitle: widget.card.sectionTitle,
                              isQuestion: true,
                            )
                          : _FlashcardFace(
                              label: 'answer_label'.tr(
                                namedArgs: {'number': widget.card.numberLabel},
                              ),
                              body: widget.card.answer,
                              sectionTitle: widget.card.sectionTitle,
                              isQuestion: false,
                            ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FlashcardFace extends StatelessWidget {
  const _FlashcardFace({
    required this.label,
    required this.body,
    required this.sectionTitle,
    required this.isQuestion,
  });

  final String label;
  final String body;
  final String sectionTitle;
  final bool isQuestion;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final Color surfaceColor;
    final Color borderColor;
    final Color textColor;

    if (isQuestion) {
      surfaceColor = isDark
          ? AppColors.flashcardQuestionSurfaceDark
          : AppColors.flashcardQuestionSurfaceLight;
      borderColor = isDark
          ? AppColors.flashcardQuestionBorderDark
          : AppColors.flashcardQuestionBorderLight;
      textColor = isDark
          ? AppColors.flashcardQuestionTextDark
          : AppColors.flashcardQuestionTextLight;
    } else {
      surfaceColor = isDark
          ? AppColors.flashcardAnswerSurfaceDark
          : AppColors.flashcardAnswerSurfaceLight;
      borderColor = isDark
          ? AppColors.flashcardAnswerBorderDark
          : AppColors.flashcardAnswerBorderLight;
      textColor = isDark
          ? AppColors.flashcardAnswerTextDark
          : AppColors.flashcardAnswerTextLight;
    }

    return Container(
      width: double.infinity,
      height: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppStyles.label(
              color: textColor.withValues(alpha: 0.85),
              fontSize: 11,
            ),
          ),
          const Spacer(),
          Text(
            body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppStyles.bodyText(
              color: textColor,
              fontSize: isQuestion ? 18 : 16,
            ).copyWith(fontWeight: FontWeight.w700, height: 1.3),
          ),
          const Spacer(),
          Text(
            sectionTitle,
            style: AppStyles.bodyText(
              color: textColor.withValues(alpha: 0.82),
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
