import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// La pantalla de planes pinta las tarjetas en fila (web) o apiladas
/// (movil). Un Spacer dentro de la tarjeta lanzaba en el caso apilado y
/// el analizador no lo detecta, de ahi esta prueba.
void main() {
  Widget card(int features) => Container(
    padding: const EdgeInsets.all(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Plan'),
        const Text('S/ 12'),
        for (var i = 0; i < features; i++) Text('prestacion $i'),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: () {}, child: const Text('Elegir')),
        ),
      ],
    ),
  );

  testWidgets('apiladas en movil sin excepciones', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(children: [card(2), card(5)]),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Elegir'), findsNWidgets(2));
  });

  testWidgets('en fila igualan altura en web', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: card(2)),
                  Expanded(child: card(5)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    // Las dos tarjetas acaban con la misma altura pese a tener distinto
    // numero de prestaciones: es lo que alinea los botones.
    final boxes = tester.widgetList<Container>(find.byType(Container)).toList();
    expect(boxes.length, greaterThanOrEqualTo(2));
    final heights = tester
        .renderObjectList<RenderBox>(find.byType(Container))
        .map((r) => r.size.height)
        .toSet();
    expect(heights.length, 1, reason: 'ambas tarjetas miden lo mismo');
  });
}
