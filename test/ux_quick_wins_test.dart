import 'package:capc_multiservicio/data/models.dart';
import 'package:capc_multiservicio/ui/ui_shared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sale_customer_test.dart' show prepareSale, tapVisible;
import 'ui_flow_test.dart' show navigateTo, openTestApp;

void main() {
  WidgetController.hitTestWarningShouldBeFatal = true;

  group('Importes con separador de miles', () {
    test('format agrupa con punto y conserva cero', () {
      expect(ThousandsInputFormatter.format('1500000'), '1.500.000');
      expect(ThousandsInputFormatter.format('0'), '0');
      expect(ThousandsInputFormatter.format('005'), '5');
      expect(ThousandsInputFormatter.format(''), '');
    });

    test('formatEditUpdate conserva el cursor tras los dígitos', () {
      const formatter = ThousandsInputFormatter();
      final result = formatter.formatEditUpdate(
        const TextEditingValue(text: '1.000'),
        const TextEditingValue(
          text: '1.0000',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      expect(result.text, '10.000');
      expect(result.selection.baseOffset, 6);
    });

    test('parseAmount lee importes con y sin puntos', () {
      expect(parseAmount('1.500.000'), 1500000);
      expect(parseAmount('2500'), 2500);
      expect(parseAmount(''), isNull);
      expect(parseAmount(null), isNull);
      expect(parseAmount('abc'), isNull);
    });
  });

  group('Mensajes de error comprensibles', () {
    test('conserva mensajes de negocio', () {
      expect(
        friendlyError(const CapcException('La caja está cerrada.')),
        'La caja está cerrada.',
      );
    });

    test('quita prefijos técnicos', () {
      expect(friendlyError(Exception('Sin permiso.')), 'Sin permiso.');
    });

    test('traduce bloqueos y errores de conexión', () {
      expect(
        friendlyError(Exception('SqliteException(5): database is locked')),
        contains('ocupados'),
      );
      expect(
        friendlyError(Exception('SocketException: Failed host lookup')),
        contains('Tus datos siguen guardados'),
      );
    });
  });

  testWidgets('Nueva venta destaca el cambio y avisa si falta dinero', (
    tester,
  ) async {
    await prepareSale(tester);
    final received = find.widgetWithText(TextField, 'Dinero recibido (COP)');
    await tester.ensureVisible(received);
    await tester.enterText(received, '30000');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(received).controller!.text, '30.000');
    expect(find.text('Cambio: \$ 5.000'), findsOneWidget);

    await tester.enterText(received, '20000');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('sale-payment-warning')), findsOneWidget);
    expect(find.text('Faltan \$ 5.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cerrar sesión con venta en curso pide confirmación', (
    tester,
  ) async {
    await prepareSale(tester);
    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('¿Cerrar sesión?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('page-title'))).data,
      'Nueva venta',
    );
    expect(find.byTooltip('Quitar Memoria USB 32 GB'), findsOneWidget);
  });

  testWidgets('Enter con código exacto agrega y limpia la búsqueda', (
    tester,
  ) async {
    final repository = await openTestApp(tester, const Size(1440, 1100));
    addTearDown(repository.close);
    await navigateTo(tester, 'Nueva venta');
    final search = find.widgetWithText(TextField, 'Buscar por código o nombre');
    await tester.enterText(search, 'MAT-003');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, isEmpty);
    await tapVisible(
      tester,
      find.byTooltip('Aumentar cantidad de Memoria USB 32 GB'),
    );
    expect(find.text('2'), findsWidgets);
  });
}
