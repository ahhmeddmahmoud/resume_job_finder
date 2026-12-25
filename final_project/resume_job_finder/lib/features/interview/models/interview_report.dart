import 'package:equatable/equatable.dart';

/// One question of the interview and how the answer to it was.
class ReviewedAnswer extends Equatable {
  const ReviewedAnswer({
    required this.question,
    required this.score,
    required this.comment,
    required this.strongerAnswer,
  });

  final String question;
  final int score;
  final String comment;
  final String strongerAnswer;

  @override
  List<Object?> get props => [question, score, comment, strongerAnswer];
}

/// What the AI thinks of a finished practice interview.
class InterviewReport extends Equatable {
  const InterviewReport({
    required this.score,
    required this.answers,
    required this.strengths,
    required this.practice,
  });

  /// The average of the scores in [answers].
  final int score;
  final List<ReviewedAnswer> answers;
  final List<String> strengths;
  final List<String> practice;

  /// Returns null when the server's answer has no scores.
  static InterviewReport? fromJson(Map<String, dynamic> json) {
    final answers = [
      for (final item in _list(json['answers']))
        if (item
            case {'question': final String question, 'score': final num score})
          ReviewedAnswer(
            question: question,
            score: score.round(),
            comment: item['comment'] as String? ?? '',
            strongerAnswer: item['strongerAnswer'] as String? ?? '',
          ),
    ];
    final score = json['score'];
    if (score is! num || answers.isEmpty) return null;
    return InterviewReport(
      score: score.round(),
      answers: answers,
      strengths: _list(json['strengths']).whereType<String>().toList(),
      practice: _list(json['practice']).whereType<String>().toList(),
    );
  }

  static List<dynamic> _list(Object? value) => value is List ? value : const [];

  @override
  List<Object?> get props => [score, answers, strengths, practice];
}
