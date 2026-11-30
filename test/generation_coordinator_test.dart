import 'package:flutter_test/flutter_test.dart';
import 'package:graduation_project/ui/home/flashcards/cubit/flashcards_states.dart';
import 'package:graduation_project/ui/home/flashcards/cubit/generation_coordinator.dart';

void main() {
  test('cancel restores the prior state and invalidates the operation', () {
    final coordinator = GenerationCoordinator();
    const previousState = FlashcardsEmptyState();
    final operation = coordinator.begin(previousState);

    expect(coordinator.isActive(operation.id), isTrue);
    expect(coordinator.cancel(), same(previousState));
    expect(operation.cancelToken.isCancelled, isTrue);
    expect(coordinator.isActive(operation.id), isFalse);
    expect(coordinator.hasActiveOperation, isFalse);
  });

  test('a new generation after cancellation is distinct from the old one', () {
    final coordinator = GenerationCoordinator();
    final first = coordinator.begin(const FlashcardsEmptyState());
    coordinator.cancel();
    final second = coordinator.begin(
      const FlashcardsSectionsReadyState(
        sessionId: 'session-2',
        fileName: 'lecture.pdf',
        sections: [],
      ),
    );

    expect(second.id, greaterThan(first.id));
    expect(coordinator.isActive(first.id), isFalse);
    expect(coordinator.isActive(second.id), isTrue);
    expect(second.cancelToken.isCancelled, isFalse);
    coordinator.dispose();
    expect(second.cancelToken.isCancelled, isTrue);
  });

  test('finishing an outdated operation cannot clear the current one', () {
    final coordinator = GenerationCoordinator();
    final first = coordinator.begin(const FlashcardsEmptyState());
    final second = coordinator.begin(const FlashcardsEmptyState());

    coordinator.finish(first.id);

    expect(coordinator.isActive(second.id), isTrue);
    expect(second.cancelToken.isCancelled, isFalse);
    coordinator.finish(second.id);
    expect(second.cancelToken.isCancelled, isTrue);
    expect(coordinator.hasActiveOperation, isFalse);
  });
}
