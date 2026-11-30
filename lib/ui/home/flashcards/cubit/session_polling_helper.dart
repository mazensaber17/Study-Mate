import 'dart:async';

import '../../../../model/flashcard_model.dart';

class SessionPollingHelper {
  SessionPollingHelper(this.interval);

  final Duration interval;
  Timer? _timer;
  int _runId = 0;

  void start({
    required Future<LectureSessionDetails> Function() fetchSession,
    required bool Function(LectureSessionDetails details) onSession,
    required void Function(Object error, StackTrace stackTrace) onError,
    required bool Function() canContinue,
  }) {
    stop();
    final runId = ++_runId;
    var pollInProgress = false;

    _timer = Timer.periodic(interval, (timer) async {
      if (!_isCurrent(runId, canContinue)) {
        timer.cancel();
        return;
      }
      if (pollInProgress) return;

      pollInProgress = true;
      try {
        final details = await fetchSession();
        if (!_isCurrent(runId, canContinue)) {
          timer.cancel();
          return;
        }
        if (!onSession(details)) stop();
      } catch (error, stackTrace) {
        if (!_isCurrent(runId, canContinue)) {
          timer.cancel();
          return;
        }
        onError(error, stackTrace);
        stop();
      } finally {
        pollInProgress = false;
      }
    });
  }

  void stop() {
    _runId++;
    _timer?.cancel();
    _timer = null;
  }

  bool _isCurrent(int runId, bool Function() canContinue) =>
      runId == _runId && canContinue();
}
