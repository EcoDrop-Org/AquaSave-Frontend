import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/remote/plans_datasource.dart';
import '../../domain/entities/service_plan.dart';

class PlansState {
  final List<ServicePlan> plans;
  final SubscriptionView? subscription;
  final bool loading;
  final String? error;

  /// Plan cuya operación está en curso, para deshabilitar solo ese botón.
  final String? busyPlanId;

  const PlansState({
    this.plans = const [],
    this.subscription,
    this.loading = false,
    this.error,
    this.busyPlanId,
  });

  PlansState copyWith({
    List<ServicePlan>? plans,
    SubscriptionView? subscription,
    bool? loading,
    String? error,
    String? busyPlanId,
  }) => PlansState(
    plans: plans ?? this.plans,
    subscription: subscription ?? this.subscription,
    loading: loading ?? this.loading,
    error: error,
    busyPlanId: busyPlanId,
  );
}

class PlansCubit extends Cubit<PlansState> {
  final PlansDataSource remote;

  PlansCubit({required this.remote}) : super(const PlansState());

  Future<void> load() async {
    emit(state.copyWith(loading: true));
    try {
      final plans = await remote.fetchPlans();
      // La suscripción puede fallar sin sesión: el catálogo sigue sirviendo.
      final subscription = await remote.fetchSubscription().catchError(
        (_) => null,
      );
      if (isClosed) return;
      emit(PlansState(plans: plans, subscription: subscription));
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          loading: false,
          error: 'No se pudieron cargar los planes.',
        ),
      );
    }
  }

  Future<void> subscribe(String planId) async {
    emit(state.copyWith(busyPlanId: planId));
    try {
      final subscription = await remote.subscribe(planId);
      if (isClosed) return;
      emit(PlansState(plans: state.plans, subscription: subscription));
    } catch (err) {
      if (isClosed) return;
      emit(state.copyWith(error: _message(err)));
    }
  }

  Future<void> cancel() async {
    final planId = state.subscription?.planId;
    emit(state.copyWith(busyPlanId: planId));
    try {
      final subscription = await remote.cancel();
      if (isClosed) return;
      emit(PlansState(plans: state.plans, subscription: subscription));
    } catch (err) {
      if (isClosed) return;
      emit(state.copyWith(error: _message(err)));
    }
  }

  static String _message(Object error) {
    final text = error.toString().replaceFirst('ServerException: ', '');
    return text.isEmpty ? 'No se pudo actualizar tu suscripcion.' : text;
  }
}
