import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/core/utils/graph_loader.dart';
import 'package:flutter_application_2/models/node_model.dart';
import 'package:flutter_application_2/services/a_star_pathfinder.dart';
import 'package:flutter_application_2/services/voice_guidance_service.dart';

void main() {
  late BuildingGraphData graph;
  late AStarPathfinder pathfinder;

  setUpAll(() {
    final rawJson = File('assets/data/graph_data.json').readAsStringSync();
    graph = GraphLoader.parseJsonString(rawJson);
    pathfinder = AStarPathfinder(graph);
  });

  test('Fakülte 5 kattan (-1..3) oluşur, kantin yoktur ve girişler doğru kattadır', () {
    expect(graph.floors.map((f) => f.floorId).toList(), [-1, 0, 1, 2, 3]);

    // Kantin kaldırıldı, İdari Birimler eklendi
    expect(
      graph.nodes.any((n) => n.label.toLowerCase().contains('kantin')),
      isFalse,
    );
    expect(graph.nodeById['F_M1_IDARI']?.floorId, -1);
    expect(graph.nodeById['F_M1_DEKANLIK']?.floorId, -1);
    expect(graph.nodeById['F_M1_KONFERANS']?.floorId, -1);

    // Ana kapı girişi -1. katta
    expect(graph.nodeById['F_M1_ANA_GIRIS']?.floorId, -1);

    // A, B, C, D blok girişleri Zemin Kat (0)'da
    expect(graph.nodeById['A_0_GIRIS']?.floorId, 0);
    expect(graph.nodeById['B_0_GIRIS']?.floorId, 0);
    expect(graph.nodeById['C_0_GIRIS']?.floorId, 0);
    expect(graph.nodeById['D_0_GIRIS']?.floorId, 0);
  });

  test('Fakülte Ana Girişi (-1) -> D-111 Amfi (D Blok 2. Kat): Normal ve Engelsiz Mod', () {
    final normal = pathfinder.findPath(
      startNodeId: 'F_M1_ANA_GIRIS',
      endNodeId: 'D_2_D_111',
      accessibleOnly: false,
    );
    expect(normal, isNotNull);
    expect(normal!.pathNodes.first.id, 'F_M1_ANA_GIRIS');
    expect(normal.pathNodes.last.id, 'D_2_D_111');
    expect(normal.pathNodes.any((n) => n.type == NodeType.stairs), isTrue);

    final accessible = pathfinder.findPath(
      startNodeId: 'F_M1_ANA_GIRIS',
      endNodeId: 'D_2_D_111',
      accessibleOnly: true,
    );
    expect(accessible, isNotNull);
    expect(accessible!.pathNodes.any((n) => n.type == NodeType.stairs), isFalse);
    expect(accessible.pathNodes.any((n) => n.type == NodeType.elevator), isTrue);
    expect(
      accessible.steps.any((s) => s.instruction.contains('Asansör ile 2. Kata çıkın')),
      isTrue,
    );
  });

  test('A Blok Girişi (Zemin Kat) -> İdari Birimler (-1. Kat) engelsiz rota üretir', () {
    final route = pathfinder.findPath(
      startNodeId: 'A_0_GIRIS',
      endNodeId: 'F_M1_IDARI',
      accessibleOnly: true,
    );
    expect(route, isNotNull);
    expect(route!.pathNodes.any((n) => n.type == NodeType.stairs), isFalse);
    expect(route.pathNodes.any((n) => n.type == NodeType.elevator), isTrue);
    expect(
      route.steps.any((s) => s.instruction.contains('Bodrum Kata (-1) inin')),
      isTrue,
    );
  });

  test('Bloklar arası rota: B-024 (Elektronik) -> C-150 Amfi (Elektrik 2. Kat)', () {
    final route = pathfinder.findPath(
      startNodeId: 'B_0_B_024',
      endNodeId: 'C_2_C_150',
      accessibleOnly: true,
    );
    expect(route, isNotNull);
    expect(route!.pathNodes.first.id, 'B_0_B_024');
    expect(route.pathNodes.last.id, 'C_2_C_150');
    expect(route.pathNodes.any((n) => n.type == NodeType.stairs), isFalse);
  });

  test('Türkçe karakter duyarsız arama normalizasyonu çalışır', () {
    expect(GraphLoader.normalizeTurkish('İdari Birimler'), 'idari birimler');
    expect(GraphLoader.compactSearchKey('D-111 Amfi'), 'd111amfi');
    expect(GraphLoader.normalizeTurkish('Öğrenci İşleri'), 'ogrenci isleri');
  });

  test('Sesli tarif metin formatlayıcısı oda kodlarını ve kat adlarını doğal Türkçeye çevirir', () {
    expect(
      VoiceGuidanceService.formatForNaturalSpeech('D-111 hedefine ulaşın'),
      'D 111 hedefine ulaşın',
    );
    expect(
      VoiceGuidanceService.formatForNaturalSpeech('Bodrum Kata (-1) inin'),
      'Bodrum Kata eksi birinci kat inin',
    );
    expect(
      VoiceGuidanceService.formatForNaturalSpeech('Böl. Bşk. D-135'),
      'Bölüm Başkanı D 135',
    );
  });
}
