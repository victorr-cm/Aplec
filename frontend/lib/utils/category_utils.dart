const _translations = <String, Map<String, String>>{
  'música': {'ca': 'Música', 'es': 'Música', 'en': 'Music'},
  'musica': {'ca': 'Música', 'es': 'Música', 'en': 'Music'},
  'teatre': {'ca': 'Teatre', 'es': 'Teatro', 'en': 'Theatre'},
  'dansa': {'ca': 'Dansa', 'es': 'Danza', 'en': 'Dance'},
  'cinema': {'ca': 'Cinema', 'es': 'Cine', 'en': 'Cinema'},
  'exposicions': {
    'ca': 'Exposicions',
    'es': 'Exposiciones',
    'en': 'Exhibitions',
  },
  'museus': {'ca': 'Museus', 'es': 'Museos', 'en': 'Museums'},
  'museus i patrimoni': {'ca': 'Museus', 'es': 'Museos', 'en': 'Museums'},
  'literatura': {'ca': 'Literatura', 'es': 'Literatura', 'en': 'Literature'},
  'tradicions': {'ca': 'Tradicions', 'es': 'Tradiciones', 'en': 'Traditions'},
  'tradicions i cultura popular': {
    'ca': 'Tradicions',
    'es': 'Tradiciones',
    'en': 'Traditions',
  },
  'infantil': {'ca': 'Infantil', 'es': 'Infantil', 'en': "Children's"},
  'infantil i familiar': {
    'ca': 'Infantil',
    'es': 'Infantil',
    'en': "Children's",
  },
  'gastronomia': {'ca': 'Gastronomia', 'es': 'Gastronomía', 'en': 'Gastronomy'},
  'esports': {'ca': 'Esports', 'es': 'Deportes', 'en': 'Sports'},
  'esports i natura': {'ca': 'Esports', 'es': 'Deportes', 'en': 'Sports'},
  'natura': {'ca': 'Natura', 'es': 'Naturaleza', 'en': 'Nature'},
  'natura i esport': {'ca': 'Esports', 'es': 'Deportes', 'en': 'Sports'},
  'altres': {'ca': 'Altres', 'es': 'Otros', 'en': 'Other'},
  'otros': {'ca': 'Altres', 'es': 'Otros', 'en': 'Other'},
};

/// Returns the translated display name for a category name coming from the API.
///
/// [apiName] is the raw Catalan name returned by the `/categorias/` endpoint.
/// [locale] is the BCP-47 language code of the active locale (e.g. 'en', 'es', 'ca').
/// Falls back to [apiName] unchanged if no translation is found.
String translateCategoryName(String apiName, String locale) {
  final key = apiName.toLowerCase().trim();
  return _translations[key]?[locale] ?? apiName;
}
