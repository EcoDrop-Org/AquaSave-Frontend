import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/alert.dart';
import '../cubit/alerts_cubit.dart';
import '../widgets/alert_card.dart';

/// Alertas recientes de la cuenta (US29).
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AlertsCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return BlocBuilder<AlertsCubit, AlertsState>(
      builder: (context, state) {
        return RefreshIndicator(
          onRefresh: () => context.read<AlertsCubit>().load(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Alertas', style: tt.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Avisos sobre la humedad, la temperatura y los riegos de tus '
                'plantas.',
                style: tt.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              _SummaryRow(summary: state.summary),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Sin atender')),
                  ButtonSegment(value: false, label: Text('Todas')),
                ],
                selected: {state.onlyOpen},
                onSelectionChanged: (selection) =>
                    context.read<AlertsCubit>().load(
                      onlyOpen: selection.first,
                    ),
              ),
              const SizedBox(height: 16),
              if (state.loading && state.alerts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.error != null)
                _Message(
                  icon: Icons.cloud_off_rounded,
                  text: state.error!,
                )
              else if (state.alerts.isEmpty)
                _Message(
                  icon: Icons.verified_rounded,
                  text: state.onlyOpen
                      ? 'Sin alertas pendientes. Tus plantas están bien.'
                      : 'Todavía no hay alertas registradas.',
                )
              else
                ...state.alerts.map(
                  (alert) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AlertCard(
                      alert: alert,
                      onResolve: alert.isOpen
                          ? () =>
                                context.read<AlertsCubit>().resolve(alert.id)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final AlertSummary summary;

  const _SummaryRow({required this.summary});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: 'Sin atender',
            value: summary.open,
            color: cs.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryTile(
            label: 'Críticas',
            value: summary.critical,
            color: cs.error,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryTile(
            label: 'Registradas',
            value: summary.total,
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: tt.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Message({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 48, color: cs.primary.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
