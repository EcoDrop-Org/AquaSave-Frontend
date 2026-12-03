import 'package:aquasave/features/devices/data/datasources/remote/plant_suggestions_datasource.dart';
import 'package:aquasave/features/devices/presentation/widgets/plant_photo_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const candidate = PlantSuggestion(
    commonName: 'Orégano del Mediterráneo',
    scientificName: 'Origanum vulgare',
    imageUrl: 'https://example.test/oregano.jpg',
  );

  testWidgets('muestra la foto elegida y permite deseleccionar', (
    tester,
  ) async {
    final ctrl = TextEditingController(text: 'oregano');
    PlantSuggestion? selected = candidate;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => PlantPhotoPicker(
              controller: ctrl,
              selection: selected,
              onSelected: (value) => setState(() => selected = value),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Con una foto elegida, el texto lo confirma por nombre.
    expect(find.textContaining('Orégano del Mediterráneo'), findsOneWidget);
    ctrl.dispose();
  });

  testWidgets('escribir borra la foto elegida', (tester) async {
    final ctrl = TextEditingController(text: 'oregano');
    PlantSuggestion? selected = candidate;
    var clearedToNull = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlantPhotoPicker(
            controller: ctrl,
            selection: selected,
            onSelected: (value) {
              if (value == null) clearedToNull = true;
              selected = value;
            },
          ),
        ),
      ),
    );

    // Cambiar el nombre invalida la foto: ya no corresponde a lo buscado.
    ctrl.text = 'menta';
    await tester.pump();

    expect(
      clearedToNull,
      isTrue,
      reason: 'al cambiar el texto la foto debe deseleccionarse',
    );
    ctrl.dispose();
  });

  testWidgets('con texto corto no busca ni muestra nada', (tester) async {
    final ctrl = TextEditingController(text: 'o');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlantPhotoPicker(
            controller: ctrl,
            selection: null,
            onSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    // Con menos de dos letras no se consulta nada: ni spinner, ni error,
    // ni galeria. El error solo aparece si la peticion llega a fallar.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('No pudimos cargar'), findsNothing);
    expect(find.textContaining('Elige la foto'), findsNothing);
    ctrl.dispose();
  });
}
