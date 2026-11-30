import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:graduation_project/api/api_manager.dart';
import 'package:graduation_project/model/flashcard_model.dart';
import 'package:graduation_project/repository/flashcards_repository.dart';
import 'package:graduation_project/ui/home/flashcards/cubit/flashcards_states.dart';
import 'package:graduation_project/ui/home/flashcards/cubit/flashcards_view_model.dart';
import 'package:graduation_project/ui/home/flashcards/flashcards_screen.dart';
import 'package:graduation_project/ui/home/flashcards/widgets/flashcard_flip_card.dart';
import 'package:graduation_project/ui/home/flashcards/widgets/flashcards_progress_card.dart';
import 'package:graduation_project/ui/shared/widgets/app_bottom_navigation_bar.dart';
import 'package:graduation_project/utils/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryAssetLoader extends AssetLoader {
  const _MemoryAssetLoader(this.en, this.ar);

  final Map<String, dynamic> en;
  final Map<String, dynamic> ar;

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    return locale.languageCode == 'ar' ? ar : en;
  }
}

class _FakeFlashcardsRepository extends FlashcardsRepository {
  _FakeFlashcardsRepository() : super(ApiManager());

  int _sectionizePollCount = 0;
  int _generatePollCount = 0;
  int sessionDetailsCallCount = 0;
  int generationStartCalls = 0;
  CancelToken? generationCancelToken;
  Completer<LectureSessionModel>? generationCompleter;
  final List<Completer<LectureSessionModel>> generationStartQueue = [];
  Completer<LectureSessionDetails>? generationPollCompleter;
  final List<LectureSessionDetails> sessionDetailsQueue = [];

  @override
  bool get hasActiveSession => false;

  @override
  Future<LectureSessionModel> uploadLecture({
    required String fileName,
    List<int>? bytes,
    String? filePath,
    String? title,
  }) async {
    return LectureSessionModel(
      id: 'sess-1',
      title: title ?? fileName,
      fileName: fileName,
      fileType: 'pdf',
      status: 'uploaded',
      sectionCount: 0,
      cardCount: 0,
    );
  }

  @override
  Future<LectureSessionModel> startSectionize(String sessionId) async {
    return const LectureSessionModel(
      id: 'sess-1',
      title: 'lecture5.pdf',
      fileName: 'lecture5.pdf',
      fileType: 'pdf',
      status: 'sectionizing',
      sectionCount: 0,
      cardCount: 0,
    );
  }

  @override
  Future<LectureSessionModel> startGenerateFlashcards(
    String sessionId, {
    String language = 'auto',
    CancelToken? cancelToken,
  }) async {
    generationStartCalls++;
    generationCancelToken = cancelToken;
    if (generationStartQueue.isNotEmpty) {
      return generationStartQueue.removeAt(0).future;
    }
    if (generationCompleter != null) return generationCompleter!.future;
    return const LectureSessionModel(
      id: 'sess-1',
      title: 'lecture5.pdf',
      fileName: 'lecture5.pdf',
      fileType: 'pdf',
      status: 'generating',
      sectionCount: 2,
      cardCount: 0,
    );
  }

