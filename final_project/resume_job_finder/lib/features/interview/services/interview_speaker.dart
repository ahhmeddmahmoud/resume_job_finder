import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';

/// Loudness of 16-bit sound, from 0 to 1.
double soundLevel(Uint8List pcm) {
  final data = ByteData.sublistView(pcm);
  final samples = pcm.length ~/ 2;
  if (samples == 0) return 0;
  var sum = 0.0;
  for (var i = 0; i < samples; i++) {
    final sample = data.getInt16(i * 2, Endian.little) / 32768;
    sum += sample * sample;
  }
  // Speech is far from the maximum, so the scale is stretched.
  return (math.sqrt(sum / samples) * 5).clamp(0.0, 1.0);
}

/// Plays the interviewer's voice as it arrives.
///
/// Only a short piece is given to the phone at a time, so the voice stops at
/// once when the person interrupts.
class InterviewSpeaker {
  InterviewSpeaker({required this.onSpeaking, required this.onLevel});

  final void Function(bool isSpeaking) onSpeaking;
  final void Function(double level) onLevel;

  static const int _sampleRate = 24000;

  /// 200 ms of sound.
  static const int _pieceBytes = _sampleRate * 2 ~/ 5;

  final Queue<Uint8List> _waiting = Queue();
  bool _needsSound = true;
  bool _isSpeaking = false;

  Future<void> open() async {
    await FlutterPcmSound.setLogLevel(LogLevel.error);
    await FlutterPcmSound.setup(
      sampleRate: _sampleRate,
      channelCount: 1,
      iosAudioCategory: IosAudioCategory.playAndRecord,
      androidAudioUsage: AndroidAudioUsage.voiceCommunication,
      androidAudioContentType: AndroidAudioContentType.speech,
    );
    await FlutterPcmSound.setFeedThreshold(_sampleRate ~/ 10);
    FlutterPcmSound.setFeedCallback(_onLow);
  }

  void add(Uint8List pcm) {
    for (var start = 0; start < pcm.length; start += _pieceBytes) {
      final end = math.min(start + _pieceBytes, pcm.length);
      // The plugin sends the whole buffer, so each piece needs its own.
      _waiting.add(Uint8List.fromList(Uint8List.sublistView(pcm, start, end)));
    }
    if (!_isSpeaking) {
      _isSpeaking = true;
      onSpeaking(true);
    }
    if (_needsSound) _feed();
  }

  /// Drops what was not said yet.
  void stopTalking() {
    _waiting.clear();
    _setQuiet();
  }

  Future<void> close() async {
    _waiting.clear();
    FlutterPcmSound.setFeedCallback(null);
    await FlutterPcmSound.release();
  }

  void _onLow(int remainingFrames) {
    if (_waiting.isNotEmpty) {
      _feed();
      return;
    }
    _needsSound = true;
    if (remainingFrames == 0) _setQuiet();
  }

  void _feed() {
    final piece = _waiting.removeFirst();
    _needsSound = false;
    onLevel(soundLevel(piece));
    FlutterPcmSound.feed(PcmArrayInt16(bytes: piece.buffer.asByteData()));
  }

  void _setQuiet() {
    if (!_isSpeaking) return;
    _isSpeaking = false;
    onLevel(0);
    onSpeaking(false);
  }
}
