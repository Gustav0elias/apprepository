import 'package:uuid/uuid.dart';
import '../../core/math/interpolation.dart';
import '../../core/constants/app_constants.dart';
import '../entities/heatmap_layer.dart';
import '../entities/measurement_point.dart';

class GenerateHeatmap {
  static const _uuid = Uuid();

  HeatmapLayer execute({
    required String sessionId,
    required List<MeasurementPoint> measurements,
    required double areaWidth,
    required double areaHeight,
    double originX = 0,
    double originY = 0,
    double? cellSize,
    double? idwPower,
    double? idwRadius,
    String? filterBssid,
  }) {
    final effectiveCellSize = cellSize ?? AppConstants.defaultCellSize;
    final effectivePower = idwPower ?? AppConstants.defaultIdwPower;
    final effectiveRadius = idwRadius ?? AppConstants.defaultIdwRadius;

    var filteredMeasurements = measurements;
    if (filterBssid != null) {
      filteredMeasurements =
          measurements.where((m) => m.bssid == filterBssid).toList();
    }

    final samples = filteredMeasurements
        .map((m) => SpatialSample(m.x, m.y, m.rssi.toDouble()))
        .toList();

    final interpolator = IdwInterpolator(
      power: effectivePower,
      maxRadius: effectiveRadius,
    );
    final generator = HeatmapGenerator(interpolator: interpolator);

    final grid = generator.generateGrid(
      originX: originX,
      originY: originY,
      width: areaWidth,
      height: areaHeight,
      cellSize: effectiveCellSize,
      samples: samples,
    );

    final cols = (areaWidth / effectiveCellSize).ceil();
    final rows = (areaHeight / effectiveCellSize).ceil();

    return HeatmapLayer(
      id: _uuid.v4(),
      sessionId: sessionId,
      gridResolutionX: cols,
      gridResolutionY: rows,
      originX: originX,
      originY: originY,
      cellSizeMeters: effectiveCellSize,
      grid: grid,
      idwPower: effectivePower,
      idwRadius: effectiveRadius,
      generatedAt: DateTime.now(),
    );
  }
}
