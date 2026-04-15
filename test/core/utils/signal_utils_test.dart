import 'package:flutter_test/flutter_test.dart';
import 'package:wifi_survey_app/core/utils/signal_utils.dart';

void main() {
  group('classifySignal', () {
    test('returns excellent for RSSI >= -50', () {
      expect(classifySignal(-30), SignalQuality.excellent);
      expect(classifySignal(-50), SignalQuality.excellent);
    });

    test('returns good for RSSI >= -60', () {
      expect(classifySignal(-51), SignalQuality.good);
      expect(classifySignal(-60), SignalQuality.good);
    });

    test('returns fair for RSSI >= -70', () {
      expect(classifySignal(-61), SignalQuality.fair);
      expect(classifySignal(-70), SignalQuality.fair);
    });

    test('returns weak for RSSI >= -80', () {
      expect(classifySignal(-71), SignalQuality.weak);
      expect(classifySignal(-80), SignalQuality.weak);
    });

    test('returns veryWeak for RSSI < -80', () {
      expect(classifySignal(-81), SignalQuality.veryWeak);
      expect(classifySignal(-100), SignalQuality.veryWeak);
    });
  });

  group('signalQualityLabel', () {
    test('returns correct Portuguese labels', () {
      expect(signalQualityLabel(SignalQuality.excellent), 'Excelente');
      expect(signalQualityLabel(SignalQuality.good), 'Boa');
      expect(signalQualityLabel(SignalQuality.fair), 'Regular');
      expect(signalQualityLabel(SignalQuality.weak), 'Fraca');
      expect(signalQualityLabel(SignalQuality.veryWeak), 'Muito Fraca');
      expect(signalQualityLabel(SignalQuality.none), 'Sem Sinal');
    });
  });

  group('rssiToNormalized', () {
    test('returns 0 for minimum RSSI', () {
      expect(rssiToNormalized(-100), closeTo(0.0, 0.001));
    });

    test('returns 1 for maximum RSSI', () {
      expect(rssiToNormalized(-30), closeTo(1.0, 0.001));
    });

    test('returns 0.5 for midpoint RSSI', () {
      expect(rssiToNormalized(-65), closeTo(0.5, 0.001));
    });

    test('clamps values below min', () {
      expect(rssiToNormalized(-120), equals(0.0));
    });

    test('clamps values above max', () {
      expect(rssiToNormalized(-10), equals(1.0));
    });

    test('works with custom min/max', () {
      expect(rssiToNormalized(-50, min: -90, max: -30), closeTo(0.667, 0.01));
    });
  });
}
