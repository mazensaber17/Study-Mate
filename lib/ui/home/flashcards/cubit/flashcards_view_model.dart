import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../model/flashcard_model.dart';
import '../../../../repository/flashcards_repository.dart';
import 'diagnostic_error_mapper.dart';
import 'flashcards_states.dart';
import 'generation_coordinator.dart';
import 'session_polling_helper.dart';

class FlashcardsViewModel extends Cubit<FlashcardsState> {
  FlashcardsViewModel(
    this._repository, {
    FlashcardsState initialState = const FlashcardsEmptyState(),
    Duration pollInterval = const Duration(seconds: 2),
  }) : pollInterval = pollInterval,
       _polling = SessionPollingHelper(pollInterval),
       super(initialState);

  final FlashcardsRepository _repository;
  final Duration pollInterval;
  final SessionPollingHelper _polling;
  final GenerationCoordinator _generationCoordinator = GenerationCoordinator();
  final DiagnosticErrorMapper _errorMapper = DiagnosticErrorMapper();

  Future<void> loadLatestSession() async {
    if (!_repository.hasActiveSession) return;
    try {
      final sessions = await _repository.listSessions();
      if (isClosed || sessions.isEmpty) return;

      final latest = sessions.first;
      final details = await _repository.getSessionDetails(latest.id);
      if (isClosed) return;

      _emitDetailsState(details);
    } catch (error, stackTrace) {
      _errorMapper.logFailure('load_latest_session', error, stackTrace);
    }
  }

