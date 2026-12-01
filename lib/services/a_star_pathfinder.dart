import 'dart:math';

import '../core/utils/graph_loader.dart';
import '../models/edge_model.dart';
import '../models/node_model.dart';
import '../models/route_step_model.dart';

/// Öncelik kuyruğu düğümü (f = g + h).
class _PriorityNode {
  const _PriorityNode({required this.nodeId, required this.fScore});

  final String nodeId;
  final double fScore;
}

/// Harici paket gerektirmeyen hafif Min-Heap öncelik kuyruğu.
class _MinHeap {
  final List<_PriorityNode> _items = <_PriorityNode>[];

  bool get isEmpty => _items.isEmpty;

  void add(_PriorityNode value) {
    _items.add(value);
    _siftUp(_items.length - 1);
  }

  _PriorityNode removeMin() {
    final min = _items.first;
    final last = _items.removeLast();
    if (_items.isNotEmpty) {
      _items[0] = last;
      _siftDown(0);
    }
    return min;
  }

  void _siftUp(int index) {
    var i = index;
    while (i > 0) {
      final parent = (i - 1) >> 1;
      if (_items[i].fScore >= _items[parent].fScore) break;
      final tmp = _items[i];
      _items[i] = _items[parent];
      _items[parent] = tmp;
      i = parent;
    }
  }

  void _siftDown(int index) {
    var i = index;
    final n = _items.length;
    while (true) {
      final left = (i << 1) + 1;
      final right = left + 1;
      var smallest = i;
      if (left < n && _items[left].fScore < _items[smallest].fScore) {
        smallest = left;
      }
      if (right < n && _items[right].fScore < _items[smallest].fScore) {
        smallest = right;
      }
      if (smallest == i) break;
      final tmp = _items[i];
      _items[i] = _items[smallest];
      _items[smallest] = tmp;
      i = smallest;
    }
  }
}

/// A* (A-Star) en kısa yol motoru ve adım adım Türkçe yol tarifi üreticisi.
class AStarPathfinder {
  AStarPathfinder(this.graph);

  final BuildingGraphData graph;

  /// Kat değişimi için heuristic ceza katsayısı (en küçük dikey geçiş ağırlığından
  /// düşük tutularak admissible özellik ve en kısa yol garantisi korunur).
  static const double _floorChangePenalty = 10.0;

  /// Normalize koordinatı gerçekçi metre ölçeğine dönüştürmek için piksel/metre katsayısı.
  static const double _pixelsPerMeter = 22.0;

  /// [startNodeId] ile [endNodeId] arasında en kısa rotayı hesaplar.
  /// [accessibleOnly] true ise merdiven ve engelsiz olmayan tüm kenarlar devre dışı bırakılır.
  RouteResult? findPath({
    required String startNodeId,
    required String endNodeId,
    bool accessibleOnly = false,
  }) {
    final startNode = graph.nodeById[startNodeId];
    final endNode = graph.nodeById[endNodeId];
    if (startNode == null || endNode == null) return null;

    if (startNodeId == endNodeId) {
      final floorName = _floorName(startNode.floorId);
      return RouteResult(
        pathNodes: [startNode],
        steps: [
          RouteStepModel(
            stepNumber: 1,
            floorId: startNode.floorId,
            floorName: floorName,
            fromNodeId: startNode.id,
            toNodeId: startNode.id,
            instruction: 'Zaten ${startNode.label} konumundasınız.',
            distanceMeters: 0,
            iconType: StepIconType.arrive,
          ),
        ],
        totalWeight: 0,
        floorsInvolved: [startNode.floorId],
        isAccessibleRoute: accessibleOnly,
      );
    }

    final openSet = _MinHeap();
    final closedSet = <String>{};
    final cameFrom = <String, String>{};
    final gScore = <String, double>{startNodeId: 0.0};

    openSet.add(
      _PriorityNode(
        nodeId: startNodeId,
        fScore: _heuristic(startNode, endNode),
      ),
    );

    while (!openSet.isEmpty) {
      final current = openSet.removeMin();
      final currentId = current.nodeId;

      if (currentId == endNodeId) {
        final pathNodes = _reconstructPath(cameFrom, currentId);
        final totalWeight = gScore[currentId] ?? 0.0;
        final floorsInvolved = _extractFloorsInOrder(pathNodes);
        final steps = _buildTurnByTurnSteps(pathNodes);

        return RouteResult(
          pathNodes: pathNodes,
          steps: steps,
          totalWeight: totalWeight,
          floorsInvolved: floorsInvolved,
          isAccessibleRoute: accessibleOnly,
        );
      }

      if (closedSet.contains(currentId)) continue;
      closedSet.add(currentId);

      final neighbors = graph.adjacencyList[currentId] ?? const [];
      for (final neighbor in neighbors) {
        if (closedSet.contains(neighbor.targetNodeId)) continue;

        // Engelsiz Rota Modu: merdiven veya erişilebilir olmayan kenarları atla
        if (accessibleOnly && !neighbor.edge.allowedInAccessibleMode) {
          continue;
        }

        final tentativeG =
            (gScore[currentId] ?? double.infinity) + neighbor.edge.weight;
        final existingG = gScore[neighbor.targetNodeId] ?? double.infinity;

        if (tentativeG < existingG) {
          cameFrom[neighbor.targetNodeId] = currentId;
          gScore[neighbor.targetNodeId] = tentativeG;

          final targetNode = graph.nodeById[neighbor.targetNodeId]!;
          final fScore = tentativeG + _heuristic(targetNode, endNode);
          openSet.add(
            _PriorityNode(nodeId: neighbor.targetNodeId, fScore: fScore),
          );
        }
      }
    }

    return null;
  }

