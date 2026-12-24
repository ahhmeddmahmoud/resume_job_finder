import 'dart:math' as math;

/// Reads how much experience a job asks for, and lowers the match when the
/// person has less than that.
abstract final class JobExperience {
  /// Points taken off the match for every missing year.
  static const int pointsPerMissingYear = 10;
  static const int maxPenalty = 50;

  /// A larger number in a job post usually describes the company's age.
  static const int _maxPlausibleYears = 12;

  static const _range = r'(\d{1,2})\s*\+?\s*(?:(?:-|–|—|to|الى|إلى)\s*'
      r'\d{1,2}\s*\+?\s*)?';

  static final _yearPatterns = [
    RegExp('$_range(?:years?|yrs?)\\b[^.\\n]{0,40}?\\bexperience'),
    RegExp('\\bexperience[^.\\n\\d]{0,30}$_range(?:years?|yrs?)\\b'),
    RegExp('$_range(?:سنوات|سنين|سنة|أعوام)[^.\\n]{0,25}?خبر'),
    RegExp('خبر[^.\\n\\d]{0,30}$_range(?:سنوات|سنين|سنة|أعوام)'),
  ];

  static final _aboutCompany = RegExp(r'\b(?:we have|we bring|our)\b');

  /// Typical years for a level written in the title, highest level first.
  static final _titleLevels = [
    (RegExp(r'\b(?:lead|principal|staff|head|architect|manager)\b|مدير'), 7),
    (RegExp(r'\b(?:senior|sr)\b|خبير'), 5),
    (RegExp(r'\b(?:mid|mid-level|intermediate)\b'), 2),
    (
      RegExp(r'\b(?:intern|internship|trainee|junior|jr|entry|fresh)\b'
          r'|متدرب|تدريب|مبتدئ|حديث التخرج'),
      0,
    ),
  ];

  /// Years the post asks for, or null when it does not say.
  ///
  /// Years written in the post win over the level in the title.
  static int? requiredYears({
    required String title,
    required String description,
  }) {
    final text = _normalize(description);
    int? years;
    for (final pattern in _yearPatterns) {
      for (final match in pattern.allMatches(text)) {
        final before =
            text.substring(math.max(0, match.start - 30), match.start);
        if (_aboutCompany.hasMatch(before)) continue;
        final value = int.parse(match.group(1)!);
        if (value > _maxPlausibleYears) continue;
        years = math.max(years ?? 0, value);
      }
    }
    if (years != null) return years;

    final normalizedTitle = _normalize(title);
    for (final (pattern, value) in _titleLevels) {
      if (pattern.hasMatch(normalizedTitle)) return value;
    }
    return null;
  }

  /// Years the person still needs; 0 when they fit or the post is unclear.
  static int missingYears({required int? required, required int candidate}) =>
      required == null ? 0 : math.max(0, required - candidate);

  static int adjustScore(int score, {required int missingYears}) {
    final penalty = math.min(maxPenalty, missingYears * pointsPerMissingYear);
    return math.max(0, score - penalty);
  }

  static String _normalize(String text) {
    const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
    return text.toLowerCase().replaceAllMapped(
          RegExp('[$arabicDigits]'),
          (match) => '${arabicDigits.indexOf(match.group(0)!)}',
        );
  }
}
