import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import '../data/interview_repository.dart';
import 'interview_speaker.dart';
import 'live_message.dart';

/// A voice call with the AI interviewer: microphone, speaker and connection.
class LiveInterviewCall {
  LiveInterviewCall({
    required this.onSpeaking,
    required this.onUserText,
    required this.onInterviewerText,
    required this.onLost,
  });

  final void Function(bool isSpeaking) onSpeaking;
  final void Function(String text) onUserText;
  final void Function(String text) onInterviewerText;

  /// The connection ended without [close].
  final VoidCallback onLost;

  /// Loudness of whoever is talking now, from 0 to 1.
  final ValueNotifier<double> level = ValueNotifier(0);

  final AudioRecorder _recorder = AudioRecorder();
  late final InterviewSpeaker _speaker = InterviewSpeaker(
    onSpeaking: (isSpeaking) {
      _isInterviewerSpeaking = isSpeaking;
      if (!_isClosed) onSpeaking(isSpeaking);
    },
    onLevel: _setLevel,
  );

  static const _wait = Duration(seconds: 15);

  WebSocket? _socket;
  StreamSubscription<Uint8List>? _microphone;
  final Completer<void> _ready = Completer<void>();
  bool _isInterviewerSpeaking = false;
  bool _isMuted = false;
  bool _isClosed = false;

  Future<bool> askForMicrophone() => _recorder.hasPermission();

  /// Connects and lets the interviewer start talking.
  Future<void> open(InterviewPass pass, {required bool hasHeadphones}) async {
    final socket = await WebSocket.connect(pass.url).timeout(_wait);
    if (_isClosed) {
      await socket.close();
      return;
    }
    _socket = socket;
    // A failure before anyone waits for it is reported by the wait below.
    _ready.future.ignore();
    socket.listen(_onData, onDone: _onDone, onError: (_) => _onDone());
    _send({
      'setup': {'model': pass.model},
    });
    await _ready.future.timeout(_wait);

    // The microphone goes first: it puts the phone in call mode, which removes
    // the interviewer's voice from what the microphone hears.
    final sound = await _recorder.startStream(RecordConfig(
      encoder: AudioEncoder.pcm16bits,
      sampleRate: 16000,
      numChannels: 1,
      echoCancel: true,
      noiseSuppress: true,
      androidConfig: AndroidRecordConfig(
        audioSource: AndroidAudioSource.voiceCommunication,
        audioManagerMode: AudioManagerMode.modeInCommunication,
        speakerphone: !hasHeadphones,
      ),
      audioInterruption: AudioInterruptionMode.pauseResume,
    ));
    if (_isClosed) return;
    await _speaker.open();
    if (_isClosed) {
      await _speaker.close();
      return;
    }
    _microphone = sound.listen(_onSound);
    _send({
      'realtimeInput': {'text': 'Start the interview now.'},
    });
  }

  void setMuted(bool isMuted) {
    _isMuted = isMuted;
    if (isMuted) {
      _setLevel(0);
      _send({
        'realtimeInput': {'audioStreamEnd': true},
      });
    }
  }

  Future<void> close() async {
    if (_isClosed) return;
    _isClosed = true;
    await _microphone?.cancel();
    await _quietly(_recorder.stop);
    await _quietly(_recorder.dispose);
    await _quietly(_speaker.close);
    await _quietly(() async => _socket?.close());
    level.dispose();
  }

  void _onSound(Uint8List pcm) {
    if (_isMuted || pcm.isEmpty) return;
    if (!_isInterviewerSpeaking) _setLevel(soundLevel(pcm));
    _send({
      'realtimeInput': {
        'audio': {
          'mimeType': 'audio/pcm;rate=16000',
          'data': base64Encode(pcm),
        },
      },
    });
  }

  void _onData(dynamic data) {
    if (_isClosed) return;
    final message = LiveMessage.parse(data);
    if (message.isReady && !_ready.isCompleted) _ready.complete();
    if (message.isInterrupted) _speaker.stopTalking();
    message.audio.forEach(_speaker.add);
    if (message.userText.isNotEmpty) onUserText(message.userText);
    if (message.interviewerText.isNotEmpty) {
      onInterviewerText(message.interviewerText);
    }
  }

  void _onDone() {
    // The reason is Google's own text, without the pass or anything said.
    debugPrint(
      '[Interview] closed: ${_socket?.closeCode} ${_socket?.closeReason}',
    );
    if (!_ready.isCompleted) {
      _ready.completeError(const SocketException('Interview refused'));
    } else if (!_isClosed) {
      onLost();
    }
  }

  void _send(Map<String, dynamic> message) {
    final socket = _socket;
    if (socket != null && socket.readyState == WebSocket.open) {
      socket.add(jsonEncode(message));
    }
  }

  void _setLevel(double value) {
    if (!_isClosed) level.value = value;
  }

  /// Closing goes on even when one part was never opened.
  Future<void> _quietly(Future<Object?> Function() action) async {
    try {
      await action();
    } catch (error) {
      debugPrint('[Interview] close: ${error.runtimeType}');
    }
  }
}
