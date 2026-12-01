import 'node_model.dart';

/// Yol tarifi kartında gösterilecek yön simgesi türü.
enum StepIconType {
  start,
  straight,
  turnLeft,
  turnRight,
  stairsUp,
  stairsDown,
  elevatorUp,
  elevatorDown,
  arrive,
}

/// Adım adım metin tabanlı yol tarifindeki tek bir adımı temsil eder.
class RouteStepModel {
  const RouteStepModel({
    required this.stepNumber,
    required this.floorId,
    required this.floorName,
    required this.fromNodeId,
    required this.toNodeId,
    required this.instruction,
    required this.distanceMeters,
    required this.iconType,
    this.isFloorTransition = false,
    this.targetFloorId,
  });

  final int stepNumber;
  final int floorId;
  final String floorName;
  final String fromNodeId;
  final String toNodeId;
  final String instruction;
  final double distanceMeters;
  final StepIconType iconType;
  final bool isFloorTransition;
  final int? targetFloorId;
}

/// A* algoritmasının ürettiği tam rota sonucunu kapsar.
class RouteResult {
  const RouteResult({
    required this.pathNodes,
    required this.steps,
    required this.totalWeight,
    required this.floorsInvolved,
    required this.isAccessibleRoute,
  });

  final List<NodeModel> pathNodes;
  final List<RouteStepModel> steps;
  final double totalWeight;
  final List<int> floorsInvolved;
  final bool isAccessibleRoute;

  bool get spansMultipleFloors => floorsInvolved.length > 1;

  /// Ortalama yürüyüş hızına (1.2 m/sn) göre tahmini yürüyüş süresi (dakika).
  int get estimatedMinutes => (totalWeight / 72.0).ceil().clamp(1, 60);

  /// Belirli bir kattaki ardışık rota parçalarını (segment) döndürür.
  /// Aynı kata tekrar girilse bile segmentlerin birbirine yanlış çizgiyle bağlanmasını engeller.
  List<List<NodeModel>> segmentsForFloor(int floorId) {
    final segments = <List<NodeModel>>[];
    var current = <NodeModel>[];

    for (final node in pathNodes) {
      if (node.floorId == floorId) {
        current.add(node);
      } else if (current.isNotEmpty) {
        segments.add(current);
        current = <NodeModel>[];
      }
    }
    if (current.isNotEmpty) {
      segments.add(current);
    }
    return segments;
  }
}
