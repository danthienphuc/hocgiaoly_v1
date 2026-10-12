/// Bản cho web: không có hệ thống tệp — tính năng ghi âm được ẩn.
Future<String> voicesDirPath() async => throw UnsupportedError('Không hỗ trợ trên web');

Future<void> deleteVoiceFile(String path) async {}

Future<bool> voiceFileExists(String path) async => false;

const voiceSupported = false;
