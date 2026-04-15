import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';

enum SignalQuality { excellent, good, fair, weak, veryWeak, none }

SignalQuality classifySignal(int rssi) {
  if (rssi >= AppConstants.signalExcellent) return SignalQuality.excellent;
  if (rssi >= AppConstants.signalGood) return SignalQuality.good;
  if (rssi >= AppConstants.signalFair) return SignalQuality.fair;
  if (rssi >= AppConstants.signalWeak) return SignalQuality.weak;
  return SignalQuality.veryWeak;
}

String signalQualityLabel(SignalQuality quality) {
  switch (quality) {
    case SignalQuality.excellent:
      return 'Excelente';
    case SignalQuality.good:
      return 'Boa';
    case SignalQuality.fair:
      return 'Regular';
    case SignalQuality.weak:
      return 'Fraca';
    case SignalQuality.veryWeak:
      return 'Muito Fraca';
    case SignalQuality.none:
      return 'Sem Sinal';
  }
}

Color signalQualityColor(SignalQuality quality) {
  switch (quality) {
    case SignalQuality.excellent:
      return const Color(0xFF4CAF50);
    case SignalQuality.good:
      return const Color(0xFF8BC34A);
    case SignalQuality.fair:
      return const Color(0xFFFFC107);
    case SignalQuality.weak:
      return const Color(0xFFFF9800);
    case SignalQuality.veryWeak:
      return const Color(0xFFF44336);
    case SignalQuality.none:
      return const Color(0xFF9E9E9E);
  }
}

double rssiToNormalized(int rssi, {int min = -100, int max = -30}) {
  return ((rssi - min) / (max - min)).clamp(0.0, 1.0);
}
