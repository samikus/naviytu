/// Bina içindeki tek bir katı ve harita görseli boyutlarını temsil eder.
class FloorModel {
  const FloorModel({
    required this.floorId,
    required this.floorName,
    required this.imageAsset,
    required this.width,
    required this.height,
  });

  final int floorId;
  final String floorName;
  final String imageAsset;
  final double width;
  final double height;

  double get aspectRatio => height > 0 ? width / height : 16 / 9;

  factory FloorModel.fromJson(Map<String, dynamic> json) {
    return FloorModel(
      floorId: (json['floor_id'] as num).toInt(),
      floorName: json['floor_name'] as String,
      imageAsset: json['image_asset'] as String,
      width: (json['width'] as num).toDouble(),
      height: (json['height'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'floor_id': floorId,
      'floor_name': floorName,
      'image_asset': imageAsset,
      'width': width.round(),
      'height': height.round(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FloorModel &&
          runtimeType == other.runtimeType &&
          floorId == other.floorId;

  @override
  int get hashCode => floorId.hashCode;
}
