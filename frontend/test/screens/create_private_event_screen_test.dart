import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/screens/create_private_event_screen.dart';
import 'package:aplec/services/private_event_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPrivateEventService extends Mock implements PrivateEventService {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockPrivateEventService mockService;

  setUp(() {
    mockService = MockPrivateEventService();
  });

  Widget buildScreen() {
    return MaterialApp(
      locale: const Locale('ca'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: CreatePrivateEventScreen(service: mockService),
    );
  }

  Future<void> tapSubmit(WidgetTester tester) async {
    final button = find.widgetWithText(
      ElevatedButton,
      'Crear esdeveniment privat',
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('renders create private event form fields', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('Crear esdeveniment privat'), findsWidgets);
    expect(find.byType(TextField), findsWidgets);
  });

  testWidgets('shows validation error when title is empty', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tapSubmit(tester);

    expect(find.text('El títol és obligatori.'), findsOneWidget);
    verifyNever(
      () => mockService.createPrivateEvent(
        titulo: any(named: 'titulo'),
        descripcion: any(named: 'descripcion'),
        fechaInicio: any(named: 'fechaInicio'),
        fechaFin: any(named: 'fechaFin'),
        direccion: any(named: 'direccion'),
        municipio: any(named: 'municipio'),
        codigoPostal: any(named: 'codigoPostal'),
        provincia: any(named: 'provincia'),
        lat: any(named: 'lat'),
        lon: any(named: 'lon'),
        maxParticipantes: any(named: 'maxParticipantes'),
      ),
    );
  });

  testWidgets('shows emoji validation error for title', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Festa 🎉');
    await tapSubmit(tester);

    expect(find.text('El títol no pot contenir emojis'), findsOneWidget);
  });

  testWidgets('shows validation error for invalid max participants', (
    tester,
  ) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Festa valida');
    await tester.enterText(find.byType(TextField).at(2), '0');
    await tapSubmit(tester);

    expect(
      find.text('El màx. participants ha de ser major que 0.'),
      findsOneWidget,
    );
  });

  testWidgets('shows validation error when location is missing', (
    tester,
  ) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Festa valida');
    await tapSubmit(tester);

    expect(find.text('Selecciona una adreça de la llista.'), findsOneWidget);
  });
}
