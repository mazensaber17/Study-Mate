import 'package:dio/dio.dart';

import 'flashcards_states.dart';

class GenerationOperation {
  const GenerationOperation({
    required this.id,
    required this.cancelToken,
    required this.returnState,
  });

  final int id;
  final CancelToken cancelToken;
  final FlashcardsState returnState;
}

class GenerationCoordinator {
  int _sequence = 0;
  GenerationOperation? _activeOperation;

  bool get hasActiveOperation => _activeOperation != null;

  GenerationOperation begin(FlashcardsState returnState) {
    final previous = _activeOperation;
    if (previous != null && !previous.cancelToken.isCancelled) {
      previous.cancelToken.cancel('Flashcard generation was superseded.');
    }

    final operation = GenerationOperation(
      id: ++_sequence,
      cancelToken: CancelToken(),
      returnState: returnState,
    );
    _activeOperation = operation;
    return operation;
  }

  bool isActive(int operationId) => _activeOperation?.id == operationId;

  FlashcardsState? cancel() {
    final operation = _activeOperation;
    _activeOperation = null;
    if (operation != null && !operation.cancelToken.isCancelled) {
      operation.cancelToken.cancel('Flashcard generation cancelled by user.');
    }
    return operation?.returnState;
  }

  void finish(int operationId) {
    final operation = _activeOperation;
    if (operation?.id != operationId) return;

    _activeOperation = null;
    if (!operation!.cancelToken.isCancelled) {
      operation.cancelToken.cancel('Flashcard generation polling finished.');
    }
  }

  void dispose() {
    final operation = _activeOperation;
    _activeOperation = null;
    if (operation != null && !operation.cancelToken.isCancelled) {
      operation.cancelToken.cancel('Flashcard generation was disposed.');
    }
  }
}
