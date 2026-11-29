import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// The browser recorder ignores the path and returns a blob: URL.
String voiceTempPath(String ext) => '';

Future<Uint8List> readVoiceFile(String path) async => (await http.get(Uri.parse(path))).bodyBytes;
