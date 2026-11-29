import 'dart:io';
import 'dart:typed_data';

/// Where the recorder writes on Android and iPhone: the app's own temporary folder.
String voiceTempPath(String ext) =>
    '${Directory.systemTemp.path}/kaamnow-voice-${DateTime.now().millisecondsSinceEpoch}.$ext';

/// Reads the recording and removes the temporary file.
Future<Uint8List> readVoiceFile(String path) async {
  final f = File(path);
  final bytes = await f.readAsBytes();
  try {
    await f.delete();
  } catch (_) {}
  return bytes;
}
