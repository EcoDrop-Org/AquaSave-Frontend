/// Plan de servicio publicado por el backend (US40).
class ServicePlan {
  final String id;
  final String name;
  final double pricePen;

  /// Días de vigencia de un ciclo. 0 en el plan gratuito.
  final int validityDays;
  final int? maxPlants;
  final List<String> features;

  const ServicePlan({
    required this.id,
    required this.name,
    required this.pricePen,
    required this.validityDays,
    required this.features,
    this.maxPlants,
  });

  bool get isFree => pricePen == 0;
}

enum SubscriptionStatus {
  active,
  cancelled,
  expired;

  static SubscriptionStatus fromApi(String? value) => switch (value) {
    'cancelled' => SubscriptionStatus.cancelled,
    'expired' => SubscriptionStatus.expired,
    _ => SubscriptionStatus.active,
  };
}

/// Suscripción de la cuenta y el plan con el que se sirven las prestaciones.
class SubscriptionView {
  final String planId;
  final SubscriptionStatus status;
  final ServicePlan plan;
  final DateTime? renewsAt;

  /// La fila dice activa pero la vigencia ya pasó.
  final bool expired;

  const SubscriptionView({
    required this.planId,
    required this.status,
    required this.plan,
    this.renewsAt,
    this.expired = false,
  });
}
