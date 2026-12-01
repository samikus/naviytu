import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../models/floor_model.dart';
import '../../models/node_model.dart';
import '../../models/route_step_model.dart';
import '../../providers/navigation_provider.dart';

/// Tek bloğun veya Ana Giriş katının Retina vektör planını, kesintisiz rota
/// çizgisini ve çizginin sonunda yer alan sonraki sayfaya geçiş butonunu çizer.
class FloorMapCanvas extends StatefulWidget {
  const FloorMapCanvas({
    super.key,
    required this.block,
    required this.floor,
    required this.blockFloorNodes,
    required this.floorsById,
    this.startNode,
    this.endNode,
    this.route,
    this.activeStep,
    this.onNavigateView,
  });

  final FacultyBlock block;
  final FloorModel floor;
  final List<NodeModel> blockFloorNodes;
  final Map<int, FloorModel> floorsById;
  final NodeModel? startNode;
  final NodeModel? endNode;
  final RouteResult? route;
  final RouteStepModel? activeStep;
  final void Function(FacultyBlock block, int floorId)? onNavigateView;

  @override
  State<FloorMapCanvas> createState() => _FloorMapCanvasState();
}

class _FloorMapCanvasState extends State<FloorMapCanvas> {
  final TransformationController _transformController =
      TransformationController();

