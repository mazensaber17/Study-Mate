import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../api/api_manager.dart';
import '../../../repository/flashcards_repository.dart';
import '../../../utils/app_colors.dart';
import '../../../utils/app_styles.dart';
import '../news/widgets/news_header.dart';
import 'cubit/flashcards_states.dart';
import 'cubit/flashcards_view_model.dart';
import 'widgets/flashcard_flip_card.dart';
import 'widgets/flashcards_page_heading.dart';
import 'widgets/flashcards_progress_card.dart';
import 'widgets/lecture_sections_card.dart';
import 'widgets/lecture_status_card.dart';

class FlashcardsScreen extends StatelessWidget {
  const FlashcardsScreen({super.key, this.embedded = false, this.viewModel});

  final bool embedded;
  final FlashcardsViewModel? viewModel;

  @override
  Widget build(BuildContext context) {
    final content = viewModel != null
        ? BlocProvider.value(
            value: viewModel!,
            child: const _FlashcardsContent(),
          )
        : BlocProvider(
            create: (_) =>
                FlashcardsViewModel(FlashcardsRepository(ApiManager()))
                  ..loadLatestSession(),
            child: const _FlashcardsContent(),
          );

    if (embedded) {
      return content;
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: content,
    );
  }
}

class _FlashcardsContent extends StatelessWidget {
  const _FlashcardsContent();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;

    return ColoredBox(
      color: backgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            const NewsHeader(),
            Expanded(
              child: BlocBuilder<FlashcardsViewModel, FlashcardsState>(
                builder: (context, state) {
                  return Column(
                    children: [
                      if (state is FlashcardsGeneratingState)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: FlashcardsProgressCard(
                          progress: state.progress,
                          onCancel: () => context
                              .read<FlashcardsViewModel>()
                              .cancelGeneration(),
                        ),
                        ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                          children: [
                            FlashcardsPageHeading(
                              isCompact: state is FlashcardsReadyState,
                            ),
                            const SizedBox(height: 14),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0, 0.03),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  ),
                              child: KeyedSubtree(
                                key: ValueKey(state.runtimeType),
                                child: _buildStateBody(context, state),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state is FlashcardsSectionsReadyState)
                        _GenerateFlashcardsActionBar(
                          onPressed: () => _onGenerateFlashcards(context),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStateBody(BuildContext context, FlashcardsState state) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.textDark : AppColors.textLight;
    final mutedColor = isDark
        ? AppColors.secondaryTextDark
        : AppColors.secondaryTextLight;

    if (state is FlashcardsEmptyState) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LectureStatusCard(
            mode: LectureCardMode.empty,
            onPrimaryAction: () => _pickAndUploadLecture(context),
          ),
          const SizedBox(height: 14),
          Text(
            'empty_guidance'.tr(),
            style: AppStyles.subtitle(color: mutedColor, fontSize: 13),
          ),
        ],
      );
    }

    if (state is FlashcardsProcessingState) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LectureStatusCard(
            mode: LectureCardMode.processing,
            fileName: state.fileName,
            progress: state.progress,
          ),
          const SizedBox(height: 14),
          Text(
            'processing_guidance'.tr(),
            style: AppStyles.subtitle(color: mutedColor, fontSize: 13),
          ),
        ],
      );
    }

    if (state is FlashcardsSectionsReadyState) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LectureStatusCard(
            mode: LectureCardMode.sectionsReady,
            fileName: state.fileName,
            count: state.sections.length,
            onPrimaryAction: () => _pickAndUploadLecture(context),
          ),
          const SizedBox(height: 16),
          LectureSectionsCard(sections: state.sections),
        ],
      );
    }

    if (state is FlashcardsGeneratingState) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LectureStatusCard(
            mode: LectureCardMode.sectionsReady,
            fileName: state.fileName,
            count: state.sections.length,
            onPrimaryAction: () => _pickAndUploadLecture(context),
          ),
          const SizedBox(height: 16),
          LectureSectionsCard(sections: state.sections),
        ],
      );
    }

    if (state is FlashcardsReadyState) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LectureStatusCard(
            mode: LectureCardMode.flashcardsReady,
            fileName: state.fileName,
            count: state.flashcards.length,
            onPrimaryAction: () => _pickAndUploadLecture(context),
          ),
          const SizedBox(height: 12),
          LectureSectionsSummaryPill(sections: state.sections),
          const SizedBox(height: 16),
          Text(
            'flashcards_questions_heading'.tr(
              namedArgs: {'count': '${state.flashcards.length}'},
            ),
            style: AppStyles.bodyText(
              color: textColor,
              fontSize: 15,
            ).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < state.flashcards.length; i++) ...[
            FlashcardFlipCard(
              card: state.flashcards[i],
              entranceDelay: Duration(milliseconds: i * 150),
            ),
            if (i < state.flashcards.length - 1) const SizedBox(height: 16),
          ],
        ],
      );
    }

    if (state is FlashcardsUploadFailedState) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LectureStatusCard(
            mode: LectureCardMode.uploadFailed,
            fileName: state.fileName,
            errorMessage: state.errorMessage,
            onPrimaryAction: () => _pickAndUploadLecture(context),
          ),
          const SizedBox(height: 14),
          Text(
            'empty_guidance'.tr(),
            style: AppStyles.subtitle(color: mutedColor, fontSize: 13),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Future<void> _pickAndUploadLecture(BuildContext context) async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'pptx'],
    );
    if (files.isEmpty || !context.mounted) return;

    final file = files.single;
    context.read<FlashcardsViewModel>().uploadAndSectionizeLecture(
      fileName: file.name,
      filePath: file.path,
    );
  }

  void _onGenerateFlashcards(BuildContext context) {
    final language = context.locale.languageCode;
    context.read<FlashcardsViewModel>().generateFlashcards(language: language);
  }
}

class _GenerateFlashcardsActionBar extends StatelessWidget {
  const _GenerateFlashcardsActionBar({required this.onPressed});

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
