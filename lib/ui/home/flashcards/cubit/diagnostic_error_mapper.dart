import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../repository/flashcards_repository.dart';

class DiagnosticErrorMapper {
  String friendlyError(Object error) {
    if (error is FlashcardsApiException) return error.message;
    if (error is DioException) return 'Network error. Please try again.';
    return 'Something went wrong. Please try again.';
  }

  void logFailure(String operation, Object error, StackTrace stackTrace) {
    if (error is FlashcardsApiException && error.statusCode != null) return;
    final statusCode = error is FlashcardsApiException
        ? error.statusCode
        : error is DioException
        ? error.response?.statusCode
        : null;
    final category = error is DioException
        ? 'network_${error.type.name}'
        : error is FlashcardsApiException
        ? (statusCode == null ? 'api_error' : 'http_error')
        : error.runtimeType.toString();
    final requestId = error is DioException
        ? error.response?.headers.value('x-request-id')
        : null;
    final diagnosticMessage = error is DioException
        ? error.message
        : error is FlashcardsApiException
        ? error.message
        : error is FormatException
        ? 'Response parsing failed.'
        : 'Unexpected operation error.';
    final safeMessage = redactDiagnostic(
      diagnosticMessage ?? 'No diagnostic message',
    ).replaceAll(RegExp(r'\s+'), ' ');
    final path = error is DioException ? error.requestOptions.uri.path : null;
    final method = error is DioException ? error.requestOptions.method : null;
    debugPrint(
      '[StudyMate][ERROR] operation=$operation category=$category '
      'method=${method ?? 'unavailable'} path=${path ?? 'unavailable'} '
      'status=${statusCode ?? 'unavailable'} requestId=${requestId ?? 'unavailable'} '
      'message=${safeMessage.substring(0, safeMessage.length > 300 ? 300 : safeMessage.length)}',
    );
    if (kDebugMode && error is! FormatException) {
      debugPrint(redactDiagnostic(stackTrace.toString()));
    }
  }

  String safeLogMessage(String? message) {
    final source = message ?? '';
    final safeMessage = redactDiagnostic(message ?? 'No diagnostic message')
        .replaceAll(RegExp(r'\s+'), ' ');
    return safeMessage.substring(0, source.length > 300 ? 300 : source.length);
  }

  String redactDiagnostic(String value) => value
      .replaceAll(RegExp(r'Bearer\s+\S+', caseSensitive: false), '******')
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