  /// Aynı katta Öklid mesafesi, farklı katlarda kat farkı cezası eklenmiş mesafe döndürür.
  double _heuristic(NodeModel a, NodeModel b) {
    final floorA = graph.floorById[a.floorId];
    final refWidth = floorA?.width ?? 2400.0;
    final refHeight = floorA?.height ?? 1600.0;

    final dx = (a.x - b.x) * refWidth;
    final dy = (a.y - b.y) * refHeight;
    final euclideanMeters = sqrt(dx * dx + dy * dy) / _pixelsPerMeter;

    final floorDiff = (a.floorId - b.floorId).abs();
    return euclideanMeters + (floorDiff * _floorChangePenalty);
  }

  List<NodeModel> _reconstructPath(
    Map<String, String> cameFrom,
    String currentId,
  ) {
    final reversed = <NodeModel>[];
    String? cursor = currentId;
    while (cursor != null) {
      final node = graph.nodeById[cursor];
      if (node != null) reversed.add(node);
      cursor = cameFrom[cursor];
    }
    return reversed.reversed.toList();
  }

  List<int> _extractFloorsInOrder(List<NodeModel> pathNodes) {
    final ordered = <int>[];
    for (final node in pathNodes) {
      if (!ordered.contains(node.floorId)) {
        ordered.add(node.floorId);
      }
    }
    return ordered;
  }

  /// Düğüm dizisinden birleştirilmiş, doğal Türkçe adım adım yol tarifi üretir.
  List<RouteStepModel> _buildTurnByTurnSteps(List<NodeModel> path) {
    if (path.length < 2) return const [];

    final steps = <RouteStepModel>[];
    var stepNo = 1;
    var i = 0;

    while (i < path.length - 1) {
      final current = path[i];
      final next = path[i + 1];
      final edge = graph.findEdgeBetween(current.id, next.id);
      final weight = edge?.weight ?? 0.0;

      // 1) Kat geçişi (ardışık çok katlı asansör / merdiven geçişlerini tek adımda birleştir)
      if (current.floorId != next.floorId ||
          edge?.transitionType == TransitionType.elevator ||
          edge?.transitionType == TransitionType.stairs) {
        final isElevator = edge?.transitionType == TransitionType.elevator ||
            current.type == NodeType.elevator;

        var endIdx = i + 1;
        var verticalWeight = weight;

        while (endIdx < path.length - 1) {
          final a = path[endIdx];
          final b = path[endIdx + 1];
          final nextEdge = graph.findEdgeBetween(a.id, b.id);
          final nextIsVertical = a.floorId != b.floorId ||
              nextEdge?.transitionType == TransitionType.elevator ||
              nextEdge?.transitionType == TransitionType.stairs;
          if (!nextIsVertical) break;

          final nextIsElevator =
              nextEdge?.transitionType == TransitionType.elevator ||
                  a.type == NodeType.elevator;
          if (nextIsElevator != isElevator) break;

          verticalWeight += nextEdge?.weight ?? 0.0;
          endIdx++;
        }

        final targetNode = path[endIdx];
        final goingUp = targetNode.floorId > current.floorId;
        final targetFloorDative = _floorDative(_floorName(targetNode.floorId));

        final instruction = isElevator
            ? 'Asansör ile $targetFloorDative ${goingUp ? 'çıkın' : 'inin'}.'
            : 'Merdiven ile $targetFloorDative ${goingUp ? 'çıkın' : 'inin'}.';

        final iconType = isElevator
            ? (goingUp ? StepIconType.elevatorUp : StepIconType.elevatorDown)
            : (goingUp ? StepIconType.stairsUp : StepIconType.stairsDown);

        steps.add(
          RouteStepModel(
            stepNumber: stepNo++,
            floorId: current.floorId,
            floorName: _floorName(current.floorId),
            fromNodeId: current.id,
            toNodeId: targetNode.id,
            instruction: instruction,
            distanceMeters: verticalWeight,
            iconType: iconType,
            isFloorTransition: true,
            targetFloorId: targetNode.floorId,
          ),
        );
        i = endIdx;
        continue;
      }

      // 2) Başlangıç adımı
      if (i == 0) {
        final startInstruction = next.type == NodeType.corridor
            ? '${current.label} önünden koridora çıkın.'
            : '${current.label} noktasından ${next.label} yönüne ilerleyin.';
        steps.add(
          RouteStepModel(
            stepNumber: stepNo++,
            floorId: current.floorId,
            floorName: _floorName(current.floorId),
            fromNodeId: current.id,
            toNodeId: next.id,
            instruction: startInstruction,
            distanceMeters: weight,
            iconType: StepIconType.start,
          ),
        );
        i++;
        continue;
      }

      // 3) Aynı kat içinde yürüyüş: dönüş açısını belirle ve ardışık düz koridorları birleştir
      final prev = path[i - 1];
      final turn = _classifyTurn(prev, current, next);

      var segmentEndIndex = i + 1;
      var segmentDistance = weight;

      while (segmentEndIndex < path.length - 1) {
        final segCurr = path[segmentEndIndex];
        final segNext = path[segmentEndIndex + 1];
        final segEdge = graph.findEdgeBetween(segCurr.id, segNext.id);
        if (segCurr.floorId != segNext.floorId ||
            segEdge?.transitionType != TransitionType.walk) {
          break;
        }
        if (segCurr.type != NodeType.corridor) break;

        final segPrev = path[segmentEndIndex - 1];
        final nextTurn = _classifyTurn(segPrev, segCurr, segNext);
        if (nextTurn != _TurnDirection.straight) break;

        segmentDistance += segEdge?.weight ?? 0.0;
        segmentEndIndex++;
      }

      final segmentTarget = path[segmentEndIndex];
      final isFinalArrival = segmentEndIndex == path.length - 1;

      final StepIconType iconType;
      final String instruction;

      if (isFinalArrival) {
        iconType = StepIconType.arrive;
        if (turn == _TurnDirection.right) {
          instruction = 'Sağa dönerek ${segmentTarget.label} hedefine ulaşın.';
        } else if (turn == _TurnDirection.left) {
          instruction = 'Sola dönerek ${segmentTarget.label} hedefine ulaşın.';
        } else {
          instruction = 'Düz ilerleyerek ${segmentTarget.label} hedefine ulaşın.';
        }
      } else {
        final targetText = _targetPhrase(segmentTarget);
        if (turn == _TurnDirection.right) {
          iconType = StepIconType.turnRight;
          instruction = 'Sağa dönüp $targetText ilerleyin.';
        } else if (turn == _TurnDirection.left) {
          iconType = StepIconType.turnLeft;
          instruction = 'Sola dönüp $targetText ilerleyin.';
        } else {
          iconType = StepIconType.straight;
          instruction = 'Koridor boyunca düz devam ederek $targetText ilerleyin.';
        }
      }

      steps.add(
        RouteStepModel(
          stepNumber: stepNo++,
          floorId: current.floorId,
          floorName: _floorName(current.floorId),
          fromNodeId: current.id,
          toNodeId: segmentTarget.id,
          instruction: instruction,
          distanceMeters: segmentDistance,
          iconType: iconType,
        ),
      );

      i = segmentEndIndex;
    }

    return steps;
  }

