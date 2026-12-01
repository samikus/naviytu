import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

import '../../models/edge_model.dart';
import '../../models/floor_model.dart';
import '../../models/node_model.dart';

/// Bir düğümün komşusunu ve aradaki kenar bilgisini tutar.
class NeighborEdge {
  const NeighborEdge({required this.targetNodeId, required this.edge});

  final String targetNodeId;
  final EdgeModel edge;
}

/// Uygulama belleğinde tutulan tüm bina çizge verisi ve hızlı erişim indeksleri.
class BuildingGraphData {
  BuildingGraphData({
    required this.buildingName,
    required this.floors,
    required this.nodes,
    required this.edges,
  }) {
    for (final floor in floors) {
      floorById[floor.floorId] = floor;
    }
    for (final node in nodes) {
      nodeById[node.id] = node;
      adjacencyList[node.id] = <NeighborEdge>[];
      if (node.qrCode.isNotEmpty) {
        nodeByQrCode[node.qrCode.trim().toUpperCase()] = node;
      }
    }
    for (final edge in edges) {
      if (!nodeById.containsKey(edge.from) || !nodeById.containsKey(edge.to)) {
        continue;
      }
      adjacencyList[edge.from]!.add(
        NeighborEdge(targetNodeId: edge.to, edge: edge),
      );
      adjacencyList[edge.to]!.add(
        NeighborEdge(targetNodeId: edge.from, edge: edge),
      );
    }
  }

  final String buildingName;
  final List<FloorModel> floors;
  final List<NodeModel> nodes;
  final List<EdgeModel> edges;

  final Map<int, FloorModel> floorById = <int, FloorModel>{};
  final Map<String, NodeModel> nodeById = <String, NodeModel>{};
  final Map<String, NodeModel> nodeByQrCode = <String, NodeModel>{};
  final Map<String, List<NeighborEdge>> adjacencyList =
      <String, List<NeighborEdge>>{};

  List<NodeModel> nodesOnFloor(int floorId) =>
      nodes.where((n) => n.floorId == floorId).toList();

  EdgeModel? findEdgeBetween(String a, String b) {
    final neighbors = adjacencyList[a];
    if (neighbors == null) return null;
    for (final n in neighbors) {
      if (n.targetNodeId == b) return n.edge;
    }
    return null;
  }
}

/// Çevrimdışı JSON varlıklarını yükleyen ve Türkçe metin normalizasyonu sağlayan yardımcı sınıf.
class GraphLoader {
  GraphLoader._();

  static const String defaultAssetPath = 'assets/data/graph_data.json';

  static Future<BuildingGraphData> loadFromAsset({
    String assetPath = defaultAssetPath,
  }) async {
    final rawJson = await rootBundle.loadString(assetPath);
    return parseJsonString(rawJson);
  }

  static BuildingGraphData parseJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final buildingName = decoded['building_name'] as String? ?? 'Fakülte Binası';

    final floors = (decoded['floors'] as List<dynamic>? ?? const [])
        .map((item) => FloorModel.fromJson(item as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.floorId.compareTo(b.floorId));

    final nodes = (decoded['nodes'] as List<dynamic>? ?? const [])
        .map((item) => NodeModel.fromJson(item as Map<String, dynamic>))
        .toList();

    final edges = (decoded['edges'] as List<dynamic>? ?? const [])
        .map((item) => EdgeModel.fromJson(item as Map<String, dynamic>))
        .toList();

    return BuildingGraphData(
      buildingName: buildingName,
      floors: floors,
      nodes: nodes,
      edges: edges,
    );
  }

  /// Arama sırasında Türkçe karakterleri ve noktalama işaretlerini sadeleştirir.
  /// Örn: "D-101 Amfi" -> "d101 amfi", "Öğrenci İşleri" -> "ogrenci isleri".
  static String normalizeTurkish(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      switch (ch) {
        case 'Ç':
        case 'ç':
          buffer.write('c');
        case 'Ğ':
        case 'ğ':
          buffer.write('g');
        case 'İ':
        case 'I':
        case 'ı':
        case 'i':
          buffer.write('i');
        case 'Ö':
        case 'ö':
          buffer.write('o');
        case 'Ş':
        case 'ş':
          buffer.write('s');
        case 'Ü':
        case 'ü':
          buffer.write('u');
        default:
          buffer.write(ch.toLowerCase());
      }
    }
    return buffer
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Tire/boşluk olmadan kod eşleştirmesi (örn: "d101" ile "D-101" eşleşsin).
  static String compactSearchKey(String input) =>
      normalizeTurkish(input).replaceAll(' ', '');
}
