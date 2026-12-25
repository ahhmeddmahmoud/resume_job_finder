import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/brand_widgets.dart';
import '../../../../core/widgets/gradient_primary_button.dart';
import '../../cubit/interview_state.dart';
import '../../models/interview_report.dart';
import 'interview_error_note.dart';

/// The end of an interview: the scores, what to practise and what was said.
class InterviewResultView extends StatelessWidget {
  const InterviewResultView({
    super.key,
    required this.state,
    required this.onReview,
    required this.onPracticeAgain,
  });

  final InterviewState state;
  final VoidCallback onReview;
  final VoidCallback onPracticeAgain;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final report = state.report;

    return Column(
      children: [
        BrandTopBar(title: strings.tr('نتيجة المقابلة', 'Interview result')),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.error != null) ...[
                  InterviewErrorNote(code: state.error!),
                  const SizedBox(height: 16),
                ],
                if (report != null)
                  ..._buildReport(context, report)
                else if (state.isReviewing)
                  const _ReviewingPanel()
                else
                  OutlinedButton(
                    onPressed: onReview,
                    child: Text(
                      strings.tr('جرّب التقييم تاني', 'Try the review again'),
                    ),
                  ),
                const SizedBox(height: 16),
                _Expandable(
                  title: strings.tr('كلام المقابلة', 'What was said'),
                  children: [
                    for (final line in state.lines) _SpokenLine(line: line),
                  ],
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: GradientPrimaryButton(
            label: strings.tr('اتدرب تاني', 'Practice again'),
            isAccent: true,
            onPressed: onPracticeAgain,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildReport(BuildContext context, InterviewReport report) {
    final strings = AppStrings.of(context);
    return [
      _ScorePanel(report: report),
      if (report.answers.length > 1) ...[
        const SizedBox(height: 22),
        _ScoreBars(answers: report.answers),
      ],
      if (report.strengths.isNotEmpty) ...[
        const SizedBox(height: 24),
        SectionTitle(strings.tr('كويس عندك', 'What you did well')),
        const SizedBox(height: 4),
        for (final point in report.strengths)
          CheckRow(label: point, isMet: true),
      ],
      if (report.practice.isNotEmpty) ...[
        const SizedBox(height: 24),
        SectionTitle(strings.tr('اشتغل على دول', 'Work on these')),
        const SizedBox(height: 4),
        for (final point in report.practice)
          CheckRow(label: point, isMet: false),
      ],
      const SizedBox(height: 24),
      SectionTitle(strings.tr('إجاباتك', 'Your answers')),
      const SizedBox(height: 4),
      for (final (index, answer) in report.answers.indexed)
        _Expandable(
          title: '${index + 1}. ${answer.question}',
          score: answer.score,
          children: [
            _Paragraph(answer.comment),
            if (answer.strongerAnswer.isNotEmpty) ...[
              const SizedBox(height: 14),
              _Label(strings.tr('إجابة أقوى', 'A stronger answer')),
              const SizedBox(height: 4),
              _Paragraph(answer.strongerAnswer),
            ],
          ],
        ),
      const SizedBox(height: 14),
      Text(
        strings.tr(
          'التقييم من الـ AI للتدريب بس، وممكن يغلط.',
          'The AI review is for practice only and can be wrong.',
        ),
        style: TextStyle(fontSize: 13, color: AppColors.muted(context)),
      ),
    ];
  }
}

class _ScorePanel extends StatelessWidget {
  const _ScorePanel({required this.report});

  final InterviewReport report;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final verdict = switch (report.score) {
      >= 85 => strings.tr('إجاباتك قوية', 'Strong answers'),
      >= 65 => strings.tr(
          'قرّبت، محتاج تدريب بسيط',
          'Close, a little more practice',
        ),
      >= 40 => strings.tr('محتاج أمثلة أكتر', 'Add more real examples'),
      _ => strings.tr('محتاج تدريب أكتر', 'More practice needed'),
    };
    return BrandPanel(
      circleSize: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${report.score}%',
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: AppColors.accent,
              fontSize: 46,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          Text(
            verdict,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            strings.tr(
              'متوسط درجات إجاباتك',
              'The average score of your answers',
            ),
            style: const TextStyle(color: AppColors.onBrandMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

/// One bar for each answer, with the best one in coral.
class _ScoreBars extends StatelessWidget {
  const _ScoreBars({required this.answers});

  final List<ReviewedAnswer> answers;

  static const double _height = 110;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final best = answers.fold(
      0,
      (best, answer) => answer.score > best ? answer.score : best,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (index, answer) in answers.indexed) ...[
          if (index > 0) const SizedBox(width: 10),
          Expanded(
            child: Column(
              children: [
                Text(
                  '${answer.score}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  height: 8 + (_height - 8) * answer.score / 100,
                  decoration: BoxDecoration(
                    color: answer.score == best
                        ? AppColors.accent
                        : const Color(0xFF8FA8D3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  strings.tr('س${index + 1}', 'Q${index + 1}'),
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.muted(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ReviewingPanel extends StatelessWidget {
  const _ReviewingPanel();

  @override
  Widget build(BuildContext context) {
    return BrandPanel(
      circleSize: 150,
      child: Row(
        children: [
          const SizedBox.square(
            dimension: 26,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              AppStrings.of(context).tr(
                'بنراجع إجاباتك، ثواني...',
                'Reviewing your answers...',
              ),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A title that opens to show more under it.
class _Expandable extends StatelessWidget {
  const _Expandable({
    required this.title,
    required this.children,
    this.score,
  });

  final String title;
  final List<Widget> children;
  final int? score;

  @override
  Widget build(BuildContext context) {
    final line = Border(
      bottom: BorderSide(color: AppThemeColors.of(context).border),
    );
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 16),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      shape: line,
      collapsedShape: line,
      title: Text(
        title,
        textDirection: textDirectionOf(title),
        // Stays on the side of the score under it.
        textAlign: Directionality.of(context) == TextDirection.rtl
            ? TextAlign.right
            : TextAlign.left,
        style: const TextStyle(
          fontSize: 15,
          height: 1.7,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: score == null
          ? null
          : Text(
              AppStrings.of(context).tr('$score من 100', '$score out of 100'),
              style: TextStyle(fontSize: 13, color: AppColors.muted(context)),
            ),
      children: children,
    );
  }
}

class _SpokenLine extends StatelessWidget {
  const _SpokenLine({required this.line});

  final InterviewLine line;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Label(
            line.isUser
                ? strings.tr('إنت', 'You')
                : strings.tr('المحاور', 'Interviewer'),
            isMuted: line.isUser,
          ),
          const SizedBox(height: 4),
          _Paragraph(line.text.trim()),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.isMuted = false});

  final String text;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: isMuted ? AppColors.muted(context) : AppColors.brandInk(context),
      ),
    );
  }
}

/// Text in the interview's language, which can differ from the app's.
class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textDirection: textDirectionOf(text),
      style: const TextStyle(fontSize: 15, height: 1.7),
    );
  }
}
