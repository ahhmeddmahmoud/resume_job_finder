import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_job_finder/core/storage/local_storage_service.dart';
import 'package:resume_job_finder/features/interview/cubit/interview_state.dart';
import 'package:resume_job_finder/features/interview/models/interview_report.dart';
import 'package:resume_job_finder/features/interview/services/interview_speaker.dart';
import 'package:resume_job_finder/features/interview/services/live_message.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('LiveMessage reads sound and words, as text or as bytes', () {
    final json = jsonEncode({
      'serverContent': {
        'modelTurn': {
          'parts': [
            {
              'inlineData': {
                'mimeType': 'audio/pcm;rate=24000',
                'data': base64Encode([1, 2, 3, 4]),
              },
            },
          ],
        },
        'outputTranscription': {'text': 'أهلًا بيك'},
      },
    });
    for (final data in [json, utf8.encode(json)]) {
      final message = LiveMessage.parse(data);
      expect(message.audio.single, [1, 2, 3, 4]);
      expect(message.interviewerText, 'أهلًا بيك');
      expect(message.userText, isEmpty);
      expect(message.isReady, isFalse);
    }
  });

  test('LiveMessage knows the start of a call and an interruption', () {
    expect(LiveMessage.parse('{"setupComplete":{}}').isReady, isTrue);
    expect(
      LiveMessage.parse('{"serverContent":{"interrupted":true}}').isInterrupted,
      isTrue,
    );
    expect(LiveMessage.parse('not json').isReady, isFalse);
  });

  test('words of one side join, and the other side starts a new line', () {
    final state = const InterviewState()
        .withText('احكيلي ', isUser: false)
        .withText('عن نفسك', isUser: false)
        .withText('أنا أحمد', isUser: true);
    expect(state.lines, const [
      InterviewLine(isUser: false, text: 'احكيلي عن نفسك'),
      InterviewLine(isUser: true, text: 'أنا أحمد'),
    ]);
  });

  test('soundLevel is zero in silence and higher for louder sound', () {
    Uint8List tone(int value) =>
        Int16List.fromList(List.filled(100, value)).buffer.asUint8List();
    expect(soundLevel(tone(0)), 0);
    expect(soundLevel(tone(3000)), greaterThan(soundLevel(tone(500))));
    expect(soundLevel(tone(32000)), 1);
  });

  test('InterviewReport skips broken answers and needs at least one', () {
    final report = InterviewReport.fromJson({
      'score': 60,
      'answers': [
        {'question': 'عرفني بنفسك', 'score': 60, 'strongerAnswer': 'أنا...'},
        {'question': 'بدون درجة'},
        null,
      ],
      'practice': ['اذكر مثال', 3],
    });
    expect(report!.answers.single.comment, isEmpty);
    expect(report.answers.single.strongerAnswer, 'أنا...');
    expect(report.strengths, isEmpty);
    expect(report.practice, ['اذكر مثال']);
    expect(InterviewReport.fromJson({'score': 60, 'answers': []}), isNull);
  });

  test('an interview has answers only when the person spoke', () {
    final greeted = const InterviewState().withText('أهلًا', isUser: false);
    expect(greeted.hasAnswers, isFalse);
    expect(greeted.withText(' ', isUser: true).hasAnswers, isFalse);
    expect(greeted.withText('أهلًا بيك', isUser: true).hasAnswers, isTrue);
  });

  test('only the latest interview questions are remembered', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = LocalStorageService(await SharedPreferences.getInstance());
    expect(storage.interviewQuestions, isEmpty);
    await storage.addInterviewQuestions([for (var i = 0; i < 18; i++) 'Q$i']);
    await storage.addInterviewQuestions(['A', 'B', 'C', 'D']);
    expect(storage.interviewQuestions, hasLength(20));
    expect(storage.interviewQuestions.first, 'Q2');
    expect(storage.interviewQuestions.last, 'D');
  });
}
