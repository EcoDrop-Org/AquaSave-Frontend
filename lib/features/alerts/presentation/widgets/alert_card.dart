import 'package:flutter/material.dart';

import '../../domain/entities/alert.dart';

/// Tarjeta de una alerta: qué pasó, qué revisar y cuándo.
class AlertCard extends StatelessWidget {
  final Alert alert;
  final VoidCallback? onResolve;

  const AlertCard({super.key, required this.alert, this.onResolve});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final accent = _accent(cs);

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.10),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Row(
              children: [
                Icon(_icon, color: accent, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    alert.message,
                    style: tt.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!alert.isOpen)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: cs.onSurfaceVariant,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (alert.guidance != null)
                  Text(
                    alert.guidance!,
                    style: tt.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _when,
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    if (onResolve != null)
                      TextButton(
                        onPressed: onResolve,
                        child: const Text('Ya lo revisé'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _accent(ColorScheme cs) => switch (alert.severity) {
    AlertSeverity.critical => cs.error,
    AlertSeverity.warning => cs.tertiary,
    AlertSeverity.info => cs.primary,
  };

  IconData get _icon => switch (alert.type) {
    AlertType.lowMoisture => Icons.water_drop_outlined,
    AlertType.highMoisture => Icons.water_damage_rounded,
    AlertType.hotTemperature => Icons.local_fire_department_rounded,
    AlertType.coldTemperature => Icons.ac_unit_rounded,
    AlertType.sensorError => Icons.sensors_off_rounded,
    AlertType.skippedIrrigation => Icons.event_busy_rounded,
    AlertType.unknown => Icons.info_outline_rounded,
  };

  String get _when {
    final diff = DateTime.now().difference(alert.createdAt);
    if (diff.inMinutes < 1) return 'Hace un momento';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    return 'Hace ${diff.inDays} d';
  }
}
