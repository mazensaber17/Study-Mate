class EndPoints {
  const EndPoints._();

  static const String general = '/feed/general';
  static const String refresh = '$general/refresh';
  static const String personalized = '$general/personalized';

  // Flashcards & lecture sessions
  static const String sessions = '/sessions';
  static String sessionById(String id) => '$sessions/$id';
  static String sessionSectionize(String id) => '$sessions/$id/sectionize';
  static String sessionFlashcards(String id) => '$sessions/$id/flashcards';
}
