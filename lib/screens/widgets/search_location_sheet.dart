import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../models/node_model.dart';
import '../../providers/navigation_provider.dart';

/// Türkçe karakter ve büyük/küçük harf duyarsız, blok bazlı konum arama sayfası.
class SearchLocationSheet extends StatefulWidget {
  const SearchLocationSheet({
    super.key,
    required this.isStartSelection,
    this.initialBlock,
    this.onOpenQrScanner,
  });

  final bool isStartSelection;
  final FacultyBlock? initialBlock;
  final VoidCallback? onOpenQrScanner;

  static Future<NodeModel?> show(
    BuildContext context, {
    required bool isStartSelection,
    FacultyBlock? initialBlock,
    VoidCallback? onOpenQrScanner,
  }) {
    return showModalBottomSheet<NodeModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SearchLocationSheet(
        isStartSelection: isStartSelection,
        initialBlock: initialBlock,
        onOpenQrScanner: onOpenQrScanner,
      ),
    );
  }

  @override
  State<SearchLocationSheet> createState() => _SearchLocationSheetState();
}

class _SearchLocationSheetState extends State<SearchLocationSheet> {
  final TextEditingController _searchController = TextEditingController();
  FacultyBlock? _selectedBlock;

  @override
  void initState() {
    super.initState();
    _selectedBlock = null;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  IconData _iconForType(NodeType type) {
    switch (type) {
      case NodeType.room:
        return CupertinoIcons.square_grid_2x2;
      case NodeType.corridor:
        return CupertinoIcons.minus;
      case NodeType.stairs:
        return CupertinoIcons.arrow_up_right;
      case NodeType.elevator:
        return CupertinoIcons.arrow_up_arrow_down_square;
      case NodeType.entrance:
        return CupertinoIcons.arrow_right_square;
      case NodeType.restroom:
        return CupertinoIcons.person_2;
    }
  }

  String _shortFloorText(int floorId) {
    if (floorId == -1) return 'Kat -1';
    if (floorId == 0) return 'Zemin';
    return 'Kat $floorId';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NavigationProvider>();
    final results = provider.searchNodes(
      _searchController.text,
      blockFilter: _selectedBlock,
    );

    final filters = <(String, FacultyBlock?)>[
      ('Tümü', null),
      ('D Blok', FacultyBlock.d),
      ('C Blok', FacultyBlock.c),
      ('B Blok', FacultyBlock.b),
      ('A Blok', FacultyBlock.a),
      ('Ana Giriş', FacultyBlock.gallery),
    ];

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.84,
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppTheme.borderStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.isStartSelection
                        ? 'Başlangıç konumu'
                        : 'Hedef konum',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(
                    CupertinoIcons.xmark,
                    size: 18,
                    color: AppTheme.inkSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Arama kutusu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontSize: 15, color: AppTheme.inkPrimary),
              decoration: InputDecoration(
                hintText: 'Derslik, amfi, lab veya birim ara',
                prefixIcon: const Icon(
                  CupertinoIcons.search,
                  size: 18,
                  color: AppTheme.inkMuted,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          CupertinoIcons.clear_circled_solid,
                          size: 18,
                          color: AppTheme.inkMuted,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),

          // QR okutma satırı
          if (widget.isStartSelection && widget.onOpenQrScanner != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onOpenQrScanner?.call();
                },
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        CupertinoIcons.qrcode_viewfinder,
                        size: 18,
                        color: AppTheme.accent,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'QR kod okutarak konum belirle',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Blok tasnif çubuğu
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, index) {
                final (label, block) = filters[index];
                final isSelected = _selectedBlock == block;
                return GestureDetector(
                  onTap: () => setState(() => _selectedBlock = block),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.inkPrimary
                          : AppTheme.surfaceMuted,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color:
                            isSelected ? Colors.white : AppTheme.inkSecondary,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 1, color: AppTheme.hairline),

          // Sonuç listesi
          Expanded(
            child: results.isEmpty
                ? const Center(
                    child: Text(
                      'Eşleşen konum bulunamadı',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.inkSecondary,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: results.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      indent: 48,
                      color: AppTheme.hairline,
                    ),
                    itemBuilder: (_, index) {
                      final node = results[index];
                      final block = FacultyBlock.fromNodeId(node.id);

                      return InkWell(
                        onTap: () => Navigator.of(context).pop(node),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 24,
                                child: Icon(
                                  _iconForType(node.type),
                                  size: 18,
                                  color: AppTheme.inkSecondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      node.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.inkPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${block.shortLabel}  ${block.departmentName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.inkMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _shortFloorText(node.floorId),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: AppTheme.tabularNums,
                                  color: AppTheme.inkSecondary,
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
  }
}
