import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth/presentation/bloc/user_segment_context.dart';
import '../../../devices/data/datasources/remote/irrigation_remote_datasource.dart';
import '../../domain/entities/plant_recommendation.dart';
import '../cubit/recommendation_cubit.dart';

/// Recomendación de riego de la planta, calculada por el backend.
///
/// Sustituye al cálculo que hacía la app sobre el clima: el backend combina
/// humedad del suelo, los umbrales de la especie y el pronóstico. Al experto
/// se le muestra además el motivo con los datos concretos.
class PlantRecommendationCard extends StatefulWidget {
  const PlantRecommendationCard({super.key});

  @override
  State<PlantRecommendationCard> createState() =>
      _PlantRecommendationCardState();
}

class _PlantRecommendationCardState extends State<PlantRecommendationCard> {
  final IrrigationRemoteDataSourceImpl? _remote = AppConstants.useMockData
      ? null
      : IrrigationRemoteDataSourceImpl();

  bool _deciding = false;

  /// Lo que el usuario decidió en esta sesión, para dejar de ofrecer los
  /// botones sin esperar a que el backend recalcule la recomendación.
  bool? _accepted;

  /// US35: registra la decisión. Aceptar un nivel 'act' también abre el riego
  /// en el backend, así que el aviso lo refleja.
  Future<void> _decide(PlantRecommendation recommendation, bool accepted) async {
    final remote = _remote;
    if (remote == null) {
      setState(() => _accepted = accepted);
      return;
    }

    setState(() => _deciding = true);
    final advice = recommendation.irrigation;

    try {
      await remote.decideRecommendation(
        recommendation.deviceId,
        accepted: accepted,
        recommendedLevel: advice.level.name,
        recommendationReason: advice.reason.isEmpty ? null : advice.reason,
      );
      if (!mounted) return;
      setState(() {
        _deciding = false;
        _accepted = accepted;
      });

      final watered = accepted && advice.level == RecommendationLevel.act;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            watered
                ? 'Listo, se inicio el riego de tu planta.'
                : accepted
                ? 'Anotado. Gracias por confirmar.'
                : 'No te volveremos a sugerir esto por unas horas.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _deciding = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo registrar tu decision.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RecommendationCubit, RecommendationState>(
      builder: (context, state) {
        // Si falla no se muestra nada: la tarjeta de clima ya cubre el caso.
        if (state is! RecommendationLoaded) return const SizedBox.shrink();

        final advice = state.recommendation.irrigation;
        final tt = Theme.of(context).textTheme;
        final cs = Theme.of(context).colorScheme;
        final (icon, color) = _visualsFor(advice.level);

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(AppDimensions.radiusCard),
            border: Border.all(color: color.withValues(alpha: 0.32)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            advice.title,
                            style: tt.titleSmall?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (advice.source == AdviceSource.ai)
                          _AiBadge(color: color),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      advice.body,
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurface.withValues(alpha: 0.78),
                        height: 1.35,
                      ),
                    ),
                    // El experto quiere ver de dónde sale la conclusión.
                    if (context.isExpertUser && advice.reason.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        advice.reason,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                    // US35: aceptar o descartar. En nivel 'ok' no hay nada
                    // que decidir, así que no se ofrecen los botones.
                    if (advice.level != RecommendationLevel.ok) ...[
                      const SizedBox(height: 12),
                      if (_accepted != null)
                        Row(
                          children: [
                            Icon(
                              _accepted!
                                  ? Icons.check_circle_rounded
                                  : Icons.do_not_disturb_on_rounded,
                              size: 16,
                              color: cs.onSurface.withValues(alpha: 0.55),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _accepted!
                                  ? 'Aceptaste esta recomendacion'
                                  : 'Descartaste esta recomendacion',
                              style: tt.labelSmall?.copyWith(
                                color: cs.onSurface.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            FilledButton.icon(
                              onPressed: _deciding
                                  ? null
                                  : () => _decide(state.recommendation, true),
                              icon: _deciding
                                  ? const SizedBox(
                                      height: 14,
                                      width: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.check_rounded, size: 18),
                              label: Text(
                                advice.level == RecommendationLevel.act
                                    ? 'Regar ahora'
                                    : 'De acuerdo',
                              ),
                            ),
                            TextButton(
                              onPressed: _deciding
                                  ? null
                                  : () => _decide(state.recommendation, false),
                              child: const Text('Ahora no'),
                            ),
                          ],
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  (IconData, Color) _visualsFor(RecommendationLevel level) {
    return switch (level) {
      RecommendationLevel.act => (
        Icons.priority_high_rounded,
        AppColors.earth,
      ),
      RecommendationLevel.watch => (Icons.schedule_rounded, AppColors.sky),
      RecommendationLevel.ok => (
        Icons.check_circle_outline_rounded,
        AppColors.leaf,
      ),
    };
  }
}

/// Marca que el texto lo redactó la IA (la decisión siempre es del backend).
class _AiBadge extends StatelessWidget {
  final Color color;

  const _AiBadge({required this.color});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            'IA',
            style: tt.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
