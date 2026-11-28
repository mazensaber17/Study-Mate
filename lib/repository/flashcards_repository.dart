import 'package:dio/dio.dart';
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
    _throwIfFailed(response, fallback: 'Could not load lecture sessions.');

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

  Future<LectureSessionDetails> getSessionDetails(String sessionId) async {
    final response = await _apiManager.getData(
      endPoint: EndPoints.sessionById(sessionId),
      headers: _authHeaders(),
    );
    _throwIfFailed(response, fallback: 'Could not load the lecture session.');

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
    _throwIfFailed(response, fallback: 'Upload failed. Please try again.');

    return LectureSessionModel.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<LectureSessionModel> startSectionize(String sessionId) async {
    final response = await _apiManager.postData(
      endPoint: EndPoints.sessionSectionize(sessionId),
      headers: _authHeaders(),
    );
    _throwIfFailed(response, fallback: 'Could not start sectionizing.');

    final data = Map<String, dynamic>.from(response.data as Map);
    return LectureSessionModel.fromJson(
      Map<String, dynamic>.from(data['session'] as Map),
    );
  }

  Future<LectureSessionModel> startGenerateFlashcards(
    String sessionId, {
    String language = 'auto',
  }) async {
    final response = await _apiManager.postData(
      endPoint: EndPoints.sessionFlashcards(sessionId),
      headers: _authHeaders(),
      body: {'language': language},
    );
    _throwIfFailed(
      response,
      fallback: 'Could not start flashcard generation.',
    );

    final data = Map<String, dynamic>.from(response.data as Map);
    return LectureSessionModel.fromJson(
      Map<String, dynamic>.from(data['session'] as Map),
    );
  }

  Future<void> deleteSession(String sessionId) async {
    final response = await _apiManager.deleteData(
      endPoint: EndPoints.sessionById(sessionId),
      headers: _authHeaders(),
    );
    _throwIfFailed(response, fallback: 'Could not delete the lecture session.');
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

  void _throwIfFailed(Response response, {required String fallback}) {
    final statusCode = response.statusCode ?? 500;
    if (statusCode >= 200 && statusCode < 300) return;

    String message = fallback;
    final data = response.data;
    if (data is Map && data['message'] is String) {
      message = data['message'] as String;
    }
    throw FlashcardsApiException(message, statusCode: statusCode);
  }
}
