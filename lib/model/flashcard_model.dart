class LectureSessionModel {
  const LectureSessionModel({
    required this.id,
    required this.title,
    required this.fileName,
    required this.fileType,
    required this.status,
    required this.sectionCount,
    required this.cardCount,
    this.error,
  });

  final String id;
  final String title;
  final String fileName;
  final String fileType;
  final String status;
  final int sectionCount;
  final int cardCount;
  final String? error;

  factory LectureSessionModel.fromJson(Map<String, dynamic> json) {
    return LectureSessionModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['fileName'] ?? '').toString(),
      fileName: (json['fileName'] ?? json['title'] ?? 'lecture.pdf').toString(),
      fileType: (json['fileType'] ?? 'pdf').toString(),
      status: (json['status'] ?? 'uploaded').toString(),
      sectionCount: (json['sectionCount'] as num?)?.toInt() ?? 0,
      cardCount: (json['cardCount'] as num?)?.toInt() ?? 0,
      error: json['error'] as String?,
    );
  }
}

class LectureSectionModel {
  const LectureSectionModel({
    required this.id,
    required this.numberLabel,
    required this.title,
    required this.description,
    this.pageOrSlide,
  });

  final String id;
  final String numberLabel;
  final String title;
  final String description;
  final int? pageOrSlide;

  factory LectureSectionModel.fromJson(
    Map<String, dynamic> json, {
    required int fallbackIndex,
  }) {
    final order = (json['order'] as num?)?.toInt() ?? (fallbackIndex + 1);
    final rawText = (json['text'] ?? json['description'] ?? '').toString();
    final cleanedDescription = rawText
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    return LectureSectionModel(
      id: (json['id'] ?? 'sec_$order').toString(),
      numberLabel: order.toString().padLeft(2, '0'),
      title: (json['header'] ?? json['title'] ?? 'Section $order').toString(),
      description: cleanedDescription,
      pageOrSlide: (json['pageOrSlide'] as num?)?.toInt(),
    );
  }
}

class FlashcardModel {
  const FlashcardModel({
    required this.id,
    required this.numberLabel,
    required this.question,
    required this.answer,
    required this.sectionTitle,
    this.type,
    this.difficulty,
  });

  final String id;
  final String numberLabel;
  final String question;
  final String answer;
  final String sectionTitle;
  final String? type;
  final String? difficulty;

  factory FlashcardModel.fromJson(
    Map<String, dynamic> json, {
    required int index,
    required String sectionTitle,
  }) {
    return FlashcardModel(
      id: (json['id'] ?? 'card_${index + 1}').toString(),
      numberLabel: (index + 1).toString().padLeft(2, '0'),
      question: (json['question'] ?? '').toString(),
      answer: (json['answer'] ?? '').toString(),
      sectionTitle: sectionTitle,
      type: json['type'] as String?,
      difficulty: json['difficulty'] as String?,
    );
  }
}

class LectureSessionDetails {
  const LectureSessionDetails({
    required this.session,
    required this.sections,
    required this.flashcards,
  });

  final LectureSessionModel session;
  final List<LectureSectionModel> sections;
  final List<FlashcardModel> flashcards;

  factory LectureSessionDetails.fromJson(Map<String, dynamic> json) {
    final sessionMap = Map<String, dynamic>.from(
      json['session'] as Map? ?? const {},
    );
    final session = LectureSessionModel.fromJson(sessionMap);

    final sectionsWrapper = json['sections'] as Map?;
    final rawSections = sectionsWrapper?['sections'] as List? ?? const [];
    final sections = <LectureSectionModel>[];
    for (var i = 0; i < rawSections.length; i++) {
      final item = rawSections[i];
      if (item is Map) {
        sections.add(
          LectureSectionModel.fromJson(
            Map<String, dynamic>.from(item),
            fallbackIndex: i,
          ),
        );
      }
    }

    final flashcardsWrapper = json['flashcards'] as Map?;
    final rawFlashcardSections =
        flashcardsWrapper?['sections'] as List? ?? const [];
    final flashcards = <FlashcardModel>[];
    var cardIndex = 0;
    for (final sectionItem in rawFlashcardSections) {
      if (sectionItem is! Map) continue;
      final sectionMap = Map<String, dynamic>.from(sectionItem);
      final header = (sectionMap['header'] ?? '').toString();
      final cards = sectionMap['cards'] as List? ?? const [];
      for (final cardItem in cards) {
        if (cardItem is! Map) continue;
        flashcards.add(
          FlashcardModel.fromJson(
            Map<String, dynamic>.from(cardItem),
            index: cardIndex,
            sectionTitle: header,
          ),
        );
        cardIndex++;
      }
    }

    return LectureSessionDetails(
      session: session,
      sections: sections,
      flashcards: flashcards,
    );
  }
}
