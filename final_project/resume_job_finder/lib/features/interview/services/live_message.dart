import 'dart:convert';
import 'dart:typed_data';

/// The parts of a Gemini Live message that the interview uses.
class LiveMessage {
  const LiveMessage({
    this.isReady = false,
    this.isInterrupted = false,
    this.audio = const [],
    this.userText = '',
    this.interviewerText = '',
  });

  /// The server accepted the call and is waiting for sound.
  final bool isReady;

  /// The person started talking, so the interviewer must stop.
  final bool isInterrupted;

  /// 16-bit mono sound at 24 kHz.
  final List<Uint8List> audio;

  final String userText;
  final String interviewerText;

  /// [data] is text, or the same text as bytes.
  factory LiveMessage.parse(Object? data) {
    final Object? json;
    try {
      json = jsonDecode(data is List<int> ? utf8.decode(data) : data as String);
    } catch (_) {
      return const LiveMessage();
    }
    if (json is! Map) return const LiveMessage();

    final content = json['serverContent'];
    if (content is! Map) {
      return LiveMessage(isReady: json.containsKey('setupComplete'));
    }

    final turn = content['modelTurn'];
    final parts = turn is Map ? turn['parts'] : null;
    return LiveMessage(
      isInterrupted: content['interrupted'] == true,
      audio: [
        if (parts is List)
          for (final part in parts)
            if (part case {'inlineData': {'data': final String sound}})
              base64Decode(sound),
      ],
      userText: _text(content['inputTranscription']),
      interviewerText: _text(content['outputTranscription']),
    );
  }

  static String _text(Object? transcription) =>
      transcription is Map && transcription['text'] is String
          ? transcription['text'] as String
          : '';
}
