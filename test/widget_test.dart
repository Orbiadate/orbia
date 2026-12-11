import 'package:flutter_test/flutter_test.dart';
import 'package:orbia/main.dart';

void main() {
  testWidgets('Fase 1: OrbiaApp arranca con navegacion de 3 pestanas (Inicio, Mis reservas, Cuenta)', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const OrbiaApp());
    await tester.pumpAndSettle();

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Mis reservas'), findsOneWidget);
    expect(find.text('Cuenta'), findsOneWidget);
    expect(find.text('Descubre restaurantes en Colima'), findsOneWidget);
  });
}
