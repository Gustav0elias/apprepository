/// Utility for matrix operations needed by calibration and homography.
/// Matrices are stored as flat List<double> in row-major order.
class MatrixUtils {
  MatrixUtils._();

  /// Create identity matrix of given size.
  static List<double> identity(int n) {
    final m = List<double>.filled(n * n, 0);
    for (int i = 0; i < n; i++) {
      m[i * n + i] = 1;
    }
    return m;
  }

  /// Multiply two matrices: A(rowsA x colsA) * B(colsA x colsB).
  static List<double> multiply(
    List<double> a, int rowsA, int colsA,
    List<double> b, int colsB,
  ) {
    final result = List<double>.filled(rowsA * colsB, 0);
    for (int i = 0; i < rowsA; i++) {
      for (int j = 0; j < colsB; j++) {
        double sum = 0;
        for (int k = 0; k < colsA; k++) {
          sum += a[i * colsA + k] * b[k * colsB + j];
        }
        result[i * colsB + j] = sum;
      }
    }
    return result;
  }

  /// Transpose matrix (rows x cols) -> (cols x rows).
  static List<double> transpose(List<double> m, int rows, int cols) {
    final result = List<double>.filled(rows * cols, 0);
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < cols; j++) {
        result[j * rows + i] = m[i * cols + j];
      }
    }
    return result;
  }

  /// Solve linear system Ax = b using Gaussian elimination with partial pivoting.
  /// A is n x n, b is n x 1. Returns x (n x 1) or null if singular.
  static List<double>? solveLinearSystem(List<double> a, List<double> b, int n) {
    // Build augmented matrix [A|b]
    final aug = List<double>.filled(n * (n + 1), 0);
    for (int i = 0; i < n; i++) {
      for (int j = 0; j < n; j++) {
        aug[i * (n + 1) + j] = a[i * n + j];
      }
      aug[i * (n + 1) + n] = b[i];
    }

    // Forward elimination with partial pivoting
    for (int col = 0; col < n; col++) {
      // Find pivot
      int maxRow = col;
      double maxVal = aug[col * (n + 1) + col].abs();
      for (int row = col + 1; row < n; row++) {
        final val = aug[row * (n + 1) + col].abs();
        if (val > maxVal) {
          maxVal = val;
          maxRow = row;
        }
      }

      if (maxVal < 1e-12) return null; // Singular

      // Swap rows
      if (maxRow != col) {
        for (int j = 0; j <= n; j++) {
          final temp = aug[col * (n + 1) + j];
          aug[col * (n + 1) + j] = aug[maxRow * (n + 1) + j];
          aug[maxRow * (n + 1) + j] = temp;
        }
      }

      // Eliminate below
      final pivot = aug[col * (n + 1) + col];
      for (int row = col + 1; row < n; row++) {
        final factor = aug[row * (n + 1) + col] / pivot;
        for (int j = col; j <= n; j++) {
          aug[row * (n + 1) + j] -= factor * aug[col * (n + 1) + j];
        }
      }
    }

    // Back substitution
    final x = List<double>.filled(n, 0);
    for (int i = n - 1; i >= 0; i--) {
      double sum = aug[i * (n + 1) + n];
      for (int j = i + 1; j < n; j++) {
        sum -= aug[i * (n + 1) + j] * x[j];
      }
      x[i] = sum / aug[i * (n + 1) + i];
    }

    return x;
  }

  /// Solve least squares: minimize ||Ax - b||^2 via normal equations A^T A x = A^T b.
  /// A is m x n (m >= n), b is m x 1. Returns x (n x 1) or null.
  static List<double>? solveLeastSquares(
      List<double> a, List<double> b, int m, int n) {
    final at = transpose(a, m, n);
    final ata = multiply(at, n, m, a, n);
    final atb = multiply(at, n, m, b, 1);
    return solveLinearSystem(ata, atb, n);
  }

  /// Compute 3x3 matrix inverse. Returns null if singular.
  static List<double>? inverse3x3(List<double> m) {
    final a = m[0], b = m[1], c = m[2];
    final d = m[3], e = m[4], f = m[5];
    final g = m[6], h = m[7], i = m[8];

    final det = a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g);
    if (det.abs() < 1e-12) return null;

    final invDet = 1.0 / det;
    return [
      (e * i - f * h) * invDet,
      (c * h - b * i) * invDet,
      (b * f - c * e) * invDet,
      (f * g - d * i) * invDet,
      (a * i - c * g) * invDet,
      (c * d - a * f) * invDet,
      (d * h - e * g) * invDet,
      (b * g - a * h) * invDet,
      (a * e - b * d) * invDet,
    ];
  }

  /// Apply 3x3 homogeneous transform to a 2D point.
  static (double, double) transformPoint(List<double> h, double x, double y) {
    final w = h[6] * x + h[7] * y + h[8];
    if (w.abs() < 1e-12) return (x, y);
    return (
      (h[0] * x + h[1] * y + h[2]) / w,
      (h[3] * x + h[4] * y + h[5]) / w,
    );
  }
}
