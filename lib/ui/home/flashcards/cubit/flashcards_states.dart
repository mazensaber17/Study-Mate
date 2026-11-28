import '../../../../model/flashcard_model.dart';

abstract class FlashcardsState {
  const FlashcardsState();
}

class FlashcardsEmptyState extends FlashcardsState {
  const FlashcardsEmptyState();
}

class FlashcardsProcessingState extends FlashcardsState {
  const FlashcardsProcessingState({
    required this.fileName,
    required this.progress,
    this.sessionId,
  });

  final String? sessionId;
  final String fileName;
  final double progress;
}

class FlashcardsSectionsReadyState extends FlashcardsState {
  const FlashcardsSectionsReadyState({
    required this.sessionId,
    required this.fileName,
    required this.sections,
  });

  final String sessionId;
  final String fileName;
  final List<LectureSectionModel> sections;
}

class FlashcardsGeneratingState extends FlashcardsState {
  const FlashcardsGeneratingState({
    required this.sessionId,
    required this.fileName,
    required this.sections,
    required this.progress,
  });

  final String sessionId;
  final String fileName;
  final List<LectureSectionModel> sections;
  final double progress;
}

class FlashcardsReadyState extends FlashcardsState {
  const FlashcardsReadyState({
    required this.sessionId,
    required this.fileName,
    required this.sections,
    required this.flashcards,
  });

  final String sessionId;
  final String fileName;
  final List<LectureSectionModel> sections;
  final List<FlashcardModel> flashcards;
}

class FlashcardsUploadFailedState extends FlashcardsState {
  const FlashcardsUploadFailedState({
    required this.fileName,
    required this.errorMessage,
    this.sessionId,
  });

  final String? sessionId;
  final String fileName;
  final String errorMessage;
}
