import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Thư mục lưu bản ghi giọng ông bà (trong thư mục tài liệu của app, không đồng bộ đi đâu).
Future<String> voicesDirPath() async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}${Platform.pathSeparator}voices');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir.path;
}

Future<void> deleteVoiceFile(String path) async {
  final f = File(path);
  if (await f.exists()) await f.delete();
}

Future<bool> voiceFileExists(String path) => File(path).exists();

const voiceSupported = true;
