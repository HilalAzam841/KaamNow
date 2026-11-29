import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:record/record.dart';

import 'voice_io.dart' if (dart.library.js_interop) 'voice_web.dart' as impl;

/// A finished recording.
class VoiceClip {
  VoiceClip({required this.bytes, required this.filename, required this.seconds});
  final Uint8List bytes;
  final String filename;
  final int seconds;
}

/// Records a voice note. The app uses [PluginVoiceRecorder]; tests pass a fake.
abstract class VoiceRecorder {
  /// Asks for the microphone if needed. False when the customer said no.
  Future<bool> start();

  /// Stops and returns the recording, or null if nothing was recorded.
  Future<VoiceClip?> stop(int seconds);
  Future<void> cancel();
  void dispose() {}
}

/// Plays a voice note from its bytes (they are private, so never from a public URL).
abstract class VoicePlayer {
  Future<void> play(Uint8List bytes, String contentType);
  Future<void> stop();

  /// Fires when playback reaches the end.
  Stream<void> get onComplete;
  void dispose() {}
}

class PluginVoiceRecorder implements VoiceRecorder {
  final _rec = AudioRecorder();

  // Browsers record Opus in WebM; phones record AAC in an .m4a file. The server checks the bytes.
  String get _ext => kIsWeb ? 'webm' : 'm4a';

  @override
  Future<bool> start() async {
    if (!await _rec.hasPermission()) return false;
    await _rec.start(
      RecordConfig(encoder: kIsWeb ? AudioEncoder.opus : AudioEncoder.aacLc, bitRate: 48000, numChannels: 1),
      path: impl.voiceTempPath(_ext),
    );
    return true;
  }

  @override
  Future<VoiceClip?> stop(int seconds) async {
    final path = await _rec.stop();
    if (path == null || path.isEmpty) return null;
    final bytes = await impl.readVoiceFile(path);
    if (bytes.isEmpty) return null;
    return VoiceClip(bytes: bytes, filename: 'voice.$_ext', seconds: seconds < 1 ? 1 : seconds);
  }

  @override
  Future<void> cancel() => _rec.cancel();

  @override
  void dispose() => _rec.dispose();
}

class PluginVoicePlayer implements VoicePlayer {
  final _player = AudioPlayer();

  @override
  Future<void> play(Uint8List bytes, String contentType) =>
      _player.play(BytesSource(bytes, mimeType: contentType));

  @override
  Future<void> stop() => _player.stop();

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  void dispose() => _player.dispose();
}

/// Replaced in tests.
VoiceRecorder Function() makeVoiceRecorder = PluginVoiceRecorder.new;
VoicePlayer Function() makeVoicePlayer = PluginVoicePlayer.new;
