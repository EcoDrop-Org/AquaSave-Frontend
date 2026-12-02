import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/remote/alerts_datasource.dart';
import '../../domain/entities/alert.dart';

class AlertsState {
  final List<Alert> alerts;
  final AlertSummary summary;
  final bool loading;
  final String? error;

  /// Solo las abiertas, o todas con su historial.
  final bool onlyOpen;

  const AlertsState({
    this.alerts = const [],
    this.summary = const AlertSummary(),
    this.loading = false,
    this.error,
    this.onlyOpen = true,
  });

  AlertsState copyWith({
    List<Alert>? alerts,
    AlertSummary? summary,
    bool? loading,
    String? error,
    bool? onlyOpen,
  }) => AlertsState(
    alerts: alerts ?? this.alerts,
    summary: summary ?? this.summary,
    loading: loading ?? this.loading,
    // error se limpia a propósito en cada recarga.
    error: error,
    onlyOpen: onlyOpen ?? this.onlyOpen,
  );
}

class AlertsCubit extends Cubit<AlertsState> {
  final AlertsDataSource remote;

  AlertsCubit({required this.remote}) : super(const AlertsState());

  Future<void> load({bool? onlyOpen}) async {
    final filter = onlyOpen ?? state.onlyOpen;
    emit(state.copyWith(loading: true, onlyOpen: filter));

    try {
      final page = await remote.fetch(onlyOpen: filter);
      if (isClosed) return;
      emit(
        AlertsState(
          alerts: page.alerts,
          summary: page.summary,
          onlyOpen: filter,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          loading: false,
          error: 'No se pudieron cargar tus alertas.',
        ),
      );
    }
  }

  Future<void> resolve(String alertId) async {
    // Se quita de la lista al instante: esperar la respuesta haría sentir
    // la app trabada en una acción que casi nunca falla.
    final previous = state.alerts;
    emit(
      state.copyWith(alerts: previous.where((a) => a.id != alertId).toList()),
    );

    try {
      await remote.resolve(alertId);
      await load();
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          alerts: previous,
          error: 'No se pudo marcar la alerta como atendida.',
        ),
      );
    }
  }
}
