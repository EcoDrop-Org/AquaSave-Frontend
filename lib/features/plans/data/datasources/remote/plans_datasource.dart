import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/errors/exceptions.dart';
import '../../../domain/entities/service_plan.dart';

abstract class PlansDataSource {
  // GET /api/plans — catálogo público.
  Future<List<ServicePlan>> fetchPlans();

  // GET /api/plans/subscription
  Future<SubscriptionView?> fetchSubscription();

  // POST /api/plans/subscription
  Future<SubscriptionView?> subscribe(String planId);

  // DELETE /api/plans/subscription
  Future<SubscriptionView?> cancel();
}

class HttpPlansDataSource implements PlansDataSource {
  final http.Client client;

  const HttpPlansDataSource({required this.client});

  @override
  Future<List<ServicePlan>> fetchPlans() async {
    final response = await client.get(
      Uri.parse('${AppConstants.apiBaseUrl}/api/plans'),
      headers: const {'Accept': 'application/json'},
    );
    if (response.statusCode != 200) {
      throw const ServerException('No se pudieron cargar los planes');
    }

    final decoded = json.decode(response.body);
    if (decoded is! Map<String, dynamic>) return const [];
    final plans = decoded['plans'];
    if (plans is! List) return const [];

    return plans
        .whereType<Map<String, dynamic>>()
        .map(_toPlan)
        .nonNulls
        .toList();
  }

  @override
  Future<SubscriptionView?> fetchSubscription() =>
      _subscriptionRequest(() async => client.get(
            Uri.parse('${AppConstants.apiBaseUrl}/api/plans/subscription'),
            headers: await _headers(),
          ));

  @override
  Future<SubscriptionView?> subscribe(String planId) =>
      _subscriptionRequest(() async => client.post(
            Uri.parse('${AppConstants.apiBaseUrl}/api/plans/subscription'),
            headers: {
              ...await _headers(),
              'Content-Type': 'application/json',
            },
            body: json.encode({'planId': planId}),
          ));

  @override
  Future<SubscriptionView?> cancel() =>
      _subscriptionRequest(() async => client.delete(
            Uri.parse('${AppConstants.apiBaseUrl}/api/plans/subscription'),
            headers: await _headers(),
          ));

  Future<SubscriptionView?> _subscriptionRequest(
    Future<http.Response> Function() send,
  ) async {
    final response = await send();
    if (response.statusCode != 200) {
      throw ServerException(_errorMessage(response.body));
    }

    final decoded = json.decode(response.body);
    if (decoded is! Map<String, dynamic>) return null;

    final subscription = decoded['subscription'];
    final plan = decoded['plan'];
    if (subscription is! Map<String, dynamic> ||
        plan is! Map<String, dynamic>) {
      return null;
    }

    final parsedPlan = _toPlan(plan);
    if (parsedPlan == null) return null;

    return SubscriptionView(
      planId: '${subscription['planId'] ?? ''}',
      status: SubscriptionStatus.fromApi(decoded['status'] as String?),
      plan: parsedPlan,
      renewsAt: DateTime.tryParse('${subscription['renewsAt']}'),
      expired: decoded['expired'] == true,
    );
  }

  static ServicePlan? _toPlan(Map<String, dynamic> value) {
    final id = value['id'];
    if (id is! String || id.isEmpty) return null;

    final features = value['features'];
    return ServicePlan(
      id: id,
      name: '${value['name'] ?? id}',
      pricePen: value['pricePen'] is num
          ? (value['pricePen'] as num).toDouble()
          : 0,
      validityDays: value['validityDays'] is num
          ? (value['validityDays'] as num).toInt()
          : 0,
      maxPlants: value['maxPlants'] is num
          ? (value['maxPlants'] as num).toInt()
          : null,
      features: features is List ? features.map((f) => '$f').toList() : const [],
    );
  }

  static String _errorMessage(String body) {
    try {
      final decoded = json.decode(body);
      if (decoded is Map<String, dynamic>) {
        final message = decoded['message'];
        if (message is String && message.trim().isNotEmpty) return message;
      }
    } catch (_) {
      // Cuerpo no JSON: se usa el mensaje genérico.
    }
    return 'No se pudo actualizar tu suscripcion';
  }

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AppConstants.authTokenKey);
    if (token == null || token.isEmpty) {
      throw const ServerException('No hay una sesion activa');
    }
    return {'Accept': 'application/json', 'Authorization': 'Bearer $token'};
  }
}
