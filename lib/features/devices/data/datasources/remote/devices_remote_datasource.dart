import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/errors/exceptions.dart';
import '../../../domain/entities/device.dart';
import '../../models/device_model.dart';

abstract class DevicesRemoteDataSource {
  // GET /api/devices
  Future<List<DeviceModel>> getDevices();

  // POST /api/devices
  Future<DeviceModel> addDevice({
    required String name,
    required String location,
    required int plantCount,
    double? latitude,
    double? longitude,
    String? description,
    String? speciesId,
  });

  // PATCH /api/devices/{deviceId}
  Future<DeviceModel> updateDevice({
    required String deviceId,
    required String name,
    required String location,
    required int plantCount,
    double? latitude,
    double? longitude,
    String? description,
    String? speciesId,
  });

  // PATCH /api/devices/{deviceId} — solo la exposicion a la lluvia (US19).
  // Va aparte de updateDevice porque es el unico campo que se edita desde
  // Configuracion, sin tocar nombre, ubicacion ni especie.
  Future<bool> setRainExposed(String deviceId, bool rainExposed);

  // DELETE /api/devices/{deviceId}
  Future<void> deleteDevice(String deviceId);

  // POST /api/devices/{deviceId}/pause | /resume — pausa/reactiva el riego
  // del dispositivo de forma remota.
  Future<DeviceModel> setDevicePaused(String deviceId, bool paused);
}

class DevicesRemoteDataSourceImpl implements DevicesRemoteDataSource {
  final http.Client client;

  DevicesRemoteDataSourceImpl({http.Client? client})
    : client = client ?? http.Client();

  @override
  Future<List<DeviceModel>> getDevices() async {
    final response = await _send(
      client.get(_uri('/api/devices'), headers: await _authHeaders()),
    );

    final body = _decodeBody(response.body);
    if (response.statusCode != 200) {
      throw ServerException(
        _errorMessage(body, 'No se pudieron cargar dispositivos'),
      );
    }

    final devices = body['devices'] as List<dynamic>? ?? const [];
    return devices
        .whereType<Map<String, dynamic>>()
        .map(_deviceFromApi)
        .toList();
  }

