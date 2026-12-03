import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/service_plan.dart';
import '../cubit/plans_cubit.dart';

/// Comparar planes y gestionar la suscripción (US40, US41).
class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  @override
  void initState() {
    super.initState();
    context.read<PlansCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return BlocConsumer<PlansCubit, PlansState>(
      listener: (context, state) {
        if (state.error != null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.error!)));
        }
      },
      builder: (context, state) {
        if (state.loading && state.plans.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final current = state.subscription;

        return RefreshIndicator(
          onRefresh: () => context.read<PlansCubit>().load(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Planes', style: tt.headlineSmall),
              const SizedBox(height: 4),
              Text(
                'Elige las prestaciones que quieras. Tu nivel de experiencia '
                'no cambia tu plan.',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              if (current != null) _CurrentCard(subscription: current),
              const SizedBox(height: 16),
              ...state.plans.map(
                (plan) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _PlanCard(
                    plan: plan,
                    isCurrent: current?.plan.id == plan.id,
                    busy: state.busyPlanId == plan.id,
                    onSubscribe: plan.isFree || current?.plan.id == plan.id
                        ? null
                        : () => context.read<PlansCubit>().subscribe(plan.id),
                  ),
                ),
              ),
              if (current != null && !current.plan.isFree)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton.icon(
                    onPressed: state.busyPlanId != null
                        ? null
                        : () => _confirmCancel(context),
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancelar mi suscripción'),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Cancelar solo cambia las prestaciones: tus plantas, umbrales '
                'y el control del riego siguen funcionando igual.',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final cubit = context.read<PlansCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('¿Cancelar la suscripción?'),
        content: const Text(
          'Volverás al plan Gratuito. Conservas tus plantas, su historial y '
          'el control del riego.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Mantener'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancelar plan'),
          ),
        ],
      ),
    );

    if (confirmed == true) await cubit.cancel();
  }
}

class _CurrentCard extends StatelessWidget {
  final SubscriptionView subscription;

  const _CurrentCard({required this.subscription});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final label = switch (subscription.status) {
      SubscriptionStatus.active => 'Activo',
      SubscriptionStatus.cancelled => 'Cancelado',
      SubscriptionStatus.expired => 'Vencido',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(Icons.workspace_premium_rounded, color: cs.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tu plan: ${subscription.plan.name}',
                  style: tt.titleMedium,
                ),
                Text(
                  subscription.renewsAt != null
                      ? '$label · vigente hasta '
                            '${_date(subscription.renewsAt!)}'
                      : label,
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/'
      '${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _PlanCard extends StatelessWidget {
  final ServicePlan plan;
  final bool isCurrent;
  final bool busy;
  final VoidCallback? onSubscribe;

  const _PlanCard({
    required this.plan,
    required this.isCurrent,
    required this.busy,
    this.onSubscribe,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCurrent
              ? cs.primary
              : cs.outlineVariant.withValues(alpha: 0.6),
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(plan.name, style: tt.titleLarge)),
              Text(
                plan.isFree
                    ? 'Gratis'
                    : 'S/ ${plan.pricePen.toStringAsFixed(0)}',
                style: tt.titleLarge?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (!plan.isFree)
                Text(
                  ' /mes',
                  style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
            ],
          ),
          if (plan.validityDays > 0)
            Text(
              'Vigencia de ${plan.validityDays} días por ciclo',
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          const SizedBox(height: 12),
          ...plan.features.map(
            (feature) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check_rounded, size: 16, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature, style: tt.bodyMedium)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: isCurrent
                ? OutlinedButton(
                    onPressed: null,
                    child: const Text('Tu plan actual'),
                  )
                : FilledButton(
                    onPressed: busy ? null : onSubscribe,
                    child: busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            plan.isFree ? 'Incluido' : 'Elegir ${plan.name}',
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
