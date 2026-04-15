class AppException implements Exception {
  final String message;
  final String? code;
  final dynamic details;

  const AppException(this.message, {this.code, this.details});

  @override
  String toString() => 'AppException($code): $message';
}

class CalibrationException extends AppException {
  const CalibrationException(super.message, {super.code, super.details});
}

class InsufficientPointsException extends CalibrationException {
  final int required;
  final int provided;

  InsufficientPointsException({required this.required, required this.provided})
      : super(
          'Insufficient calibration points: $provided provided, $required required',
          code: 'INSUFFICIENT_POINTS',
        );
}

class SingularMatrixException extends CalibrationException {
  const SingularMatrixException()
      : super('Matrix is singular - points may be collinear',
            code: 'SINGULAR_MATRIX');
}

class PersistenceException extends AppException {
  const PersistenceException(super.message, {super.code, super.details});
}

class WifiScanException extends AppException {
  const WifiScanException(super.message, {super.code, super.details});
}

class ExportException extends AppException {
  const ExportException(super.message, {super.code, super.details});
}

class PlatformNotSupportedException extends AppException {
  const PlatformNotSupportedException(String feature)
      : super('$feature is not supported on this platform',
            code: 'PLATFORM_NOT_SUPPORTED');
}
