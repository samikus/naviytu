import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/route_step_model.dart';

/// Cihazın yerleşik yapay zeka / nöral Türkçe TTS motorunu kullanarak tamamen
/// çevrimdışı adım adım sesli yol tarifi sunan servis.
class VoiceGuidanceService {
  VoiceGuidanceService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;
  bool _isSpeaking = false;

  VoidCallback? _onSpeakingChanged;
  VoidCallback? _onCompleted;

  bool get isSpeaking => _isSpeaking;

  void attachCallbacks({
    VoidCallback? onSpeakingChanged,
    VoidCallback? onCompleted,
  }) {
    _onSpeakingChanged = onSpeakingChanged;
    _onCompleted = onCompleted;
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    _initialized = true;

    try {
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.49);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      await _selectBestTurkishVoice();

      _tts.setStartHandler(() {
        _isSpeaking = true;
        _onSpeakingChanged?.call();
      });

      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        _onSpeakingChanged?.call();
        _onCompleted?.call();
      });

      _tts.setCancelHandler(() {
        _isSpeaking = false;
        _onSpeakingChanged?.call();
      });

      _tts.setErrorHandler((_) {
        _isSpeaking = false;
        _onSpeakingChanged?.call();
      });
    } on MissingPluginException {
      // Birim / widget test ortamında platform kanalı olmadığında sessizce devam et.
    } catch (_) {
      // Ses motoru desteklenmeyen platformlarda uygulamanın çalışmasını kesme.
    }
  }

  /// Cihazda kurulu Türkçe sesler arasından Enhanced / Premium / Neural / Yelda
  /// gibi en doğal yapay zeka sesini otomatik olarak seçer.
  Future<void> _selectBestTurkishVoice() async {
    try {
      final rawVoices = await _tts.getVoices;
      if (rawVoices is! List) return;

      Map<String, String>? bestVoice;
      var bestScore = -1;

      for (final item in rawVoices) {
        if (item is! Map) continue;
        final locale = (item['locale'] ?? '').toString().toLowerCase();
        final name = (item['name'] ?? '').toString();
        final lowerName = name.toLowerCase();

        if (!locale.startsWith('tr')) continue;

        var score = 10;
        if (lowerName.contains('premium')) score += 40;
        if (lowerName.contains('enhanced')) score += 35;
        if (lowerName.contains('neural')) score += 35;
        if (lowerName.contains('yelda') || lowerName.contains('cem')) {
          score += 20;
        }
        if (lowerName.contains('compact') || lowerName.contains('legacy')) {
          score -= 10;
        }

        if (score > bestScore) {
          bestScore = score;
          bestVoice = {
            'name': name,
            'locale': item['locale'].toString(),
          };
        }
      }

      if (bestVoice != null) {
        await _tts.setVoice(bestVoice);
      }
    } catch (_) {
      // Varsayılan tr-TR sesiyle devam et.
    }
  }

  /// Teknik oda kodlarını ve kat isimlerini doğal Türkçe konuşma akışına çevirir.
  static String formatForNaturalSpeech(String text) {
    var result = text.trim();
    result = result.replaceAll('(-1)', 'eksi birinci kat');
    result = result.replaceAll('(0)', 'zemin kat');
    result = result.replaceAll('Böl. Bşk. Yrd.', 'Bölüm Başkan Yardımcısı');
    result = result.replaceAll('Böl. Bşk.', 'Bölüm Başkanı');
    result = result.replaceAll('Lab.', 'Laboratuvarı');
    result = result.replaceAll('Müh.', 'Mühendisliği');
    result = result.replaceAll('WC', 'tuvalet');
    // "D-111" -> "D 111", "A-B08" -> "A B 08" (tire duraksamasını kaldır)
    result = result.replaceAllMapped(
      RegExp(r'\b([ABCD])-([B]?)(\d+[A-Z]?)\b'),
      (m) => '${m.group(1)} ${m.group(2)!.isNotEmpty ? '${m.group(2)} ' : ''}${m.group(3)}',
    );
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    return result;
  }

  /// Rota özeti + ilk adım için doğal başlangıç anonsu oluşturur.
  static String buildRouteOverviewSpeech(RouteResult route) {
    final dist = route.totalWeight.round();
    final mins = route.estimatedMinutes;
    final accessibleNote = route.isAccessibleRoute
        ? 'Engelsiz asansör rotası hazırlandı. '
        : '';
    final firstStep = route.steps.isNotEmpty
        ? 'Adım 1: ${formatForNaturalSpeech(route.steps.first.instruction)}'
        : '';
    return '${accessibleNote}Rota hazır, yaklaşık $dist metre, $mins dakika. $firstStep';
  }

  /// Tek bir adım için doğal sesli metin üretir.
  static String buildStepSpeech(RouteStepModel step, int totalSteps) {
    final cleanInstruction = formatForNaturalSpeech(step.instruction);
    final distanceNote = step.distanceMeters >= 5 && !step.isFloorTransition
        ? ' Yaklaşık ${step.distanceMeters.round()} metre.'
        : '';
    return 'Adım ${step.stepNumber} / $totalSteps. $cleanInstruction$distanceNote';
  }

  Future<void> speak(String text) async {
    final clean = formatForNaturalSpeech(text);
    if (clean.isEmpty) return;
    await _ensureInitialized();
    try {
      await _tts.stop();
      _isSpeaking = true;
      _onSpeakingChanged?.call();
      await _tts.speak(clean);
    } on MissingPluginException {
      _isSpeaking = false;
      _onSpeakingChanged?.call();
    } catch (_) {
      _isSpeaking = false;
      _onSpeakingChanged?.call();
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } on MissingPluginException {
      // Test ortamı
    } catch (_) {
      // Yoksay
    }
    if (_isSpeaking) {
      _isSpeaking = false;
      _onSpeakingChanged?.call();
    }
  }

  Future<void> dispose() async {
    await stop();
  }
}
