import 'dart:convert';
import 'dart:io';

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
  }) async {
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
  Future<LectureSessionDetails> getSessionDetails(String sessionId) async {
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
            answer: 'To reduce duplicated data and\nkeep information consistent.',
            sectionTitle: 'Normalization',
          ),
          FlashcardModel(
            id: 'fc-2',
            numberLabel: '02',
            question: 'What does\n1NF require?',
            answer: 'Each field holds a single value,\nwith no repeating groups.',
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
    _enTranslations =
        jsonDecode(File('assets/translations/en.json').readAsStringSync())
            as Map<String, dynamic>;
    _arTranslations =
        jsonDecode(File('assets/translations/ar.json').readAsStringSync())
            as Map<String, dynamic>;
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
      _wrapWithApp(FlashcardsScreen(viewModel: vm)),
    );
    await tester.pumpAndSettle();

    expect(find.text('New lecture'), findsOneWidget);
    expect(find.text('Upload Lecture'), findsOneWidget);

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

    repo.markGenerationStarted();
    await tester.tap(find.text('Generate Flashcards'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    await tester.pumpAndSettle();

    expect(vm.state, isA<FlashcardsReadyState>());
    expect(find.text('Flashcards · 2 questions'), findsOneWidget);
    expect(find.text('QUESTION 01'), findsOneWidget);
    expect(find.text('QUESTION 02'), findsOneWidget);
  });
}
