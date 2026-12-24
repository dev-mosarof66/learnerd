import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';

/// Reads English aloud. Recorded audio comes first: Sora's lines are bundled
/// with the app and listening clips stream from the API. Anything without a
/// recording, or a recording that fails to load, uses device text-to-speech.
class Speech {
  Speech({AssetBundle? bundle}) : _tts = FlutterTts(), _bundle = bundle ?? rootBundle;

  static const _soraDir = 'assets/audio/sora';

  /// Widget tests have no audio plugin; there everything goes to (silent) text-to-speech.
  static final bool _clips = !Platform.environment.containsKey('FLUTTER_TEST');

  final FlutterTts _tts;
  final AssetBundle _bundle;
  bool _ready = false;
  AudioPlayer? _player;
  Future<Map<String, String>>? _soraLines;

  AudioPlayer get _audio => _player ??= AudioPlayer();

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

  /// Speaks [text] with device text-to-speech. [slow] is for the turtle (slower) button.
  Future<void> say(String text, {bool slow = false}) async {
    await _init();
    await _stopClip();
    try {
      await _tts.stop();
      await _tts.setSpeechRate(slow ? 0.3 : 0.45);
      await _tts.speak(text);
    } catch (_) {}
  }

  /// Sora says [line]: the bundled recording when one matches it exactly, otherwise device speech.
  Future<void> saySora(String line) async {
    final asset = (await _loadSoraLines())[line];
    if (asset != null && await _playSource((p) => p.setAsset(asset)) != null) return;
    await say(line);
  }

  /// Plays a recorded clip from [url] (slower for the turtle button). Falls back to reading
  /// [fallbackText]. Returns how long the clip plays for, or null when it fell back.
  Future<Duration?> playUrl(String url, {bool slow = false, required String fallbackText}) async {
    final speed = slow ? 0.75 : 1.0;
    final length = await _playSource((p) => p.setUrl(url), speed: speed);
    if (length != null) return length * (1 / speed);
    await say(fallbackText, slow: slow);
    return null;
  }

  /// Plays audio made on the server (Sora's greeting). Returns its length, or null if it can't play.
  Future<Duration?> playBytes(Uint8List bytes, {String extension = 'wav'}) async {
    if (!_clips) return null;
    try {
      final file = File('${Directory.systemTemp.path}/learnerd-voice.$extension');
      await file.writeAsBytes(bytes, flush: true);
      return await _playSource((p) => p.setFilePath(file.path));
    } catch (_) {
      return null;
    }
  }

  Future<void> stop() async {
    await _stopClip();
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<Duration?> _playSource(Future<Duration?> Function(AudioPlayer p) load, {double speed = 1}) async {
    if (!_clips) return null;
    try {
      await _tts.stop();
      final p = _audio;
      await p.stop();
      final length = await load(p);
      await p.setSpeed(speed);
      unawaited(p.play());
      return length ?? Duration.zero;
    } catch (_) {
      return null;
    }
  }

  Future<void> _stopClip() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }

  /// lines.json maps clip keys to their text; this inverts it to text -> asset path.
  Future<Map<String, String>> _loadSoraLines() => _soraLines ??= () async {
    try {
      final raw = jsonDecode(await _bundle.loadString('$_soraDir/lines.json')) as Map<String, dynamic>;
      return {for (final e in raw.entries) e.value as String: '$_soraDir/${e.key}.mp3'};
    } catch (_) {
      return <String, String>{};
    }
  }();
}

final speechProvider = Provider<Speech>((ref) => Speech());
