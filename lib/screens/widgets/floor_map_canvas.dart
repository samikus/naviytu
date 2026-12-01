import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../models/floor_model.dart';
import '../../models/node_model.dart';
import '../../models/route_step_model.dart';
import '../../providers/navigation_provider.dart';

/// Bir bloğun veya ortak galerinin tek başına yüksek netlikte (Retina vektör + SF Pro)
/// çizildiği ve üzerine A* rotasının işlendiği interaktif harita bileşeni.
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

  /// Aktif rota mevcut blok/kat görünümünden başka bir bloğa veya kata geçiyorsa
  /// kullanıcıya tek dokunuşla geçebileceği hedef görünümü döndürür.
  _NextViewPrompt? _findNextViewPrompt() {
    final route = widget.route;
    if (route == null || route.pathNodes.length < 2) return null;

    // 1. Önce aktif kat + blokta bir dikey kat geçişi var mı kontrol et
    for (final step in route.steps) {
      if (step.isFloorTransition &&
          step.floorId == widget.floor.floorId &&
          widget.block.containsNodeId(step.fromNodeId) &&
          step.targetFloorId != null) {
        final targetBlock = FacultyBlock.fromNodeId(step.toNodeId);
        final targetFloorName =
            widget.floorsById[step.targetFloorId!]?.floorName ??
                '${step.targetFloorId!}. Kat';
        return _NextViewPrompt(
          message: step.instruction,
          actionLabel: '$targetFloorName görünümü',
          targetBlock: targetBlock,
          targetFloorId: step.targetFloorId!,
        );
      }
    }

    // 2. Aynı katta başka bir bloğa (veya Galeriye) geçiş var mı kontrol et
    for (var i = 0; i < route.pathNodes.length - 1; i++) {
      final a = route.pathNodes[i];
      final b = route.pathNodes[i + 1];
      if (a.floorId == widget.floor.floorId &&
          b.floorId == widget.floor.floorId &&
          widget.block.containsNodeId(a.id) &&
          !widget.block.containsNodeId(b.id)) {
        final nextBlock = FacultyBlock.fromNodeId(b.id);
        return _NextViewPrompt(
          message: 'Rota ${nextBlock.shortLabel} üzerinden devam ediyor',
          actionLabel: '${nextBlock.shortLabel} görünümü',
          targetBlock: nextBlock,
          targetFloorId: b.floorId,
        );
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final nextPrompt = _findNextViewPrompt();
    final isGallery = widget.block == FacultyBlock.gallery;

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
                    aspectRatio: isGallery ? 1.05 : 1.72,
                    child: CustomPaint(
                      painter: BlockBlueprintPainter(
                        block: widget.block,
                        floor: widget.floor,
                        blockFloorNodes: widget.blockFloorNodes,
                        floorsById: widget.floorsById,
                        startNode: widget.startNode,
                        endNode: widget.endNode,
                        route: widget.route,
                        activeStep: widget.activeStep,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Üst sol sade blok/kat bağlam etiketi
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

          // Üst sağ yakınlaştırma sıfırlama butonu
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

          // Alt köşe sakin geçiş öneri çubuğu (başka kat veya bloğa geçerken)
          if (nextPrompt != null)
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.surface.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.hairline),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.arrow_right_circle,
                      size: 17,
                      color: AppTheme.accent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        nextPrompt.message,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => widget.onNavigateView?.call(
                        nextPrompt.targetBlock,
                        nextPrompt.targetFloorId,
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        nextPrompt.actionLabel,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NextViewPrompt {
  const _NextViewPrompt({
    required this.message,
    required this.actionLabel,
    required this.targetBlock,
    required this.targetFloorId,
  });

  final String message;
  final String actionLabel;
  final FacultyBlock targetBlock;
  final int targetFloorId;
}

/// Seçili tek bloğun (D, C, B, A veya Galeri) mimari kat planını SF Pro etiketlerle
/// Retina netliğinde çizer ve aktif rotayı tam hizalı olarak üstüne işler.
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

  // Global 0..1 koordinat uzayındaki her bloğun dikey bandı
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

  Offset _mapNode(NodeModel node, Size size) {
    final (x0, y0, x1, y1) = _viewportBounds();
    const padX = 16.0;
    const padY = 16.0;
    final drawW = size.width - padX * 2;
    final drawH = size.height - padY * 2;
    final nx = ((node.x - x0) / (x1 - x0)).clamp(0.0, 1.0);
    final ny = ((node.y - y0) / (y1 - y0)).clamp(0.0, 1.0);
    return Offset(padX + nx * drawW, padY + ny * drawH);
  }

  Rect _slabRect(Size size) => Rect.fromLTWH(
        16,
        16,
        size.width - 32,
        size.height - 32,
      );

  @override
  void paint(Canvas canvas, Size size) {
    if (block == FacultyBlock.gallery) {
      _paintGalleryArchitecture(canvas, size);
    } else {
      _paintBlockArchitecture(canvas, size);
    }

    final activeRoute = route;
    if (activeRoute != null && activeRoute.pathNodes.isNotEmpty) {
      _paintRouteOverlay(canvas, size, activeRoute);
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

  // -------------------------------------------------------------------------
  // Tek Blok Mimari Çizimi (D, C, B veya A Blok)
  // -------------------------------------------------------------------------
  void _paintBlockArchitecture(Canvas canvas, Size size) {
    final slab = _slabRect(size);
    final topRowBottom = slab.top + slab.height * 0.325;
    final bottomRowTop = slab.top + slab.height * 0.675;
    final corridorMidY = (topRowBottom + bottomRowTop) / 2;

    // 1. Bina tabanı ve orta koridor şeridi
    final slabRRect = RRect.fromRectAndRadius(slab, const Radius.circular(10));
    canvas.drawRRect(slabRRect, Paint()..color = const Color(0xFFFAFAFC));

    canvas.drawRect(
      Rect.fromLTRB(slab.left, topRowBottom, slab.right, bottomRowTop),
      Paint()..color = const Color(0xFFF6F5F1),
    );

    // Koridor sınır çizgileri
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

    // 2. Üst ve alt sıra odalarını düğüm x koordinatlarından çakışmasız çiz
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

    // 3. Zemin Kat dış blok girişi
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

    // 4. Merdiven ve Asansör kutuları
    for (final v in corridorVerticals) {
      final pt = _mapNode(v, size);
      if (v.type == NodeType.elevator) {
        _drawElevatorBox(canvas, pt);
      } else {
        _drawStairsBox(canvas, pt);
      }
    }

    // 5. Kat -1 ve 0'da sağ uçtaki Galeri bağlantısı göstergesi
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
        Offset(slab.right - 26, corridorMidY),
        'Galeri',
        fontSize: 10,
        weight: FontWeight.w500,
        color: AppTheme.accent,
      );
    }

    // Dış duvar çerçevesi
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

  // -------------------------------------------------------------------------
  // Ortak Galeri Mimari Çizimi (Bodrum -1 ve Zemin 0)
  // -------------------------------------------------------------------------
  void _paintGalleryArchitecture(Canvas canvas, Size size) {
    final slab = _slabRect(size);
    final slabRRect = RRect.fromRectAndRadius(slab, const Radius.circular(10));
    canvas.drawRRect(slabRRect, Paint()..color = const Color(0xFFFAFAFC));

    // Sol tarafta dikey ortak galeri koridoru
    final galleryRight = slab.left + slab.width * 0.34;
    canvas.drawRect(
      Rect.fromLTRB(slab.left, slab.top, galleryRight, slab.bottom),
      Paint()..color = const Color(0xFFF6F5F1),
    );
    canvas.drawLine(
      Offset(galleryRight, slab.top),
      Offset(galleryRight, slab.bottom),
      Paint()
        ..color = const Color(0xFFD1D1D6)
        ..strokeWidth = 1.1,
    );

    // 4 Blok bağlantı portalları (sol kenarda D, C, B, A)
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
        Offset(slab.left + 32, py),
        label,
        fontSize: 10.5,
        weight: FontWeight.w600,
        color: AppTheme.inkSecondary,
      );
    }

    // Sağ taraftaki ana fakülte alanları
    if (floor.floorId == -1) {
      _drawGalleryRoom(
        canvas,
        Rect.fromLTRB(
          galleryRight + 10,
          slab.top + slab.height * 0.06,
          slab.right - 10,
          slab.top + slab.height * 0.32,
        ),
        'İdari Birimler',
        const Color(0xFFF6F2EB),
      );
      _drawGalleryRoom(
        canvas,
        Rect.fromLTRB(
          galleryRight + 10,
          slab.top + slab.height * 0.37,
          slab.left + slab.width * 0.72,
          slab.top + slab.height * 0.62,
        ),
        'Dekanlık',
        const Color(0xFFF6F2EB),
      );
      _drawGalleryRoom(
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
      _drawGalleryRoom(
        canvas,
        Rect.fromLTRB(
          galleryRight + 10,
          slab.top + slab.height * 0.67,
          slab.right - 10,
          slab.top + slab.height * 0.94,
        ),
        'Konferans Salonu',
        const Color(0xFFEBF3FC),
      );
    } else {
      _drawGalleryRoom(
        canvas,
        Rect.fromLTRB(
          galleryRight + 10,
          slab.top + slab.height * 0.08,
          slab.right - 10,
          slab.bottom - slab.height * 0.08,
        ),
        'Zemin Galeri Üst Holü\nAna giriş Bodrum (-1) katındadır',
        const Color(0xFFF4F4F6),
        textColor: AppTheme.inkSecondary,
      );
    }

    // Galeri merdiven & asansör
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

  void _drawGalleryRoom(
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

  // -------------------------------------------------------------------------
  // Rota Çizimi (Tek Parlak Anlatım Katmanı)
  // -------------------------------------------------------------------------
  void _paintRouteOverlay(Canvas canvas, Size size, RouteResult activeRoute) {
    // Yalnızca aktif blok ve kattaki ardışık rota parçalarını çıkar
    final segments = <List<NodeModel>>[];
    var current = <NodeModel>[];
    for (final node in activeRoute.pathNodes) {
      if (node.floorId == floor.floorId && block.containsNodeId(node.id)) {
        current.add(node);
      } else if (current.isNotEmpty) {
        segments.add(current);
        current = <NodeModel>[];
      }
    }
    if (current.isNotEmpty) segments.add(current);

    final haloPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.94)
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final linePaint = Paint()
      ..color = AppTheme.accent
      ..strokeWidth = 4.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final segment in segments) {
      if (segment.length < 2) continue;
      final path = Path();
      final p0 = _mapNode(segment.first, size);
      path.moveTo(p0.dx, p0.dy);
      for (var i = 1; i < segment.length; i++) {
        final pt = _mapNode(segment[i], size);
        path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(path, haloPaint);
      canvas.drawPath(path, linePaint);

      for (var i = 0; i < segment.length - 1; i++) {
        final a = _mapNode(segment[i], size);
        final b = _mapNode(segment[i + 1], size);
        if ((b - a).distance < 26) continue;
        _drawChevron(canvas, a, b);
      }
    }

    // Dikey kat geçiş rozetleri (yalnızca bu blok & katta)
    final nodeById = <String, NodeModel>{
      for (final n in activeRoute.pathNodes) n.id: n,
    };
    for (final step in activeRoute.steps) {
      if (!step.isFloorTransition) continue;
      final fromNode = nodeById[step.fromNodeId];
      final toNode = nodeById[step.toNodeId];
      if (fromNode == null || toNode == null) continue;

      final isElev = step.iconType == StepIconType.elevatorUp ||
          step.iconType == StepIconType.elevatorDown;

      if (fromNode.floorId == floor.floorId &&
          block.containsNodeId(fromNode.id)) {
        final targetName =
            floorsById[toNode.floorId]?.floorName ?? '${toNode.floorId}. Kat';
        _drawTransitionTag(
          canvas,
          _mapNode(fromNode, size),
          '${isElev ? 'Asansör' : 'Merdiven'}, $targetName',
          isElev ? AppTheme.accent : AppTheme.transitionAmber,
        );
      } else if (toNode.floorId == floor.floorId &&
          block.containsNodeId(toNode.id)) {
        _drawTransitionTag(
          canvas,
          _mapNode(toNode, size),
          isElev ? 'Asansör çıkışı' : 'Merdiven çıkışı',
          isElev ? AppTheme.accent : AppTheme.transitionAmber,
        );
      }
    }

    // Seçili adım odak halkası
    final step = activeStep;
    if (step != null && step.floorId == floor.floorId) {
      final target = nodeById[step.toNodeId];
      if (target != null &&
          target.floorId == floor.floorId &&
          block.containsNodeId(target.id)) {
        final center = _mapNode(target, size);
        canvas.drawCircle(
          center,
          12,
          Paint()..color = AppTheme.accent.withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          center,
          12,
          Paint()
            ..color = AppTheme.accent
            ..strokeWidth = 1.6
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  void _drawChevron(Canvas canvas, Offset a, Offset b) {
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final angle = atan2(b.dy - a.dy, b.dx - a.dx);
    const s = 4.2;
    final path = Path()
      ..moveTo(mid.dx + cos(angle) * s, mid.dy + sin(angle) * s)
      ..lineTo(mid.dx + cos(angle + 2.35) * s, mid.dy + sin(angle + 2.35) * s)
      ..lineTo(mid.dx + cos(angle - 2.35) * s, mid.dy + sin(angle - 2.35) * s)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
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
    // İnce merdiven basamak çizgileri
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
      11,
      Paint()..color = AppTheme.startGreen.withValues(alpha: 0.18),
    );
    canvas.drawCircle(center, 6.5, Paint()..color = Colors.white);
    canvas.drawCircle(center, 4.8, Paint()..color = AppTheme.startGreen);
  }

  void _drawDestinationPin(Canvas canvas, Offset tip) {
    final head = tip - const Offset(0, 14);
    final pin = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(tip.dx - 9, tip.dy - 8, head.dx - 8, head.dy)
      ..arcToPoint(
        Offset(head.dx + 8, head.dy),
        radius: const Radius.circular(8),
        clockwise: true,
      )
      ..quadraticBezierTo(tip.dx + 9, tip.dy - 8, tip.dx, tip.dy)
      ..close();

    canvas.drawPath(
      pin,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawPath(pin, Paint()..color = AppTheme.destinationRed);
    canvas.drawCircle(head, 3, Paint()..color = Colors.white);
  }

  void _drawTransitionTag(
    Canvas canvas,
    Offset anchor,
    String text,
    Color accentColor,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontFamilyFallback: AppTheme.fontFallback,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: accentColor,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final tagCenter = anchor + const Offset(0, 19);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: tagCenter,
        width: tp.width + 12,
        height: tp.height + 6,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.white);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    tp.paint(canvas, tagCenter - Offset(tp.width / 2, tp.height / 2));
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
    if (label.startsWith('Sekreterya') || label.startsWith('Bölüm Sekreterya')) {
      return 'Sekreterya';
    }
    if (label.startsWith('Sosyal Mekan')) return 'Sosyal';
    if (label.startsWith('Toplantı Odası')) return 'Toplantı';
    if (label.contains('Tesisat')) return 'Tesisat';
    // Standart oda kodu (örn. "D-012 Amfi" -> "D-012\nAmfi", "D-006 Derslik" -> "D-006")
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
