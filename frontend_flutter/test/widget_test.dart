import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_flutter/item_service.dart';
import 'package:frontend_flutter/main.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('creates, edits, and deletes tasks through the API', (
    tester,
  ) async {
    final items = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(jsonEncode(items), 200);
      }

      final id = request.url.pathSegments.length > 1
          ? int.parse(request.url.pathSegments.last)
          : null;
      if (request.method == 'POST') {
        final item = {
          'id': 1,
          'title': (jsonDecode(request.body) as Map<String, dynamic>)['title'],
        };
        items.add(item);
        return http.Response(jsonEncode(item), 201);
      }
      if (request.method == 'PUT') {
        final item = items.firstWhere((item) => item['id'] == id);
        item['title'] =
            (jsonDecode(request.body) as Map<String, dynamic>)['title'];
        return http.Response(jsonEncode(item), 200);
      }
      if (request.method == 'DELETE') {
        items.removeWhere((item) => item['id'] == id);
        return http.Response('{}', 200);
      }
      return http.Response('{}', 405);
    });

    await tester.pumpWidget(
      MyApp(
        api: ItemApi(
          client: client,
          baseUri: Uri.parse('http://localhost:8080'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Primera tarea');
    await tester.tap(find.text('Agregar'));
    await tester.pumpAndSettle();
    expect(find.text('Primera tarea'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar'));
    await tester.enterText(find.byType(TextField), 'Tarea actualizada');
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.text('Tarea actualizada'), findsOneWidget);

    await tester.tap(find.byTooltip('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Todavía no hay tareas. Agrega una arriba.'),
      findsOneWidget,
    );
  });
}
