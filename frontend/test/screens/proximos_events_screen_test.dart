import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:mocktail/mocktail.dart';

import 'package:aplec/gen_l10n/app_localizations.dart';
import 'package:aplec/screens/proximos_events_screen.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/proximos_events_service.dart';

// T18: Tests for ProximosEventsScreen conditional QR button / validated badge.

class _MockApiService extends Mock implements ApiService {}

class _StubProximosService extends ProximosEventsService {
  final List<ProximoEventoModel> _events;

  _StubProximosService(this._events) : super.forTesting(_MockApiService());

  @override
  Future<List<ProximoEventoModel>> getProximos() async => _events;
}

Widget _buildScreen(List<ProximoEventoModel> events) {
  return MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: ProximosEventsScreen(service: _StubProximosService(events)),
  );
}

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://test.com/api');
  });

  group('ProximosEventsScreen — QR button / validated badge (T18)', () {
    testWidgets(
      'TC-C3-1: private event with tokenQr and tokenQrUsat=false shows "Mostrar entrada" button',
      (tester) async {
        final event = ProximoEventoModel(
          id: 1,
          eventoId: 10,
          titulo: 'Festa Privada',
          descripcion: 'desc',
          tokenQr: 'abc-token',
          esPrivado: true,
          tokenQrUsat: false,
        );

        await tester.pumpWidget(_buildScreen([event]));
        await tester.pumpAndSettle();

        expect(find.text('Mostrar entrada'), findsOneWidget);
        expect(find.text('Entrada validada ✓'), findsNothing);
      },
    );

    testWidgets(
      'TC-C3-2: private event with tokenQrUsat=true shows "Entrada validada ✓" badge, no "Mostrar entrada"',
      (tester) async {
        final event = ProximoEventoModel(
          id: 2,
          eventoId: 11,
          titulo: 'Festa Validada',
          descripcion: 'desc',
          tokenQr: 'used-token',
          esPrivado: true,
          tokenQrUsat: true,
        );

        await tester.pumpWidget(_buildScreen([event]));
        await tester.pumpAndSettle();

        expect(find.text('Entrada validada ✓'), findsOneWidget);
        expect(find.text('Mostrar entrada'), findsNothing);
      },
    );

    testWidgets(
      'TC-C3-3: public event shows neither QR button nor validated badge',
      (tester) async {
        final event = ProximoEventoModel(
          id: 3,
          eventoId: 12,
          titulo: 'Festival Públic',
          descripcion: 'desc',
          esPrivado: false,
        );

        await tester.pumpWidget(_buildScreen([event]));
        await tester.pumpAndSettle();

        expect(find.text('Mostrar entrada'), findsNothing);
        expect(find.text('Entrada validada ✓'), findsNothing);
      },
    );
  });
}
