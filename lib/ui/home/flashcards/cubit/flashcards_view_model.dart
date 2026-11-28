import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../model/flashcard_model.dart';
import '../../../../repository/flashcards_repository.dart';
import 'flashcards_states.dart';

class FlashcardsViewModel extends Cubit<FlashcardsState> {
  FlashcardsViewModel(
    this._repository, {
    FlashcardsState initialState = const FlashcardsEmptyState(),
    this.pollInterval = const Duration(seconds: 2),
  }) : super(initialState);

  final FlashcardsRepository _repository;
  final Duration pollInterval;
  Timer? _pollTimer;

  Future<void> loadLatestSession() async {
    if (!_repository.hasActiveSession) return;
    try {
      final sessions = await _repository.listSessions();
      if (isClosed || sessions.isEmpty) return;

      final latest = sessions.first;
      final details = await _repository.getSessionDetails(latest.id);
      if (isClosed) return;

      _emitDetailsState(details);
    } catch (_) {
      // Keep current empty state if initial session sync fails silently.
    }
  }

  Future<void> uploadAndSectionizeLecture({
    required String fileName,
    List<int>? bytes,
    String? filePath,
  }) async {
    _cancelTimer();
    emit(FlashcardsProcessingState(fileName: fileName, progress: 0.15));

    try {
      final uploaded = await _repository.uploadLecture(
        fileName: fileName,
        bytes: bytes,
        filePath: filePath,
        title: fileName,
      );
      if (isClosed) return;

      emit(
        FlashcardsProcessingState(
          sessionId: uploaded.id,
          fileName: uploaded.fileName,
          progress: 0.35,
        ),
      );

      await _repository.startSectionize(uploaded.id);
      if (isClosed) return;

      _startSectionizePolling(
        sessionId: uploaded.id,
        fileName: uploaded.fileName,
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        FlashcardsUploadFailedState(
          fileName: fileName,
          errorMessage: _friendlyError(error),
        ),
      );
    }
  }

  Future<void> generateFlashcards({String language = 'auto'}) async {
    final current = state;
    final String sessionId;
    final String fileName;
    final List<LectureSectionModel> sections;

    if (current is FlashcardsSectionsReadyState) {
      sessionId = current.sessionId;
      fileName = current.fileName;
      sections = current.sections;
    } else if (current is FlashcardsReadyState) {
      sessionId = current.sessionId;
      fileName = current.fileName;
      sections = current.sections;
    } else {
      return;
    }

    _cancelTimer();
    emit(
      FlashcardsGeneratingState(
        sessionId: sessionId,
        fileName: fileName,
        sections: sections,
        progress: 0.20,
      ),
    );

    try {
      await _repository.startGenerateFlashcards(
        sessionId,
        language: language,
      );
      if (isClosed) return;

      _startGeneratingPolling(
        sessionId: sessionId,
        fileName: fileName,
        sections: sections,
      );
    } catch (error) {
      if (isClosed) return;
      emit(
        FlashcardsUploadFailedState(
          sessionId: sessionId,
          fileName: fileName,
          errorMessage: _friendlyError(error),
        ),
      );
    }
  }

  void _emitDetailsState(LectureSessionDetails details) {
    final session = details.session;
    switch (session.status) {
      case 'completed':
        emit(
          FlashcardsReadyState(
            sessionId: session.id,
            fileName: session.fileName,
            sections: details.sections,
            flashcards: details.flashcards,
          ),
        );
      case 'sectionized':
        emit(
          FlashcardsSectionsReadyState(
            sessionId: session.id,
            fileName: session.fileName,
            sections: details.sections,
          ),
        );
      case 'sectionizing':
        _startSectionizePolling(
          sessionId: session.id,
          fileName: session.fileName,
        );
      case 'generating':
        _startGeneratingPolling(
          sessionId: session.id,
          fileName: session.fileName,
          sections: details.sections,
        );
      case 'sectionize_failed':
      case 'generation_failed':
        emit(
          FlashcardsUploadFailedState(
            sessionId: session.id,
            fileName: session.fileName,
            errorMessage: session.error ?? 'Processing failed. Please try again.',
          ),
        );
      default:
        emit(const FlashcardsEmptyState());
    }
  }

  void _startSectionizePolling({
    required String sessionId,
    required String fileName,
  }) {
    _cancelTimer();
    var progress = 0.55;
    emit(
      FlashcardsProcessingState(
        sessionId: sessionId,
        fileName: fileName,
        progress: progress,
      ),
    );

    _pollTimer = Timer.periodic(pollInterval, (timer) async {
      if (isClosed) {
        timer.cancel();
        return;
      }
      try {
        final details = await _repository.getSessionDetails(sessionId);
        if (isClosed) {
          timer.cancel();
          return;
        }
        final status = details.session.status;
        if (status == 'sectionized') {
          timer.cancel();
          emit(
            FlashcardsSectionsReadyState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              sections: details.sections,
            ),
          );
        } else if (status == 'sectionize_failed') {
          timer.cancel();
          emit(
            FlashcardsUploadFailedState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              errorMessage:
                  details.session.error ?? 'Sectionizing failed. Please try again.',
            ),
          );
        } else {
          progress = (progress + 0.12).clamp(0.55, 0.92);
          emit(
            FlashcardsProcessingState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              progress: progress,
            ),
          );
        }
      } catch (error) {
        timer.cancel();
        if (!isClosed) {
          emit(
            FlashcardsUploadFailedState(
              sessionId: sessionId,
              fileName: fileName,
              errorMessage: _friendlyError(error),
            ),
          );
        }
      }
    });
  }

  void _startGeneratingPolling({
    required String sessionId,
    required String fileName,
    required List<LectureSectionModel> sections,
  }) {
    _cancelTimer();
    var progress = 0.40;
    emit(
      FlashcardsGeneratingState(
        sessionId: sessionId,
        fileName: fileName,
        sections: sections,
        progress: progress,
      ),
    );

    _pollTimer = Timer.periodic(pollInterval, (timer) async {
      if (isClosed) {
        timer.cancel();
        return;
      }
      try {
        final details = await _repository.getSessionDetails(sessionId);
        if (isClosed) {
          timer.cancel();
          return;
        }
        final status = details.session.status;
        if (status == 'completed') {
          timer.cancel();
          emit(
            FlashcardsReadyState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              sections: details.sections.isNotEmpty ? details.sections : sections,
              flashcards: details.flashcards,
            ),
          );
        } else if (status == 'generation_failed') {
          timer.cancel();
          emit(
            FlashcardsUploadFailedState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              errorMessage: details.session.error ??
                  'Flashcard generation failed. Please try again.',
            ),
          );
        } else {
          progress = (progress + 0.14).clamp(0.40, 0.92);
          emit(
            FlashcardsGeneratingState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              sections: details.sections.isNotEmpty ? details.sections : sections,
              progress: progress,
            ),
          );
        }
      } catch (error) {
        timer.cancel();
        if (!isClosed) {
          emit(
            FlashcardsUploadFailedState(
              sessionId: sessionId,
              fileName: fileName,
              errorMessage: _friendlyError(error),
            ),
          );
        }
      }
    });
  }

  String _friendlyError(Object error) {
    if (error is FlashcardsApiException) return error.message;
    if (error is DioException) {
      return error.message ?? 'Network error. Please try again.';
    }
    return error.toString();
  }

  void _cancelTimer() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  Future<void> close() {
    _cancelTimer();
    return super.close();
  }
}