  @override
  Future<LectureSessionDetails> getSessionDetails(
    String sessionId, {
    CancelToken? cancelToken,
  }) async {
    sessionDetailsCallCount++;
    if (sessionDetailsQueue.isNotEmpty) {
      return sessionDetailsQueue.removeAt(0);
    }
    final pendingGenerationPoll = generationPollCompleter;
    if (pendingGenerationPoll != null) return pendingGenerationPoll.future;

    const sections = [
      LectureSectionModel(
        id: 'sec_001',
        numberLabel: '01',
        title: 'Normalization',
        description: 'Reduce repetition and keep data consistent.',
      ),
      LectureSectionModel(
        id: 'sec_002',
        numberLabel: '02',
        title: 'Normal forms',
        description: 'Understand 1NF, 2NF and 3NF.',
      ),
    ];

    if (_generatePollCount > 0 ||
        (_sectionizePollCount > 0 && _generatePollCount == 0 && _startedGen)) {
      _generatePollCount++;
      return const LectureSessionDetails(
        session: LectureSessionModel(
          id: 'sess-1',
          title: 'lecture5.pdf',
          fileName: 'lecture5.pdf',
          fileType: 'pdf',
          status: 'completed',
          sectionCount: 2,
          cardCount: 2,
        ),
        sections: sections,
        flashcards: [
          FlashcardModel(
            id: 'fc-1',
            numberLabel: '01',
            question: 'Why normalize\na database?',
            answer:
                'To reduce duplicated data and\nkeep information consistent.',
            sectionTitle: 'Normalization',
          ),
          FlashcardModel(
            id: 'fc-2',
            numberLabel: '02',
            question: 'What does\n1NF require?',
            answer:
                'Each field holds a single value,\nwith no repeating groups.',
            sectionTitle: 'Normal forms',
          ),
        ],
      );
    }

    _sectionizePollCount++;
    return const LectureSessionDetails(
      session: LectureSessionModel(
        id: 'sess-1',
        title: 'lecture5.pdf',
        fileName: 'lecture5.pdf',
        fileType: 'pdf',
        status: 'sectionized',
        sectionCount: 2,
        cardCount: 0,
      ),
      sections: sections,
      flashcards: [],
    );
  }

  bool _startedGen = false;
  void markGenerationStarted() => _startedGen = true;
}

late Map<String, dynamic> _enTranslations;
late Map<String, dynamic> _arTranslations;

