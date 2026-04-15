/// Wall types for the manual editor.
enum ManualWallType {
  common,
  partition,
  futureExpansion,
}

/// Extension to get display labels.
extension ManualWallTypeLabel on ManualWallType {
  String get label {
    switch (this) {
      case ManualWallType.common:
        return 'Parede comum';
      case ManualWallType.partition:
        return 'Divisória';
      case ManualWallType.futureExpansion:
        return 'Expansão futura';
    }
  }
}