  @override
  Future<DeviceModel> addDevice({
    required String name,
    required String location,
    required int plantCount,
    double? latitude,
    double? longitude,
    String? description,
    String? speciesId,
  }) async {
    final response = await _send(
      client.post(
        _uri('/api/devices'),
        headers: await _authHeaders(json: true),
        body: json.encode(
          _devicePayload(
            name: name,
            location: location,
            plantCount: plantCount,
            latitude: latitude,
            longitude: longitude,
            description: description,
            speciesId: speciesId,
          ),
        ),
      ),
    );

    final body = _decodeBody(response.body);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw ServerException(
        _errorMessage(body, 'No se pudo registrar el dispositivo'),
      );
    }
    return _deviceFromBody(body);
  }

  @override
  Future<bool> setRainExposed(String deviceId, bool rainExposed) async {
    final response = await _send(
      client.patch(
        _uri('/api/devices/$deviceId'),
        headers: await _authHeaders(json: true),
        body: json.encode({'rainExposed': rainExposed}),
      ),
    );

    final body = _decodeBody(response.body);
    if (response.statusCode != 200) {
      throw ServerException(
        _errorMessage(body, 'No se pudo guardar la exposicion a la lluvia'),
      );
    }

    final device = body['device'];
    if (device is Map<String, dynamic> && device['rainExposed'] is bool) {
      return device['rainExposed'] as bool;
    }
    return rainExposed;
  }

  @override
  Future<DeviceModel> updateDevice({
    required String deviceId,
    required String name,
    required String location,
    required int plantCount,
    double? latitude,
    double? longitude,
    String? description,
    String? speciesId,
  }) async {
    final response = await _send(
      client.patch(
        _uri('/api/devices/$deviceId'),
        headers: await _authHeaders(json: true),
        body: json.encode(
          _devicePayload(
            name: name,
            location: location,
            plantCount: plantCount,
            latitude: latitude,
            longitude: longitude,
            description: description,
            speciesId: speciesId,
            nullableCropType: true,
          ),
        ),
      ),
    );

    final body = _decodeBody(response.body);
    if (response.statusCode != 200) {
      throw ServerException(
        _errorMessage(body, 'No se pudo actualizar el dispositivo'),
      );
    }
    return _deviceFromBody(body);
  }

  @override
  Future<void> deleteDevice(String deviceId) async {
    final response = await _send(
      client.delete(
        _uri('/api/devices/$deviceId'),
        headers: await _authHeaders(),
      ),
    );

    if (response.statusCode != 204 && response.statusCode != 200) {
      final body = response.body.isEmpty
          ? const <String, dynamic>{}
          : _decodeBody(response.body);
      throw ServerException(
        _errorMessage(body, 'No se pudo eliminar el dispositivo'),
      );
    }
  }

  @override
  Future<DeviceModel> setDevicePaused(String deviceId, bool paused) async {
    final action = paused ? 'pause' : 'resume';
    final response = await _send(
      client.post(
        _uri('/api/devices/$deviceId/$action'),
        headers: await _authHeaders(),
      ),
    );

    final body = _decodeBody(response.body);
    if (response.statusCode != 200) {
      throw ServerException(
        _errorMessage(body, 'No se pudo cambiar el estado del dispositivo'),
      );
    }
    return _deviceFromBody(body);
  }

  Map<String, dynamic> _devicePayload({
    required String name,
    required String location,
    required int plantCount,
    double? latitude,
    double? longitude,
    String? description,
    String? speciesId,
    bool nullableCropType = false,
  }) {
    final note = description?.trim() ?? '';
    final cropType = note.length >= 2 ? note : null;
    return {
      'name': name,
      'location': {
        'label': location,
        if (latitude != null && longitude != null) ...{
          'latitude': latitude,
          'longitude': longitude,
        },
      },
      // Una planta por dispositivo de riego.
      'plantCount': plantCount,
      // En PATCH se permite null para borrar; en POST se omite.
      if (cropType != null || nullableCropType) 'cropType': cropType,
      'speciesId': ?speciesId,
    };
  }

  DeviceModel _deviceFromBody(Map<String, dynamic> body) {
    final device = body['device'] as Map<String, dynamic>?;
    if (device == null) {
      throw const ServerException('Respuesta de dispositivos invalida');
    }
    return _deviceFromApi(device);
  }

  // Aplica un timeout a cualquier peticion HTTP y traduce fallos de red o de
  // servidor lento a un ServerException con mensaje claro. El backend en
  // Render free puede tardar en "despertar"; sin timeout las llamadas se
  // colgarian indefinidamente (spinner infinito al crear/editar dispositivos).
  Future<http.Response> _send(Future<http.Response> request) async {
    try {
      return await request.timeout(const Duration(seconds: 25));
    } on TimeoutException {
      throw const ServerException(
        'El servidor tardo demasiado en responder. Puede estar iniciando; '
        'intenta de nuevo en unos segundos.',
      );
    } on ServerException {
      rethrow;
    } catch (_) {
      throw const ServerException(
        'No se pudo conectar con el servidor. Revisa tu conexion a internet.',
      );
    }
  }

  Uri _uri(String path) => Uri.parse('${AppConstants.apiBaseUrl}$path');

  Future<Map<String, String>> _authHeaders({bool json = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.authTokenKey);
    if (token == null || token.isEmpty) {
      throw const ServerException('No hay una sesion activa');
    }

    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Map<String, dynamic> _decodeBody(String responseBody) {
    final decoded = json.decode(responseBody);
    if (decoded is! Map<String, dynamic>) {
      throw const ServerException('Respuesta de dispositivos invalida');
    }
    return decoded;
  }

  DeviceModel _deviceFromApi(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>? ?? const {};
    final telemetry =
        json['lastTelemetry'] as Map<String, dynamic>? ?? const {};
    final soilMoisture = (telemetry['soilMoisturePct'] as num?)?.round() ?? 0;

    return DeviceModel(
      id: json['id'] as String,
      name: json['name'] as String? ?? 'Dispositivo',
      location: location['label'] as String? ?? 'Sin ubicacion',
      status: json['status'] == 'online'
          ? DeviceStatus.online
          : DeviceStatus.offline,
      temperatureC: (telemetry['temperatureC'] as num?)?.toDouble() ?? 0,
      humidityPct: soilMoisture,
      batteryPct: (telemetry['batteryPct'] as num?)?.round() ?? 0,
      plantCount: (json['plantCount'] as num?)?.toInt() ?? 0,
      weather: 'Sin datos',
      avgHumidityPct: soilMoisture,
      latitude: (location['latitude'] as num?)?.toDouble(),
      longitude: (location['longitude'] as num?)?.toDouble(),
      description: json['cropType'] as String?,
      speciesId: json['speciesId'] as String?,
      // El backend lo calcula; sin el campo se infiere de la telemetria.
      hasIrrigationDevice:
          json['hasIrrigationDevice'] as bool? ?? telemetry.isNotEmpty,
      isActive: json['isActive'] as bool? ?? true,
      rainExposed: json['rainExposed'] as bool? ?? false,
    );
  }

  String _errorMessage(Map<String, dynamic> body, String fallback) {
    final message = body['message'];
    return message is String && message.isNotEmpty ? message : fallback;
  }
}
