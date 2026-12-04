import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../core/utils/photo_url.dart';
import '../../data/datasources/remote/plant_suggestions_datasource.dart';

/// Busca la planta por nombre y obliga a elegir una de las fotos.
///
/// Las plantas creadas a mano se quedaban sin imagen cuando el nombre
/// escrito no coincidia con ninguna fuente. Aqui el usuario ve las fotos
/// reales y elige la suya, asi que la planta siempre acaba con foto.
///
/// Al elegir se devuelve el nombre cientifico del candidato: es el termino
/// exacto con el que el backend vuelve a resolver esa misma imagen y su
/// ficha, en lugar de lo que el usuario tecleo.
class PlantPhotoPicker extends StatefulWidget {
  /// Texto que escribe el usuario. Se comparte con el formulario.
  final TextEditingController controller;

  /// Candidato elegido, o null si aun no eligio.
  final PlantSuggestion? selection;

  final ValueChanged<PlantSuggestion?> onSelected;

  const PlantPhotoPicker({
    super.key,
    required this.controller,
    required this.selection,
    required this.onSelected,
  });

  @override
  State<PlantPhotoPicker> createState() => _PlantPhotoPickerState();
}

class _PlantPhotoPickerState extends State<PlantPhotoPicker> {
  static final _datasource = PlantSuggestionsDataSource(client: http.Client());

  Timer? _debounce;
  List<PlantSuggestion> _results = const [];
  bool _loading = false;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTyped);
    if (widget.controller.text.trim().length >= 2) _schedule();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTyped);
    _debounce?.cancel();
    super.dispose();
  }

  void _onTyped() {
    // Si cambia el texto, la foto elegida ya no corresponde.
    if (widget.selection != null) widget.onSelected(null);
    _schedule();
  }

  /// Espera a que pare de escribir: una peticion por tecla agotaria la
  /// cuota de la API externa y mostraria resultados a medio escribir.
  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), _run);
  }

  Future<void> _run() async {
    final query = widget.controller.text.trim();
    if (query.length < 2) {
      if (!mounted) return;
      setState(() {
        _results = const [];
        _loading = false;
        _lastQuery = '';
      });
      return;
    }
    if (query == _lastQuery) return;

    setState(() {
      _loading = true;
      _lastQuery = query;
    });

    try {
      final found = await _datasource.search(query);
      if (!mounted || query != _lastQuery) return;
      setState(() {
        _results = found;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _results = const [];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final typed = widget.controller.text.trim();

    final chosen = widget.selection;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // La foto elegida se muestra siempre, tambien cuando aun no hay
        // resultados cargados: al volver atras en el asistente la seleccion
        // sigue puesta y hay que verla.
        if (chosen != null) ...[
          _ChosenSummary(suggestion: chosen),
          const SizedBox(height: 10),
        ],
        if (_loading)
          Row(
            children: [
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 8),
              Text(
                'Buscando fotos de "$typed"…',
                style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          )
        else if (typed.length >= 2 && _results.isEmpty)
          // El backend siempre devuelve opciones, asi que una lista vacia
          // significa que la peticion fallo (sin conexion o API caida).
          Row(
            children: [
              Icon(Icons.wifi_off_rounded, size: 14, color: cs.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'No pudimos cargar las fotos. Revisa tu conexión y '
                  'vuelve a escribir el nombre.',
                  style: tt.labelSmall?.copyWith(color: cs.error, height: 1.3),
                ),
              ),
            ],
          )
        else if (_results.isNotEmpty) ...[
          Text(
            chosen == null
                ? 'Elige la foto de tu planta o la que más se parezca'
                : 'Puedes cambiar la foto',
            style: tt.labelMedium?.copyWith(
              color: cs.onSurface,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 132,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _results.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final item = _results[index];
                final chosen =
                    widget.selection?.scientificName == item.scientificName;
                return _PhotoOption(
                  suggestion: item,
                  selected: chosen,
                  onTap: () => widget.onSelected(chosen ? null : item),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _PhotoOption extends StatelessWidget {
  final PlantSuggestion suggestion;
  final bool selected;
  final VoidCallback onTap;

  const _PhotoOption({
    required this.suggestion,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 104,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 88,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? cs.primary
                      : cs.outline.withValues(alpha: 0.22),
                  width: selected ? 2.4 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    resolvePhotoUrl(suggestion.imageUrl)!,
                    fit: BoxFit.cover,
                    // La imagen viene de una API externa: si falla la carga
                    // se muestra un hueco, no un error rojo de Flutter.
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: cs.surfaceContainerHighest,
                      child: Icon(
                        Icons.local_florist_outlined,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    loadingBuilder: (context, child, progress) =>
                        progress == null
                        ? child
                        : ColoredBox(
                            color: cs.surfaceContainerHighest,
                            child: const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                          ),
                  ),
                  if (selected)
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.check_circle_rounded,
                          size: 20,
                          color: cs.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              suggestion.commonName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tt.labelSmall?.copyWith(
                color: cs.onSurface,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Resumen de la foto elegida, visible aunque no haya resultados en
/// pantalla (por ejemplo al volver a este paso del asistente).
class _ChosenSummary extends StatelessWidget {
  final PlantSuggestion suggestion;

  const _ChosenSummary({required this.suggestion});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.primary.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              resolvePhotoUrl(suggestion.imageUrl)!,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Icon(
                Icons.local_florist_outlined,
                size: 22,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Elegiste: ${suggestion.commonName}',
                  style: tt.labelMedium?.copyWith(
                    color: cs.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  suggestion.scientificName,
                  style: tt.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.check_circle_rounded, size: 20, color: cs.primary),
        ],
      ),
    );
  }
}
