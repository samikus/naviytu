import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/utils/graph_loader.dart';
import '../models/floor_model.dart';
import '../models/node_model.dart';
import '../models/route_step_model.dart';
import '../services/a_star_pathfinder.dart';
import '../services/voice_guidance_service.dart';

/// Haritada blok bazlı görünüm ve tasnif seçenekleri.
enum FacultyBlock {
  d,
  c,
  b,
  a,
  gallery;

  String get shortLabel {
    switch (this) {
      case FacultyBlock.d:
        return 'D Blok';
      case FacultyBlock.c:
        return 'C Blok';
      case FacultyBlock.b:
        return 'B Blok';
      case FacultyBlock.a:
        return 'A Blok';
      case FacultyBlock.gallery:
        return 'Ana Giriş';
    }
  }

  String get departmentName {
    switch (this) {
      case FacultyBlock.d:
        return 'Bilgisayar Mühendisliği';
      case FacultyBlock.c:
        return 'Elektrik Mühendisliği';
      case FacultyBlock.b:
        return 'Elektronik ve Haberleşme';
      case FacultyBlock.a:
        return 'Kontrol ve Otomasyon';
      case FacultyBlock.gallery:
        return 'Ana Giriş, Dekanlık ve İdari Birimler';
    }
  }

  bool containsNodeId(String id) {
    switch (this) {
      case FacultyBlock.d:
        return id.startsWith('D_');
      case FacultyBlock.c:
        return id.startsWith('C_');
      case FacultyBlock.b:
        return id.startsWith('B_');
      case FacultyBlock.a:
        return id.startsWith('A_');
      case FacultyBlock.gallery:
        return id.startsWith('F_') ||
            id.startsWith('SP_') ||
            id.startsWith('GAL_');
    }
  }

  static FacultyBlock fromNodeId(String id) {
    if (id.startsWith('D_')) return FacultyBlock.d;
    if (id.startsWith('C_')) return FacultyBlock.c;
    if (id.startsWith('B_')) return FacultyBlock.b;
    if (id.startsWith('A_')) return FacultyBlock.a;
    return FacultyBlock.gallery;
  }

  /// Galeri yalnızca Bodrum (-1) ve Zemin (0) katlarında ortak geçiş sağlar.
  List<int> get availableFloorIds {
    if (this == FacultyBlock.gallery) {
      return const [-1, 0];
    }
    return const [-1, 0, 1, 2, 3];
  }
}

/// Uygulamanın çevrimdışı harita verisini, aktif blok/kat görünümünü,
/// rota durumunu, engelsiz modunu ve yapay zeka sesli tarif modunu yönetir.
class NavigationProvider extends ChangeNotifier {
  NavigationProvider({VoiceGuidanceService? voiceService})
      : _voiceService = voiceService ?? VoiceGuidanceService() {
    _voiceService.attachCallbacks(
      onSpeakingChanged: notifyListeners,
      onCompleted: _handleStepSpeechCompleted,
    );
  }

  final VoiceGuidanceService _voiceService;

  BuildingGraphData? _graph;
  AStarPathfinder? _pathfinder;

  bool _isLoading = true;
  String? _loadError;

  FacultyBlock _selectedBlock = FacultyBlock.d;
  int _selectedFloorId = 0;

  NodeModel? _startNode;
  NodeModel? _endNode;
  bool _accessibleOnly = false;

  bool _voiceEnabled = false;
  bool _isAutoTourActive = false;
  Timer? _autoTourTimer;

  RouteResult? _currentRoute;
  String? _routeError;
  int _activeStepIndex = 0;

  BuildingGraphData? get graph => _graph;
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  String get buildingName => _graph?.buildingName ?? 'Elektrik-Elektronik';
  List<FloorModel> get floors => _graph?.floors ?? const [];

  FacultyBlock get selectedBlock => _selectedBlock;
  int get selectedFloorId => _selectedFloorId;
  FloorModel? get selectedFloor => _graph?.floorById[_selectedFloorId];

  NodeModel? get startNode => _startNode;
  NodeModel? get endNode => _endNode;
  bool get accessibleOnly => _accessibleOnly;

  bool get voiceEnabled => _voiceEnabled;
  bool get isSpeaking => _voiceService.isSpeaking;
  bool get isAutoTourActive => _isAutoTourActive;

  RouteResult? get currentRoute => _currentRoute;
  String? get routeError => _routeError;
  int get activeStepIndex => _activeStepIndex;

  Set<FacultyBlock> get blocksInvolvedInRoute {
    final route = _currentRoute;
    if (route == null) return const {};
    return route.pathNodes.map((n) => FacultyBlock.fromNodeId(n.id)).toSet();
  }

