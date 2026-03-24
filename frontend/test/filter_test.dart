import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aplec/models/event_model.dart';

// ---------------------------------------------------------------------------
// Helpers replicados de map_screen.dart / event_provider.dart
// ---------------------------------------------------------------------------

int categoryNameToId(String category) {
  if (category == 'Música') return 1;
  if (category == 'Teatro') return 2;
  if (category == 'Museos/Arte') return 3;
  if (category == 'Literatura') return 4;
  if (category == 'Tradicional') return 5;
  return 6;
}

int eventCategoryToId(String category) {
  if (category == 'Música') return 1;
  if (category == 'Teatro') return 2;
  if (category == 'Museos/Arte') return 3;
  if (category == 'Literatura') return 4;
  if (category == 'Tradicional' || category == 'Territori i tradicions') {
    return 5;
  }
  return 6;
}

const Map<String, List<String>> kLocationOptions = {
  'Barcelona y alrededores': ['comarca', 'Barcelonès'],
  'Girona y alrededores': ['comarca', 'Gironès'],
  'Lleida': ['ciudad', 'Lleida'],
  'Tarragona y alrededores': ['comarca', 'Tarragonès'],
  'Vallès (Sabadell, Terrassa...)': ['comarca', 'Vallès'],
  'Bages (Manresa...)': ['comarca', 'Bages'],
};

Map<String, String?> resolveLocation(String? selectedLocation) {
  if (selectedLocation == null ||
      !kLocationOptions.containsKey(selectedLocation)) {
    return {'ciudad': null, 'comarca': null};
  }
  final option = kLocationOptions[selectedLocation]!;
  final type = option[0];
  final value = option[1];
  return {
    'ciudad': type == 'ciudad' ? value : null,
    'comarca': type == 'comarca' ? value : null,
  };
}

bool hasActiveFilters({
  String? selectedLocation,
  Set<String>? selectedCategories,
  DateTime? selectedDate,
  DateTimeRange? selectedDateRange,
  String priceType = '',
}) {
  return selectedLocation != null ||
      (selectedCategories != null && selectedCategories.isNotEmpty) ||
      selectedDate != null ||
      selectedDateRange != null ||
      priceType.isNotEmpty;
}

List<EventModel> filterEvents(
  List<EventModel> events, {
  List<int>? categorias,
  String? ciudad,
  bool? esGratuito,
  String? search,
}) {
  return events.where((event) {
    if (categorias != null && categorias.isNotEmpty) {
      if (!categorias.contains(eventCategoryToId(event.category))) return false;
    }
    if (ciudad != null && ciudad.isNotEmpty) {
      if (!event.location.toLowerCase().contains(ciudad.toLowerCase()) &&
          ciudad.toLowerCase() != 'barcelona') {
        return false;
      }
    }
    if (esGratuito != null && esGratuito == false) return false;
    if (search != null && search.isNotEmpty) {
      final q = search.toLowerCase();
      if (!event.title.toLowerCase().contains(q) &&
          !event.location.toLowerCase().contains(q)) {
        return false;
      }
    }
    return true;
  }).toList();
}

// ---------------------------------------------------------------------------
// Datos de prueba
// ---------------------------------------------------------------------------

const _eMusica = EventModel(
  id: '1',
  title: 'Concert al Palau',
  date: '17 de mayo',
  imageUrl: '',
  location: 'Eixample',
  category: 'Música',
  latitude: 41.3888,
  longitude: 2.1753,
);
const _eTeatro = EventModel(
  id: '2',
  title: 'Teatre de Barri',
  date: '19 de mayo',
  imageUrl: '',
  location: 'Sants',
  category: 'Teatro',
  latitude: 41.3759,
  longitude: 2.1359,
);
const _eTradicional = EventModel(
  id: '3',
  title: 'Festa Major de Gràcia',
  date: '17 de mayo',
  imageUrl: '',
  location: 'Vila de Gràcia',
  category: 'Tradicional',
  latitude: 41.4026,
  longitude: 2.1568,
);
const _eDivulgacion = EventModel(
  id: '4',
  title: 'Fira Gastronòmica',
  date: '20 de mayo',
  imageUrl: '',
  location: 'Born',
  category: 'Divulgación',
  latitude: 41.3854,
  longitude: 2.1818,
);

