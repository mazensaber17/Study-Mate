import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide MultipartFile;

import '../api/api_manager.dart';
import '../api/end_points.dart';
import '../model/flashcard_model.dart';

class FlashcardsApiException implements Exception {
  const FlashcardsApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class FlashcardsRepository {
  FlashcardsRepository(this._apiManager, [this._accessTokenProvider]);

  final ApiManager _apiManager;
  final String? Function()? _accessTokenProvider;

  Map<String, dynamic> _authHeaders() {
    final token = _resolveAccessToken();
    if (token == null || token.isEmpty) {
      debugPrint(
        '[StudyMate][WARN] operation=authenticated_request '
        'category=missing_access_token status=401',
      );
      throw const FlashcardsApiException(
        'Please sign in to upload lectures and generate flashcards.',
        statusCode: 401,
      );
    }
    return {'Authorization': 'Bearer $token'};
  }

  String? _resolveAccessToken() {
    if (_accessTokenProvider != null) {
      return _accessTokenProvider();
    }
    try {
      return Supabase.instance.client.auth.currentSession?.accessToken;
    } catch (_) {
      return null;
    }
  }

  bool get hasActiveSession {
    final token = _resolveAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<List<LectureSessionModel>> listSessions() async {
    final response = await _apiManager.getData(
      endPoint: EndPoints.sessions,
      headers: _authHeaders(),
    );
    _throwIfFailed(
      response,
      operation: 'list_lecture_sessions',
      fallback: 'Could not load lecture sessions.',
    );

    final data = response.data;
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(
          (item) => LectureSessionModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<LectureSessionDetails> getSessionDetails(
    String sessionId, {
    CancelToken? cancelToken,
  }) async {
    final response = await _apiManager.getData(
      endPoint: EndPoints.sessionById(sessionId),
      headers: _authHeaders(),
      cancelToken: cancelToken,
    );
    _throwIfFailed(
      response,
      operation: 'load_lecture_session',
      fallback: 'Could not load the lecture session.',
    );

    final data = response.data;
    if (data is! Map) {
      throw const FlashcardsApiException('Invalid session response format.');
    }
    return LectureSessionDetails.fromJson(Map<String, dynamic>.from(data));
  }

  Future<LectureSessionModel> uploadLecture({
    required String fileName,
    List<int>? bytes,
    String? filePath,
    String? title,
  }) async {
    final mediaType = _mediaTypeForFileName(fileName);
    final MultipartFile multipartFile;
    if (bytes != null) {
      multipartFile = MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: mediaType,
      );
    } else if (filePath != null && filePath.isNotEmpty) {
      multipartFile = await MultipartFile.fromFile(
        filePath,
        filename: fileName,
        contentType: mediaType,
      );
    } else {
      throw const FlashcardsApiException('No lecture file was selected.');
    }

    final formData = FormData.fromMap({
      'file': multipartFile,
      if (title != null && title.isNotEmpty) 'title': title,
    });

    final response = await _apiManager.postData(
      endPoint: EndPoints.sessions,
      headers: _authHeaders(),
      body: formData,
    );
    _throwIfFailed(
      response,
      operation: 'upload_lecture',
      fallback: 'Upload failed. Please try again.',
    );

    return LectureSessionModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<LectureSessionModel> startSectionize(String sessionId) async {
    final response = await _apiManager.postData(
      endPoint: EndPoints.sessionSectionize(sessionId),
      headers: _authHeaders(),
    );
    _throwIfFailed(
      response,
      operation: 'start_sectionizing',
      fallback: 'Could not start sectionizing.',
    );

    final data = Map<String, dynamic>.from(response.data as Map);
    debugPrint(
      '[StudyMate][INFO] operation=start_sectionizing '
      'requestId=${response.headers.value('x-request-id') ?? 'unavailable'} '
      'sessionId=${(data['session'] as Map)['id']}',
    );
    return LectureSessionModel.fromJson(
      Map<String, dynamic>.from(data['session'] as Map),
    );
  }

  Future<LectureSessionModel> startGenerateFlashcards(
    String sessionId, {
    String language = 'auto',
    CancelToken? cancelToken,
  }) async {
    final response = await _apiManager.postData(
      endPoint: EndPoints.sessionFlashcards(sessionId),
      headers: _authHeaders(),
      body: {'language': language},
      cancelToken: cancelToken,
    );
    _throwIfFailed(
      response,
      operation: 'start_flashcard_generation',
      fallback: 'Could not start flashcard generation.',
    );

    final data = Map<String, dynamic>.from(response.data as Map);
    debugPrint(
      '[StudyMate][INFO] operation=start_flashcard_generation '
      'requestId=${response.headers.value('x-request-id') ?? 'unavailable'} '
      'sessionId=${(data['session'] as Map)['id']}',
    );
    return LectureSessionModel.fromJson(
      Map<String, dynamic>.from(data['session'] as Map),
    );
  }

  Future<void> deleteSession(String sessionId) async {
    final response = await _apiManager.deleteData(
      endPoint: EndPoints.sessionById(sessionId),
      headers: _authHeaders(),
    );
    _throwIfFailed(
      response,
      operation: 'delete_lecture_session',
      fallback: 'Could not delete the lecture session.',
    );
  }

  DioMediaType _mediaTypeForFileName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pptx')) {
      return DioMediaType(
        'application',
        'vnd.openxmlformats-officedocument.presentationml.presentation',
      );
    }
    return DioMediaType('application', 'pdf');
  }

  void _throwIfFailed(
    Response response, {
    required String operation,
    required String fallback,
  }) {
    final statusCode = response.statusCode ?? 500;
    if (statusCode >= 200 && statusCode < 300) return;

    String message = fallback;
    String category = 'http_error';
    final data = response.data;
    if (data is Map) {
      final responseCategory = data['error'];
      if (responseCategory is String &&
          RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(responseCategory)) {
        category = responseCategory;
      }
      if (data['message'] is String) {
        message = data['message'] as String;
      } else if (data['error'] is String) {
        message = data['error'] as String;
      }
    }
    debugPrint(
      '[StudyMate][ERROR] operation=$operation category=$category '
      'method=${response.requestOptions.method} path=${response.requestOptions.uri.path} '
      'status=$statusCode requestId=${response.headers.value('x-request-id') ?? 'unavailable'} '
      'message=${_safeDiagnosticMessage(message)}',
    );
    if (kDebugMode) debugPrint(StackTrace.current.toString());
    throw FlashcardsApiException(message, statusCode: statusCode);
  }

  String _safeDiagnosticMessage(String message) => message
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
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .substring(0, message.length > 300 ? 300 : message.length);
}
