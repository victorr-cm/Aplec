import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/screens/my_entrades_screen.dart';
import 'package:aplec/services/proximos_events_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockProximosEventsService extends Mock implements ProximosEventsService {}

const _entrada = ProximoEventoModel(
  id: 1,
  eventoId: 10,
  titulo: 'Festa Privada',
  descripcion: 'desc',
  fechaInicio: null,
  tokenQr: 'qr-token-123',
  esPrivado: true,
);

void main() {
  late MockProximosEventsService mockService;

  setUp(() {
    mockService = MockProximosEventsService();
  });

  Widget buildScreen() {
    return MaterialApp(
      locale: const Locale('ca'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MyEntradesScreen(serviceOverride: mockService),
    );
  }

  testWidgets('shows loading indicator initially', (tester) async {
    when(() => mockService.getProximos()).thenAnswer((_) async => []);

    await tester.pumpWidget(buildScreen());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('shows empty state when no private tickets', (tester) async {
    when(() => mockService.getProximos()).thenAnswer((_) async => []);

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('No tens cap entrada privada pendent.'), findsOneWidget);
  });

  testWidgets('shows private tickets with QR action', (tester) async {
    when(() => mockService.getProximos()).thenAnswer(
      (_) async => [
        _entrada,
        const ProximoEventoModel(
          id: 2,
          eventoId: 11,
          titulo: 'Public Event',
          descripcion: '',
          esPrivado: false,
        ),
      ],
    );

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('Festa Privada'), findsOneWidget);
    expect(find.text('Public Event'), findsNothing);
    expect(find.text('Veure entrada'), findsOneWidget);
  });

  testWidgets('shows error state and retry button', (tester) async {
    when(() => mockService.getProximos()).thenThrow(Exception('Sin conexión'));

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.textContaining('Sin conexión'), findsOneWidget);
    expect(find.text('Reintenta'), findsOneWidget);
  });
}