Widget _wrapWithApp(Widget child, {ThemeMode themeMode = ThemeMode.dark}) {
  return EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ar')],
    path: 'assets/translations',
    fallbackLocale: const Locale('en'),
    startLocale: const Locale('en'),
    assetLoader: _MemoryAssetLoader(_enTranslations, _arTranslations),
    child: Builder(
      builder: (context) => MaterialApp(
        localizationsDelegates: context.localizationDelegates,
        supportedLocales: context.supportedLocales,
        locale: context.locale,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: child,
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    _enTranslations = jsonDecode(
      File('assets/translations/en.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    _arTranslations = jsonDecode(
      File('assets/translations/ar.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    await EasyLocalization.ensureInitialized();
  });

  test('LectureSessionDetails.fromJson parses backend payload', () {
    final details = LectureSessionDetails.fromJson({
      'session': {
        'id': '1ed59ee2',
        'title': 'lecture2.pdf',
        'fileName': 'lecture2.pdf',
        'fileType': 'pdf',
        'status': 'completed',
        'sectionCount': 1,
        'cardCount': 1,
        'error': null,
      },
      'sections': {
        'sections': [
          {
            'id': 'sec_001',
            'order': 1,
            'header': 'Introduction',
            'text': 'Line one\nLine two',
            'pageOrSlide': 2,
          },
        ],
      },
      'flashcards': {
        'sections': [
          {
            'sectionId': 'sec_001',
            'header': 'Introduction',
            'cards': [
              {
                'id': 'sec_001_c1',
                'type': 'definition',
                'question': 'What is BAM?',
                'answer': 'Bidirectional Associative Memory.',
                'difficulty': 'easy',
              },
            ],
          },
        ],
      },
    });

    expect(details.session.id, '1ed59ee2');
    expect(details.session.status, 'completed');
    expect(details.sections.length, 1);
    expect(details.sections.first.numberLabel, '01');
    expect(details.sections.first.title, 'Introduction');
    expect(details.sections.first.description, 'Line one Line two');
    expect(details.flashcards.length, 1);
    expect(details.flashcards.first.numberLabel, '01');
    expect(details.flashcards.first.question, 'What is BAM?');
    expect(details.flashcards.first.sectionTitle, 'Introduction');
  });

  testWidgets('FlashcardFlipCard flips between question and answer on tap', (
    tester,
  ) async {
    const card = FlashcardModel(
      id: 'fc-1',
      numberLabel: '01',
      question: 'Why normalize\na database?',
      answer: 'To reduce duplicated data and\nkeep information consistent.',
      sectionTitle: 'Normalization',
    );

    await tester.pumpWidget(
      _wrapWithApp(
        const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: FlashcardFlipCard(card: card),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('QUESTION 01'), findsOneWidget);
    expect(find.text('Why normalize\na database?'), findsOneWidget);
    expect(find.text('ANSWER 01'), findsNothing);

    await tester.tap(find.byType(FlashcardFlipCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();

    expect(find.text('ANSWER 01'), findsOneWidget);
    expect(
      find.text('To reduce duplicated data and\nkeep information consistent.'),
      findsOneWidget,
    );
    expect(find.text('QUESTION 01'), findsNothing);

    await tester.tap(find.byType(FlashcardFlipCard));
    await tester.pumpAndSettle();

    expect(find.text('QUESTION 01'), findsOneWidget);
    expect(find.text('ANSWER 01'), findsNothing);
  });

  testWidgets('FlashcardsScreen progresses through backend states', (
    tester,
  ) async {
    final repo = _FakeFlashcardsRepository();
    final vm = FlashcardsViewModel(
      repo,
      pollInterval: const Duration(milliseconds: 50),
    );

    await tester.pumpWidget(
      _wrapWithApp(
        Scaffold(
          body: FlashcardsScreen(embedded: true, viewModel: vm),
          bottomNavigationBar: AppBottomNavigationBar(currentIndex: 2),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('New lecture'), findsOneWidget);
    expect(find.text('Upload Lecture'), findsOneWidget);
    expect(find.text('Add Lecture'), findsNothing);
    expect(find.text('Generate Flashcards'), findsNothing);

    await vm.uploadAndSectionizeLecture(
      fileName: 'lecture5.pdf',
      bytes: const [1, 2, 3],
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(vm.state, isA<FlashcardsSectionsReadyState>());
    expect(find.text('01 · Normalization'), findsOneWidget);
    expect(find.text('02 · Normal forms'), findsOneWidget);
    expect(find.text('Generate Flashcards'), findsOneWidget);
    expect(find.text('Add Lecture'), findsNothing);

    repo.markGenerationStarted();
    await tester.tap(find.text('Generate Flashcards'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(vm.state, isA<FlashcardsReadyState>());
    expect(repo.generationStartCalls, 1);
    expect(find.byType(FlashcardsProgressCard), findsNothing);
    expect(find.text('Flashcards · 2 questions'), findsOneWidget);
    expect(find.text('QUESTION 01'), findsOneWidget);
    expect(find.text('QUESTION 02'), findsOneWidget);
  });

  testWidgets('Generate action stays pinned with long sections and runs once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final sections = List.generate(
      30,
      (index) => LectureSectionModel(
        id: 'sec_${index + 1}',
        numberLabel: '${index + 1}'.padLeft(2, '0'),
        title: 'Topic ${index + 1}',
        description: 'Lecture content for topic ${index + 1}.',
      ),
    );
    final repo = _FakeFlashcardsRepository();
    final vm = FlashcardsViewModel(
      repo,
      initialState: FlashcardsSectionsReadyState(
        sessionId: 'sess-1',
        fileName: 'lecture5.pdf',
        sections: sections,
      ),
      pollInterval: const Duration(hours: 1),
    );

    await tester.pumpWidget(
      _wrapWithApp(
        Scaffold(
          body: FlashcardsScreen(embedded: true, viewModel: vm),
          bottomNavigationBar: AppBottomNavigationBar(currentIndex: 2),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final generateButton = find.text('Generate Flashcards');
    expect(generateButton, findsOneWidget);
    final initialButtonRect = tester.getRect(generateButton);
    final navigationBar = find.byType(AppBottomNavigationBar);
    expect(
      initialButtonRect.bottom,
      lessThanOrEqualTo(tester.getTopLeft(navigationBar).dy),
    );

    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pumpAndSettle();

    expect(find.text('30 · Topic 30'), findsOneWidget);
    expect(generateButton, findsOneWidget);
    expect(tester.getRect(generateButton), initialButtonRect);
    expect(
      tester.getRect(generateButton).bottom,
      lessThanOrEqualTo(tester.getTopLeft(navigationBar).dy),
    );

    await tester.tap(generateButton);
    await tester.pump();

    expect(repo.generationStartCalls, 1);
    expect(vm.state, isA<FlashcardsGeneratingState>());
    final progressCard = find.byType(FlashcardsProgressCard);
    expect(progressCard, findsOneWidget);
    expect(
      tester.getRect(progressCard).bottom,
      lessThanOrEqualTo(tester.getTopLeft(find.byType(ListView)).dy),
    );
    expect(find.text('Generate Flashcards'), findsNothing);
    expect(find.text('Upload Lecture'), findsNothing);
    expect(find.text('Add Lecture'), findsNothing);

    await vm.generateFlashcards(language: 'en');
    expect(repo.generationStartCalls, 1);
    await vm.close();
  });

  testWidgets('generation indicator disappears after generation failure', (
    tester,
  ) async {
    final repo = _FakeFlashcardsRepository()
      ..generationCompleter = Completer<LectureSessionModel>();
    final vm = FlashcardsViewModel(
      repo,
      initialState: const FlashcardsSectionsReadyState(
        sessionId: 'sess-1',
        fileName: 'lecture5.pdf',
        sections: [
          LectureSectionModel(
            id: 'sec_001',
            numberLabel: '01',
            title: 'Normalization',
            description: 'Reduce repetition.',
          ),
        ],
      ),
    );

    await tester.pumpWidget(_wrapWithApp(FlashcardsScreen(viewModel: vm)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate Flashcards'));
    await tester.pump();

    expect(vm.state, isA<FlashcardsGeneratingState>());
    expect(find.byType(FlashcardsProgressCard), findsOneWidget);
    expect(repo.generationStartCalls, 1);

    repo.generationCompleter!.completeError(
      const FlashcardsApiException('Mock generation failure', statusCode: 500),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(vm.state, isA<FlashcardsUploadFailedState>());
    expect(find.byType(FlashcardsProgressCard), findsNothing);
    expect(repo.generationStartCalls, 1);
    await vm.close();
  });

  testWidgets('cancelling generation ignores its late start response', (
    tester,
  ) async {
    final repo = _FakeFlashcardsRepository()
      ..generationCompleter = Completer<LectureSessionModel>();
    final vm = FlashcardsViewModel(
      repo,
      initialState: const FlashcardsSectionsReadyState(
        sessionId: 'sess-1',
        fileName: 'lecture5.pdf',
        sections: [
          LectureSectionModel(
            id: 'sec_001',
            numberLabel: '01',
            title: 'Normalization',
            description: 'Reduce repetition.',
          ),
        ],
      ),
    );

    await tester.pumpWidget(_wrapWithApp(FlashcardsScreen(viewModel: vm)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate Flashcards'));
    await tester.pump();

    expect(vm.state, isA<FlashcardsGeneratingState>());
    expect(find.text('Cancel'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(vm.state, isA<FlashcardsSectionsReadyState>());
    expect(find.text('Generate Flashcards'), findsOneWidget);
    expect(find.byType(FlashcardsProgressCard), findsNothing);
    expect(find.text('Cancel'), findsNothing);
    expect(repo.generationCancelToken?.isCancelled, isTrue);
    vm.cancelGeneration();
    expect(vm.state, isA<FlashcardsSectionsReadyState>());

    repo.generationCompleter!.complete(
      const LectureSessionModel(
        id: 'sess-1',
        title: 'lecture5.pdf',
        fileName: 'lecture5.pdf',
        fileType: 'pdf',
        status: 'generating',
        sectionCount: 1,
        cardCount: 0,
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(vm.state, isA<FlashcardsSectionsReadyState>());
    expect(find.byType(FlashcardsProgressCard), findsNothing);
    expect(find.text('Mock generation failure'), findsNothing);
    expect(find.text('QUESTION 01'), findsNothing);
    expect(repo.generationStartCalls, 1);
    await vm.close();
  });

  testWidgets('cancelling generation ignores a late completed poll response', (
    tester,
  ) async {
    final repo = _FakeFlashcardsRepository()
      ..generationPollCompleter = Completer<LectureSessionDetails>();
    final vm = FlashcardsViewModel(
      repo,
      initialState: const FlashcardsSectionsReadyState(
        sessionId: 'sess-1',
        fileName: 'lecture5.pdf',
        sections: [
          LectureSectionModel(
            id: 'sec_001',
            numberLabel: '01',
            title: 'Normalization',
            description: 'Reduce repetition.',
          ),
        ],
      ),
      pollInterval: const Duration(milliseconds: 10),
    );

    await tester.pumpWidget(_wrapWithApp(FlashcardsScreen(viewModel: vm)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate Flashcards'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 12));

    expect(vm.state, isA<FlashcardsGeneratingState>());
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    repo.generationPollCompleter!.complete(
      const LectureSessionDetails(
        session: LectureSessionModel(
          id: 'sess-1',
          title: 'lecture5.pdf',
          fileName: 'lecture5.pdf',
          fileType: 'pdf',
          status: 'completed',
          sectionCount: 1,
          cardCount: 1,
        ),
        sections: [
          LectureSectionModel(
            id: 'sec_001',
            numberLabel: '01',
            title: 'Normalization',
            description: 'Reduce repetition.',
          ),
        ],
        flashcards: [
          FlashcardModel(
            id: 'fc-1',
            numberLabel: '01',
            question: 'Late result',
            answer: 'Must be ignored.',
            sectionTitle: 'Normalization',
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(vm.state, isA<FlashcardsSectionsReadyState>());
    expect(find.text('Late result'), findsNothing);
    expect(find.byType(FlashcardsProgressCard), findsNothing);
    expect(find.text('Something went wrong. Please try again.'), findsNothing);
    await vm.close();
  });

  test('sectionizing polling preserves its failure transition', () async {
    final repo = _FakeFlashcardsRepository()
      ..sessionDetailsQueue.add(
        const LectureSessionDetails(
          session: LectureSessionModel(
            id: 'sess-1',
            title: 'lecture5.pdf',
            fileName: 'lecture5.pdf',
            fileType: 'pdf',
            status: 'sectionize_failed',
            sectionCount: 0,
            cardCount: 0,
            error: 'Could not extract sections.',
          ),
          sections: [],
          flashcards: [],
        ),
      );
    final vm = FlashcardsViewModel(
      repo,
      pollInterval: const Duration(milliseconds: 1),
    );

    await vm.uploadAndSectionizeLecture(
      fileName: 'lecture5.pdf',
      bytes: const [1, 2, 3],
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(vm.state, isA<FlashcardsUploadFailedState>());
    expect(
      (vm.state as FlashcardsUploadFailedState).errorMessage,
      'Could not extract sections.',
    );
    await vm.close();
  });

  test('generation polling preserves its failure transition', () async {
    final repo = _FakeFlashcardsRepository()
      ..sessionDetailsQueue.add(
        const LectureSessionDetails(
          session: LectureSessionModel(
            id: 'sess-1',
            title: 'lecture5.pdf',
            fileName: 'lecture5.pdf',
            fileType: 'pdf',
            status: 'generation_failed',
            sectionCount: 1,
            cardCount: 0,
            error: 'Generation failed on the server.',
          ),
          sections: [],
          flashcards: [],
        ),
      );
    final vm = FlashcardsViewModel(
      repo,
      initialState: const FlashcardsSectionsReadyState(
        sessionId: 'sess-1',
        fileName: 'lecture5.pdf',
        sections: [
          LectureSectionModel(
            id: 'sec_001',
            numberLabel: '01',
            title: 'Normalization',
            description: 'Reduce repetition.',
          ),
        ],
      ),
      pollInterval: const Duration(milliseconds: 1),
    );

    unawaited(vm.generateFlashcards());
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(vm.state, isA<FlashcardsUploadFailedState>());
    expect(
      (vm.state as FlashcardsUploadFailedState).errorMessage,
      'Generation failed on the server.',
    );
    await vm.close();
  });

  test(
    'generation polling does not overlap pending session requests',
    () async {
      final repo = _FakeFlashcardsRepository()
        ..generationPollCompleter = Completer<LectureSessionDetails>();
      final vm = FlashcardsViewModel(
        repo,
        initialState: const FlashcardsSectionsReadyState(
          sessionId: 'sess-1',
          fileName: 'lecture5.pdf',
          sections: [],
        ),
        pollInterval: const Duration(milliseconds: 1),
      );

      unawaited(vm.generateFlashcards());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(repo.sessionDetailsCallCount, 1);
      vm.cancelGeneration();
      await vm.close();
    },
  );

  test(
    'cancellation followed by a new generation ignores the old response',
    () async {
      final oldStart = Completer<LectureSessionModel>();
      final newStart = Completer<LectureSessionModel>();
      final repo = _FakeFlashcardsRepository()
        ..generationStartQueue.addAll([oldStart, newStart])
        ..sessionDetailsQueue.add(
          const LectureSessionDetails(
            session: LectureSessionModel(
              id: 'sess-1',
              title: 'lecture5.pdf',
              fileName: 'lecture5.pdf',
              fileType: 'pdf',
              status: 'completed',
              sectionCount: 1,
              cardCount: 1,
            ),
            sections: [],
            flashcards: [
              FlashcardModel(
                id: 'new-card',
                numberLabel: '01',
                question: 'New generation result',
                answer: 'Current response.',
                sectionTitle: 'Normalization',
              ),
            ],
          ),
        );
      final vm = FlashcardsViewModel(
        repo,
        initialState: const FlashcardsSectionsReadyState(
          sessionId: 'sess-1',
          fileName: 'lecture5.pdf',
          sections: [],
        ),
        pollInterval: const Duration(milliseconds: 1),
      );

      unawaited(vm.generateFlashcards());
      expect(repo.generationStartCalls, 1);
      vm.cancelGeneration();

      unawaited(vm.generateFlashcards());
      expect(repo.generationStartCalls, 2);
      final readyState = vm.stream.firstWhere(
        (state) => state is FlashcardsReadyState,
      );
      newStart.complete(
        const LectureSessionModel(
          id: 'sess-1',
          title: 'lecture5.pdf',
          fileName: 'lecture5.pdf',
          fileType: 'pdf',
          status: 'generating',
          sectionCount: 1,
          cardCount: 0,
        ),
      );
      await readyState.timeout(const Duration(seconds: 1));

      oldStart.complete(
        const LectureSessionModel(
          id: 'sess-1',
          title: 'lecture5.pdf',
          fileName: 'lecture5.pdf',
          fileType: 'pdf',
          status: 'generating',
          sectionCount: 1,
          cardCount: 0,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(vm.state, isA<FlashcardsReadyState>());
      expect(
        (vm.state as FlashcardsReadyState).flashcards.single.question,
        'New generation result',
      );
      await vm.close();
    },
  );
}
