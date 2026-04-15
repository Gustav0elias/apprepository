class HeatmapLayer {
  final String id;
  final String sessionId;
  final int gridResolutionX;
  final int gridResolutionY;
  final double originX;
  final double originY;
  final double cellSizeMeters;
  final List<List<double?>> grid;
  final double idwPower;
  final double idwRadius;
  final DateTime generatedAt;

  const HeatmapLayer({
    required this.id,
    required this.sessionId,
    required this.gridResolutionX,
    required this.gridResolutionY,
    required this.originX,
    required this.originY,
    required this.cellSizeMeters,
    required this.grid,
    this.idwPower = 2.0,
    this.idwRadius = 15.0,
    required this.generatedAt,
  });

  double? valueAt(int col, int row) {
    if (row < 0 || row >= gridResolutionY) return null;
    if (col < 0 || col >= gridResolutionX) return null;
    return grid[row][col];
  }

  HeatmapLayer copyWith({
    String? id,
    String? sessionId,
    int? gridResolutionX,
    int? gridResolutionY,
    double? originX,
    double? originY,
    double? cellSizeMeters,
    List<List<double?>>? grid,
    double? idwPower,
    double? idwRadius,
    DateTime? generatedAt,
  }) =>
      HeatmapLayer(
        id: id ?? this.id,
        sessionId: sessionId ?? this.sessionId,
        gridResolutionX: gridResolutionX ?? this.gridResolutionX,
        gridResolutionY: gridResolutionY ?? this.gridResolutionY,
        originX: originX ?? this.originX,
        originY: originY ?? this.originY,
        cellSizeMeters: cellSizeMeters ?? this.cellSizeMeters,
        grid: grid ?? this.grid,
        idwPower: idwPower ?? this.idwPower,
        idwRadius: idwRadius ?? this.idwRadius,
        generatedAt: generatedAt ?? this.generatedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sessionId': sessionId,
        'gridResolutionX': gridResolutionX,
        'gridResolutionY': gridResolutionY,
        'originX': originX,
        'originY': originY,
        'cellSizeMeters': cellSizeMeters,
        'grid': grid,
        'idwPower': idwPower,
        'idwRadius': idwRadius,
        'generatedAt': generatedAt.toIso8601String(),
      };

  factory HeatmapLayer.fromJson(Map<String, dynamic> json) => HeatmapLayer(
        id: json['id'] as String,
        sessionId: json['sessionId'] as String,
        gridResolutionX: json['gridResolutionX'] as int,
        gridResolutionY: json['gridResolutionY'] as int,
        originX: (json['originX'] as num).toDouble(),
        originY: (json['originY'] as num).toDouble(),
        cellSizeMeters: (json['cellSizeMeters'] as num).toDouble(),
        grid: (json['grid'] as List<dynamic>)
            .map((row) => (row as List<dynamic>)
                .map((v) => v == null ? null : (v as num).toDouble())
                .toList())
            .toList(),
        idwPower: (json['idwPower'] as num?)?.toDouble() ?? 2.0,
        idwRadius: (json['idwRadius'] as num?)?.toDouble() ?? 15.0,
        generatedAt: DateTime.parse(json['generatedAt'] as String),
      );
}
