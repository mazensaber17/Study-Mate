import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MyBlocObserver extends BlocObserver {
  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    final message = error is FormatException
        ? 'Response parsing failed.'
        : _redact(error.toString());
    debugPrint(
      '[StudyMate][ERROR] operation=bloc_error bloc=${bloc.runtimeType} '
      'errorType=${error.runtimeType} message=$message',
    );
    if (kDebugMode && error is! FormatException) {
      debugPrint(_redact(stackTrace.toString()));
    }
    super.onError(bloc, error, stackTrace);
  }

  String _redact(String value) => value
      .replaceAll(
        RegExp(r'Bearer\s+\S+', caseSensitive: false),
        'Bearer [REDACTED]',
      )
      .replaceAll(
        RegExp(
          r'((?:api[_ -]?key|token|password)\s*[:=]\s*)\S+',
          caseSensitive: false,
        ),
        r'$1[REDACTED]',
      )
      .replaceAll(
        RegExp(
          r'\beyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\b',
        ),
        '[REDACTED_TOKEN]',
      )
      .replaceAll(
        RegExp(
          r'\b(?:sk-[A-Za-z0-9_-]{12,}|sb_(?:secret|publishable)_[A-Za-z0-9_-]{10,})\b',
        ),
        '[REDACTED_KEY]',
      );
}
