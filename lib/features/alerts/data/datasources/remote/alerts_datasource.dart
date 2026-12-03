import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/errors/exceptions.dart';
import '../../../domain/entities/alert.dart';

class AlertsPage {
  final List<Alert> alerts;
  final AlertSummary summary;

  const AlertsPage({required this.alerts, required this.summary});
}

abstract class AlertsDataSource {
  // GET /api/alerts
  Future<AlertsPage> fetch({bool onlyOpen = false});

  // POST /api/alerts/{id}/resolve
  Future<void> resolve(String alertId);
}

class HttpAlertsDataSource implements AlertsDataSource {
  final http.Client client;

  const HttpAlertsDataSource({required this.client});

  @override
  Future<AlertsPage> fetch({bool onlyOpen = false}) async {
    final response = await client.get(
      Uri.parse(
        '${AppConstants.apiBaseUrl}/api/alerts',
      ).replace(queryParameters: {'limit': '50', if (onlyOpen) 'open': 'true'}),
      headers: await _headers(),
    );

    if (response.statusCode != 200) {
      throw const ServerException('No se pudieron cargar las alertas');
    }

    final decoded = json.decode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return const AlertsPage(alerts: [], summary: AlertSummary());
    }

    final rawAlerts = decoded['alerts'];
    final rawSummary = decoded['summary'];

    return AlertsPage(
      alerts: rawAlerts is List
          ? rawAlerts
                .whereType<Map<String, dynamic>>()
                .map(_toAlert)
                .nonNulls
                .toList()
          : const [],
      summary: rawSummary is Map<String, dynamic>
          ? AlertSummary(
              total: _int(rawSummary['total']),
              open: _int(rawSummary['open']),
              critical: _int(rawSummary['critical']),
            )
          : const AlertSummary(),
    );
  }

  @override
  Future<void> resolve(String alertId) async {
    final response = await client.post(
      Uri.parse('${AppConstants.apiBaseUrl}/api/alerts/$alertId/resolve'),
      headers: await _headers(),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      throw const ServerException('No se pudo marcar la alerta como atendida');
    }
  }

  static Alert? _toAlert(Map<String, dynamic> value) {
    final id = value['id'];
    final createdAt = DateTime.tryParse('${value['createdAt']}');
    if (id is! String || id.isEmpty || createdAt == null) return null;

    return Alert(
      id: id,
      deviceId: '${value['deviceId'] ?? ''}',
      type: AlertType.fromApi(value['type'] as String?),
      severity: AlertSeverity.fromApi(value['severity'] as String?),
      message: '${value['message'] ?? ''}',
      guidance: _text(value['guidance']),
      triggeredValue: _double(value['triggeredValue']),
      thresholdValue: _double(value['thresholdValue']),
      createdAt: createdAt,
      resolvedAt: DateTime.tryParse('${value['resolvedAt']}'),
    );
  }

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.authTokenKey);
    if (token == null || token.isEmpty) {
      throw const ServerException('No hay una sesion activa');
    }
    return {'Accept': 'application/json', 'Authorization': 'Bearer $token'};
  }

  static int _int(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;

  static double? _double(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value');

  static String? _text(Object? value) {
    final text = value is String ? value.trim() : '';
    return text.isEmpty ? null : text;
  }
}
