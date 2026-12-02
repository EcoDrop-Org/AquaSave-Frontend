/// Tipo de alerta generada por el backend a partir de una lectura.
enum AlertType {
  lowMoisture,
  highMoisture,
  hotTemperature,
  coldTemperature,
  sensorError,
  skippedIrrigation,
  unknown;

  static AlertType fromApi(String? value) => switch (value) {
    'low-moisture' => AlertType.lowMoisture,
    'high-moisture' => AlertType.highMoisture,
    'hot-temperature' => AlertType.hotTemperature,
    'cold-temperature' => AlertType.coldTemperature,
    'sensor-error' => AlertType.sensorError,
    'skipped-irrigation' => AlertType.skippedIrrigation,
    _ => AlertType.unknown,
  };
}

enum AlertSeverity {
  info,
  warning,
  critical;

  static AlertSeverity fromApi(String? value) => switch (value) {
    'critical' => AlertSeverity.critical,
    'info' => AlertSeverity.info,
    _ => AlertSeverity.warning,
  };
}

/// Aviso sobre una planta (US20, US21, US22).
class Alert {
  final String id;
  final String deviceId;
  final AlertType type;
  final AlertSeverity severity;
  final String message;

  /// Qué revisar. El backend la redacta para no repetir la regla aquí.
  final String? guidance;
  final double? triggeredValue;
  final double? thresholdValue;
  final DateTime createdAt;

  /// Con valor, la condición ya se normalizó.
  final DateTime? resolvedAt;

  const Alert({
    required this.id,
    required this.deviceId,
    required this.type,
    required this.severity,
    required this.message,
    required this.createdAt,
    this.guidance,
    this.triggeredValue,
    this.thresholdValue,
    this.resolvedAt,
  });

  bool get isOpen => resolvedAt == null;
}

/// Contadores para el dashboard (US29).
class AlertSummary {
  final int total;
  final int open;
  final int critical;

  const AlertSummary({this.total = 0, this.open = 0, this.critical = 0});
}
