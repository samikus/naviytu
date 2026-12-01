import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../models/route_step_model.dart';
import '../../providers/navigation_provider.dart';

/// Alt kısımda kaydırılabilir, sesli tarif kontrollü sade yol tarifi kartı.
class TurnByTurnCard extends StatefulWidget {
  const TurnByTurnCard({
    super.key,
    required this.route,
    required this.activeStepIndex,
    required this.onStepSelected,
    required this.isSpeaking,
    required this.isAutoTourActive,
    required this.onSpeakStep,
    required this.onToggleAutoTour,
  });

  final RouteResult route;
  final int activeStepIndex;
  final ValueChanged<int> onStepSelected;
  final bool isSpeaking;
  final bool isAutoTourActive;
  final VoidCallback onSpeakStep;
  final VoidCallback onToggleAutoTour;

  @override
  State<TurnByTurnCard> createState() => _TurnByTurnCardState();
}

class _TurnByTurnCardState extends State<TurnByTurnCard> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.activeStepIndex);
  }

  @override
  void didUpdateWidget(covariant TurnByTurnCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.route != widget.route) {
      _pageController.dispose();
      _pageController = PageController(initialPage: widget.activeStepIndex);
    } else if (oldWidget.activeStepIndex != widget.activeStepIndex &&
        _pageController.hasClients &&
        _pageController.page?.round() != widget.activeStepIndex) {
      _pageController.animateToPage(
        widget.activeStepIndex,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  IconData _iconForStep(StepIconType type) {
    switch (type) {
      case StepIconType.start:
        return CupertinoIcons.location_fill;
      case StepIconType.straight:
        return CupertinoIcons.arrow_up;
      case StepIconType.turnLeft:
        return CupertinoIcons.arrow_turn_up_left;
      case StepIconType.turnRight:
        return CupertinoIcons.arrow_turn_up_right;
      case StepIconType.stairsUp:
        return CupertinoIcons.arrow_up_right;
      case StepIconType.stairsDown:
        return CupertinoIcons.arrow_down_right;
      case StepIconType.elevatorUp:
        return CupertinoIcons.arrow_up_square;
      case StepIconType.elevatorDown:
        return CupertinoIcons.arrow_down_square;
      case StepIconType.arrive:
        return CupertinoIcons.flag_fill;
    }
  }

  Color _iconColor(StepIconType type) {
    switch (type) {
      case StepIconType.start:
        return AppTheme.startGreen;
      case StepIconType.arrive:
        return AppTheme.destinationRed;
      case StepIconType.elevatorUp:
      case StepIconType.elevatorDown:
        return AppTheme.accent;
      case StepIconType.stairsUp:
      case StepIconType.stairsDown:
        return AppTheme.transitionAmber;
      default:
        return AppTheme.inkPrimary;
    }
  }

  void _showAllStepsModal() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Text(
                    'Yol tarifi adımları',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.inkPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${widget.route.totalWeight.round()} m, ${widget.route.estimatedMinutes} dk',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      fontFeatures: AppTheme.tabularNums,
                      color: AppTheme.inkSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Divider(height: 1, color: AppTheme.hairline),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: widget.route.steps.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    indent: 44,
                    color: AppTheme.hairline,
                  ),
                  itemBuilder: (_, idx) {
                    final step = widget.route.steps[idx];
                    final isCurrent = idx == widget.activeStepIndex;
                    final block = FacultyBlock.fromNodeId(step.fromNodeId);
                    return InkWell(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        widget.onStepSelected(idx);
                      },
                      child: Container(
                        color: isCurrent
                            ? AppTheme.accentSoft.withValues(alpha: 0.6)
                            : null,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: Icon(
                                _iconForStep(step.iconType),
                                size: 18,
                                color: _iconColor(step.iconType),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    step.instruction,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${block.shortLabel}, ${step.floorName}'
                                    '${step.distanceMeters > 0 ? ', ${step.distanceMeters.round()} m' : ''}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontFeatures: AppTheme.tabularNums,
                                      color: AppTheme.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = widget.route.steps;
    if (steps.isEmpty) return const SizedBox.shrink();

    final currentIndex = widget.activeStepIndex.clamp(0, steps.length - 1);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 6),
            child: Row(
              children: [
                Text(
                  '${widget.route.totalWeight.round()} m',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    fontFeatures: AppTheme.tabularNums,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${widget.route.estimatedMinutes} dk',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                    fontFeatures: AppTheme.tabularNums,
                    color: AppTheme.inkSecondary,
                  ),
                ),
                if (widget.route.isAccessibleRoute) ...[
                  const SizedBox(width: 8),
                  const Text(
                    'Engelsiz',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.accent,
                    ),
                  ),
                ],
                const Spacer(),
                // Adımı sesli oku / durdur
                IconButton(
                  tooltip: widget.isSpeaking ? 'Sesi durdur' : 'Adımı dinle',
                  onPressed: widget.onSpeakStep,
                  icon: Icon(
                    widget.isSpeaking
                        ? CupertinoIcons.stop_circle
                        : CupertinoIcons.speaker_2,
                    size: 18,
                    color: widget.isSpeaking
                        ? AppTheme.accent
                        : AppTheme.inkSecondary,
                  ),
                  visualDensity: VisualDensity.compact,
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                ),
                // Tüm rotayı sırayla sesli tarif et
                TextButton.icon(
                  onPressed: widget.onToggleAutoTour,
                  icon: Icon(
                    widget.isAutoTourActive
                        ? CupertinoIcons.pause_fill
                        : CupertinoIcons.play_fill,
                    size: 12,
                  ),
                  label: Text(
                    widget.isAutoTourActive ? 'Durdur' : 'Sesli tarif',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: widget.isAutoTourActive
                        ? AppTheme.destinationRed
                        : AppTheme.accent,
                    backgroundColor: widget.isAutoTourActive
                        ? AppTheme.destinationRed.withValues(alpha: 0.08)
                        : AppTheme.accentSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: const Size(0, 28),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 4),
                TextButton(
                  onPressed: _showAllStepsModal,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.inkSecondary,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Adımlar (${steps.length})',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      fontFeatures: AppTheme.tabularNums,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.hairline),
          SizedBox(
            height: 82,
            child: Row(
              children: [
                IconButton(
                  onPressed: currentIndex > 0
                      ? () => widget.onStepSelected(currentIndex - 1)
                      : null,
                  icon: const Icon(CupertinoIcons.chevron_left, size: 16),
                  color: AppTheme.inkSecondary,
                  visualDensity: VisualDensity.compact,
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: steps.length,
                    onPageChanged: widget.onStepSelected,
                    itemBuilder: (_, index) {
                      final step = steps[index];
                      final block = FacultyBlock.fromNodeId(step.fromNodeId);
                      return Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceMuted,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _iconForStep(step.iconType),
                              size: 18,
                              color: _iconColor(step.iconType),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Adım ${step.stepNumber}/${steps.length}  ${block.shortLabel}, ${step.floorName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: AppTheme.tabularNums,
                                    color: AppTheme.inkSecondary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  step.instruction,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppTheme.inkPrimary,
                                    height: 1.25,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                IconButton(
                  onPressed: currentIndex < steps.length - 1
                      ? () => widget.onStepSelected(currentIndex + 1)
                      : null,
                  icon: const Icon(CupertinoIcons.chevron_right, size: 16),
                  color: AppTheme.inkSecondary,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
