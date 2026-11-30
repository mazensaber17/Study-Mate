import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graduation_project/repository/flashcards_repository.dart';
import 'package:graduation_project/ui/home/flashcards/cubit/diagnostic_error_mapper.dart';

void main() {
  final mapper = DiagnosticErrorMapper();

  test('maps API and network errors to existing user-facing messages', () {
    expect(
      mapper.friendlyError(
        const FlashcardsApiException(
          'Specific server message',
          statusCode: 400,
        ),
      ),
      'Specific server message',
    );
    expect(
      mapper.friendlyError(
        DioException(requestOptions: RequestOptions(path: '/sessions')),
      ),
      'Network error. Please try again.',
    );
    expect(
      mapper.friendlyError(FormatException()),
      'Something went wrong. Please try again.',
    );
  });

  test(
    'redacts credentials, bearer tokens, JWTs, and provider key formats',
    () {
      const jwt = 'eyJabcdefghijk.abcdefghijk.abcdefghijk';
      final result = mapper.redactDiagnostic(
        'Bearer bearer-secret api_key=api-secret token:token-secret '
        '$jwt sk-secret-value-123456 sb_secret_secret-value-123456',
      );

      expect(result, isNot(contains('bearer-secret')));
      expect(result, isNot(contains('api-secret')));
      expect(result, isNot(contains('token-secret')));
      expect(result, isNot(contains(jwt)));
      expect(result, isNot(contains('sk-secret-value-123456')));
      expect(result, isNot(contains('sb_secret_secret-value-123456')));
    },
  );

  test('failure logs preserve diagnostic fields without exposing secrets', () {
    final previousDebugPrint = debugPrint;
    final logLines = <String>[];
    debugPrint = (message, {wrapWidth}) {
      if (message != null) logLines.add(message);
    };
    addTearDown(() => debugPrint = previousDebugPrint);

    mapper.logFailure(
      'poll_flashcard_status',
      DioException(
        requestOptions: RequestOptions(path: '/api/sessions/session-1'),
        message: 'api_key=diagnostic-secret',
        response: Response(
          requestOptions: RequestOptions(path: '/api/sessions/session-1'),
          statusCode: 503,
          headers: Headers.fromMap({
            'x-request-id': ['request-123'],
          }),
        ),
      ),
      StackTrace.current,
    );

    final output = logLines.join('\n');
    expect(output, contains('operation=poll_flashcard_status'));
    expect(output, contains('path=/api/sessions/session-1'));
    expect(output, contains('status=503'));
    expect(output, contains('requestId=request-123'));
    expect(output, isNot(contains('diagnostic-secret')));
  });
}
