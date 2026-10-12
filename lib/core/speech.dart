import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'app_state.dart';
import 'age_group.dart';

/// Đọc to bằng engine TTS có sẵn của hệ điều hành (#5) — miễn phí, chạy offline nếu máy có giọng tiếng Việt.
class Speech {
  Speech._();
  static final Speech i = Speech._();

  FlutterTts? _tts;
  bool _ready = false;

  /// Văn bản đang được đọc (để nút loa hiện trạng thái đang phát).
  final ValueNotifier<String?> speaking = ValueNotifier(null);

  Future<void> _init() async {
    if (_ready) return;
    try {
      final tts = FlutterTts();
      await tts.setLanguage('vi-VN');
      await tts.setPitch(1.05);
      tts.setCompletionHandler(() => speaking.value = null);
      tts.setCancelHandler(() => speaking.value = null);
      tts.setErrorHandler((_) => speaking.value = null);
      _tts = tts;
      _ready = true;
    } catch (e) {
      debugPrint('TTS không khả dụng: $e');
    }
  }

  Future<void> speak(String text, {AgeGroup? group}) async {
    await _init();
    final tts = _tts;
    if (tts == null) return;
    if (speaking.value == text) {
      await stop();
      return;
    }
    await tts.stop();
    await tts.setSpeechRate((group ?? AppState.i.group).speechRate);
    speaking.value = text;
    try {
      await tts.speak(_clean(text));
    } catch (e) {
      speaking.value = null;
    }
  }

  Future<void> stop() async {
    speaking.value = null;
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  /// Bỏ ký hiệu khó đọc ("–", "GLCG.39"…).
  String _clean(String s) => s
      .replaceAll(RegExp(r'\((GLCG|GLTĐ)[^)]*\)'), '')
      .replaceAll('–', ',')
      .replaceAll('Ki-tô', 'Kitô')
      .replaceAll('Giê-su', 'Giêsu')
      .replaceAll('Ma-ri-a', 'Maria')
      .replaceAll('A-men', 'Amen');
}
