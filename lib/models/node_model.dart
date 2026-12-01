/// Düğümün bina içindeki fiziksel mekan tipini tanımlar.
enum NodeType {
  room,
  corridor,
  stairs,
  elevator,
  entrance,
  restroom;

  static NodeType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'room':
        return NodeType.room;
      case 'corridor':
        return NodeType.corridor;
      case 'stairs':
        return NodeType.stairs;
      case 'elevator':
        return NodeType.elevator;
      case 'entrance':
        return NodeType.entrance;
      case 'restroom':
        return NodeType.restroom;
      default:
        return NodeType.room;
    }
  }

  String get displayName {
    switch (this) {
      case NodeType.room:
        return 'Derslik / Birim';
      case NodeType.corridor:
        return 'Koridor';
      case NodeType.stairs:
        return 'Merdiven';
      case NodeType.elevator:
        return 'Asansör';
      case NodeType.entrance:
        return 'Giriş';
      case NodeType.restroom:
        return 'WC';
    }
  }
}

/// Bina içi çizgedeki tek bir noktayı (derslik, amfi, koridor köşesi, asansör vb.) temsil eder.
/// [x] ve [y] değerleri çözünürlükten bağımsız olarak 0.0 ile 1.0 arasında normalize edilmiştir.
class NodeModel {
  const NodeModel({
    required this.id,
    required this.floorId,
    required this.x,
    required this.y,
    required this.type,
    required this.label,
    required this.keywords,
    required this.qrCode,
  });

  final String id;
  final int floorId;
  final double x;
  final double y;
  final NodeType type;
  final String label;
  final List<String> keywords;
  final String qrCode;

  /// Kullanıcıya konum listesinde doğrudan önerilip önerilmeyeceğini belirtir.
  bool get isSelectableLocation => type != NodeType.corridor;

  factory NodeModel.fromJson(Map<String, dynamic> json) {
    final rawKeywords = json['keywords'] as List<dynamic>? ?? const [];
    return NodeModel(
      id: json['id'] as String,
      floorId: (json['floor_id'] as num).toInt(),
      x: (json['x'] as num).toDouble().clamp(0.0, 1.0),
      y: (json['y'] as num).toDouble().clamp(0.0, 1.0),
      type: NodeType.fromString(json['type'] as String? ?? 'room'),
      label: json['label'] as String? ?? json['id'] as String,
      keywords: rawKeywords.map((e) => e.toString()).toList(),
      qrCode: json['qr_code'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'floor_id': floorId,
      'x': x,
      'y': y,
      'type': type.name,
      'label': label,
      'keywords': keywords,
      'qr_code': qrCode,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NodeModel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