  _TurnDirection _classifyTurn(NodeModel prev, NodeModel curr, NodeModel next) {
    if (prev.floorId != curr.floorId || curr.floorId != next.floorId) {
      return _TurnDirection.straight;
    }

    final floor = graph.floorById[curr.floorId];
    final w = floor?.width ?? 2400.0;
    final h = floor?.height ?? 1600.0;

    final v1x = (curr.x - prev.x) * w;
    final v1y = (curr.y - prev.y) * h;
    final v2x = (next.x - curr.x) * w;
    final v2y = (next.y - curr.y) * h;

    final len1 = sqrt(v1x * v1x + v1y * v1y);
    final len2 = sqrt(v2x * v2x + v2y * v2y);
    if (len1 < 1e-3 || len2 < 1e-3) return _TurnDirection.straight;

    final dot = ((v1x * v2x + v1y * v2y) / (len1 * len2)).clamp(-1.0, 1.0);
    final angleDeg = acos(dot) * (180.0 / pi);

    if (angleDeg < 28.0) return _TurnDirection.straight;

    final cross = v1x * v2y - v1y * v2x;
    return cross > 0 ? _TurnDirection.right : _TurnDirection.left;
  }

  String _targetPhrase(NodeModel node) {
    switch (node.type) {
      case NodeType.elevator:
        return '${node.label.split(' (').first} yönüne';
      case NodeType.stairs:
        return '${node.label.split(' (').first} yönüne';
      case NodeType.corridor:
        return '${node.label} yönünde';
      default:
        return '${node.label} yönüne';
    }
  }

  String _floorName(int floorId) =>
      graph.floorById[floorId]?.floorName ?? '$floorId. Kat';

  String _floorDative(String floorName) {
    if (floorName.contains('Bodrum Kat')) {
      return floorName.replaceFirst('Bodrum Kat', 'Bodrum Kata');
    }
    if (floorName.contains('Zemin Kat')) {
      return floorName.replaceFirst('Zemin Kat', 'Zemin Kata');
    }
    if (floorName.toLowerCase().endsWith('kat')) {
      return '${floorName}a';
    }
    return '$floorName katına';
  }
}

enum _TurnDirection { straight, left, right }