  @override
  void didUpdateWidget(covariant FloorMapCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.floor.floorId != widget.floor.floorId ||
        oldWidget.block != widget.block) {
      _transformController.value = Matrix4.identity();
    }
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _resetZoom() {
    _transformController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    final isMainEntrance = widget.block == FacultyBlock.gallery;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              transformationController: _transformController,
              minScale: 0.9,
              maxScale: 4.5,
              boundaryMargin: const EdgeInsets.all(48),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: AspectRatio(
                    aspectRatio: isMainEntrance ? 1.05 : 1.72,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final canvasSize = constraints.biggest;
                        final painter = BlockBlueprintPainter(
                          block: widget.block,
                          floor: widget.floor,
                          blockFloorNodes: widget.blockFloorNodes,
                          floorsById: widget.floorsById,
                          startNode: widget.startNode,
                          endNode: widget.endNode,
                          route: widget.route,
                          activeStep: widget.activeStep,
                        );
                        final endTransition =
                            painter.computeRouteEndTransition(canvasSize);

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(painter: painter),
                            ),
                            if (endTransition != null)
                              _buildLineEndButton(
                                endTransition,
                                canvasSize,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Sol üst sade blok/kat etiketi
          Positioned(
            top: 10,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppTheme.canvasBg.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.hairline),
              ),
              child: Text(
                '${widget.block.shortLabel}  ${widget.floor.floorName}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  fontFeatures: AppTheme.tabularNums,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
          ),

          // Sağ üst görünüm sıfırlama
          Positioned(
            top: 10,
            right: 10,
            child: Tooltip(
              message: 'Görünümü sıfırla',
              child: Material(
                color: AppTheme.surface.withValues(alpha: 0.94),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: AppTheme.hairline),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _resetZoom,
                  child: const Padding(
                    padding: EdgeInsets.all(7),
                    child: Icon(
                      CupertinoIcons.viewfinder,
                      size: 16,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Rota çizgisinin tam bittiği noktaya bir sonraki bloğa/kata geçiş butonu yerleştirir.
  Widget _buildLineEndButton(
    RouteEndTransition transition,
    Size canvasSize,
  ) {
    const btnHeight = 28.0;
    final approxWidth = (transition.label.length * 7.2 + 34).clamp(74.0, 152.0);

    // Çizgi bitiş noktasının hemen yanında, harita sınırları içinde kalacak şekilde konumla
    final rawLeft = transition.anchor.dx - approxWidth / 2;
    final rawTop = transition.anchor.dy + 10;

    final maxLeft = max(4.0, canvasSize.width - approxWidth - 4);
    final maxTop = max(4.0, canvasSize.height - btnHeight - 4);
    final double left = rawLeft.clamp(4.0, maxLeft).toDouble();
    final double top = (rawTop > maxTop
            ? (transition.anchor.dy - btnHeight - 10).clamp(4.0, maxTop)
            : rawTop.clamp(4.0, maxTop))
        .toDouble();

    return Positioned(
      left: left,
      top: top,
      child: Material(
        color: AppTheme.accent,
        borderRadius: BorderRadius.circular(8),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => widget.onNavigateView?.call(
            transition.targetBlock,
            transition.targetFloorId,
          ),
          child: Container(
            height: btnHeight,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  transition.label,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontFamily,
                    fontFamilyFallback: AppTheme.fontFallback,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  CupertinoIcons.chevron_right,
                  size: 12,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RouteEndTransition {
  const RouteEndTransition({
    required this.anchor,
    required this.label,
    required this.targetBlock,
    required this.targetFloorId,
  });

  final Offset anchor;
  final String label;
  final FacultyBlock targetBlock;
  final int targetFloorId;
}

/// Seçili tek bloğun (D, C, B, A veya Ana Giriş) mimari kat planını SF Pro etiketlerle
/// Retina netliğinde çizer ve kesintisiz rota çizgisini işler.
class BlockBlueprintPainter extends CustomPainter {
  BlockBlueprintPainter({
    required this.block,
    required this.floor,
    required this.blockFloorNodes,
    required this.floorsById,
    this.startNode,
    this.endNode,
    this.route,
    this.activeStep,
  });

  final FacultyBlock block;
  final FloorModel floor;
  final List<NodeModel> blockFloorNodes;
  final Map<int, FloorModel> floorsById;
  final NodeModel? startNode;
  final NodeModel? endNode;
  final RouteResult? route;
  final RouteStepModel? activeStep;

  (double, double, double, double) _viewportBounds() {
    switch (block) {
      case FacultyBlock.d:
        return (0.042, 0.062, 0.744, 0.258);
      case FacultyBlock.c:
        return (0.042, 0.282, 0.744, 0.478);
      case FacultyBlock.b:
        return (0.042, 0.502, 0.744, 0.698);
      case FacultyBlock.a:
        return (0.042, 0.722, 0.744, 0.918);
      case FacultyBlock.gallery:
        return (0.735, 0.060, 0.985, 0.920);
    }
  }

  Rect _slabRect(Size size) => Rect.fromLTWH(
        16,
        16,
        size.width - 32,
        size.height - 32,
      );

  Offset _mapNode(NodeModel node, Size size) {
    final (x0, y0, x1, y1) = _viewportBounds();
    final slab = _slabRect(size);
    final nx = ((node.x - x0) / (x1 - x0)).clamp(0.0, 1.0);
    final ny = ((node.y - y0) / (y1 - y0)).clamp(0.0, 1.0);
    return Offset(slab.left + nx * slab.width, slab.top + ny * slab.height);
  }

  double _blockCorridorY(Size size) {
    final slab = _slabRect(size);
    return slab.top + slab.height * 0.50;
  }

  double _galleryCorridorX(Size size) {
    final slab = _slabRect(size);
    return slab.left + slab.width * 0.20;
  }

  Offset _portalEdgeFor(NodeModel inViewNode, Size size) {
    final slab = _slabRect(size);
    final p = _mapNode(inViewNode, size);
    if (block == FacultyBlock.gallery) {
      return Offset(slab.left, p.dy);
    }
    return Offset(slab.right, _blockCorridorY(size));
  }

  /// Mevcut blok ve kattaki rota çizgisinin bittiği noktada bir sonraki sayfaya
  /// (diğer bloğa veya kata) geçiş bilgisini hesaplar.
  RouteEndTransition? computeRouteEndTransition(Size size) {
    final activeRoute = route;
    if (activeRoute == null || activeRoute.pathNodes.length < 2) return null;

    final nodes = activeRoute.pathNodes;
    var exitIdx = -1;
    for (var i = 0; i < nodes.length - 1; i++) {
      final curr = nodes[i];
      final next = nodes[i + 1];
      final currInView =
          curr.floorId == floor.floorId && block.containsNodeId(curr.id);
      final nextInView =
          next.floorId == floor.floorId && block.containsNodeId(next.id);
      if (currInView && !nextInView) {
        exitIdx = i;
      }
    }

    if (exitIdx == -1) return null;

    final exitNode = nodes[exitIdx];
    final nextNode = nodes[exitIdx + 1];

    // 1. Aynı katta başka bir bloğa / Ana Giriş'e geçiş
    if (exitNode.floorId == nextNode.floorId) {
      final targetBlock = FacultyBlock.fromNodeId(nextNode.id);
      return RouteEndTransition(
        anchor: _portalEdgeFor(exitNode, size),
        label: targetBlock.shortLabel,
        targetBlock: targetBlock,
        targetFloorId: nextNode.floorId,
      );
    }

    // 2. Dikey kat geçişi (ara katları atlayıp çıkış yapılacak hedef katı bul)
    var landingIdx = exitIdx + 1;
    while (landingIdx < nodes.length - 1) {
      final a = nodes[landingIdx];
      final b = nodes[landingIdx + 1];
      final stillVertical = a.floorId != b.floorId &&
          (a.type == NodeType.elevator || a.type == NodeType.stairs);
      if (!stillVertical) break;
      landingIdx++;
    }

    final landingNode = nodes[landingIdx];
    final targetBlock = FacultyBlock.fromNodeId(landingNode.id);
    final floorName = floorsById[landingNode.floorId]?.floorName ??
        '${landingNode.floorId}. Kat';

    return RouteEndTransition(
      anchor: _mapNode(exitNode, size),
      label: floorName,
      targetBlock: targetBlock,
      targetFloorId: landingNode.floorId,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (block == FacultyBlock.gallery) {
      _paintMainEntranceArchitecture(canvas, size);
    } else {
      _paintBlockArchitecture(canvas, size);
    }

    final activeRoute = route;
    if (activeRoute != null && activeRoute.pathNodes.isNotEmpty) {
      _paintContinuousRouteOverlay(canvas, size, activeRoute);
    }

    if (startNode != null &&
        startNode!.floorId == floor.floorId &&
        block.containsNodeId(startNode!.id)) {
      _drawStartMarker(canvas, _mapNode(startNode!, size));
    }

    if (endNode != null &&
        endNode!.floorId == floor.floorId &&
        block.containsNodeId(endNode!.id)) {
      _drawDestinationPin(canvas, _mapNode(endNode!, size));
    }
  }

  void _paintBlockArchitecture(Canvas canvas, Size size) {
    final slab = _slabRect(size);
    final topRowBottom = slab.top + slab.height * 0.325;
    final bottomRowTop = slab.top + slab.height * 0.675;
    final corridorMidY = (topRowBottom + bottomRowTop) / 2;

    final slabRRect = RRect.fromRectAndRadius(slab, const Radius.circular(10));
    canvas.drawRRect(slabRRect, Paint()..color = const Color(0xFFFAFAFC));

    canvas.drawRect(
      Rect.fromLTRB(slab.left, topRowBottom, slab.right, bottomRowTop),
      Paint()..color = const Color(0xFFF6F5F1),
    );

    final wallPaint = Paint()
      ..color = const Color(0xFFD1D1D6)
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(slab.left, topRowBottom),
      Offset(slab.right, topRowBottom),
      wallPaint,
    );
    canvas.drawLine(
      Offset(slab.left, bottomRowTop),
      Offset(slab.right, bottomRowTop),
      wallPaint,
    );

    final topNodes = <NodeModel>[];
    final bottomNodes = <NodeModel>[];
    final corridorVerticals = <NodeModel>[];
    NodeModel? entranceNode;

    for (final n in blockFloorNodes) {
      if (n.type == NodeType.corridor) continue;
      if (n.type == NodeType.entrance) {
        entranceNode = n;
        continue;
      }
      if (n.type == NodeType.stairs || n.type == NodeType.elevator) {
        corridorVerticals.add(n);
        continue;
      }
      final pt = _mapNode(n, size);
      if (pt.dy < corridorMidY) {
        topNodes.add(n);
      } else {
        bottomNodes.add(n);
      }
    }

    _paintRoomRow(
      canvas,
      size,
      topNodes,
      slab.left,
      slab.right,
      slab.top,
      topRowBottom,
    );
    _paintRoomRow(
      canvas,
      size,
      bottomNodes,
      slab.left,
      slab.right,
      bottomRowTop,
      slab.bottom,
    );

    if (entranceNode != null) {
      final ep = _mapNode(entranceNode, size);
      final entRect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(slab.left + 28, ep.dy),
          width: 48,
          height: (bottomRowTop - topRowBottom) * 0.62,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(entRect, Paint()..color = const Color(0xFFE7F5EC));
      canvas.drawRRect(
        entRect,
        Paint()
          ..color = AppTheme.startGreen.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      _drawSfText(
        canvas,
        entRect.center,
        'Giriş',
        fontSize: 10.5,
        weight: FontWeight.w600,
        color: AppTheme.startGreen,
      );
    }

    for (final v in corridorVerticals) {
      final pt = _mapNode(v, size);
      if (v.type == NodeType.elevator) {
        _drawElevatorBox(canvas, pt);
      } else {
        _drawStairsBox(canvas, pt);
      }
    }

    if (floor.floorId == -1 || floor.floorId == 0) {
      final portalRect = Rect.fromLTRB(
        slab.right - 3,
        topRowBottom + 10,
        slab.right + 3,
        bottomRowTop - 10,
      );
      canvas.drawRect(portalRect, Paint()..color = AppTheme.accent);
      _drawSfText(
        canvas,
        Offset(slab.right - 32, corridorMidY - 16),
        'Ana Giriş',
        fontSize: 9.5,
        weight: FontWeight.w600,
        color: AppTheme.accent,
      );
    }

    canvas.drawRRect(
      slabRRect,
      Paint()
        ..color = const Color(0xFFAEAEB2)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
  }

  void _paintRoomRow(
    Canvas canvas,
    Size size,
    List<NodeModel> rowNodes,
    double leftEdge,
    double rightEdge,
    double rowTop,
    double rowBottom,
  ) {
    if (rowNodes.isEmpty) return;

    rowNodes.sort((a, b) => a.x.compareTo(b.x));
    final centersX = rowNodes.map((n) => _mapNode(n, size).dx).toList();

    for (var i = 0; i < rowNodes.length; i++) {
      final node = rowNodes[i];
      final rx0 = i == 0 ? leftEdge : (centersX[i - 1] + centersX[i]) / 2;
      final rx1 = i == rowNodes.length - 1
          ? rightEdge
          : (centersX[i] + centersX[i + 1]) / 2;

      final rect = Rect.fromLTRB(rx0, rowTop, rx1, rowBottom);
      final fill = _roomFillColor(node);
      canvas.drawRect(rect, Paint()..color = fill);
      canvas.drawRect(
        rect,
        Paint()
          ..color = const Color(0xFFD1D1D6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );

      final shortLabel = _shortRoomLabel(node);
      final rotate = rect.width < 36 && rect.height > rect.width * 1.15;
      final textColor = _isAmfi(node) ? AppTheme.accent : AppTheme.inkPrimary;
      final fontSize = rect.width < 22 ? 8.0 : (rect.width < 40 ? 9.0 : 10.5);

      _drawSfText(
        canvas,
        rect.center,
        shortLabel,
        fontSize: fontSize,
        weight: _isAmfi(node) ? FontWeight.w600 : FontWeight.w500,
        color: textColor,
        vertical: rotate,
        maxWidth: rotate ? rect.height - 8 : rect.width - 6,
      );
    }
  }

  void _paintMainEntranceArchitecture(Canvas canvas, Size size) {
    final slab = _slabRect(size);
    final slabRRect = RRect.fromRectAndRadius(slab, const Radius.circular(10));
    canvas.drawRRect(slabRRect, Paint()..color = const Color(0xFFFAFAFC));

    final hallRight = slab.left + slab.width * 0.34;
    canvas.drawRect(
      Rect.fromLTRB(slab.left, slab.top, hallRight, slab.bottom),
      Paint()..color = const Color(0xFFF6F5F1),
    );
    canvas.drawLine(
      Offset(hallRight, slab.top),
      Offset(hallRight, slab.bottom),
      Paint()
        ..color = const Color(0xFFD1D1D6)
        ..strokeWidth = 1.1,
    );

    const blockPortals = [
      ('D Blok', 0.160),
      ('C Blok', 0.380),
      ('B Blok', 0.600),
      ('A Blok', 0.820),
    ];
    final (_, vy0, _, vy1) = _viewportBounds();
    for (final (label, gy) in blockPortals) {
      final ny = ((gy - vy0) / (vy1 - vy0)).clamp(0.0, 1.0);
      final py = slab.top + ny * slab.height;
      canvas.drawRect(
        Rect.fromCenter(center: Offset(slab.left + 2, py), width: 4, height: 24),
        Paint()..color = AppTheme.accent,
      );
      _drawSfText(
        canvas,
        Offset(slab.left + 32, py - 14),
        label,
        fontSize: 10,
        weight: FontWeight.w600,
        color: AppTheme.inkSecondary,
      );
    }

    if (floor.floorId == -1) {
      _drawHallRoom(
        canvas,
        Rect.fromLTRB(
          hallRight + 10,
          slab.top + slab.height * 0.06,
          slab.right - 10,
          slab.top + slab.height * 0.32,
        ),
        'İdari Birimler',
        const Color(0xFFF6F2EB),
      );
      _drawHallRoom(
        canvas,
        Rect.fromLTRB(
          hallRight + 10,
          slab.top + slab.height * 0.37,
          slab.left + slab.width * 0.72,
          slab.top + slab.height * 0.62,
        ),
        'Dekanlık',
        const Color(0xFFF6F2EB),
      );
      _drawHallRoom(
        canvas,
        Rect.fromLTRB(
          slab.left + slab.width * 0.74,
          slab.top + slab.height * 0.42,
          slab.right - 6,
          slab.top + slab.height * 0.57,
        ),
        'Ana Giriş\n(-1. Kat)',
        const Color(0xFFE7F5EC),
        borderColor: AppTheme.startGreen,
        textColor: AppTheme.startGreen,
      );
      _drawHallRoom(
        canvas,
        Rect.fromLTRB(
          hallRight + 10,
          slab.top + slab.height * 0.67,
          slab.right - 10,
          slab.top + slab.height * 0.94,
        ),
        'Konferans Salonu',
        const Color(0xFFEBF3FC),
      );
    } else {
      _drawHallRoom(
        canvas,
        Rect.fromLTRB(
          hallRight + 10,
          slab.top + slab.height * 0.08,
          slab.right - 10,
          slab.bottom - slab.height * 0.08,
        ),
        'Ana Giriş Üst Holü\nAna kapı Bodrum (-1) katındadır',
        const Color(0xFFF4F4F6),
        textColor: AppTheme.inkSecondary,
      );
    }

    for (final n in blockFloorNodes) {
      if (n.type == NodeType.elevator) {
        _drawElevatorBox(canvas, _mapNode(n, size));
      } else if (n.type == NodeType.stairs) {
        _drawStairsBox(canvas, _mapNode(n, size));
      }
    }

    canvas.drawRRect(
      slabRRect,
      Paint()
        ..color = const Color(0xFFAEAEB2)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
  }

  void _drawHallRoom(
    Canvas canvas,
    Rect rect,
    String title,
    Color fill, {
    Color borderColor = const Color(0xFFD1D1D6),
    Color textColor = AppTheme.inkPrimary,
  }) {
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(8));
    canvas.drawRRect(rr, Paint()..color = fill);
    canvas.drawRRect(
      rr,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
    _drawSfText(
      canvas,
      rect.center,
      title,
      fontSize: 11.5,
      weight: FontWeight.w500,
      color: textColor,
      maxWidth: rect.width - 12,
    );
  }

  void _paintContinuousRouteOverlay(
    Canvas canvas,
    Size size,
    RouteResult activeRoute,
  ) {
    final nodes = activeRoute.pathNodes;
    final polylines = <List<Offset>>[];
    var currentPts = <Offset>[];

    void pushPoint(Offset pt) {
      if (currentPts.isEmpty || (currentPts.last - pt).distance > 0.8) {
        currentPts.add(pt);
      }
    }

    for (var i = 0; i < nodes.length; i++) {
      final n = nodes[i];
      final inView =
          n.floorId == floor.floorId && block.containsNodeId(n.id);

      if (!inView) {
        if (currentPts.isNotEmpty) {
          polylines.add(currentPts);
          currentPts = <Offset>[];
        }
        continue;
      }

      final pt = _mapNode(n, size);

      if (currentPts.isEmpty && i > 0) {
        final prev = nodes[i - 1];
        if (prev.floorId == floor.floorId && !block.containsNodeId(prev.id)) {
          pushPoint(_portalEdgeFor(n, size));
        }
      }

      if (currentPts.isNotEmpty && i > 0) {
        final prev = nodes[i - 1];
        if (prev.floorId == floor.floorId && block.containsNodeId(prev.id)) {
          final prevPt = currentPts.last;
          final isOrthogonalTransition =
              (prev.type != NodeType.corridor && n.type == NodeType.corridor) ||
              (prev.type == NodeType.corridor && n.type != NodeType.corridor);

          if (isOrthogonalTransition &&
              (prevPt.dx - pt.dx).abs() > 4 &&
              (prevPt.dy - pt.dy).abs() > 4) {
            if (block == FacultyBlock.gallery) {
              final corX = _galleryCorridorX(size);
              if (prev.type != NodeType.corridor) {
                pushPoint(Offset(corX, prevPt.dy));
              } else {
                pushPoint(Offset(corX, pt.dy));
              }
            } else {
              final corY = _blockCorridorY(size);
              if (prev.type != NodeType.corridor) {
                pushPoint(Offset(prevPt.dx, corY));
              } else {
                pushPoint(Offset(pt.dx, corY));
              }
            }
          }
        }
      }

      pushPoint(pt);

      if (i < nodes.length - 1) {
        final next = nodes[i + 1];
        if (next.floorId == floor.floorId && !block.containsNodeId(next.id)) {
          pushPoint(_portalEdgeFor(n, size));
          polylines.add(currentPts);
          currentPts = <Offset>[];
        }
      }
    }
    if (currentPts.isNotEmpty) {
      polylines.add(currentPts);
    }

    final glowPaint = Paint()
      ..color = AppTheme.accent.withValues(alpha: 0.18)
      ..strokeWidth = 11.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final casingPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.96)
      ..strokeWidth = 8.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final corePaint = Paint()
      ..color = AppTheme.accent
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final pts in polylines) {
      if (pts.length < 2) continue;
      final path = _buildRoundedPath(pts, cornerRadius: 8.0);
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, casingPaint);
      canvas.drawPath(path, corePaint);
      _drawEvenlySpacedChevrons(canvas, path, spacing: 34.0);
    }

    // Aktif adım odak halkası (yalnızca adım modu aktifken)
    final step = activeStep;
    if (step != null && step.floorId == floor.floorId) {
      final nodeById = <String, NodeModel>{
        for (final n in activeRoute.pathNodes) n.id: n,
      };
      final target = nodeById[step.toNodeId];
      if (target != null &&
          target.floorId == floor.floorId &&
          block.containsNodeId(target.id)) {
        final center = _mapNode(target, size);
        canvas.drawCircle(
          center,
          13,
          Paint()..color = AppTheme.accent.withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          center,
          13,
          Paint()
            ..color = AppTheme.accent
            ..strokeWidth = 1.8
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  Path _buildRoundedPath(List<Offset> points, {double cornerRadius = 8.0}) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    if (points.length == 2) {
      path.lineTo(points[1].dx, points[1].dy);
      return path;
    }

    for (var i = 1; i < points.length - 1; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final next = points[i + 1];

      final v1 = prev - curr;
      final v2 = next - curr;
      final len1 = v1.distance;
      final len2 = v2.distance;
      if (len1 < 1 || len2 < 1) {
        path.lineTo(curr.dx, curr.dy);
        continue;
      }

      final r = min(cornerRadius, min(len1, len2) * 0.45);
      final pStart = curr + (v1 / len1) * r;
      final pEnd = curr + (v2 / len2) * r;

      path.lineTo(pStart.dx, pStart.dy);
      path.quadraticBezierTo(curr.dx, curr.dy, pEnd.dx, pEnd.dy);
    }

    path.lineTo(points.last.dx, points.last.dy);
    return path;
  }

  void _drawEvenlySpacedChevrons(
    Canvas canvas,
    Path path, {
    double spacing = 34.0,
  }) {
    final chevronPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final metric in path.computeMetrics()) {
      final totalLen = metric.length;
      if (totalLen < 18) continue;

      var dist = min(spacing * 0.6, totalLen / 2);
      while (dist < totalLen - 10) {
        final tangent = metric.getTangentForOffset(dist);
        if (tangent != null) {
          final pos = tangent.position;
          final angle = atan2(tangent.vector.dy, tangent.vector.dx);
          const arm = 3.8;

          final tip = pos + Offset(cos(angle) * 2.0, sin(angle) * 2.0);
          final leftWing = tip -
              Offset(cos(angle - 0.72) * arm, sin(angle - 0.72) * arm);
          final rightWing = tip -
              Offset(cos(angle + 0.72) * arm, sin(angle + 0.72) * arm);

          final arrow = Path()
            ..moveTo(leftWing.dx, leftWing.dy)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(rightWing.dx, rightWing.dy);
          canvas.drawPath(arrow, chevronPaint);
        }
        dist += spacing;
      }
    }
  }

  void _drawStairsBox(Canvas canvas, Offset center) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 42, height: 22),
      const Radius.circular(5),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFFDF6EA));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = AppTheme.transitionAmber.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    final stepPaint = Paint()
      ..color = AppTheme.transitionAmber.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (var dx = -14.0; dx <= 14.0; dx += 7.0) {
      canvas.drawLine(
        Offset(center.dx + dx, center.dy - 7),
        Offset(center.dx + dx, center.dy + 7),
        stepPaint,
      );
    }
    _drawSfText(
      canvas,
      center,
      'Merd.',
      fontSize: 8.5,
      weight: FontWeight.w600,
      color: AppTheme.transitionAmber,
    );
  }

  void _drawElevatorBox(Canvas canvas, Offset center) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: 46, height: 22),
      const Radius.circular(5),
    );
    canvas.drawRRect(rect, Paint()..color = AppTheme.accentSoft);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = AppTheme.accent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    _drawSfText(
      canvas,
      center,
      'Asansör',
      fontSize: 8.5,
      weight: FontWeight.w600,
      color: AppTheme.accent,
    );
  }

  void _drawStartMarker(Canvas canvas, Offset center) {
    canvas.drawCircle(
      center,
      12,
      Paint()..color = AppTheme.startGreen.withValues(alpha: 0.18),
    );
    canvas.drawCircle(center, 7.0, Paint()..color = Colors.white);
    canvas.drawCircle(center, 5.2, Paint()..color = AppTheme.startGreen);
  }

  void _drawDestinationPin(Canvas canvas, Offset tip) {
    final head = tip - const Offset(0, 15);
    final pin = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(tip.dx - 10, tip.dy - 8, head.dx - 8.5, head.dy)
      ..arcToPoint(
        Offset(head.dx + 8.5, head.dy),
        radius: const Radius.circular(8.5),
        clockwise: true,
      )
      ..quadraticBezierTo(tip.dx + 10, tip.dy - 8, tip.dx, tip.dy)
      ..close();

    canvas.drawPath(
      pin,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );
    canvas.drawPath(pin, Paint()..color = AppTheme.destinationRed);
    canvas.drawCircle(head, 3.2, Paint()..color = Colors.white);
  }

  void _drawSfText(
    Canvas canvas,
    Offset center,
    String text, {
    required double fontSize,
    required FontWeight weight,
    required Color color,
    bool vertical = false,
    double? maxWidth,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontFamilyFallback: AppTheme.fontFallback,
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
          height: 1.15,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth != null && maxWidth > 8 ? maxWidth : 120);

    if (!vertical) {
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    } else {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  bool _isAmfi(NodeModel node) =>
      node.label.toLowerCase().contains('amfi') ||
      node.keywords.any((k) => k.toLowerCase() == 'amfi');

  Color _roomFillColor(NodeModel node) {
    if (node.type == NodeType.restroom) return const Color(0xFFF0F2F5);
    final lower = node.label.toLowerCase();
    if (_isAmfi(node)) return const Color(0xFFEBF3FC);
    if (lower.contains('lab')) return const Color(0xFFECF6F2);
    if (lower.contains('başkan') ||
        lower.contains('bşk') ||
        lower.contains('sekreter') ||
        lower.contains('toplantı') ||
        lower.contains('sosyal') ||
        lower.contains('bölüm')) {
      return const Color(0xFFF6F2EB);
    }
    if (lower.contains('etüt')) return const Color(0xFFF3F1F8);
    if (lower.contains('tesisat')) return const Color(0xFFF1EFF5);
    return const Color(0xFFF7F7F9);
  }

  String _shortRoomLabel(NodeModel node) {
    if (node.type == NodeType.restroom) return 'WC';
    final label = node.label;
    if (label.startsWith('Bölüm Başkanı')) {
      final parts = label.split(' ');
      return parts.length >= 3 && parts[2].contains('-')
          ? '${parts[2]}\nBöl. Bşk.'
          : 'Böl. Bşk.';
    }
    if (label.startsWith('Böl. Bşk. Yrd.')) return 'Bşk. Yrd.';
    if (label.startsWith('Bölüm Başkan Yard.')) return 'Bşk. Yrd.';
    if (label.startsWith('Sekreterya') ||
        label.startsWith('Bölüm Sekreterya')) {
      return 'Sekreterya';
    }
    if (label.startsWith('Sosyal Mekan')) return 'Sosyal';
    if (label.startsWith('Toplantı Odası')) return 'Toplantı';
    if (label.contains('Tesisat')) return 'Tesisat';
    final token = label.split(' ').first;
    if (_isAmfi(node)) return '$token\nAmfi';
    return token;
  }

  @override
  bool shouldRepaint(covariant BlockBlueprintPainter oldDelegate) {
    return oldDelegate.block != block ||
        oldDelegate.floor != floor ||
        oldDelegate.startNode != startNode ||
        oldDelegate.endNode != endNode ||
        oldDelegate.route != route ||
        oldDelegate.activeStep != activeStep;
  }
}
