import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Reads English aloud (words, example sentences, listening clips).
/// Uses the device's text-to-speech until recorded audio comes from the API.
class Speech {
  Speech() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    _ready = true;
    try {
      await _tts.setLanguage('en-GB');
      await _tts.setSpeechRate(0.45);
    } catch (_) {
      // Some platforms (and tests) have no engine; speaking just does nothing.
    }
  }

  /// Speaks [text]. [slow] is for the turtle (slower) button.
  Future<void> say(String text, {bool slow = false}) async {
    await _init();
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.3 : 0.45);
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}

final speechProvider = Provider<Speech>((ref) => Speech());
