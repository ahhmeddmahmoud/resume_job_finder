import 'package:equatable/equatable.dart';

import '../models/interview_report.dart';

enum InterviewStatus { ready, connecting, listening, speaking, ended, failed }

/// What one side said before the other side talked.
class InterviewLine extends Equatable {
  const InterviewLine({required this.isUser, required this.text});

  final bool isUser;
  final String text;

  @override
  List<Object?> get props => [isUser, text];
}

class InterviewState extends Equatable {
  const InterviewState({
    this.status = InterviewStatus.ready,
    this.lines = const [],
    this.elapsed = Duration.zero,
    this.isMuted = false,
    this.isReviewing = false,
    this.report,
    this.error,
  });

  final InterviewStatus status;
  final List<InterviewLine> lines;
  final Duration elapsed;
  final bool isMuted;

  /// True while the answers of a finished interview are being reviewed.
  final bool isReviewing;
  final InterviewReport? report;

  /// Why the call or the review failed.
  final String? error;

  bool get isInCall =>
      status == InterviewStatus.listening || status == InterviewStatus.speaking;

  bool get hasAnswers =>
      lines.any((line) => line.isUser && line.text.trim().isNotEmpty);

  InterviewState copyWith({
    InterviewStatus? status,
    List<InterviewLine>? lines,
    Duration? elapsed,
    bool? isMuted,
    bool? isReviewing,
    InterviewReport? report,
    String? error,
  }) {
    return InterviewState(
      status: status ?? this.status,
      lines: lines ?? this.lines,
      elapsed: elapsed ?? this.elapsed,
      isMuted: isMuted ?? this.isMuted,
      isReviewing: isReviewing ?? this.isReviewing,
      report: report ?? this.report,
      error: error,
    );
  }

  /// Adds words as they arrive, on a new line when the other side starts.
  InterviewState withText(String text, {required bool isUser}) {
    final last = lines.isEmpty ? null : lines.last;
    if (last == null || last.isUser != isUser) {
      return copyWith(
        lines: [...lines, InterviewLine(isUser: isUser, text: text)],
      );
    }
    return copyWith(
      lines: [
        ...lines.take(lines.length - 1),
        InterviewLine(isUser: isUser, text: last.text + text),
      ],
    );
  }

  @override
  List<Object?> get props =>
      [status, lines, elapsed, isMuted, isReviewing, report, error];
}
