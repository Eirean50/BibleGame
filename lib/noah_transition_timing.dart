abstract final class NoahTransitionTiming {
  static const suspenseFade = 3.0;
  static const silence = 5.0;
  static const verseStart = suspenseFade + silence;
  static const hopefulFade = 2.0;
  static const houseStart = verseStart + 3;
  static const houseFade = 4.0;
  static const familyTextStart = houseStart + houseFade + 3;
  static const familyStart = familyTextStart + 3;
  static const familyFade = 4.0;
  static const familyReady = familyStart + familyFade + 7;
}
