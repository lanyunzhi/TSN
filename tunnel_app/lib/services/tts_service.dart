import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  static final TtsService instance = TtsService._init();
  FlutterTts? _flutterTts;
  bool _isInitialized = false;

  TtsService._init();

  Future<void> init() async {
    if (_isInitialized) return;

    _flutterTts = FlutterTts();
    await _flutterTts!.setLanguage('zh-CN');
    await _flutterTts!.setSpeechRate(0.6);
    await _flutterTts!.setVolume(1.0);
    await _flutterTts!.setPitch(1.0);

    _isInitialized = true;
  }

  Future<void> speak(String text) async {
    if (!_isInitialized) {
      await init();
    }

    if (_flutterTts != null) {
      await _flutterTts!.speak(text);
    }
  }

  Future<void> stop() async {
    if (_flutterTts != null) {
      await _flutterTts!.stop();
    }
  }

  Future<void> setVolume(double volume) async {
    if (_flutterTts != null && volume >= 0 && volume <= 1) {
      await _flutterTts!.setVolume(volume);
    }
  }

  Future<void> setSpeechRate(double rate) async {
    if (_flutterTts != null && rate >= 0 && rate <= 1) {
      await _flutterTts!.setSpeechRate(rate);
    }
  }

  Future<void> dispose() async {
    if (_flutterTts != null) {
      await _flutterTts!.stop();
      _flutterTts = null;
      _isInitialized = false;
    }
  }
}
