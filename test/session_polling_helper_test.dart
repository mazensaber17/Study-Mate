import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:graduation_project/model/flashcard_model.dart';
import 'package:graduation_project/ui/home/flashcards/cubit/session_polling_helper.dart';

LectureSessionDetails _details(String status) => LectureSessionDetails(
  session: LectureSessionModel(
    id: 'session-1',
    title: 'lecture.pdf',
    fileName: 'lecture.pdf',
    fileType: 'pdf',
    status: status,
    sectionCount: 0,
    cardCount: 0,
  ),
  sections: const [],
  flashcards: const [],
);

void main() {
  test('polling stops when the workflow callback reports completion', () async {
    final helper = SessionPollingHelper(const Duration(milliseconds: 1));
    addTearDown(helper.stop);
    final received = Completer<String>();
    var pollCount = 0;

    helper.start(
      fetchSession: () async {
        pollCount++;
        return _details('sectionized');
      },
      onSession: (details) {
        received.complete(details.session.status);
        return false;
      },
      onError: (error, stackTrace) => received.completeError(error, stackTrace),
      canContinue: () => true,
    );

    expect(await received.future, 'sectionized');
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(pollCount, 1);
  });

  test(
    'polling prevents overlapping requests and can stop on failure',
    () async {
      final helper = SessionPollingHelper(const Duration(milliseconds: 1));
      addTearDown(helper.stop);
      final firstPoll = Completer<LectureSessionDetails>();
      final failureObserved = Completer<void>();
      var pollCount = 0;
      var activeRequests = 0;
      var maximumActiveRequests = 0;

      helper.start(
        fetchSession: () async {
          pollCount++;
          activeRequests++;
          maximumActiveRequests = activeRequests > maximumActiveRequests
              ? activeRequests
              : maximumActiveRequests;
          try {
            if (pollCount == 1) return await firstPoll.future;
            await Future<void>.delayed(const Duration(milliseconds: 4));
            return _details('generation_failed');
          } finally {
            activeRequests--;
          }
        },
        onSession: (details) {
          if (details.session.status == 'generation_failed') {
            failureObserved.complete();
            return false;
          }
          return true;
        },
        onError: (error, stackTrace) =>
            failureObserved.completeError(error, stackTrace),
        canContinue: () => true,
      );

      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(pollCount, 1);
      firstPoll.complete(_details('generating'));
      await failureObserved.future.timeout(const Duration(seconds: 1));

      expect(maximumActiveRequests, 1);
      expect(pollCount, greaterThan(1));
      final completedCount = pollCount;
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(pollCount, completedCount);
    },
  );

  test('a response arriving after stop is ignored', () async {
    final helper = SessionPollingHelper(const Duration(milliseconds: 1));
    final pendingResponse = Completer<LectureSessionDetails>();
    final requestStarted = Completer<void>();
    var shouldContinue = true;
    var handledCount = 0;

    helper.start(
      fetchSession: () {
        requestStarted.complete();
        return pendingResponse.future;
      },
      onSession: (_) {
        handledCount++;
        return true;
      },
      onError: (error, stackTrace) => fail('Unexpected polling error: $error'),
      canContinue: () => shouldContinue,
    );

    await requestStarted.future.timeout(const Duration(seconds: 1));
    shouldContinue = false;
    helper.stop();
    pendingResponse.complete(_details('completed'));
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(handledCount, 0);
  });

  test('polling errors are surfaced once and terminate the loop', () async {
    final helper = SessionPollingHelper(const Duration(milliseconds: 1));
    addTearDown(helper.stop);
    final errorObserved = Completer<Object>();
    var pollCount = 0;

    helper.start(
      fetchSession: () async {
        pollCount++;
        throw StateError('poll failed');
      },
      onSession: (_) => true,
      onError: (error, _) => errorObserved.complete(error),
      canContinue: () => true,
    );

    expect(await errorObserved.future, isA<StateError>());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(pollCount, 1);
  });
}
