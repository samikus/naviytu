import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoIcons, CupertinoSwitch;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../providers/navigation_provider.dart';
import 'qr_scanner_screen.dart';
import 'widgets/floor_map_canvas.dart';
import 'widgets/search_location_sheet.dart';
import 'widgets/turn_by_turn_card.dart';

/// Blok bazlı tasnif edilmiş, sakin ve sade fakülte içi navigasyon ekranı.
class HomeNavigationScreen extends StatelessWidget {
  const HomeNavigationScreen({super.key});

  Future<void> _openQrScanner(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const QrScannerScreen()),
    );
  }

  Future<void> _openLocationSearch(
    BuildContext context, {
    required bool isStart,
  }) async {
    final provider = context.read<NavigationProvider>();
    final selected = await SearchLocationSheet.show(
      context,
      isStartSelection: isStart,
      initialBlock: provider.selectedBlock,
      onOpenQrScanner: isStart ? () => _openQrScanner(context) : null,
    );
    if (selected == null) return;
    if (isStart) {
      provider.setStartNode(selected);
    } else {
      provider.setEndNode(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NavigationProvider>();

    return Scaffold(
      backgroundColor: AppTheme.canvasBg,
      appBar: AppBar(
        titleSpacing: 16,
        title: Text(provider.buildingName),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Engelsiz',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: provider.accessibleOnly
                        ? AppTheme.accent
                        : AppTheme.inkSecondary,
                  ),
                ),
                const SizedBox(width: 4),
                Transform.scale(
                  scale: 0.82,
                  child: CupertinoSwitch(
                    value: provider.accessibleOnly,
                    activeTrackColor: AppTheme.accent,
                    onChanged: provider.isLoading
                        ? null
                        : provider.toggleAccessibleMode,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip:
                provider.voiceEnabled ? 'Sesli tarifi kapat' : 'Sesli tarifi aç',
            onPressed: provider.isLoading ? null : provider.toggleVoiceMode,
            icon: Icon(
              provider.voiceEnabled
                  ? CupertinoIcons.speaker_2_fill
                  : CupertinoIcons.speaker_slash,
              size: 19,
              color: provider.voiceEnabled
                  ? AppTheme.accent
                  : AppTheme.inkSecondary,
            ),
          ),
          IconButton(
            tooltip: 'QR okut',
            onPressed: provider.isLoading ? null : () => _openQrScanner(context),
            icon: const Icon(
              CupertinoIcons.qrcode_viewfinder,
              size: 20,
              color: AppTheme.inkPrimary,
            ),
          ),
          const SizedBox(width: 4),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppTheme.hairline),
        ),
      ),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, NavigationProvider provider) {
    if (provider.isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(strokeWidth: 2),
            SizedBox(height: 12),
            Text('Kat planları yükleniyor'),
          ],
        ),
      );
    }

    if (provider.loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.exclamationmark_circle,
                size: 36,
                color: AppTheme.destinationRed,
              ),
              const SizedBox(height: 12),
              Text(provider.loadError!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: provider.initialize,
                child: const Text('Tekrar dene'),
              ),
            ],
          ),
        ),
      );
    }

    final floor = provider.selectedFloor;
    final route = provider.currentRoute;

    // Adım adım kart yalnızca Engelsiz Mod veya Sesli Tarif açıkken gösterilir;
    // normal kullanımda haritada kesintisiz çizgi ve sade özet şeridi yeterlidir.
    final showStepByStep = provider.accessibleOnly ||
        provider.voiceEnabled ||
        provider.isAutoTourActive;

    final activeStep = (showStepByStep &&
            route != null &&
            provider.activeStepIndex >= 0 &&
            provider.activeStepIndex < route.steps.length)
        ? route.steps[provider.activeStepIndex]
        : null;

    return Column(
      children: [
        // 1. Üst Blok ve Kat Tasnif Çubuğu
        Container(
          color: AppTheme.surface,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BlockSegmentedControl(
                selectedBlock: provider.selectedBlock,
                routeBlocks: provider.blocksInvolvedInRoute,
                onSelect: provider.selectBlock,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      provider.selectedBlock.departmentName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _FloorCompactControl(
                    availableFloors: provider.selectedBlock.availableFloorIds,
                    selectedFloorId: provider.selectedFloorId,
                    routeFloors: route?.floorsInvolved.toSet() ?? const {},
                    onSelect: provider.selectFloor,
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, thickness: 1, color: AppTheme.hairline),

        // 2. Sade Başlangıç / Hedef Seçim Kartı
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: _RouteInputCard(
            startLabel: provider.startNode?.label,
            endLabel: provider.endNode?.label,
            onTapStart: () => _openLocationSearch(context, isStart: true),
            onTapEnd: () => _openLocationSearch(context, isStart: false),
            onTapQr: () => _openQrScanner(context),
            onSwap: provider.swapStartAndEnd,
            onClear: (provider.startNode != null || provider.endNode != null)
                ? provider.clearRoute
                : null,
          ),
        ),

        // 3. Seçili Bloğun Kat Planı
        Expanded(
          child: floor == null
              ? const Center(child: Text('Kat planı bulunamadı'))
              : FloorMapCanvas(
                  block: provider.selectedBlock,
                  floor: floor,
                  blockFloorNodes: provider.nodesForSelectedBlockAndFloor(),
                  floorsById: provider.graph?.floorById ?? const {},
                  startNode: provider.startNode,
                  endNode: provider.endNode,
                  route: route,
                  activeStep: activeStep,
                  onNavigateView: provider.focusBlockAndFloor,
                ),
        ),

        // 4. Alt Alan
        if (provider.routeError != null)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.destinationRed.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.exclamationmark_triangle,
                  size: 18,
                  color: AppTheme.destinationRed,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    provider.routeError!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (route != null && showStepByStep)
          TurnByTurnCard(
            route: route,
            activeStepIndex: provider.activeStepIndex,
            onStepSelected: provider.selectStep,
            isSpeaking: provider.isSpeaking,
            isAutoTourActive: provider.isAutoTourActive,
            onSpeakStep: provider.speakOrStopCurrentStep,
            onToggleAutoTour: provider.toggleAutoVoiceTour,
          )
        else if (route != null)
          // Normal kullanım: adım kalabalığı olmadan yalnızca sade mesafe/süre özeti
          Container(
            margin: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.hairline),
            ),
            child: Row(
              children: [
                Text(
                  '${route.totalWeight.round()} m',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularNums,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${route.estimatedMinutes} dk',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontFeatures: AppTheme.tabularNums,
                    color: AppTheme.inkSecondary,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: provider.toggleAutoVoiceTour,
                  icon: const Icon(CupertinoIcons.speaker_2, size: 15),
                  label: const Text(
                    'Sesli tarif',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.accent,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.compass,
                  size: 16,
                  color: AppTheme.inkMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    provider.accessibleOnly
                        ? 'Engelsiz rota açık, yalnızca asansör ve düz zemin kullanılır'
                        : 'Başlangıç ve hedef seçerek çevrimdışı rota oluşturun',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BlockSegmentedControl extends StatelessWidget {
  const _BlockSegmentedControl({
    required this.selectedBlock,
    required this.routeBlocks,
    required this.onSelect,
  });

  final FacultyBlock selectedBlock;
  final Set<FacultyBlock> routeBlocks;
  final ValueChanged<FacultyBlock> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: FacultyBlock.values.map((block) {
          final isSelected = block == selectedBlock;
          final onRoute = routeBlocks.contains(block);
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(block),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(7),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        block.shortLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isSelected
                              ? AppTheme.inkPrimary
                              : AppTheme.inkSecondary,
                        ),
                      ),
                    ),
                    if (onRoute) ...[
                      const SizedBox(width: 3),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _FloorCompactControl extends StatelessWidget {
  const _FloorCompactControl({
    required this.availableFloors,
    required this.selectedFloorId,
    required this.routeFloors,
    required this.onSelect,
  });

  final List<int> availableFloors;
  final int selectedFloorId;
  final Set<int> routeFloors;
  final ValueChanged<int> onSelect;

  String _shortFloorLabel(int floorId) {
    if (floorId == -1) return '-1';
    if (floorId == 0) return 'Z';
    return '$floorId';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: availableFloors.map((fid) {
          final isSelected = fid == selectedFloorId;
          final onRoute = routeFloors.contains(fid);
          return GestureDetector(
            onTap: () => onSelect(fid),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 30,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(6),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text(
                    _shortFloorLabel(fid),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                      fontFeatures: AppTheme.tabularNums,
                      color: isSelected
                          ? AppTheme.inkPrimary
                          : AppTheme.inkSecondary,
                    ),
                  ),
                  if (onRoute && !isSelected)
                    Positioned(
                      bottom: 2,
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: AppTheme.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RouteInputCard extends StatelessWidget {
  const _RouteInputCard({
    required this.startLabel,
    required this.endLabel,
    required this.onTapStart,
    required this.onTapEnd,
    required this.onTapQr,
    required this.onSwap,
    this.onClear,
  });

  final String? startLabel;
  final String? endLabel;
  final VoidCallback onTapStart;
  final VoidCallback onTapEnd;
  final VoidCallback onTapQr;
  final VoidCallback onSwap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              children: [
                _RouteInputRow(
                  dotColor: AppTheme.startGreen,
                  placeholder: 'Neredesiniz',
                  value: startLabel,
                  onTap: onTapStart,
                  trailing: IconButton(
                    tooltip: 'QR ile belirle',
                    onPressed: onTapQr,
                    icon: const Icon(
                      CupertinoIcons.qrcode,
                      size: 17,
                      color: AppTheme.inkSecondary,
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ),
                const Divider(
                  height: 1,
                  thickness: 1,
                  indent: 32,
                  color: AppTheme.hairline,
                ),
                _RouteInputRow(
                  dotColor: AppTheme.destinationRed,
                  placeholder: 'Nereye gitmek istiyorsunuz',
                  value: endLabel,
                  onTap: onTapEnd,
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 60,
            color: AppTheme.hairline,
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Yönü ters çevir',
                onPressed: onSwap,
                icon: const Icon(
                  CupertinoIcons.arrow_up_arrow_down,
                  size: 16,
                  color: AppTheme.inkSecondary,
                ),
                visualDensity: VisualDensity.compact,
              ),
              if (onClear != null)
                IconButton(
                  tooltip: 'Temizle',
                  onPressed: onClear,
                  icon: const Icon(
                    CupertinoIcons.xmark,
                    size: 15,
                    color: AppTheme.inkMuted,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RouteInputRow extends StatelessWidget {
  const _RouteInputRow({
    required this.dotColor,
    required this.placeholder,
    required this.value,
    required this.onTap,
    this.trailing,
  });

  final Color dotColor;
  final String placeholder;
  final String? value;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 42,
        child: Padding(
          padding: const EdgeInsets.only(left: 12, right: 6),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  hasValue ? value! : placeholder,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: hasValue ? FontWeight.w500 : FontWeight.w400,
                    color: hasValue ? AppTheme.inkPrimary : AppTheme.inkMuted,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
