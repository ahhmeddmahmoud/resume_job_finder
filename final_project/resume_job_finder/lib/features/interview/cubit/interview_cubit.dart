import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/backend_client.dart';
import '../data/interview_repository.dart';
import '../models/interview_report.dart';
import '../services/live_interview_call.dart';
import 'interview_state.dart';

class InterviewCubit extends Cubit<InterviewState> {
  InterviewCubit(this._repository) : super(const InterviewState());

  static const String microphoneDenied = 'microphone_denied';
  static const String callLost = 'call_lost';
  static const String reviewFailed = 'review_failed';
  static const Duration maxLength = Duration(minutes: 10);

  final InterviewRepository _repository;
  InterviewSubject? _subject;
  LiveInterviewCall? _call;
  Timer? _clock;

  /// Loudness for the moving bars, or null outside a call.
  ValueListenable<double>? get level => _call?.level;

  Future<void> start(
    InterviewSubject subject, {
    required bool hasHeadphones,
  }) async {
    if (state.status == InterviewStatus.connecting || state.isInCall) return;
    _subject = subject;
    emit(const InterviewState(status: InterviewStatus.connecting));

    final call = LiveInterviewCall(
      onSpeaking: _onSpeaking,
      onUserText: (text) => _onText(text, isUser: true),
      onInterviewerText: (text) => _onText(text, isUser: false),
      // What was said before the call dropped can still be reviewed.
      onLost: () => _finish(
        state.hasAnswers ? InterviewStatus.ended : InterviewStatus.failed,
        error: callLost,
      ),
    );
    _call = call;
    try {
      if (!await call.askForMicrophone()) {
        await _finish(InterviewStatus.failed, error: microphoneDenied);
        return;
      }
      final pass = await _repository.prepare(subject);
      if (_call != call) return;
      await call.open(pass, hasHeadphones: hasHeadphones);
      if (_call != call) return;
      // The first words can arrive before the call finishes opening.
      if (state.status == InterviewStatus.connecting) {
        emit(state.copyWith(status: InterviewStatus.listening));
      }
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } on BackendException catch (error) {
      if (_call == call) {
        await _finish(InterviewStatus.failed, error: error.code);
      }
    } catch (error) {
      debugPrint('[Interview] start: ${error.runtimeType}');
      if (_call == call) {
        await _finish(InterviewStatus.failed, error: callLost);
      }
    }
  }

  void toggleMute() {
    final isMuted = !state.isMuted;
    _call?.setMuted(isMuted);
    emit(state.copyWith(isMuted: isMuted));
  }

  /// Goes back to the start when no question was answered.
  Future<void> end() => _finish(
        state.hasAnswers ? InterviewStatus.ended : InterviewStatus.ready,
      );

  /// Scores the answers of a finished interview.
  Future<void> review() async {
    final subject = _subject;
    if (subject == null || state.isReviewing || !state.hasAnswers) return;
    final lines = state.lines;
    emit(state.copyWith(isReviewing: true, error: state.error));

    InterviewReport? report;
    String? error;
    try {
      report = await _repository.review(subject, lines);
    } on BackendException catch (exception) {
      const known = {'no_answers', BackendException.offline};
      error = known.contains(exception.code) ? exception.code : reviewFailed;
    }
    // Another interview may have started in the meantime.
    if (isClosed || !identical(state.lines, lines)) return;
    emit(state.copyWith(isReviewing: false, report: report, error: error));
  }

  void _onSpeaking(bool isSpeaking) {
    if (isClosed || _call == null) return;
    emit(state.copyWith(
      status: isSpeaking ? InterviewStatus.speaking : InterviewStatus.listening,
    ));
  }

  void _onText(String text, {required bool isUser}) {
    if (isClosed || _call == null) return;
    emit(state.withText(text, isUser: isUser));
  }

  void _tick() {
    final elapsed = state.elapsed + const Duration(seconds: 1);
    emit(state.copyWith(elapsed: elapsed));
    if (elapsed >= maxLength) end();
  }

  Future<void> _finish(InterviewStatus status, {String? error}) async {
    final call = _call;
    if (call == null) return;
    _call = null;
    _clock?.cancel();
    if (!isClosed) {
      emit(state.copyWith(status: status, error: error));
      if (status == InterviewStatus.ended) unawaited(review());
    }
    await call.close();
  }

  @override
  Future<void> close() async {
    _clock?.cancel();
    final call = _call;
    _call = null;
    await call?.close();
    return super.close();
  }
}
