/// İki düğüm arasındaki geçiş türünü belirtir.
enum TransitionType {
  walk,
  stairs,
  elevator;

  static TransitionType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'walk':
        return TransitionType.walk;
      case 'stairs':
        return TransitionType.stairs;
      case 'elevator':
        return TransitionType.elevator;
      default:
        return TransitionType.walk;
    }
  }
}

/// İki düğüm arasındaki çift yönlü (undirected) ağırlıklı bağlantıyı temsil eder.
class EdgeModel {
  const EdgeModel({
    required this.from,
    required this.to,
    required this.weight,
    required this.isAccessible,
    required this.transitionType,
  });

  final String from;
  final String to;
  final double weight;
  final bool isAccessible;
  final TransitionType transitionType;

  /// Engelsiz rota modunda bu kenarın kullanılıp kullanılamayacağını döndürür.
  bool get allowedInAccessibleMode =>
      isAccessible && transitionType != TransitionType.stairs;

  String otherEnd(String nodeId) => nodeId == from ? to : from;

  factory EdgeModel.fromJson(Map<String, dynamic> json) {
    final type = TransitionType.fromString(
      json['transition_type'] as String? ?? 'walk',
    );
    final rawAccessible = json['is_accessible'] as bool? ?? true;
    return EdgeModel(
      from: json['from'] as String,
      to: json['to'] as String,
      weight: (json['weight'] as num).toDouble(),
      isAccessible: type == TransitionType.stairs ? false : rawAccessible,
      transitionType: type,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'from': from,
      'to': to,
      'weight': weight,
      'is_accessible': isAccessible,
      'transition_type': transitionType.name,
    };
  }
}