  List<NodeModel> nodesForSelectedBlockAndFloor() {
    final g = _graph;
    if (g == null) return const [];
    return g.nodes
        .where(
          (n) =>
              n.floorId == _selectedFloorId &&
              _selectedBlock.containsNodeId(n.id),
        )
        .toList();
  }

  Future<void> initialize({
    String assetPath = GraphLoader.defaultAssetPath,
  }) async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final loaded = await GraphLoader.loadFromAsset(assetPath: assetPath);
      _graph = loaded;
      _pathfinder = AStarPathfinder(loaded);
      _selectedBlock = FacultyBlock.d;
      _selectedFloorId = loaded.floorById.containsKey(0)
          ? 0
          : (loaded.floors.isNotEmpty ? loaded.floors.first.floorId : 0);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _loadError = 'Harita verisi yüklenemedi: $e';
      notifyListeners();
    }
  }

  void selectBlock(FacultyBlock block) {
    if (_selectedBlock == block) return;
    _selectedBlock = block;
    if (!block.availableFloorIds.contains(_selectedFloorId)) {
      _selectedFloorId = block == FacultyBlock.gallery ? -1 : 0;
    }
    notifyListeners();
  }

  void selectFloor(int floorId) {
    if (_selectedFloorId == floorId) return;
    _selectedFloorId = floorId;
    if (!_selectedBlock.availableFloorIds.contains(floorId)) {
      _selectedBlock = FacultyBlock.d;
    }
    notifyListeners();
  }

  void focusBlockAndFloor(FacultyBlock block, int floorId) {
    _selectedBlock = block;
    _selectedFloorId = block.availableFloorIds.contains(floorId)
        ? floorId
        : block.availableFloorIds.first;
    notifyListeners();
  }

  void setStartNode(NodeModel? node) {
    _startNode = node;
    if (node != null) {
      _selectedBlock = FacultyBlock.fromNodeId(node.id);
      _selectedFloorId = node.floorId;
    }
    _recalculateRoute();
  }

  void setEndNode(NodeModel? node) {
    _endNode = node;
    if (_startNode == null && node != null) {
      _selectedBlock = FacultyBlock.fromNodeId(node.id);
      _selectedFloorId = node.floorId;
    }
    _recalculateRoute();
  }

  void swapStartAndEnd() {
    if (_startNode == null && _endNode == null) return;
    final temp = _startNode;
    _startNode = _endNode;
    _endNode = temp;
    if (_startNode != null) {
      _selectedBlock = FacultyBlock.fromNodeId(_startNode!.id);
      _selectedFloorId = _startNode!.floorId;
    }
    _recalculateRoute();
  }

  void clearRoute() {
    _stopVoiceAndTour();
    _startNode = null;
    _endNode = null;
    _currentRoute = null;
    _routeError = null;
    _activeStepIndex = 0;
    notifyListeners();
  }

  void toggleAccessibleMode(bool enabled) {
    if (_accessibleOnly == enabled) return;
    _accessibleOnly = enabled;
    _recalculateRoute();
  }

  /// Yapay zeka sesli tarif modunu açar veya kapatır.
  void toggleVoiceMode() {
    _voiceEnabled = !_voiceEnabled;
    if (!_voiceEnabled) {
      _stopVoiceAndTour();
    } else if (_currentRoute != null) {
      _speakCurrentStepInternal();
    }
    notifyListeners();
  }

  /// Aktif adımı tek seferlik sesli okur; zaten okuyorsa durdurur.
  void speakOrStopCurrentStep() {
    if (_voiceService.isSpeaking) {
      _stopVoiceAndTour();
      notifyListeners();
      return;
    }
    _speakCurrentStepInternal();
  }

  /// Aktif adımdan hedefe kadar tüm adımları haritayla senkron şekilde sırayla okur.
  void toggleAutoVoiceTour() {
    final route = _currentRoute;
    if (route == null || route.steps.isEmpty) return;

    if (_isAutoTourActive) {
      _stopVoiceAndTour();
      notifyListeners();
      return;
    }

    _voiceEnabled = true;
    _isAutoTourActive = true;
    notifyListeners();
    _speakCurrentStepInternal();
  }

  void selectStep(int index, {bool userInitiated = true}) {
    final route = _currentRoute;
    if (route == null || index < 0 || index >= route.steps.length) return;
    if (userInitiated && _isAutoTourActive) {
      _isAutoTourActive = false;
      _autoTourTimer?.cancel();
    }
    _activeStepIndex = index;
    final step = route.steps[index];
    _selectedFloorId = step.floorId;
    _selectedBlock = FacultyBlock.fromNodeId(step.fromNodeId);
    notifyListeners();

    if (_voiceEnabled && userInitiated) {
      _speakCurrentStepInternal();
    }
  }

  void _speakCurrentStepInternal() {
    final route = _currentRoute;
    if (route == null || route.steps.isEmpty) return;
    final idx = _activeStepIndex.clamp(0, route.steps.length - 1);
    final step = route.steps[idx];
    final text = VoiceGuidanceService.buildStepSpeech(step, route.steps.length);
    unawaited(_voiceService.speak(text));
  }

  void _handleStepSpeechCompleted() {
    if (!_isAutoTourActive) return;
    final route = _currentRoute;
    if (route == null || _activeStepIndex >= route.steps.length - 1) {
      _isAutoTourActive = false;
      notifyListeners();
      return;
    }

    _autoTourTimer?.cancel();
    _autoTourTimer = Timer(const Duration(milliseconds: 550), () {
      if (!_isAutoTourActive) return;
      selectStep(_activeStepIndex + 1, userInitiated: false);
      _speakCurrentStepInternal();
    });
  }

  void _stopVoiceAndTour() {
    _isAutoTourActive = false;
    _autoTourTimer?.cancel();
    unawaited(_voiceService.stop());
  }

  NodeModel? applyQrCode(String rawCode) {
    final graphData = _graph;
    if (graphData == null) return null;

    final normalized = rawCode.trim().toUpperCase();
    final matched =
        graphData.nodeByQrCode[normalized] ?? graphData.nodeById[normalized];

    if (matched != null) {
      setStartNode(matched);
    }
    return matched;
  }

  List<NodeModel> searchNodes(String query, {FacultyBlock? blockFilter}) {
    final graphData = _graph;
    if (graphData == null) return const [];

    final normQuery = GraphLoader.normalizeTurkish(query);
    final compactQuery = GraphLoader.compactSearchKey(query);

    final candidates = graphData.nodes.where((node) {
      if (!node.isSelectableLocation) return false;
      if (blockFilter != null && !blockFilter.containsNodeId(node.id)) {
        return false;
      }

      if (normQuery.isEmpty) return true;

      final normLabel = GraphLoader.normalizeTurkish(node.label);
      final compactLabel = GraphLoader.compactSearchKey(node.label);
      final compactId = GraphLoader.compactSearchKey(node.id);

      if (normLabel.contains(normQuery) ||
          compactLabel.contains(compactQuery) ||
          compactId.contains(compactQuery)) {
        return true;
      }

      for (final kw in node.keywords) {
        final normKw = GraphLoader.normalizeTurkish(kw);
        final compactKw = GraphLoader.compactSearchKey(kw);
        if (normKw.contains(normQuery) || compactKw.contains(compactQuery)) {
          return true;
        }
      }
      return false;
    }).toList();

    candidates.sort((a, b) {
      if (normQuery.isNotEmpty) {
        final aStarts =
            GraphLoader.normalizeTurkish(a.label).startsWith(normQuery);
        final bStarts =
            GraphLoader.normalizeTurkish(b.label).startsWith(normQuery);
        if (aStarts != bStarts) return aStarts ? -1 : 1;
      }
      final floorCmp = a.floorId.compareTo(b.floorId);
      if (floorCmp != 0) return floorCmp;
      return a.label.compareTo(b.label);
    });

    return candidates;
  }

  void _recalculateRoute() {
    _stopVoiceAndTour();
    _routeError = null;
    _activeStepIndex = 0;

    if (_pathfinder == null || _startNode == null || _endNode == null) {
      _currentRoute = null;
      notifyListeners();
      return;
    }

    final result = _pathfinder!.findPath(
      startNodeId: _startNode!.id,
      endNodeId: _endNode!.id,
      accessibleOnly: _accessibleOnly,
    );

    if (result == null) {
      _currentRoute = null;
      _routeError = _accessibleOnly
          ? 'Seçilen noktalar arasında asansörlü engelsiz rota bulunamadı'
          : 'Seçilen noktalar arasında rota bulunamadı';
    } else {
      _currentRoute = result;
      _selectedBlock = FacultyBlock.fromNodeId(_startNode!.id);
      _selectedFloorId = _startNode!.floorId;
      if (_voiceEnabled) {
        unawaited(
          _voiceService.speak(
            VoiceGuidanceService.buildRouteOverviewSpeech(result),
          ),
        );
      }
    }

    notifyListeners();
  }

  @override
  void dispose() {
    _autoTourTimer?.cancel();
    unawaited(_voiceService.dispose());
    super.dispose();
  }
}