  Future<void> uploadAndSectionizeLecture({
    required String fileName,
    List<int>? bytes,
    String? filePath,
  }) async {
    _cancelActiveGeneration(restoreState: false);
    _polling.stop();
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
    } catch (error, stackTrace) {
      if (isClosed) return;
      _errorMapper.logFailure('upload_and_sectionize', error, stackTrace);
      emit(
        FlashcardsUploadFailedState(
          fileName: fileName,
          errorMessage: _errorMapper.friendlyError(error),
        ),
      );
    }
  }

  Future<void> generateFlashcards({String language = 'auto'}) async {
    final current = state;
    if (current is FlashcardsGeneratingState ||
        _generationCoordinator.hasActiveOperation) {
      return;
    }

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

    _polling.stop();
    final operation = _generationCoordinator.begin(current);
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
        cancelToken: operation.cancelToken,
      );
      if (!_isActiveGeneration(operation.id)) return;

      _startGeneratingPolling(
        sessionId: sessionId,
        fileName: fileName,
        sections: sections,
        generationId: operation.id,
        cancelToken: operation.cancelToken,
      );
    } catch (error, stackTrace) {
      if (!_isActiveGeneration(operation.id)) return;
      _finishGeneration(operation.id);
      _errorMapper.logFailure('start_flashcard_generation', error, stackTrace);
      emit(
        FlashcardsUploadFailedState(
          sessionId: sessionId,
          fileName: fileName,
          errorMessage: _errorMapper.friendlyError(error),
        ),
      );
    }
  }

  void cancelGeneration() {
    if (!_generationCoordinator.hasActiveOperation ||
        state is! FlashcardsGeneratingState) {
      return;
    }
    _cancelActiveGeneration(restoreState: true);
  }

  void _cancelActiveGeneration({required bool restoreState}) {
    final returnState = _generationCoordinator.cancel();
    _polling.stop();
    if (restoreState && !isClosed && returnState != null) emit(returnState);
  }

  bool _isActiveGeneration(int generationId) =>
      !isClosed && _generationCoordinator.isActive(generationId);

  void _finishGeneration(int generationId) {
    if (!_generationCoordinator.isActive(generationId)) return;
    _generationCoordinator.finish(generationId);
    _polling.stop();
  }

  void _emitDetailsState(LectureSessionDetails details) {
    final session = details.session;
    if (session.status == 'sectionize_failed' ||
        session.status == 'generation_failed') {
      debugPrint(
        '[StudyMate][ERROR] operation=${session.status} category=${session.status} '
        'sessionId=${session.id} message=${_errorMapper.safeLogMessage(session.error)}',
      );
    }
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
        final returnState = FlashcardsSectionsReadyState(
          sessionId: session.id,
          fileName: session.fileName,
          sections: details.sections,
        );
        final operation = _generationCoordinator.begin(returnState);
        _startGeneratingPolling(
          sessionId: session.id,
          fileName: session.fileName,
          sections: details.sections,
          generationId: operation.id,
          cancelToken: operation.cancelToken,
        );
      case 'sectionize_failed':
      case 'generation_failed':
        emit(
          FlashcardsUploadFailedState(
            sessionId: session.id,
            fileName: session.fileName,
            errorMessage:
                session.error ?? 'Processing failed. Please try again.',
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
    _polling.stop();
    var progress = 0.55;
    emit(
      FlashcardsProcessingState(
        sessionId: sessionId,
        fileName: fileName,
        progress: progress,
      ),
    );

    _polling.start(
      fetchSession: () => _repository.getSessionDetails(sessionId),
      canContinue: () => !isClosed,
      onSession: (details) {
        final status = details.session.status;
        if (status == 'sectionized') {
          emit(
            FlashcardsSectionsReadyState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              sections: details.sections,
            ),
          );
          return false;
        }
        if (status == 'sectionize_failed') {
          emit(
            FlashcardsUploadFailedState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              errorMessage:
                  details.session.error ??
                  'Sectionizing failed. Please try again.',
            ),
          );
          return false;
        }

        progress = (progress + 0.12).clamp(0.55, 0.92);
        emit(
          FlashcardsProcessingState(
            sessionId: sessionId,
            fileName: details.session.fileName,
            progress: progress,
          ),
        );
        return true;
      },
      onError: (error, stackTrace) {
        _polling.stop();
        _errorMapper.logFailure('poll_sectionize_status', error, stackTrace);
        if (!isClosed) {
          emit(
            FlashcardsUploadFailedState(
              sessionId: sessionId,
              fileName: fileName,
              errorMessage: _errorMapper.friendlyError(error),
            ),
          );
        }
      },
    );
  }

  void _startGeneratingPolling({
    required String sessionId,
    required String fileName,
    required List<LectureSectionModel> sections,
    required int generationId,
    required CancelToken cancelToken,
  }) {
    _polling.stop();
    var progress = 0.40;
    emit(
      FlashcardsGeneratingState(
        sessionId: sessionId,
        fileName: fileName,
        sections: sections,
        progress: progress,
      ),
    );

    _polling.start(
      fetchSession: () =>
          _repository.getSessionDetails(sessionId, cancelToken: cancelToken),
      canContinue: () => _isActiveGeneration(generationId),
      onSession: (details) {
        final status = details.session.status;
        if (status == 'completed') {
          _finishGeneration(generationId);
          emit(
            FlashcardsReadyState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              sections: details.sections.isNotEmpty
                  ? details.sections
                  : sections,
              flashcards: details.flashcards,
            ),
          );
          return false;
        }
        if (status == 'generation_failed') {
          _finishGeneration(generationId);
          emit(
            FlashcardsUploadFailedState(
              sessionId: sessionId,
              fileName: details.session.fileName,
              errorMessage:
                  details.session.error ??
                  'Flashcard generation failed. Please try again.',
            ),
          );
          return false;
        }

        progress = (progress + 0.14).clamp(0.40, 0.92);
        emit(
          FlashcardsGeneratingState(
            sessionId: sessionId,
            fileName: fileName,
            sections: details.sections.isNotEmpty ? details.sections : sections,
            progress: progress,
          ),
        );
        return true;
      },
      onError: (error, stackTrace) {
        if (!_isActiveGeneration(generationId)) return;
        _errorMapper.logFailure('poll_flashcard_status', error, stackTrace);
        _finishGeneration(generationId);
        emit(
          FlashcardsUploadFailedState(
            sessionId: sessionId,
            fileName: fileName,
            errorMessage: _errorMapper.friendlyError(error),
          ),
        );
      },
    );
  }

  @override
  Future<void> close() {
    _generationCoordinator.dispose();
    _polling.stop();
    return super.close();
  }
}
