import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/models/owned_event_model.dart';
import 'package:aplec/screens/edit_private_event_screen.dart';
import 'package:aplec/services/api_service_filtros.dart';
import 'package:aplec/services/private_event_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPrivateEventService extends Mock implements PrivateEventService {}

class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  late MockPrivateEventService mockService;
  late MockApiServiceFiltros mockFiltros;

  final testEvent = OwnedEventModel(
    eventoUsuarioId: 1,
    eventoId: 10,
    title: 'Festa Privada',
    description: 'Descripció de prova',
    fechaInicio: DateTime(2026, 6, 1),
    fechaFin: DateTime(2026, 6, 2),
    maxParticipantes: 30,
    visibilidad: 'privado',
    direccion: 'Carrer Major 1',
    municipio: 'Barcelona',
    codigoPostal: '08001',
    provincia: 'Barcelona',
    lat: 41.3851,
    lon: 2.1734,
    categoriaIds: const [1],
  );

  setUp(() {
    mockService = MockPrivateEventService();
    mockFiltros = MockApiServiceFiltros();
    when(() => mockFiltros.getCategorias()).thenAnswer(
      (_) async => [
        {'id': 1, 'nombre': 'Música'},
      ],
    );
  });

  Widget buildScreen({OwnedEventModel? event}) {
    return MaterialApp(
      locale: const Locale('ca'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: EditPrivateEventScreen(
        event: event ?? testEvent,
        service: mockService,
        filtrosService: mockFiltros,
      ),
    );
  }

  Future<void> tapSave(WidgetTester tester) async {
    final button = find.widgetWithText(ElevatedButton, 'Desa els canvis');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('renders edit form with event data', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    expect(find.text('Editar esdeveniment'), findsOneWidget);
    expect(find.text('Festa Privada'), findsOneWidget);
    expect(find.text('Descripció de prova'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
  });

  testWidgets('shows emoji validation error for title', (tester) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Festa 🎉');
    await tapSave(tester);

    expect(find.text('El títol no pot contenir emojis'), findsOneWidget);
    verifyNever(
      () => mockService.updatePrivateEvent(
        eventId: any(named: 'eventId'),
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
        imagePath: any(named: 'imagePath'),
        categoriaIds: any(named: 'categoriaIds'),
      ),
    );
  });

  testWidgets('shows validation error for invalid max participants', (
    tester,
  ) async {
    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, '0');
    await tapSave(tester);

    expect(
      find.text('El màx. participants ha de ser major que 0.'),
      findsOneWidget,
    );
  });

  testWidgets('updates event successfully and pops screen', (tester) async {
    when(
      () => mockService.updatePrivateEvent(
        eventId: any(named: 'eventId'),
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
        imagePath: any(named: 'imagePath'),
        categoriaIds: any(named: 'categoriaIds'),
      ),
    ).thenAnswer((_) async => {'success': true});

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ca'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => EditPrivateEventScreen(
                    event: testEvent,
                    service: mockService,
                    filtrosService: mockFiltros,
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Festa Actualitzada');
    await tapSave(tester);
    await tester.pumpAndSettle();

    verify(
      () => mockService.updatePrivateEvent(
        eventId: 10,
        titulo: 'Festa Actualitzada',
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
        imagePath: any(named: 'imagePath'),
        categoriaIds: any(named: 'categoriaIds'),
      ),
    ).called(1);
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('shows error snackbar when update fails', (tester) async {
    when(
      () => mockService.updatePrivateEvent(
        eventId: any(named: 'eventId'),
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
        imagePath: any(named: 'imagePath'),
        categoriaIds: any(named: 'categoriaIds'),
      ),
    ).thenAnswer(
      (_) async => {'success': false, 'message': 'Error del servidor'},
    );

    await tester.pumpWidget(buildScreen());
    await tester.pumpAndSettle();

    await tapSave(tester);
    await tester.pumpAndSettle();

    expect(find.text('Error del servidor'), findsOneWidget);
  });

  testWidgets('deletes event after confirmation', (tester) async {
    when(
      () => mockService.deletePrivateEvent(any()),
    ).thenAnswer((_) async => {'success': true});

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ca'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => EditPrivateEventScreen(
                    event: testEvent,
                    service: mockService,
                    filtrosService: mockFiltros,
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final deleteButton = find.widgetWithText(OutlinedButton, 'Eliminar');
    await tester.ensureVisible(deleteButton);
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('Eliminar esdeveniment'), findsOneWidget);
    await tester.tap(find.text('Eliminar').at(1));
    await tester.pumpAndSettle();

    verify(() => mockService.deletePrivateEvent(10)).called(1);
    expect(find.text('Open'), findsOneWidget);
  });
}