final _allEvents = [_eMusica, _eTeatro, _eTradicional, _eDivulgacion];

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  // ── 1. Mapeo de categorías ────────────────────────────────────────────────
  group('categoryNameToId', () {
    test('cada categoría conocida devuelve su ID', () {
      expect(categoryNameToId('Música'), 1);
      expect(categoryNameToId('Teatro'), 2);
      expect(categoryNameToId('Museos/Arte'), 3);
      expect(categoryNameToId('Literatura'), 4);
      expect(categoryNameToId('Tradicional'), 5);
    });
    test(
      'categoría desconocida → 6',
      () => expect(categoryNameToId('Otro'), 6),
    );
  });

  // ── 2. Mapeo de categorías de evento (con alias) ──────────────────────────
  group('eventCategoryToId', () {
    test(
      'alias Territori i tradicions → 5',
      () => expect(eventCategoryToId('Territori i tradicions'), 5),
    );
    test(
      'Divulgación (desconocida) → 6',
      () => expect(eventCategoryToId('Divulgación'), 6),
    );
  });

  // ── 3. Resolución de ubicación ────────────────────────────────────────────
  group('resolveLocation', () {
    test('null → sin ciudad ni comarca', () {
      final r = resolveLocation(null);
      expect(r['ciudad'], isNull);
      expect(r['comarca'], isNull);
    });
    test(
      'ubicación desconocida → sin ciudad ni comarca',
      () => expect(resolveLocation('Lugar inventado'), {
        'ciudad': null,
        'comarca': null,
      }),
    );
    test('barcelona y alrededores → comarca Barcelonès', () {
      final r = resolveLocation('Barcelona y alrededores');
      expect(r['comarca'], 'Barcelonès');
      expect(r['ciudad'], isNull);
    });
    test('lleida → ciudad Lleida', () {
      final r = resolveLocation('Lleida');
      expect(r['ciudad'], 'Lleida');
      expect(r['comarca'], isNull);
    });
  });

  // ── 4. hasActiveFilters ───────────────────────────────────────────────────
  group('hasActiveFilters', () {
    test('sin filtros → false', () => expect(hasActiveFilters(), isFalse));
    test(
      'con ubicación → true',
      () => expect(hasActiveFilters(selectedLocation: 'Lleida'), isTrue),
    );
    test(
      'con categorías no vacías → true',
      () => expect(hasActiveFilters(selectedCategories: {'Música'}), isTrue),
    );
    test(
      'categorías vacías → false',
      () => expect(hasActiveFilters(selectedCategories: {}), isFalse),
    );
    test(
      'con fecha → true',
      () =>
          expect(hasActiveFilters(selectedDate: DateTime(2025, 5, 17)), isTrue),
    );
    test('con rango de fechas → true', () {
      final range = DateTimeRange(
        start: DateTime(2025, 5, 1),
        end: DateTime(2025, 5, 31),
      );
      expect(hasActiveFilters(selectedDateRange: range), isTrue);
    });
    test(
      'con priceType → true',
      () => expect(hasActiveFilters(priceType: 'gratis'), isTrue),
    );
  });

  // ── 5. filterEvents – categoría ──────────────────────────────────────────
  group('filterEvents – categoría', () {
    test(
      'sin filtro → devuelve todos',
      () => expect(filterEvents(_allEvents).length, _allEvents.length),
    );
    test(
      'filtrar Música (id=1) → solo Concert al Palau',
      () => expect(filterEvents(_allEvents, categorias: [1]), [_eMusica]),
    );
    test(
      'filtrar Música + Teatro (id=1,2)',
      () => expect(
        filterEvents(_allEvents, categorias: [1, 2]),
        containsAll([_eMusica, _eTeatro]),
      ),
    );
    test(
      'categoría inexistente → vacío',
      () => expect(filterEvents(_allEvents, categorias: [99]), isEmpty),
    );
    test(
      'alias Tradicional (id=5) → Festa Major',
      () => expect(filterEvents(_allEvents, categorias: [5]), [_eTradicional]),
    );
  });

  // ── 6. filterEvents – ciudad ──────────────────────────────────────────────
  group('filterEvents – ciudad', () {
    test(
      'ciudad=barcelona (wildcard) → todos',
      () => expect(
        filterEvents(_allEvents, ciudad: 'barcelona').length,
        _allEvents.length,
      ),
    );
    test(
      'ciudad coincide con location → solo ese evento',
      () => expect(filterEvents(_allEvents, ciudad: 'Sants'), [_eTeatro]),
    );
    test(
      'ciudad sin coincidencias → vacío',
      () => expect(filterEvents(_allEvents, ciudad: 'Madrid'), isEmpty),
    );
  });

  // ── 7. filterEvents – precio ──────────────────────────────────────────────
  group('filterEvents – esGratuito', () {
    test(
      'null → todos',
      () => expect(
        filterEvents(_allEvents, esGratuito: null).length,
        _allEvents.length,
      ),
    );
    test(
      'true → todos (dummy son gratis)',
      () => expect(
        filterEvents(_allEvents, esGratuito: true).length,
        _allEvents.length,
      ),
    );
    test(
      'false → vacío (dummy son gratis)',
      () => expect(filterEvents(_allEvents, esGratuito: false), isEmpty),
    );
  });

  // ── 8. filterEvents – búsqueda ────────────────────────────────────────────
  group('filterEvents – search', () {
    test(
      'sin búsqueda → todos',
      () => expect(
        filterEvents(_allEvents, search: '').length,
        _allEvents.length,
      ),
    );
    test(
      'búsqueda por título parcial → coincide',
      () => expect(filterEvents(_allEvents, search: 'concert'), [_eMusica]),
    );
    test(
      'búsqueda por localización → coincide',
      () => expect(filterEvents(_allEvents, search: 'sants'), [_eTeatro]),
    );
    test(
      'sin coincidencias → vacío',
      () => expect(filterEvents(_allEvents, search: 'zzznomatch'), isEmpty),
    );
  });

  // ── 9. Filtros combinados ────────────────────────────────────────────────
  group('filterEvents – combinados', () {
    test(
      'categoría + ciudad correcta → coincide',
      () => expect(
        filterEvents(_allEvents, categorias: [1], ciudad: 'Eixample'),
        [_eMusica],
      ),
    );
    test(
      'categoría + ciudad incorrecta → vacío',
      () => expect(
        filterEvents(_allEvents, categorias: [1], ciudad: 'Madrid'),
        isEmpty,
      ),
    );
    test(
      'search + esGratuito=true → coincide',
      () => expect(
        filterEvents(_allEvents, search: 'teatre', esGratuito: true),
        [_eTeatro],
      ),
    );
  });
}
